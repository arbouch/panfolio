class AppConstants {
  static const String appName = 'Panfolio';
  static const bool syncEnabledByDefault = false;
  static const bool ocrLlmCleanupEnabledByDefault = false;
  static const String scraperUrl = String.fromEnvironment('SCRAPER_URL');
  static const String scraperToken = String.fromEnvironment('SCRAPER_TOKEN');
}
