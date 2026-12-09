import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/constants/app_constants.dart';

class ScraperException implements Exception {
  final String message;

  const ScraperException(this.message);

  @override
  String toString() => message;
}

class ScraperResult {
  final String html;
  final String finalUrl;
  final String mode;

  const ScraperResult({
    required this.html,
    required this.finalUrl,
    required this.mode,
  });
}

class ScraperClient {
  final Dio _dio;
  final String baseUrl;
  final String? token;

  ScraperClient({Dio? dio, String? baseUrl, String? token})
    : _dio = dio ?? Dio(),
      baseUrl = (baseUrl ?? AppConstants.scraperUrl).trim(),
      token = token ?? AppConstants.scraperToken;

  bool get isConfigured => baseUrl.isNotEmpty;

  Future<ScraperResult> fetch(String url, {String mode = 'auto'}) async {
    if (!isConfigured) {
      throw const ScraperException('No scraper service is configured.');
    }
    final endpoint = '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/extract';
    try {
      final response = await _dio.post<dynamic>(
        endpoint,
        data: {'url': url, 'mode': mode},
        options: Options(
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 90),
          headers: {
            if (token != null && token!.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = response.data;
      final body = data is String
          ? (jsonDecode(data) as Map<String, dynamic>)
          : data is Map
          ? Map<String, dynamic>.from(data)
          : null;
      if (response.statusCode != 200 || body == null) {
        final message =
            body?['detail']?.toString() ??
            'Scraper service returned ${response.statusCode}.';
        throw ScraperException(message);
      }
      final html = body['html']?.toString() ?? '';
      if (html.trim().isEmpty) {
        throw const ScraperException('Scraper service returned no HTML.');
      }
      return ScraperResult(
        html: html,
        finalUrl: body['url']?.toString() ?? url,
        mode: body['mode']?.toString() ?? mode,
      );
    } on ScraperException {
      rethrow;
    } on DioException catch (error) {
      final detail = error.response?.data;
      final message = detail is Map ? detail['detail']?.toString() : null;
      throw ScraperException(
        message ??
            'The scraper service could not be reached. Check SCRAPER_URL '
                'and the service logs.',
      );
    } catch (_) {
      throw const ScraperException(
        'The scraper service returned an unexpected response.',
      );
    }
  }
}
