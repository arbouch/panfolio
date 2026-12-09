enum AppThemeMode { system, light, dark }

enum UnitSystem { metric, imperial }

class AppSettings {
  final bool onboardingDone;
  final bool syncEnabled;
  final bool importConsentGiven;
  final bool adsPrePromptShown;
  final DateTime? firstLaunchAt;
  final int sessionCount;
  final AppThemeMode themeMode;
  final String localeCode;
  final UnitSystem units;

  const AppSettings({
    this.onboardingDone = false,
    this.syncEnabled = false,
    this.importConsentGiven = false,
    this.adsPrePromptShown = false,
    this.firstLaunchAt,
    this.sessionCount = 0,
    this.themeMode = AppThemeMode.system,
    this.localeCode = 'system',
    this.units = UnitSystem.metric,
  });

  AppSettings copyWith({
    bool? onboardingDone,
    bool? syncEnabled,
    bool? importConsentGiven,
    bool? adsPrePromptShown,
    DateTime? firstLaunchAt,
    int? sessionCount,
    AppThemeMode? themeMode,
    String? localeCode,
    UnitSystem? units,
  }) {
    return AppSettings(
      onboardingDone: onboardingDone ?? this.onboardingDone,
      syncEnabled: syncEnabled ?? this.syncEnabled,
      importConsentGiven: importConsentGiven ?? this.importConsentGiven,
      adsPrePromptShown: adsPrePromptShown ?? this.adsPrePromptShown,
      firstLaunchAt: firstLaunchAt ?? this.firstLaunchAt,
      sessionCount: sessionCount ?? this.sessionCount,
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
      units: units ?? this.units,
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      onboardingDone: json['onboardingDone'] as bool? ?? false,
      syncEnabled: json['syncEnabled'] as bool? ?? false,
      importConsentGiven: json['importConsentGiven'] as bool? ?? false,
      adsPrePromptShown: json['adsPrePromptShown'] as bool? ?? false,
      firstLaunchAt: DateTime.tryParse(json['firstLaunchAt'] as String? ?? ''),
      sessionCount: json['sessionCount'] as int? ?? 0,
      themeMode: AppThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => AppThemeMode.system,
      ),
      localeCode: json['localeCode'] as String? ?? 'system',
      units: UnitSystem.values.firstWhere(
        (e) => e.name == json['units'],
        orElse: () => UnitSystem.metric,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'onboardingDone': onboardingDone,
      'syncEnabled': syncEnabled,
      'importConsentGiven': importConsentGiven,
      'adsPrePromptShown': adsPrePromptShown,
      'firstLaunchAt': firstLaunchAt?.toIso8601String(),
      'sessionCount': sessionCount,
      'themeMode': themeMode.name,
      'localeCode': localeCode,
      'units': units.name,
    };
  }
}
