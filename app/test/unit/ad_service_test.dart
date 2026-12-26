import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/core/ads/ad_service.dart';

class _FakeAdConsentClient implements AdConsentClient {
  Object? consentUpdateError;
  Object? canRequestAdsError;
  bool canRequestAdsResult = false;
  bool privacyOptionsRequired = false;
  int consentUpdateCalls = 0;
  int consentFormCalls = 0;
  int canRequestAdsCalls = 0;
  int privacyStatusCalls = 0;
  int privacyOptionsCalls = 0;
  int initializeCalls = 0;

  @override
  Future<void> requestConsentInfoUpdate() async {
    consentUpdateCalls++;
    if (consentUpdateError != null) throw consentUpdateError!;
  }

  @override
  Future<void> loadAndShowConsentFormIfRequired() async {
    consentFormCalls++;
  }

  @override
  Future<bool> canRequestAds() async {
    canRequestAdsCalls++;
    if (canRequestAdsError != null) throw canRequestAdsError!;
    return canRequestAdsResult;
  }

  @override
  Future<bool> canShowPrivacyOptions() async {
    privacyStatusCalls++;
    return privacyOptionsRequired;
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    privacyOptionsCalls++;
  }

  @override
  Future<void> initializeMobileAds() async {
    initializeCalls++;
  }
}

void main() {
  late _FakeAdConsentClient client;

  setUp(() {
    client = _FakeAdConsentClient();
    AdService.debugConfigureForTesting(supported: true, client: client);
  });

  tearDown(AdService.debugReset);

  test(
    'does not initialize or expose ads when canRequestAds is false',
    () async {
      await AdService.initializeConsentAndAds();

      expect(client.consentUpdateCalls, 1);
      expect(client.consentFormCalls, 1);
      expect(client.canRequestAdsCalls, 1);
      expect(client.initializeCalls, 0);
      expect(AdService.adsReady, isFalse);
      expect(AdService.nonPersonalized, isTrue);
    },
  );

  test('checks canRequestAds after a failed consent update', () async {
    client.consentUpdateError = Exception('offline');
    client.canRequestAdsResult = true;

    await AdService.initializeConsentAndAds();

    expect(client.consentUpdateCalls, 1);
    expect(client.consentFormCalls, 0);
    expect(client.canRequestAdsCalls, 1);
    expect(client.initializeCalls, 1);
    expect(AdService.adsReady, isTrue);
    expect(AdService.nonPersonalized, isFalse);
  });

  test(
    'does not initialize when the fallback consent check also fails',
    () async {
      client.consentUpdateError = Exception('offline');
      client.canRequestAdsError = Exception('unavailable');

      await AdService.initializeConsentAndAds();

      expect(client.canRequestAdsCalls, 1);
      expect(client.initializeCalls, 0);
      expect(AdService.adsReady, isFalse);
    },
  );

  test('starts ads after consent is granted in privacy settings', () async {
    await AdService.initializeConsentAndAds();
    expect(client.initializeCalls, 0);
    expect(AdService.adsReady, isFalse);

    client.privacyOptionsRequired = true;
    client.canRequestAdsResult = true;
    await AdService.showPrivacyOptions();

    expect(client.privacyOptionsCalls, 1);
    expect(client.initializeCalls, 1);
    expect(AdService.adsReady, isTrue);
  });

  test(
    'stops exposing ads when consent is revoked in privacy settings',
    () async {
      client.canRequestAdsResult = true;
      await AdService.initializeConsentAndAds();
      expect(AdService.adsReady, isTrue);

      client.privacyOptionsRequired = true;
      client.canRequestAdsResult = false;
      await AdService.showPrivacyOptions();

      expect(client.privacyOptionsCalls, 1);
      expect(AdService.adsReady, isFalse);
      expect(client.initializeCalls, 1);
    },
  );
}
