import 'package:receive_sharing_intent/receive_sharing_intent.dart';

final _urlPattern = RegExp(r'https?://[^\s<>"“”]+', caseSensitive: false);

String? extractSharedUrl(String? text) {
  if (text == null || text.trim().isEmpty) return null;
  final match = _urlPattern.firstMatch(text);
  if (match == null) return null;

  var candidate = match.group(0)!;
  while (candidate.isNotEmpty &&
      '.,;:!?)]}\'"»'.contains(candidate[candidate.length - 1])) {
    candidate = candidate.substring(0, candidate.length - 1);
  }
  final uri = Uri.tryParse(candidate);
  if (uri == null ||
      !uri.hasScheme ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return null;
  }
  return uri.toString();
}

String? extractSharedUrlFromMedia(List<SharedMediaFile> media) {
  for (final item in media) {
    final url = extractSharedUrl(item.path) ?? extractSharedUrl(item.message);
    if (url != null) return url;
  }
  return null;
}
