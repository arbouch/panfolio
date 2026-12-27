class RecipeStoreException implements Exception {
  const RecipeStoreException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
