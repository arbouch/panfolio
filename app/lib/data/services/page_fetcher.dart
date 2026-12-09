import 'package:dio/dio.dart';

import 'scraper_client.dart';

class PageFetchException implements Exception {
  final String message;

  const PageFetchException(this.message);

  @override
  String toString() => message;
}

class PageFetchResult {
  final String html;
  final bool usedScraper;
  final String finalUrl;

  const PageFetchResult({
    required this.html,
    required this.usedScraper,
    required this.finalUrl,
  });
}

class PageFetcher {
  final Dio _dio;
  final ScraperClient _scraper;

  PageFetcher({Dio? dio, ScraperClient? scraper})
    : _dio = dio ?? Dio(),
      _scraper = scraper ?? ScraperClient();

  bool get hasScraper => _scraper.isConfigured;

  Future<PageFetchResult> fetch(
    String url, {
    bool preferScraper = false,
    bool allowScraperFallback = true,
    String mode = 'auto',
  }) async {
    ScraperException? scraperError;
    if (preferScraper && _scraper.isConfigured) {
      try {
        return await _fetchWithScraper(url, mode);
      } on ScraperException catch (error) {
        scraperError = error;
      }
    }

    try {
      final html = await _fetchDirect(url);
      return PageFetchResult(html: html, usedScraper: false, finalUrl: url);
    } on PageFetchException catch (directError) {
      if (allowScraperFallback && _scraper.isConfigured) {
        try {
          return await _fetchWithScraper(url, mode);
        } on ScraperException catch (error) {
          scraperError = error;
        }
      }
      if (scraperError != null) {
        throw PageFetchException(
          '${directError.message} ${scraperError.message}',
        );
      }
      rethrow;
    }
  }

  Future<PageFetchResult> _fetchWithScraper(String url, String mode) async {
    final result = await _scraper.fetch(url, mode: mode);
    return PageFetchResult(
      html: result.html,
      usedScraper: true,
      finalUrl: result.finalUrl,
    );
  }

  Future<String> _fetchDirect(String url) async {
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: true,
          receiveTimeout: const Duration(seconds: 20),
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/122.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml',
            'Accept-Language': 'en-US,en;q=0.9,fr;q=0.8,ar;q=0.7',
          },
        ),
      );
      final html = response.data ?? '';
      if (html.trim().isEmpty) {
        throw const PageFetchException('The page returned no content.');
      }
      return html;
    } on PageFetchException {
      rethrow;
    } catch (_) {
      throw const PageFetchException(
        'The page could not be downloaded directly from this device.',
      );
    }
  }
}
