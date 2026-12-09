import 'package:flutter/foundation.dart';

class AdConfig {
  static const String testAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String testBannerUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String testInterstitialUnitId =
      'ca-app-pub-3940256099942544/1033173712';

  static const String releaseBannerUnitId =
      'ca-app-pub-7444061094956493/2354302106';
  static const String releaseInterstitialUnitId =
      'ca-app-pub-7444061094956493/1385954929';

  static String get bannerUnitId {
    if (kDebugMode) return testBannerUnitId;
    const fromEnv = String.fromEnvironment('ADMOB_BANNER_ID');
    return fromEnv.isNotEmpty ? fromEnv : releaseBannerUnitId;
  }

  static String get interstitialUnitId {
    if (kDebugMode) return testInterstitialUnitId;
    const fromEnv = String.fromEnvironment('ADMOB_INTERSTITIAL_ID');
    return fromEnv.isNotEmpty ? fromEnv : releaseInterstitialUnitId;
  }

  static bool get hasIds =>
      bannerUnitId.isNotEmpty && interstitialUnitId.isNotEmpty;
}
