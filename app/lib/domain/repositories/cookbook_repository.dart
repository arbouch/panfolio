import '../entities/cookbook.dart';

abstract class CookbookRepository {
  List<Cookbook> getAll();

  Future<void> save(Cookbook cookbook);

  Future<void> delete(String id);

  Future<void> replaceAll(List<Cookbook> cookbooks);
}
