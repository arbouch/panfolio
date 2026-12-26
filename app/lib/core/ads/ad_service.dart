import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../domain/entities/app_settings.dart';
import 'ad_config.dart';
import 'ad_policy.dart';

abstract interface class AdConsentClient {
  Future<void> requestConsentInfoUpdate();

  Future<void> loadAndShowConsentFormIfRequired();

  Future<bool> canRequestAds();

  Future<bool> canShowPrivacyOptions();

  Future<void> showPrivacyOptionsForm();

  Future<void> initializeMobileAds();
}

class _GoogleAdConsentClient implements AdConsentClient {
  const _GoogleAdConsentClient();

  @override
  Future<void> requestConsentInfoUpdate() async {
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
  }

  @override
  Future<void> loadAndShowConsentFormIfRequired() async {
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error != null) {
        debugPrint('ADS: consent form error: ${_describeAdError(error)}');
      }
    });
  }

  @override
  Future<bool> canRequestAds() {
    return ConsentInformation.instance.canRequestAds();
  }

  @override
  Future<bool> canShowPrivacyOptions() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    return status == PrivacyOptionsRequirementStatus.required;
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) {
        debugPrint('ADS: privacy options error: ${_describeAdError(error)}');
      }
    });
  }

  @override
  Future<void> initializeMobileAds() async {
    await MobileAds.instance.initialize();
  }
}

class _AdConsentManager {
  _AdConsentManager(this._client);

  final AdConsentClient _client;
  bool _adsReady = false;
  bool _initializing = false;
  bool _sdkInitialized = false;
  bool _nonPersonalized = false;

  bool get adsReady => _adsReady;

  bool get nonPersonalized => _nonPersonalized;

  Future<void> initializeConsentAndAds() async {
    if (_adsReady || _initializing) return;
    _initializing = true;
    try {
      var consentInfoUpdated = false;
      try {
        await _client.requestConsentInfoUpdate();
        consentInfoUpdated = true;
        debugPrint('ADS: consent info updated');
      } catch (error) {
        debugPrint('ADS: consent info failed: ${_describeAdError(error)}');
      }
      if (consentInfoUpdated) {
        try {
          await _client.loadAndShowConsentFormIfRequired();
        } catch (error) {
          debugPrint('ADS: consent form failed: ${_describeAdError(error)}');
        }
      }
      final allowed = await _canRequestAdsSafely();
      await _applyConsentDecision(allowed);
    } finally {
      _initializing = false;
    }
  }

  Future<void> showPrivacyOptions() async {
    try {
      if (!await canShowPrivacyOptions()) return;
      await _client.showPrivacyOptionsForm();
    } catch (error) {
      debugPrint('ADS: privacy options failed: ${_describeAdError(error)}');
    }
    final allowed = await _canRequestAdsSafely();
    await _applyConsentDecision(allowed);
  }

  Future<bool> canShowPrivacyOptions() async {
    try {
      return await _client.canShowPrivacyOptions();
    } catch (error) {
      debugPrint('ADS: privacy status failed: ${_describeAdError(error)}');
      return false;
    }
  }

  Future<bool> _canRequestAdsSafely() async {
    try {
      final canRequest = await _client.canRequestAds();
      debugPrint('ADS: canRequestAds=$canRequest');
      return canRequest;
    } catch (error) {
      debugPrint('ADS: canRequestAds failed: ${_describeAdError(error)}');
      return false;
    }
  }

  Future<void> _applyConsentDecision(bool allowed) async {
    if (!allowed) {
      _nonPersonalized = true;
      _adsReady = false;
      debugPrint('ADS: ads disabled because consent does not allow requests');
      return;
    }
    try {
      if (!_sdkInitialized) {
        await _client.initializeMobileAds();
        _sdkInitialized = true;
      }
      _nonPersonalized = false;
      _adsReady = true;
      debugPrint('ADS: MobileAds initialized');
    } catch (error) {
      _adsReady = false;
      debugPrint('ADS: initialization failed: ${_describeAdError(error)}');
    }
  }
}

class AdService {
  static AdConsentClient _client = const _GoogleAdConsentClient();
  static _AdConsentManager _consent = _AdConsentManager(_client);
  static bool? _supportedOverride;

  static bool get supported => _supportedOverride ?? AdPolicy.supported;

  static bool get adsReady => _consent.adsReady;

  static bool get nonPersonalized => _consent.nonPersonalized;

  @visibleForTesting
  static void debugConfigureForTesting({
    bool? supported,
    AdConsentClient? client,
  }) {
    _supportedOverride = supported;
    if (client != null) {
      _client = client;
    }
    _consent = _AdConsentManager(_client);
  }

  @visibleForTesting
  static void debugReset() {
    _supportedOverride = null;
    _client = const _GoogleAdConsentClient();
    _consent = _AdConsentManager(_client);
  }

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
    if (!supported) return;
    await _consent.initializeConsentAndAds();
  }

  static Future<bool> canShowPrivacyOptions() async {
    if (!supported) return false;
    return _consent.canShowPrivacyOptions();
  }

  static Future<void> showPrivacyOptions() async {
    if (!supported) return;
    await _consent.showPrivacyOptions();
  }

  static Future<void> showInterstitialIfEligible(AppSettings settings) async {
    if (!_consent.adsReady || !AdPolicy.canShowAds(settings)) return;
    try {
      await InterstitialAd.load(
        adUnitId: AdConfig.interstitialUnitId,
        request: AdRequest(nonPersonalizedAds: _consent.nonPersonalized),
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

String _describeAdError(Object error) {
  if (error is FormError) return '${error.errorCode}: ${error.message}';
  return error.toString();
}
