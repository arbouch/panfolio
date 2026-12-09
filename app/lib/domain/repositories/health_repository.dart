import '../entities/health.dart';

abstract class HealthRepository {
  HealthData load();

  Future<void> save(HealthData data);
}
