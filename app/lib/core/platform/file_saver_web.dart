// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:html' as html;

Future<String?> saveTextFile(String fileName, String content) async {
  final bytes = html.Blob([content], 'application/json');
  final url = html.Url.createObjectUrlFromBlob(bytes);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return fileName;
}

Future<String?> saveTextFileFromStream(
  String fileName,
  Stream<String> content, {
  void Function(int bytesWritten)? onProgress,
}) async {
  final buffer = StringBuffer();
  await for (final chunk in content) {
    buffer.write(chunk);
    onProgress?.call(buffer.length);
  }
  return saveTextFile(fileName, buffer.toString());
}
