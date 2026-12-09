import 'package:flutter/foundation.dart';

import '../../domain/entities/app_settings.dart';
import 'ad_config.dart';
import 'ad_environment.dart';

class AdPolicy {
  static const Duration gracePeriod = Duration(hours: 48);
  static const int minimumSessions = 5;
  static const int libraryInterval = 10;

  static bool get supported => adsSupportedPlatform && AdConfig.hasIds;

  static bool canShowAds(AppSettings settings) {
    return supported && isEligible(settings);
  }

  static bool isEligible(
    AppSettings settings, {
    bool release = kReleaseMode,
    DateTime? now,
  }) {
    if (!settings.onboardingDone) return false;
    if (!release) return true;
    final firstLaunch = settings.firstLaunchAt;
    if (firstLaunch == null) return false;
    final elapsed = (now ?? DateTime.now()).difference(firstLaunch);
    if (elapsed < gracePeriod) return false;
    if (settings.sessionCount < minimumSessions) return false;
    return true;
  }
}
