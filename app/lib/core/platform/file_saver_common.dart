class FileSaveException implements Exception {
  final String message;
  final bool storageFull;

  const FileSaveException(this.message, {this.storageFull = false});

  @override
  String toString() => message;
}
