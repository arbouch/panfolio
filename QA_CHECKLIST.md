# Panfolio Release QA Checklist

Use this before submitting to either store. Run on physical devices where possible.

## Build and configuration

- [ ] `flutter analyze` is clean.
- [ ] `flutter test` passes.
- [ ] `flutter build web` succeeds.
- [ ] `flutter build appbundle --release` succeeds with the configured keystore.
- [ ] Android SDK 36 and 16 KB page-size requirements are verified.
- [ ] iOS `flutter build ipa` succeeds on macOS.
- [ ] Real AdMob app IDs are in `Info.plist` and Android `admobAppId`.
- [ ] Real banner and interstitial unit IDs are passed as dart-defines.
- [ ] Release signing uses the production keystore, not the debug key.
- [ ] Version code and version name are incremented.
- [ ] Privacy policy URL, support email, and effective date are real.
- [ ] iOS deployment target supports all plugins.

## Core app

- [ ] Fresh install completes onboarding in EN, FR, and AR.
- [ ] Theme, language, and unit settings persist after restart.
- [ ] Create, edit, duplicate, favorite, and delete a recipe.
- [ ] Long recipe titles and long ingredient lists render without overflow in all locales and text scales.
- [ ] Search, sort, favorites filter, and pagination work.
- [ ] A 5,000-recipe import/migration completes without freeze or excessive memory use.
- [ ] Cookbooks create, rename, add/remove recipes, and delete.
- [ ] Meal planner entries persist and nutrition totals update.
- [ ] Grocery lists persist; aisle grouping, check-off, copy, share, and retailer links work.
- [ ] Recipe and grocery sharing work through the native share sheet.

## Import and permissions

- [ ] URL import works for a normal recipe page.
- [ ] Direct fetch failure shows a useful fallback without crashing.
- [ ] Social import works for a public post; caption fallback is explained.
- [ ] Text paste/import works for `.txt`, `.md`, and `.html`.
- [ ] Photo import offers camera and gallery, requests permission correctly, downsizes, and OCRs where available.
- [ ] Voice import requests microphone/speech permission and saves confirmed text.
- [ ] Content-rights notice appears once before the first imported recipe is saved.
- [ ] Denying each permission leaves the app usable with a clear message.

## Storage and backup

- [ ] Existing shared-preferences data migrates into SQLite once.
- [ ] Corrupt local data falls back safely without data loss warnings being hidden.
- [ ] Export produces a `.jsonl` file with a valid header.
- [ ] Export progress is visible for a large library.
- [ ] Storage-full during export shows the storage-full message.
- [ ] Import accepts `.jsonl` and legacy `.json`.
- [ ] Import warns that local data will be replaced.
- [ ] Damaged backup shows a clear error and does not replace data.
- [ ] Exported file can be restored on another device.
- [ ] Android backup and iOS Library backup are disabled/excluded.

## Ads and consent

- [ ] Ads are absent during onboarding, imports, health/goals, settings, dialogs, cooking mode, errors, and offline states.
- [ ] Library ads appear only after every ten items, never at the end of the list.
- [ ] Recipe, grocery, and planner footer ads render without covering content.
- [ ] Cooking interstitial appears only after finishing a cook session and closing it.
- [ ] UMP form appears where required before ads load.
- [ ] Privacy choices reopens the UMP form.
- [ ] iOS ATT pre-prompt and system prompt appear in the right order.
- [ ] Denying ATT keeps the app usable and requests non-personalised ads.
- [ ] Ads remain disabled on web/desktop/tests.
- [ ] Test ads are used in debug builds.
- [ ] Real ads render in release builds.
- [ ] Store Data safety and App Privacy answers match observed network traffic.

## Health and privacy

- [ ] Health and goals show the non-medical-advice notice.
- [ ] Manual calorie targets are clamped to the safe floor/ceiling.
- [ ] Health data is excluded from backups and never requested by ad code.
- [ ] Privacy policy link opens in-app or in the browser.
- [ ] No analytics, crash reporting, or hidden network calls appear in proxy traces.
- [ ] Imported URLs are sent only to the intended site or configured self-hosted scraper.

## Accessibility and localization

- [ ] Screen reader labels are present on key controls.
- [ ] Dynamic text up to 200% does not clip critical actions.
- [ ] Contrast passes in light and dark themes.
- [ ] French and Arabic strings are complete; no English fallback appears in shipped flows.
- [ ] RTL layout is correct in Arabic.
- [ ] Dates, plural counts, timers, and share text use the active locale.

## Store submission

- [ ] Screenshots and descriptions disclose ads accurately.
- [ ] Privacy policy URL is live and reachable.
- [ ] App Privacy / Data safety forms are completed and consistent with the build.
- [ ] Health apps declaration is completed where required.
- [ ] Content rating questionnaire is completed.
- [ ] App Review notes and demo instructions are attached.
- [ ] Export compliance answer is correct (`ITSAppUsesNonExemptEncryption` false).
- [ ] Final builds are archived with matching source and version.
