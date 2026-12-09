import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/parsers/parser_registry.dart';
import '../../../data/services/page_fetcher.dart';
import '../../../data/services/recipe_mapper.dart';
import '../../../data/services/social_importer.dart';
import '../../../domain/services/recipe_parser.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/parsed_recipe_preview.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_layout.dart';
import 'import_consent.dart';
import 'import_widgets.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final _urlController = TextEditingController();
  final _htmlController = TextEditingController();
  final _parser = ParserRegistry();
  final _fetcher = PageFetcher();
  final _socialImporter = SocialImporter();
  final _mapper = RecipeMapper();

  bool _loading = false;
  bool _saving = false;
  String? _error;
  String? _note;
  ParsedRecipe? _parsed;

  @override
  void dispose() {
    _urlController.dispose();
    _htmlController.dispose();
    super.dispose();
  }

  Future<void> _fetchAndParse() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() => _error = context.tr('Please paste a recipe URL.'));
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) {
      setState(
        () => _error = context.tr(
          'Please enter a valid URL starting with http:// or https://',
        ),
      );
      return;
    }
    if (SocialImporter.detectPlatform(url) != SocialPlatform.other) {
      await _importSocial(url);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _note = null;
      _parsed = null;
    });
    try {
      final fetched = await _fetcher.fetch(url);
      var parsed = await _parser.parse(url, fetched.html);
      if (!_hasRecipe(parsed) && !fetched.usedScraper && _fetcher.hasScraper) {
        final scraped = await _fetcher.fetch(
          url,
          preferScraper: true,
          allowScraperFallback: false,
          mode: 'stealth',
        );
        parsed = await _parser.parse(url, scraped.html);
      }
      if (!mounted) return;
      if (!_hasRecipe(parsed)) {
        setState(() {
          _error = context.tr(
            'No recipe could be detected in that page. You can add it '
            'manually instead, or paste the page source below.',
          );
        });
        return;
      }
      setState(() {
        _parsed = parsed;
        _error = null;
      });
    } on PageFetchException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = context.tr(
          '{message} Open the page, copy its HTML source, and paste it below '
          'instead.',
          args: {'message': context.serviceMessage(error.message)},
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = context.tr(
          'Could not fetch that page. Some sites block direct downloads '
          '(especially in a browser). Open the page, copy its HTML source, '
          'and paste it below instead.',
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _importSocial(String url) async {
    setState(() {
      _loading = true;
      _error = null;
      _note = null;
      _parsed = null;
    });
    try {
      final result = await _socialImporter.import(url);
      if (!mounted) return;
      setState(() {
        _parsed = result.recipe;
        _note = result.note;
      });
    } on SocialImportException catch (error) {
      if (!mounted) return;
      setState(() => _error = context.serviceMessage(error.message));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = context.tr(
          'Could not import that social link. Open the post, copy its '
          'caption, and paste it below.',
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _hasRecipe(ParsedRecipe parsed) {
    return (parsed.title != null && parsed.title!.trim().isNotEmpty) ||
        parsed.ingredients.isNotEmpty;
  }

  Future<void> _parsePastedHtml() async {
    final html = _htmlController.text.trim();
    if (html.isEmpty) {
      setState(() => _error = context.tr('Paste the page HTML source first.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _note = null;
      _parsed = null;
    });
    try {
      await _parseHtml(html, sourceUrl: _urlController.text.trim());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _parseHtml(String html, {String sourceUrl = ''}) async {
    final parsed = await _parser.parse(sourceUrl, html);
    if (!mounted) return;
    if ((parsed.title == null || parsed.title!.trim().isEmpty) &&
        parsed.ingredients.isEmpty) {
      setState(() {
        _error = context.tr(
          'No recipe could be detected in that page. You can add it manually instead.',
        );
      });
      return;
    }
    setState(() {
      _parsed = parsed;
      _error = null;
    });
  }

  Future<void> _save({required bool editAfter}) async {
    final parsed = _parsed;
    if (parsed == null) return;
    if (!await ensureImportConsent(context, ref)) return;
    setState(() => _saving = true);
    final recipe = _mapper.fromParsed(parsed);
    await ref.read(recipeListProvider.notifier).save(recipe);
    if (!mounted) return;
    context.pushReplacement('/recipe/${recipe.id}');
    if (editAfter) {
      context.push('/recipe/${recipe.id}/edit');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ImportScaffold(
      title: context.tr('Import a recipe'),
      children: [
        ImportHero(
          icon: Icons.auto_awesome_outlined,
          title: context.tr('Bring any recipe home'),
          message: context.tr(
            'Paste a recipe link, scan a cookbook page, or dictate a dish. '
            'Panfolio turns it into an editable recipe that stays yours.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Recipe URL'), style: context.texts.titleLarge),
              const SizedBox(height: 2),
              Text(
                context.tr(
                  'Works with most recipe blogs and publisher sites. Social '
                  'links are detected automatically.',
                ),
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                decoration: const InputDecoration(
                  hintText: 'https://example.com/best-pasta',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
                onSubmitted: (_) => _fetchAndParse(),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: context.tr(
                  _loading ? 'Fetching...' : 'Fetch and import',
                ),
                icon: Icons.download_outlined,
                loading: _loading,
                expand: true,
                onPressed: _fetchAndParse,
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(
            message: _error!,
            icon: Icons.error_outline_rounded,
            color: palette.accent,
          ),
        ],
        if (_note != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppInlineNotice(
            message: context.serviceMessage(_note!),
            icon: Icons.auto_awesome,
          ),
        ],
        if (_parsed != null) ...[
          const SizedBox(height: AppSpacing.md),
          ParsedRecipePreview(
            parsed: _parsed!,
            saving: _saving,
            onSave: () => _save(editAfter: false),
            onSaveAndEdit: () => _save(editAfter: true),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppSectionHeader(title: context.tr('Other ways to import')),
        const SizedBox(height: AppSpacing.xs),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - AppSpacing.sm) / 2;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                SizedBox(
                  width: width,
                  child: ImportMethodCard(
                    icon: Icons.public_rounded,
                    title: context.tr('Social post'),
                    subtitle: context.tr('Instagram, TikTok, YouTube and more'),
                    tint: palette.accentSoft,
                    onTap: () => context.push('/import/social'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: ImportMethodCard(
                    icon: Icons.content_paste_rounded,
                    title: context.tr('Paste text'),
                    subtitle: context.tr('Captions, notes or a text file'),
                    tint: palette.foodTints[0],
                    onTap: () => context.push('/import/text'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: ImportMethodCard(
                    icon: Icons.mic_none_rounded,
                    title: context.tr('Voice note'),
                    subtitle: context.tr('Say the recipe out loud'),
                    tint: palette.primarySoft,
                    onTap: () => context.push('/import/voice'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: ImportMethodCard(
                    icon: Icons.photo_camera_outlined,
                    title: context.tr('Cookbook photo'),
                    subtitle: context.tr('Scan a page or recipe card'),
                    tint: palette.foodTints[1],
                    onTap: () => context.push('/import/photo'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: ImportMethodCard(
                    icon: Icons.edit_note_rounded,
                    title: context.tr('Manual entry'),
                    subtitle: context.tr('Start from a blank recipe'),
                    tint: palette.foodTints[2],
                    onTap: () => context.push('/recipe/new'),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPanel(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: AppColors.transparent),
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xxs,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                title: Text(
                  context.tr('Trouble fetching? Paste the page source'),
                  style: context.texts.titleSmall,
                ),
                subtitle: Text(
                  context.tr(
                    'Open the recipe page in your browser, view the page '
                    'source, and paste it here. Parsing happens locally.',
                  ),
                  style: context.texts.bodySmall,
                ),
                children: [
                  TextField(
                    controller: _htmlController,
                    maxLines: 10,
                    minLines: 6,
                    decoration: const InputDecoration(hintText: '<html>...'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: AppButton(
                      label: context.tr('Parse pasted HTML'),
                      icon: Icons.code_rounded,
                      variant: AppButtonVariant.secondary,
                      small: true,
                      onPressed: _loading ? null : _parsePastedHtml,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
