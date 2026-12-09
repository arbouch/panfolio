import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/services/page_fetcher.dart';
import 'package:panfolio/data/services/social_importer.dart';

class _FakePageFetcher extends PageFetcher {
  final String html;

  _FakePageFetcher(this.html);

  @override
  Future<PageFetchResult> fetch(
    String url, {
    bool preferScraper = false,
    bool allowScraperFallback = true,
    String mode = 'auto',
  }) async {
    return PageFetchResult(html: html, usedScraper: true, finalUrl: url);
  }
}

void main() {
  group('SocialImporter captions', () {
    test(
      'strips Instagram like/comment prefix and parses the caption',
      () async {
        final html = '''
<html><head>
<meta property="og:title" content="cook on Instagram: &quot;Salmon rillettes&quot;">
<meta property="og:description" content="279 likes, 6 comments - cook on August 14, 2024: &quot;Salmon rillettes&#10;&#10;Ingredients (serves 4)&#10;200g fresh salmon fillet&#10;1/2 cup mayonnaise&#10;1 lemon, juiced&#10;&#10;Method:&#10;1. Poach the salmon.&#10;2. Mix everything together.&quot;. ">
</head><body></body></html>
''';
        final importer = SocialImporter(pageFetcher: _FakePageFetcher(html));
        final result = await importer.import(
          'https://www.instagram.com/reel/C-rJCaINF9y',
        );

        expect(result.recipe.title, 'Salmon rillettes');
        expect(result.recipe.title, isNot(contains('likes')));
        expect(result.recipe.ingredients, contains('200g fresh salmon fillet'));
        expect(result.recipe.instructions, isNotEmpty);
        expect(result.usedCaptionFallback, isTrue);
      },
    );

    test('parses TikTok descriptions and drops social noise', () async {
      final html = '''
<html><head>
<meta property="og:title" content="Pot Roast">
<meta property="og:description" content="Pot Roast Full Recipe&#10;Ingredients (serves 4):&#10;•3 Pound Chuck Roast•&#10;2 Tablespoons Olive Oil&#10;1 Onion, diced&#10;Instructions:&#10;1. Preheat the oven to 275 F.&#10;2. Sear the roast on all sides.&#10;#recipe #dinner">
</head><body></body></html>
''';
      final importer = SocialImporter(pageFetcher: _FakePageFetcher(html));
      final result = await importer.import(
        'https://www.tiktok.com/@cook/video/7288829320066288939',
      );

      expect(result.recipe.title, 'Pot Roast Full Recipe');
      expect(result.recipe.ingredients, contains('3 Pound Chuck Roast'));
      expect(result.recipe.ingredients, isNot(contains('serves 4')));
      expect(result.recipe.ingredients, isNot(contains('#recipe #dinner')));
      expect(result.recipe.instructions, isNotEmpty);
    });

    test('keeps a title-only draft when the caption has no recipe', () async {
      final html = '''
<html><head>
<meta property="og:title" content="Nada dl on TikTok">
<meta property="og:description" content="Ratatouille  #ratatouille #food #cooking #recipe ">
</head><body></body></html>
''';
      final importer = SocialImporter(pageFetcher: _FakePageFetcher(html));
      final result = await importer.import(
        'https://www.tiktok.com/@_nada_dl/video/7537676669126053142',
      );

      expect(result.recipe.title, 'Ratatouille');
      expect(result.recipe.ingredients, isEmpty);
      expect(result.note, contains('No ingredient list'));
    });

    test('rejects Instagram pages with no accessible caption', () async {
      final html = '''
<html><head>
<meta property="og:title" content="madari.recipe on Instagram">
<meta property="og:description" content="4 likes, 1 comments - madari.recipe on June 1, 2026">
</head><body></body></html>
''';
      final importer = SocialImporter(pageFetcher: _FakePageFetcher(html));

      expect(
        () => importer.import('https://www.instagram.com/reel/DZDOPTYouj0'),
        throwsA(isA<SocialImportException>()),
      );
    });

    test('ignores comment-style noise from social pages', () async {
      final html = '''
<html><head>
<meta property="og:title" content="Recipe on Instagram">
<meta property="og:description" content="5 likes, 2 comments - cook on June 1, 2026: &quot;Quick pasta&#10;&#10;Ingredients:&#10;250g pasta&#10;1 cup cream&#10;&#10;Method:&#10;1. Boil the pasta.&#10;2. Stir in the cream.&quot;. ">
</head><body>
<div>24w</div><div>Like</div><div>Reply</div><div>2026 Instagram from Meta</div>
</body></html>
''';
      final importer = SocialImporter(pageFetcher: _FakePageFetcher(html));
      final result = await importer.import(
        'https://www.instagram.com/reel/DZDOPTYouj0',
      );

      expect(result.recipe.ingredients, contains('250g pasta'));
      expect(result.recipe.ingredients, isNot(contains('24w')));
      expect(result.recipe.ingredients, isNot(contains('Like')));
      expect(result.recipe.ingredients, isNot(contains('Reply')));
      expect(
        result.recipe.ingredients,
        isNot(contains('2026 Instagram from Meta')),
      );
    });
  });
}
