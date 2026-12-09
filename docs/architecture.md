# Architecture Overview - Panfolio

## Clean Architecture Layers
- **data/**: Local SQLite and preferences repositories, page fetchers, parser registry, import/export, OCR, streamed backup and optional scraper client
- **domain/**: Entities, repository interfaces, parsers, nutrition and health calculations, timer/voice-command logic
- **presentation/**: Flutter screens and widgets, Riverpod providers/notifiers, GoRouter routes

## State Management
- Riverpod (`flutter_riverpod`)

## Persistence
- Mobile/desktop: SQLite via `sqlite_recipe_repository.dart`, with indexed summary queries, FTS5 search and a LIKE fallback. Existing preferences data migrates once.
- Web/tests: preferences-backed repositories selected by `recipe_store.dart` and its conditional platform exports.
- Cookbooks, grocery lists, meal plan, settings and health still use their preferences repositories.
- Backups use streamed version 2 JSONL and remain compatible with legacy version 1 JSON imports.
- Keys: recipes, cookbooks, grocery lists, meal plan, settings, health (`health_v1`).

## Import pipeline
- URL import: `PageFetcher` tries a direct Dio request, then the self-hosted Scrapling service (`SCRAPER_URL`) when configured. There is no third-party reader API.
- Social import: `SocialImporter` prefers the scraper service for public pages, then falls back to direct fetching, oEmbed metadata and caption parsing.
- The scraper is optional and open source; deploy it for CORS-protected or JavaScript-heavy pages. Without it, imports are direct-only.
- Parsers: JSON-LD, Microdata/RDFa, heuristic HTML and plain text.
- Voice import: speech dictation + `VoiceRecipeFormatter` + `RecipeTextParser`; no generative model.
- `services/scraper/` is an optional FastAPI + Scrapling 0.5.1 dependency, not bundled in the Flutter app.

## Key Interfaces
- `RecipeRepository`, `CookbookRepository`, `GroceryRepository`, `MealPlanRepository`, `HealthRepository`, `SettingsRepository`
- `SyncRepository` (optional sync behind a flag; no backend connected)
- `RecipeCleanupService` (OCR cleanup, pluggable, disabled by default)

## Health and nutrition
- `HealthProfile` computes Mifflin–St Jeor BMR, activity-adjusted maintenance calories, goal adjustment, calorie floor and 30/40/30 macro targets.
- `HealthData` stores profile, weight entries, water logs and daily water goal.
- `MealNutritionCalculator` scales recipe nutrition by planned servings and aggregates by day.

## Voice and timers
- `VoiceInput` wraps `speech_to_text`; `VoiceOutput` wraps `flutter_tts`.
- `VoiceCommandParser` maps hands-free phrases to next/previous/repeat/timer/ingredients/finish/stop.
- `TimerDetector` parses durations, ranges and fractions from instruction text to suggest timers.
- Timers are in-app only; no background notifications.

## Localization
- `AppStrings` in `lib/l10n/app_strings.dart` holds shared EN/FR/AR strings, plural counts, durations, aisle labels and known service messages.
- `app_*.arb` files and generated `AppLocalizations` cover the six shell/navigation labels; `main.dart` wires locale resolution and delegates.
- Screens use `context.tr`, `context.trc`, `context.minutes` and `context.serviceMessage`; dates use `intl` with the active locale.

## Navigation
- GoRouter with a five-tab shell plus `/import/voice`, `/health`, `/health/goal`, `/backup`, `/sync`, and recipe/cookbook routes.

## Feature Flags and release settings
- `sync_enabled`
- `ocr_llm_cleanup_enabled`
- `SCRAPER_URL` / `SCRAPER_TOKEN` compile-time settings for the optional scraper
- `ADMOB_BANNER_ID` / `ADMOB_INTERSTITIAL_ID` release ad units; ads stay disabled when empty
- `PRIVACY_POLICY_URL` link used in Settings
