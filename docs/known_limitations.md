# Known Limitations

- Web URL import is subject to browser CORS rules. When a site blocks direct downloads,
  deploy the open-source Scrapling service in `services/scraper` and point
  `SCRAPER_URL` at it, use "Paste the page source", or import on Android/iOS.
- Panfolio does not use a paid third-party reader. The self-hosted scraper has no
  per-request API fees, but you are responsible for its hosting, rate limiting and
  security. Without it, imports are direct-only.
- Social import works best when the post is public. Instagram and Facebook often block
  anonymous scraping or require login; on web, CORS may block the request entirely. The
  optional Scrapling service improves access to public pages, but does not bypass logins,
  private accounts or every CAPTCHA. Paste the caption or recipe text as a fallback.
- Voice cooking and voice-to-recipe rely on the platform speech service. Web speech input
  works best in Chrome and needs microphone permission; browsers without the Web Speech API
  must fall back to typing. Read-aloud depends on a system/browser TTS voice.
- Hands-free cooking has no wake word and listens only while enabled. Background listening,
  lock-screen control and voice control of other apps are not supported.
- Cooking timers are in-app only. Suggested timers are parsed from instruction text, but
  timers are not persisted and do not raise a background/system notification when the app
  or timer sheet is closed.
- Daily nutrition totals count planned meals, not confirmed food consumption. Nutrition
  values are estimates based on a small built-in food table; they are not a substitute for
  label or professional dietary information. Per-serving values can be overridden on each
  recipe.
- Health targets use the Mifflin–St Jeor estimate and a fixed 30/40/30 macro split. They are
  a starting point, not medical advice. Water, weight and goal data stay local; there is no
  Health Connect or Apple Health integration.
- Voice-to-recipe uses speech dictation plus the local text parser, not a generative AI
  model. Free-form descriptions without ingredient or instruction cues are best saved as a
  draft and completed in the editor.
- The Scrapling service is optional and not bundled. It requires Python 3.10+ or Docker, a
  reachable HTTPS endpoint for web builds, and its own security/egress controls. A token
  compiled into a web app is not a secret, and no scraper can guarantee access to every site.
- OCR uses Google ML Kit and is only available on Android and iOS. Other platforms can paste
  or type the recipe text, and the same text parser will extract ingredients and steps.
- Grocery ordering hands the list off to retailer websites (Instacart, Walmart, Amazon Fresh,
  Tesco). There is no in-app checkout or partner ordering API, and availability varies by
  region.
- Cloud sync and multi-device support are not implemented yet. The "Sync & devices" screen
  reports that data stays local and links to manual backups; a real backend is still required.
- There is no subscription or in-app purchase. Android/iOS builds show limited AdMob ads after
  onboarding, a 48-hour grace period and five sessions. Ads stay disabled on web/desktop and
  when release ad IDs are not configured.
- Data is stored locally in SQLite on mobile/desktop and in `shared_preferences` on web/tests.
- Backups are plaintext JSONL. They are not encrypted by the app, so store exported files
  securely.
- iOS ad, ATT, backup-exclusion and privacy-manifest behaviour must be verified on a macOS
  build; it cannot be validated from the Windows development host.
- The app UI is localised in English, French and Arabic, including navigation, screens,
  dialogs, dates, plural counts and shared text. Imported recipe content, retailer names and
  some third-party service messages keep their original language. Add new translations in
  `lib/l10n/app_strings.dart` and the generated `lib/l10n/app_*.arb` files.
- Share-in accepts text or web URLs only; image-only or file-only shares are ignored.
  Android works with the manifest share filter. iOS requires the App Groups capability for
  both Runner and Share Extension using `group.com.panfolio.panfolio`, plus matching
  provisioning profiles, before device or App Store builds will succeed.
