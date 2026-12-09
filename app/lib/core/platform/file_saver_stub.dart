Future<String?> saveTextFile(String fileName, String content) async {
  throw UnsupportedError('Saving files is not supported on this platform.');
}

Future<String?> saveTextFileFromStream(
  String fileName,
  Stream<String> content, {
  void Function(int bytesWritten)? onProgress,
}) async {
  throw UnsupportedError('Saving files is not supported on this platform.');
}
