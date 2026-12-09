import '../entities/app_settings.dart';

export '../entities/app_settings.dart';

abstract class SettingsRepository {
  AppSettings get();
  Future<void> save(AppSettings settings);
}
