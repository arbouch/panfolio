import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../../domain/services/recipe_parser.dart';
import '../../domain/services/recipe_text_parser.dart';
import '../../domain/services/voice_recipe_formatter.dart';
import '../parsers/parser_registry.dart';
import 'page_fetcher.dart';

enum SocialPlatform {
  instagram('Instagram'),
  facebook('Facebook'),
  tiktok('TikTok'),
  youtube('YouTube'),
  pinterest('Pinterest'),
  other('Web');

  const SocialPlatform(this.label);

  final String label;
}

class SocialImportException implements Exception {
  final String message;

  const SocialImportException(this.message);

  @override
  String toString() => message;
}

class SocialImportResult {
  final ParsedRecipe recipe;
  final SocialPlatform platform;
  final bool usedCaptionFallback;
  final String? note;

  const SocialImportResult({
    required this.recipe,
    required this.platform,
    required this.usedCaptionFallback,
    this.note,
  });
}

class SocialImporter {
  final Dio _dio;
  final PageFetcher _pageFetcher;
  final ParserRegistry _registry;
  final RecipeTextParser _textParser;
  final VoiceRecipeFormatter _formatter;

  SocialImporter({
    Dio? dio,
    PageFetcher? pageFetcher,
    ParserRegistry? registry,
    RecipeTextParser? textParser,
    VoiceRecipeFormatter? formatter,
  }) : _dio = dio ?? Dio(),
       _pageFetcher = pageFetcher ?? PageFetcher(dio: dio),
       _registry = registry ?? ParserRegistry(),
       _textParser = textParser ?? RecipeTextParser(),
       _formatter = formatter ?? VoiceRecipeFormatter();

  static SocialPlatform detectPlatform(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    if (host.contains('instagram.') || host.contains('instagr.am')) {
      return SocialPlatform.instagram;
    }
    if (host.contains('facebook.') || host.contains('fb.watch')) {
      return SocialPlatform.facebook;
    }
    if (host.contains('tiktok.')) return SocialPlatform.tiktok;
    if (host.contains('youtube.') || host.contains('youtu.be')) {
      return SocialPlatform.youtube;
    }
    if (host.contains('pinterest.') || host.contains('pin.it')) {
      return SocialPlatform.pinterest;
    }
    return SocialPlatform.other;
  }

  Future<SocialImportResult> import(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) {
      throw const SocialImportException(
        'Please enter a valid link starting with http:// or https://.',
      );
    }

    final platform = detectPlatform(url);
    String? html;
    String? fetchError;
    try {
      final fetched = await _fetchPage(url);
      html = fetched.html;
    } on PageFetchException catch (error) {
      fetchError = error.message;
    } catch (_) {
      fetchError =
          'The page could not be downloaded directly from this device.';
    }

    ParsedRecipe? structured;
    if (html != null && html.trim().isNotEmpty) {
      try {
        final candidate = platform == SocialPlatform.other
            ? await _registry.parse(url, html)
            : await _registry.parseStructured(url, html);
        if (_hasRecipe(candidate)) structured = candidate;
      } catch (_) {
        structured = null;
      }
    }

    String? metaTitle;
    String? metaDescription;
    String? metaImage;
    String? metaAuthor;
    if (html != null && html.trim().isNotEmpty) {
      final document = html_parser.parse(html);
      metaTitle = _socialTitle(
        _meta(document, 'og:title') ??
            _meta(document, 'twitter:title') ??
            _clean(document.querySelector('title')?.text),
        platform,
      );
      metaDescription = _socialDescription(
        _meta(document, 'og:description') ??
            _meta(document, 'twitter:description') ??
            _meta(document, 'description'),
        platform,
      );
      metaImage =
          _meta(document, 'og:image') ?? _meta(document, 'twitter:image');
      metaAuthor = _meta(document, 'author');

      final embedded = _embeddedMetadata(html, platform);
      if (embedded.title != null) {
        metaTitle = _longest(metaTitle, embedded.title);
      }
      if (embedded.description != null) {
        metaDescription = _longest(metaDescription, embedded.description);
      }
      metaAuthor = _firstNonEmpty([metaAuthor, embedded.author]);
    }

    final needsOembed =
        platform == SocialPlatform.youtube ||
        platform == SocialPlatform.tiktok ||
        platform == SocialPlatform.pinterest ||
        metaTitle == null ||
        metaDescription == null;
    if (needsOembed &&
        platform != SocialPlatform.instagram &&
        platform != SocialPlatform.facebook) {
      final oembed = await _tryOembed(url, platform);
      if (oembed != null) {
        metaTitle = _firstNonEmpty([
          metaTitle,
          _clean(oembed['title']?.toString()),
        ]);
        metaDescription = _firstNonEmpty([
          metaDescription,
          _usefulDescription(
            _clean(
              oembed['description']?.toString() ?? oembed['title']?.toString(),
            ),
          ),
        ]);
        metaImage = _firstNonEmpty([
          metaImage,
          _clean(oembed['thumbnail_url']?.toString()),
        ]);
        metaAuthor = _firstNonEmpty([
          metaAuthor,
          _clean(oembed['author_name']?.toString()),
        ]);
      }
    }

    ParsedRecipe? captionParsed;
    if (metaDescription != null && metaDescription.isNotEmpty) {
      final parsed = _textParser.parse(
        _formatter.format(metaDescription),
        sourceUrl: url,
      );
      if (_hasRecipe(parsed)) captionParsed = parsed;
    }

    var title = _cleanTitle(
      _firstNonEmpty([
        structured?.title,
        captionParsed?.title,
        if (platform == SocialPlatform.other) ...[
          metaTitle,
          _firstLine(metaDescription),
        ] else ...[
          _firstLine(metaDescription),
          metaTitle,
        ],
      ]),
    );
    final caption = structured?.description ?? metaDescription;
    if (title == null && caption != null) {
      title = _cleanTitle(_firstLine(caption));
    }

    final structuredIngredients = _cleanRecipeLines(
      structured?.ingredients ?? const [],
    );
    final structuredInstructions = _cleanRecipeLines(
      structured?.instructions ?? const [],
    );
    final captionIngredients = _cleanRecipeLines(
      captionParsed?.ingredients ?? const [],
    );
    final captionInstructions = _cleanRecipeLines(
      captionParsed?.instructions ?? const [],
    );

    final ingredients = structuredIngredients.isNotEmpty
        ? structuredIngredients
        : captionIngredients;
    final instructions = structuredInstructions.isNotEmpty
        ? structuredInstructions
        : captionInstructions;

    if ((title == null || title.isEmpty) &&
        ingredients.isEmpty &&
        instructions.isEmpty) {
      throw SocialImportException(
        'No recipe could be read from this ${platform.label} link. '
        'Open the post, copy its caption or description, and paste it into '
        'the caption box below.',
      );
    }

    final images = <String>{
      ...?structured?.images,
      if (metaImage != null) metaImage,
    }.toList();

    final usedCaptionFallback =
        structured == null || structured.ingredients.isEmpty;
    final notes = <String>[];
    if (fetchError != null) {
      notes.add(
        '$fetchError Panfolio used whatever preview information was '
        'available.',
      );
    }
    if (usedCaptionFallback) {
      notes.add(
        'No structured recipe data was found, so the post caption was used. '
        'Review the ingredients and steps before saving.',
      );
    }
    if (ingredients.isEmpty) {
      notes.add(
        'No ingredient list was found in the post. Add the ingredients in '
        'the editor before saving.',
      );
    }

    return SocialImportResult(
      platform: platform,
      usedCaptionFallback: usedCaptionFallback,
      note: notes.isEmpty ? null : notes.join(' '),
      recipe: ParsedRecipe(
        title: title,
        description: _truncate(caption, 2000),
        author: structured?.author ?? metaAuthor,
        sourceUrl: url,
        images: images,
        ingredients: ingredients,
        instructions: instructions,
        prepMinutes: structured?.prepMinutes,
        cookMinutes: structured?.cookMinutes,
        totalMinutes: structured?.totalMinutes,
        servings: structured?.servings,
        categories: structured?.categories ?? const [],
        tags: structured?.tags ?? const [],
        nutrition: structured?.nutrition ?? const {},
      ),
    );
  }

  Future<PageFetchResult> _fetchPage(String url) {
    return _pageFetcher.fetch(url, preferScraper: true);
  }

  Future<Map<String, dynamic>?> _tryOembed(
    String url,
    SocialPlatform platform,
  ) async {
    final String endpoint;
    switch (platform) {
      case SocialPlatform.tiktok:
        endpoint =
            'https://www.tiktok.com/oembed'
            '?url=${Uri.encodeComponent(url)}';
        break;
      case SocialPlatform.pinterest:
        endpoint =
            'https://www.pinterest.com/oembed.json'
            '?url=${Uri.encodeComponent(url)}';
        break;
      case SocialPlatform.youtube:
        endpoint =
            'https://www.youtube.com/oembed'
            '?url=${Uri.encodeComponent(url)}&format=json';
        break;
      case SocialPlatform.instagram:
      case SocialPlatform.facebook:
      case SocialPlatform.other:
        return null;
    }
    try {
      final response = await _dio.get<String>(
        endpoint,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Accept': 'application/json',
            'Accept-Language': 'en-US,en;q=0.9,fr;q=0.8,ar;q=0.7',
          },
        ),
      );
      final decoded = jsonDecode(response.data ?? '{}');
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
    return null;
  }

  _EmbeddedMetadata _embeddedMetadata(String html, SocialPlatform platform) {
    switch (platform) {
      case SocialPlatform.youtube:
        final fromPlayer = _youtubePlayerMetadata(html);
        if (fromPlayer != null) return fromPlayer;
        return _EmbeddedMetadata(
          description: _usefulDescription(
            _embeddedDescription(html, 'shortDescription'),
          ),
        );
      case SocialPlatform.tiktok:
        return _EmbeddedMetadata(
          description: _usefulDescription(
            _embeddedDescription(html, 'desc') ??
                _embeddedDescription(html, 'description'),
          ),
          title: _clean(_embeddedDescription(html, 'title')),
        );
      case SocialPlatform.instagram:
      case SocialPlatform.facebook:
      case SocialPlatform.pinterest:
      case SocialPlatform.other:
        return const _EmbeddedMetadata();
    }
  }

  _EmbeddedMetadata? _youtubePlayerMetadata(String html) {
    for (final marker in [
      'ytInitialPlayerResponse',
      '"playerResponse"',
      '"videoDetails"',
    ]) {
      final data = _jsonObjectAfter(html, marker);
      if (data == null) continue;
      final details = data['videoDetails'];
      if (details is Map) {
        return _EmbeddedMetadata(
          title: _clean(details['title']?.toString()),
          description: _usefulDescription(
            _clean(details['shortDescription']?.toString()),
          ),
          author: _clean(details['author']?.toString()),
        );
      }
      final microformat = data['microformat'];
      if (microformat is Map) {
        final renderer = microformat['playerMicroformatRenderer'];
        if (renderer is Map) {
          return _EmbeddedMetadata(
            title: _clean(renderer['title']?.toString()),
            description: _usefulDescription(
              _clean(renderer['description']?.toString()),
            ),
          );
        }
      }
    }
    return null;
  }

  Map<String, dynamic>? _jsonObjectAfter(String html, String marker) {
    final markerIndex = html.indexOf(marker);
    if (markerIndex < 0) return null;
    final start = html.indexOf('{', markerIndex + marker.length);
    if (start < 0) return null;
    final end = _matchingBrace(html, start);
    if (end < 0) return null;
    try {
      final decoded = jsonDecode(html.substring(start, end + 1));
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
    return null;
  }

  int _matchingBrace(String text, int start) {
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = start; i < text.length; i++) {
      final char = text[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (char == '\\') {
          escaped = true;
        } else if (char == '"') {
          inString = false;
        }
        continue;
      }
      if (char == '"') {
        inString = true;
      } else if (char == '{') {
        depth++;
      } else if (char == '}') {
        depth--;
        if (depth == 0) return i;
      }
    }
    return -1;
  }

  String? _embeddedDescription(String html, String key) {
    final pattern = RegExp('"$key":"((?:[^"\\\\]|\\\\.)*)"');
    final match = pattern.firstMatch(html);
    if (match == null) return null;
    try {
      final decoded = jsonDecode('"${match.group(1)}"');
      if (decoded is String) return _clean(decoded);
    } catch (_) {
      return _clean(match.group(1));
    }
    return null;
  }

  bool _hasRecipe(ParsedRecipe recipe) {
    return recipe.ingredients.isNotEmpty || recipe.instructions.isNotEmpty;
  }

  List<String> _cleanRecipeLines(List<String> lines) {
    return lines
        .map((line) => line.trim())
        .map((line) => line.replaceAll(RegExp(r'\s+#[^\s#]+'), ''))
        .map(
          (line) => line
              .replaceAll(RegExp(r'^[\s•●▪◦·*\-–—]+'), '')
              .replaceAll(RegExp(r'[\s•●▪◦·]+$'), '')
              .replaceAll(RegExp(r'\s{2,}'), ' ')
              .trim(),
        )
        .where((line) => line.isNotEmpty && !_isJunkRecipeLine(line))
        .toList();
  }

  bool _isJunkRecipeLine(String line) {
    final lower = line.toLowerCase();
    if (line.length > 120 &&
        (lower.contains('__default_scope__') ||
            lower.contains('webapp.') ||
            lower.contains('for-rehydration'))) {
      return true;
    }
    if (line.length > 400 && RegExp(r'"[A-Za-z0-9_ -]+"\s*:').hasMatch(line)) {
      return true;
    }
    const socialNoise = {
      'like',
      'reply',
      'follow',
      'log in',
      'sign up',
      'see more',
      'view more',
      'see translation',
      'more',
      'instagram',
      'facebook',
      'tiktok',
      'youtube',
    };
    if (socialNoise.contains(lower)) return true;
    if (RegExp(r'^\d+[wdhms]$').hasMatch(lower)) return true;
    if (RegExp(
      r'^\d{4}\s+(instagram|facebook)\s+from\s+meta$',
    ).hasMatch(lower)) {
      return true;
    }
    if (RegExp(
      r'^\(?(serves?|makes|yields?)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return true;
    }
    if (RegExp(r'^[#@][^\s]+(\s+[#@][^\s]+)*$').hasMatch(line)) return true;
    return false;
  }

  String? _meta(Document document, String key) {
    for (final element in document.querySelectorAll('meta')) {
      final name =
          (element.attributes['property'] ?? element.attributes['name'] ?? '')
              .toLowerCase();
      if (name != key.toLowerCase()) continue;
      final content = _clean(element.attributes['content']);
      if (content != null) return content;
    }
    return null;
  }

  String? _socialTitle(String? value, SocialPlatform platform) {
    final cleaned = _clean(value);
    if (cleaned == null) return null;
    if (platform == SocialPlatform.instagram) {
      final match = RegExp(
        r'^(.+?)\s+on\s+Instagram(?::\s*([\s\S]*))?$',
        caseSensitive: false,
      ).firstMatch(cleaned);
      if (match != null) {
        final caption = _clean(match.group(2));
        if (caption != null && caption.isNotEmpty) return _firstLine(caption);
        return null;
      }
      if (cleaned.toLowerCase() == 'instagram') return null;
    }
    if (platform == SocialPlatform.tiktok) {
      final match = RegExp(
        r'^(.+?)\s+on\s+TikTok(?::\s*([\s\S]*))?$',
        caseSensitive: false,
      ).firstMatch(cleaned);
      if (match != null) {
        final caption = _clean(match.group(2));
        if (caption != null && caption.isNotEmpty) return _firstLine(caption);
        return null;
      }
      if (cleaned.toLowerCase() == 'tiktok') return null;
    }
    return _usefulDescription(cleaned);
  }

  String? _socialDescription(String? value, SocialPlatform platform) {
    final cleaned = _clean(value);
    if (cleaned == null) return null;
    if (platform == SocialPlatform.instagram) {
      final prefix = RegExp(
        r'^[\d.,]+[KkMm]?\s+likes?,\s+[\d.,]+[KkMm]?\s+comments?\s*-\s*.*?\bon\s+.*?:\s*',
        dotAll: true,
      );
      final match = prefix.firstMatch(cleaned);
      if (match != null) {
        return _unquoteCaption(cleaned.substring(match.end));
      }
      final quoted = RegExp(r':\s*"([\s\S]*)"\.?\s*$').firstMatch(cleaned);
      if (quoted != null) return _unquoteCaption(quoted.group(1)!);
    }
    return _usefulDescription(cleaned);
  }

  String? _unquoteCaption(String value) {
    var text = value.trim();
    if (text.startsWith('"') || text.startsWith('“')) {
      text = text.substring(1).trimLeft();
    }
    if (text.endsWith('".') || text.endsWith('”.')) {
      text = text.substring(0, text.length - 2);
    } else if (text.endsWith('"') || text.endsWith('”')) {
      text = text.substring(0, text.length - 1);
    }
    return _usefulDescription(text.trim());
  }

  String? _usefulDescription(String? value) {
    final cleaned = _clean(value);
    if (cleaned == null || cleaned.length < 8) return null;
    final lowered = cleaned.toLowerCase();
    if (lowered.startsWith('log in or sign up') ||
        lowered.startsWith('sign up to see') ||
        lowered.startsWith('see posts, photos and more on facebook') ||
        lowered == 'log in' ||
        lowered == 'instagram' ||
        lowered == 'tiktok' ||
        lowered == 'facebook') {
      return null;
    }
    if (RegExp(
      r'^[\d.,]+[KkMm]?\s+likes?,\s+[\d.,]+[KkMm]?\s+comments?\s*-',
      caseSensitive: false,
    ).hasMatch(cleaned)) {
      return null;
    }
    if (RegExp(
      r'^[^\n]+ on (Instagram|Facebook)\.?$',
      caseSensitive: false,
    ).hasMatch(cleaned)) {
      return null;
    }
    return cleaned;
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final cleaned = _clean(value);
      if (cleaned != null) return cleaned;
    }
    return null;
  }

  String? _longest(String? first, String? second) {
    final a = _clean(first);
    final b = _clean(second);
    if (a == null) return b;
    if (b == null) return a;
    return b.length > a.length ? b : a;
  }

  String? _firstLine(String? value) {
    final cleaned = _clean(value);
    if (cleaned == null) return null;
    final line = cleaned.split(RegExp(r'\r?\n')).first.trim();
    if (line.isEmpty) return null;
    return _truncate(line, 120);
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return html_parser.parseFragment(trimmed).text?.trim();
  }

  String? _cleanTitle(String? value) {
    final cleaned = _clean(value);
    if (cleaned == null) return null;
    var text = cleaned
        .replaceAll(RegExp(r'(^|\s)[#@][^\s#@]+'), ' ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    text = text
        .replaceFirst(RegExp(r'^[\s\-–—•]+'), '')
        .replaceFirst(RegExp(r'[\s\-–—•]+$'), '')
        .trim();
    if (text.isEmpty) return null;
    return _truncate(text, 120);
  }

  String? _truncate(String? value, int maxLength) {
    final cleaned = _clean(value);
    if (cleaned == null) return null;
    if (cleaned.length <= maxLength) return cleaned;
    return '${cleaned.substring(0, maxLength).trimRight()}…';
  }
}

class _EmbeddedMetadata {
  final String? title;
  final String? description;
  final String? author;

  const _EmbeddedMetadata({this.title, this.description, this.author});
}
