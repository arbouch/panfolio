# Panfolio Compliance Audit

Audit date: 2026-12-01

Scope: Flutter app in `app/`, Android and iOS release configuration, AdMob integration, data handling, health features, permissions, backup format, and store-submission forms. This is an engineering compliance review, not legal advice.

## Release blockers

1. Replace AdMob test identifiers before shipping:
   - `app/ios/Runner/Info.plist` currently uses test app ID `ca-app-pub-3940256099942544~3347511713`.
   - Android falls back to the same test app ID unless the Gradle property `admobAppId` is supplied.
   - Release ad units are supplied with `--dart-define=ADMOB_BANNER_ID=...` and `--dart-define=ADMOB_INTERSTITIAL_ID=...`. If either is missing, ads stay disabled.
2. Configure release signing. `app/android/app/build.gradle.kts` still signs release builds with the debug key.
3. iOS build and runtime verification must be completed on macOS. It was not possible on this Windows machine.
4. Android AAB generation, 16 KB page-size verification, and device testing must be completed. The release APK now builds with compileSdk 37 and NDK 28.2.13676358, but it is still signed with the debug key.
5. Replace `[PRIVACY_POLICY_URL]`, `[SUPPORT_EMAIL]`, and `[EFFECTIVE_DATE]` before publishing. Publish the policy at a stable public URL.
6. Add the full SKAdNetwork identifier list from the AdMob dashboard; only Google's `cstr6suwn9.skadnetwork` is currently present.
7. Confirm Google Mobile Ads' current privacy-manifest guidance and Data safety answers against the SDK versions actually shipped.

## Completed remediation

### Commercial model

- Removed the 25-recipe free tier, demo unlock, purchase flags, purchase UI, and purchase-aware limits.
- Removed unused purchase/limit tables and tests.
- No subscription or in-app purchase SDK remains.
- Settings, onboarding, README, and localisations no longer claim that the app has no ads.

### Large libraries

- Mobile/desktop storage now uses SQLite with indexed summary queries and FTS5 search plus a LIKE fallback.
- Existing shared-preferences data is migrated once into SQLite.
- Web and tests use a shared-preferences repository fallback.
- The library uses 60-item pages, debounced search, and incremental loading.
- Recipe detail lookup uses an ID query instead of scanning the full list.
- Settings and backup statistics use a count query instead of loading all recipes.

Residual risk: a 5,000+ recipe device load test has not been run. Verify first paint, memory, search, sort, and migration time on representative hardware.

### Backup and restore

- Export is streamed as version 2 JSONL with a header and one typed object per line.
- Legacy version 1 JSON backups remain importable.
- Import accepts `.json` and `.jsonl`.
- Storage-full errors are detected and surfaced.
- Exports are plaintext. Users must protect the exported file; the app does not encrypt backups.

Residual risk: restore replaces local data. The UI warns about this. Consider adding an optional pre-restore automatic backup.

### Advertising

- Ads are limited to Android and iOS and are disabled in tests.
- Placements: library every ten items after a full chunk, recipe detail footer, grocery footer, meal planner footer, and one interstitial after cooking finishes.
- No ads on onboarding, import, health/goals, settings, dialogs, error states, or offline states.
- Release eligibility: onboarding complete, at least 48 hours since first launch, and at least 5 sessions. Debug builds bypass timing gates for testing.
- Google UMP consent is requested before mobile ads initialisation. The privacy-options form is available in Settings.
- iOS App Tracking Transparency is requested through the pre-prompt flow; denied tracking keeps ads non-personalised.
- The app uses Google test ad units in debug builds.

Residual risk: ad layout and consent behaviour require device testing with real SDKs, especially UMP form availability by region and ATT status transitions.

### Health and permissions

- Health data remains local and is excluded from Android backup and iOS iCloud backup.
- Health data is never sent to the ad SDK.
- Nutrition screens state that estimates are not medical or dietary advice.
- Calculated and manual calorie targets are clamped to 1200 kcal (female/unspecified) or 1500 kcal (male) and 6000 kcal.
- Permission declarations:
  - Android: `INTERNET`, `RECORD_AUDIO`, `com.google.android.gms.permission.AD_ID`.
  - iOS: microphone, speech recognition, photo library, camera, tracking.
- Photo import now supports camera or gallery and downsizes to 1600 px at JPEG quality 80.
- Importing content requires a one-time acknowledgement that the user has the right to save or adapt it.

Residual risk: voice recognition may use an operating-system or platform-provider service that processes audio off device. The privacy policy discloses this. Verify the behaviour on target OS versions.

### Import and social content

- URL imports fetch the page directly or via the operator-configured Scrapling service.
- Social imports use public page metadata, public oEmbed endpoints, and caption fallback. No private or authenticated endpoints are used.
- Imported content stays local unless the user shares or exports it.
- Retailer hand-off opens public retailer sites; the app does not place orders.

Residual risk: scraping can conflict with third-party terms. The import acknowledgement and content-rights statement in the store forms are required. Review the Scrapling service's terms and rate limits before operating it publicly.

### Store readiness

- iOS privacy manifest added at `app/ios/Runner/PrivacyInfo.xcprivacy` and included in the Runner resources.
- Android backup disabled; iOS Library directory excluded from backup.
- App declares non-exempt encryption usage as false.
- Apple privacy answers, Google Data safety answers, content-rights notes, and a reviewer guide are drafted in `STORE_FORMS.md` and `REVIEW_NOTES.md`.

## Verification performed

- `flutter analyze`: no issues.
- `flutter test`: 93 tests passing after adding release-readiness coverage.
- `flutter build web`: succeeded after the ads, localisation, and backup changes. The wasm dry run still reports known `flutter_tts` interop lint findings.
- iOS build: not run (Windows host).
- Android release APK: `flutter build apk --release` succeeds after installing NDK 28.2.13676358, adding SDK platform 36, raising `compileSdk` to 37 for `receive_sharing_intent`, upgrading `file_picker` to 11.0.3, and adding R8 keep rules for ML Kit, WorkManager, and Room. The release APK launches and completes onboarding on the Android 17 emulator. Output: `app/build/app/outputs/flutter-apk/app-release.apk` (debug-signed).

## Submission gate

Do not submit until all release blockers above are closed, the privacy policy URL is live, real ad IDs are configured, store forms match the shipped build, and both platform builds have passed device testing.
