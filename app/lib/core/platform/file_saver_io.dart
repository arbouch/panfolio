import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import 'file_saver_common.dart';

Future<String?> saveTextFile(String fileName, String content) {
  return saveTextFileFromStream(fileName, Stream.value(content));
}

Future<String?> saveTextFileFromStream(
  String fileName,
  Stream<String> content, {
  void Function(int bytesWritten)? onProgress,
}) async {
  try {
    final documents = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(documents.path, AppConstants.appName));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final file = File(p.join(folder.path, fileName));
    final sink = file.openWrite();
    var written = 0;
    try {
      await for (final chunk in content) {
        sink.write(chunk);
        written += utf8.encode(chunk).length;
        onProgress?.call(written);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    return file.path;
  } on FileSystemException catch (error) {
    if (_isStorageFull(error)) {
      throw const FileSaveException(
        'Not enough free storage to save the backup. '
        'Free up space and try again.',
        storageFull: true,
      );
    }
    throw const FileSaveException('The backup file could not be saved.');
  }
}

bool _isStorageFull(FileSystemException error) {
  final code = error.osError?.errorCode;
  if (code == 28 || code == 112) return true;
  final message = error.osError?.message.toLowerCase() ?? '';
  return message.contains('no space') ||
      message.contains('disk full') ||
      message.contains('not enough space');
}
