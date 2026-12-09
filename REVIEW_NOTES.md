# Panfolio Review Notes

## What the app does

Panfolio is an offline-first recipe manager. Users can create recipes manually or import them from a URL, social post, photo, pasted text, or voice dictation. Recipes, cookbooks, grocery lists, meal plans, and optional health goals are stored locally. There is no account, login, subscription, or developer-operated recipe cloud.

## Review build configuration

- Use a release or profile build with the real AdMob app/unit IDs supplied through:
  - iOS: `GADApplicationIdentifier` in `Info.plist` plus the ad unit IDs.
  - Android: Gradle property `admobAppId` plus the ad unit IDs.
  - Flutter: `--dart-define=ADMOB_BANNER_ID=... --dart-define=ADMOB_INTERSTITIAL_ID=...`.
- If ad IDs are omitted, ads are intentionally disabled and the app remains fully usable.
- Debug builds use Google test ad units.
- Ads do not appear until onboarding is complete and, in release builds, until 48 hours and at least 5 sessions have passed. A reviewer may not see an ad during a short review session. Use a debug build to see test ads, or contact mohamedarbi458@gmail.com for an ad-enabled review build.
- The app targets Android and iOS. Web and desktop builds do not show ads.

## Flows to test

1. Onboarding: choose a locale and units, then enter the library.
2. Create a recipe manually; add ingredients and steps; save and reopen it.
3. Import a recipe by URL; review the parsed draft; accept the one-time content-rights notice; save.
4. Import from text or a photo. Photo import offers camera or gallery, downsizes the image, and uses on-device OCR where available.
5. Create a cookbook, add recipes, and search/sort the library.
6. Generate a grocery list from a recipe, check off items, copy/share, and open a retailer link.
7. Add meal-plan entries and view daily nutrition totals.
8. Open Health & goals, set a goal, add water and weight, and note the non-medical-advice notice.
9. Export a backup, change local data, and import the backup to verify replacement.
10. Open Settings: theme, language, units, privacy choices, privacy policy, and about.
11. On iOS, verify the ATT pre-prompt and the system ATT prompt; deny tracking and confirm the app remains usable. Open Privacy choices and change the UMP decision.
12. On Android, verify the UMP consent form appears in a consent-required region and that Privacy choices can reopen it.

## Ads and consent

- Banner placements: recipe library every ten items, recipe detail footer, grocery footer, meal planner footer.
- Interstitial: only after a cooking session is completed and the user closes cooking mode.
- No ads appear in onboarding, import, health/goals, settings, dialogs, cooking mode, loading, error, or offline states.
- Ads are not child-directed.
- If tracking is denied, ads are requested without tracking permission.
- Privacy choices and the privacy policy are available in Settings.

## Data and permissions

- No login or account deletion flow exists because there is no account.
- Local data is deleted by uninstalling or clearing app storage.
- Microphone: voice recipe input and hands-free cooking.
- Speech recognition: converts speech to recipe text.
- Camera/photo library: scans recipe pages; photos are not uploaded by us.
- Tracking: ad personalisation on iOS, requested through ATT.
- Health data is local only and is excluded from Android and iCloud backups. It is never sent to the ad SDK.
- Exported backups are plaintext JSONL chosen by the user.

## Contact

mohamedarbi458@gmail.com
