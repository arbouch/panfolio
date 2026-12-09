import '../entities/grocery.dart';

export '../entities/grocery.dart';

abstract class GroceryRepository {
  List<GroceryList> getAll();
  Future<void> save(GroceryList list);
  Future<void> delete(String id);
  Future<void> replaceAll(List<GroceryList> lists);
}
