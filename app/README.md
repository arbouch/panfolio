# Panfolio

Cross-platform recipe manager (iOS, Android, web, desktop), offline-first. Free, with a small number of privacy-respecting ads on Android and iOS.

## Setup

1. Install Flutter 3.35+
2. `cd app && flutter pub get`
3. `flutter run` (or `flutter run -d chrome` for the web build)

The web build can be produced with `flutter build web`.

## Features

- Onboarding and a searchable recipe library (grid/list, favorites, sorting)
- Create and edit recipes manually, with automatic ingredient parsing
- Import recipes from a URL, or paste page HTML when a site blocks direct downloads
- Optional Scrapling service for blocked, JavaScript-heavy and social pages
  (see [services/scraper](../services/scraper/README.md)); direct fetching remains the fallback
- Import from social links (Instagram, Facebook, TikTok, YouTube, Pinterest) with a
  paste-the-caption fallback, and from pasted or uploaded text files
- Voice-to-recipe: dictate a dish, ingredients and steps, then review and edit the draft
- Photo import with ML Kit OCR on Android/iOS; paste-and-parse text everywhere else
- Recipe detail with portion scaling and metric/imperial display conversion
- Cooking mode with step navigation, ingredient checklist, keep-screen-on, read-aloud,
  hands-free voice commands, and timers suggested from instruction text
- Cookbooks for organising recipes into collections
- Nutrition estimates from ingredients, with optional per-serving overrides
- Daily calorie, protein, carb and fat totals in the meal planner, including per-meal values
- Health and goals: BMR/calorie target, macro targets, weight progress and a water tracker
- Grocery lists (multiple lists, check-off, add ingredients from a recipe) grouped by
  aisle, with copy/share and hand-off to online retailers
- Share recipes and grocery lists using the native share sheet
- Weekly meal planner (breakfast, lunch, dinner, snack)
- Streamed JSONL backup/restore of recipes, cookbooks, groceries, meal plans and health data, with legacy JSON import
- English, French and Arabic UI with locale-aware dates, plural counts, timers and share text
- Theme, language and unit settings; no recipe limits
- SQLite-backed storage on mobile/desktop with a `shared_preferences` fallback for web and tests
- Google AdMob banners/interstitial on Android and iOS, gated by consent, ATT choices and a 48-hour/5-session grace period

## Voice setup

Voice input needs microphone permission. Android and iOS permissions are already declared.
On the web, use Chrome and allow microphone access; browsers without the Web Speech API
fall back to typing. Voice-to-recipe stores only the confirmed text, and cooking mode can
read steps aloud with the system text-to-speech voice.

## Optional scraper service

Panfolio can call a separate Scrapling-backed service for pages that block direct requests:

```bash
cd ../services/scraper
docker build -t panfolio-scraper .
docker run --rm -p 8001:8001 panfolio-scraper
```

Then run or build the app with:

```bash
flutter run -d chrome --dart-define=SCRAPER_URL=http://localhost:8001
flutter build web --no-wasm-dry-run --dart-define=SCRAPER_URL=https://your-service.example
```

The service is optional. See [services/scraper/README.md](../services/scraper/README.md)
for security, deployment and the Scrapling dependency/deletion-risk notes.

## Release configuration

Release builds use the real AdMob identifiers configured in `AdConfig` and
`android/app/build.gradle.kts`; debug builds always use Google test ads. The IDs can
be overridden at build time if needed:

```bash
flutter build appbundle --release \
  --android-project-arg=admobAppId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY \
  --dart-define=ADMOB_BANNER_ID=ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ \
  --dart-define=ADMOB_INTERSTITIAL_ID=ca-app-pub-XXXXXXXXXXXXXXXX/WWWWWWWWWW \
  --dart-define=PRIVACY_POLICY_URL=https://example.com/privacy
```

On iOS, set `GADApplicationIdentifier` in `ios/Runner/Info.plist` to the iOS AdMob app
ID and add the ad unit identifiers with the same dart-defines. Without IDs, ads stay
disabled. The Android release build also needs a production signing config in
`android/app/build.gradle.kts`. Add the full SKAdNetwork list from the AdMob dashboard
before submitting.

## Remote fetching and privacy

Panfolio first tries a direct request from the device. For pages that block direct
requests or need JavaScript rendering, deploy the self-hosted Scrapling service in
[`services/scraper`](../services/scraper/README.md) and build with:

```bash
flutter build web --no-wasm-dry-run \
  --dart-define=SCRAPER_URL=https://scraper.example.com
```

The scraper is open source and has no per-request API fees; only your own hosting
costs apply. If it is not configured, URL imports use direct fetch only and may
fail on sites protected by CORS or bot checks. The recipe URL is sent only to the
scraper service you operate.

## Localization

The app ships with English, French and Arabic UI. Shared strings, plural forms and service
messages live in `lib/l10n/app_strings.dart`; the six navigation strings use the generated
ARB files in `lib/l10n/app_*.arb`. Locale-aware dates use `intl` and the active app locale.

Run `flutter gen-l10n` after changing an ARB file, and `flutter test` to run the localization
tests.

## Tests

Run `flutter test` from `app/`. Static analysis: `flutter analyze`.

## Architecture

See [docs/architecture.md](../docs/architecture.md)

## Database

Mobile and desktop builds use SQLite via `lib/data/local/sqlite_recipe_repository.dart`, with
indexed summary queries, FTS5 search (LIKE fallback), and one-time migration from the older
JSON-backed preferences. Web and tests use the preferences repository through
`lib/data/local/recipe_store.dart` and its conditional platform exports.

## Adding parsers

See [docs/adding_parser.md](../docs/adding_parser.md)

## Known limitations

See [docs/known_limitations.md](../docs/known_limitations.md)
