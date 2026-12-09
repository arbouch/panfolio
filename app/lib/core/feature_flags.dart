import 'package:shared_preferences/shared_preferences.dart';

class FeatureFlags {
  static const String syncEnabledKey = 'sync_enabled';
  static const String ocrLlmCleanupEnabledKey = 'ocr_llm_cleanup_enabled';

  Future<bool> isSyncEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(syncEnabledKey) ?? false;
  }

  Future<bool> isOcrLlmCleanupEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(ocrLlmCleanupEnabledKey) ?? false;
  }
}
