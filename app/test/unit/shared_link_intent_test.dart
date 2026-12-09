import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/services/shared_link_intent.dart';
import 'package:panfolio/presentation/routes/app_router.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

void main() {
  group('extractSharedUrl', () {
    test('extracts a link from shared social copy', () {
      expect(
        extractSharedUrl(
          'The best pasta! https://www.instagram.com/reel/abc123/?igsh=xyz',
        ),
        'https://www.instagram.com/reel/abc123/?igsh=xyz',
      );
    });

    test('trims sentence punctuation from a shared link', () {
      expect(
        extractSharedUrl('Watch this: https://youtu.be/abc123).'),
        'https://youtu.be/abc123',
      );
    });

    test('ignores text without an http link', () {
      expect(extractSharedUrl('Creamy tomato pasta'), isNull);
      expect(extractSharedUrl(null), isNull);
    });

    test('prefers the first valid URL and ignores malformed schemes', () {
      expect(
        extractSharedUrl(
          'ftp://example.com/file and then https://example.com/recipe',
        ),
        'https://example.com/recipe',
      );
    });
  });

  group('extractSharedUrlFromMedia', () {
    test('reads text path and iOS message payloads', () {
      expect(
        extractSharedUrlFromMedia([
          SharedMediaFile(
            path: 'https://www.tiktok.com/@chef/video/123',
            type: SharedMediaType.text,
          ),
        ]),
        'https://www.tiktok.com/@chef/video/123',
      );
      expect(
        extractSharedUrlFromMedia([
          SharedMediaFile(
            path: 'Some caption',
            message: 'https://www.youtube.com/watch?v=123',
            type: SharedMediaType.text,
          ),
        ]),
        'https://www.youtube.com/watch?v=123',
      );
    });

    test('returns null when media contains no web link', () {
      expect(
        extractSharedUrlFromMedia([
          SharedMediaFile(path: '/tmp/photo.jpg', type: SharedMediaType.image),
        ]),
        isNull,
      );
      expect(extractSharedUrlFromMedia([]), isNull);
    });
  });

  group('socialImportLocation', () {
    test('encodes the shared URL as a query parameter', () {
      const url = 'https://www.youtube.com/watch?v=123&t=30';
      final location = Uri.parse(socialImportLocation(url));
      expect(location.path, '/import/social');
      expect(location.queryParameters['url'], url);
    });
  });
}
