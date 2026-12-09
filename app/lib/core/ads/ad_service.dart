import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../domain/entities/app_settings.dart';
import 'ad_config.dart';
import 'ad_policy.dart';

class AdService {
  static bool _adsReady = false;
  static bool _initializing = false;
  static bool _nonPersonalized = false;

  static bool get supported => AdPolicy.supported;

  static bool get adsReady => _adsReady;

  static bool get nonPersonalized => _nonPersonalized;

  static Future<void> requestTrackingAuthorization() async {
    if (!supported || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (_) {}
  }

  static Future<void> initializeConsentAndAds() async {
    if (!supported || _initializing) return;
    _initializing = true;
    try {
      if (kDebugMode) {
        debugPrint('ADS: initializing MobileAds in debug mode');
        await MobileAds.instance.initialize();
        _adsReady = true;
        debugPrint('ADS: MobileAds initialized');
        return;
      }
      var consentReady = false;
      try {
        final params = ConsentRequestParameters();
        final update = Completer<void>();
        ConsentInformation.instance.requestConsentInfoUpdate(
          params,
          () {
            if (!update.isCompleted) update.complete();
          },
          (error) {
            if (!update.isCompleted) update.completeError(error);
          },
        );
        await update.future;
        consentReady = true;
        debugPrint('ADS: consent info updated');
      } catch (error) {
        debugPrint('ADS: consent info failed: ${_describe(error)}');
      }
      if (consentReady) {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) {
            debugPrint('ADS: consent form error: ${error.message}');
          }
        });
        try {
          consentReady = await ConsentInformation.instance.canRequestAds();
        } catch (error) {
          debugPrint('ADS: canRequestAds failed: ${_describe(error)}');
          consentReady = false;
        }
      }
      _nonPersonalized = !consentReady;
      debugPrint('ADS: canRequestAds=$consentReady');
      await MobileAds.instance.initialize();
      _adsReady = true;
      debugPrint('ADS: MobileAds initialized (npa=$_nonPersonalized)');
    } catch (error) {
      _adsReady = false;
      debugPrint('ADS: initialization failed: ${_describe(error)}');
    } finally {
      _initializing = false;
    }
  }

  static String _describe(Object error) {
    if (error is FormError) return '${error.errorCode}: ${error.message}';
    return error.toString();
  }

  static Future<bool> canShowPrivacyOptions() async {
    if (!supported) return false;
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  static Future<void> showPrivacyOptions() async {
    if (!supported) return;
    try {
      if (!await canShowPrivacyOptions()) return;
      await ConsentForm.showPrivacyOptionsForm((error) {});
    } catch (_) {}
  }

  static Future<void> showInterstitialIfEligible(AppSettings settings) async {
    if (!_adsReady || !AdPolicy.canShowAds(settings)) return;
    try {
      await InterstitialAd.load(
        adUnitId: AdConfig.interstitialUnitId,
        request: AdRequest(nonPersonalizedAds: _nonPersonalized),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) => ad.dispose(),
              onAdFailedToShowFullScreenContent: (ad, error) => ad.dispose(),
            );
            ad.show();
          },
          onAdFailedToLoad: (error) {},
        ),
      );
    } catch (_) {}
  }
}
