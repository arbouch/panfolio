# Panfolio Store Forms

Recommended answers for App Store Connect and Google Play Console. Confirm every answer against the exact build submitted; this is not legal advice.

## Apple App Store

### App Privacy

Tracking: Yes. The app uses AdMob on iOS and requests ATT permission.

| Data type | Collected | Linked to identity | Used for tracking | Purpose |
| --- | --- | --- | --- | --- |
| Device ID | Yes | No | Yes | Third-party advertising |
| Advertising data | Yes | No | Yes | Third-party advertising |

Data not collected by the developer:

- Health and fitness, weight, water, and nutrition data (local only, never transmitted to us or the ad SDK).
- User content, recipes, photos, grocery lists, meal plans, and backups (local only; user-directed sharing only).
- Contacts, precise location, browsing history, search history, purchases, payment information, diagnostics, and analytics.
- Email, name, phone number, or account identifiers (no account system).

Notes:

- If the app is built with a scraper endpoint, the operator may receive imported URLs. Disclose this in the privacy policy and, if the publisher operates that endpoint, review whether it counts as developer collection.
- Speech recognition is provided by the operating system. Describe it in the privacy policy; do not list it as developer-collected audio unless the shipped implementation records or transmits audio to the publisher.
- Declare health data as not collected because it is stored on device only. If the app later adds health sync or server backup, update this form before shipping.

### App Store metadata

- Privacy policy URL: https://arbouch.github.io/panfolio-privacy/
- Support URL: https://github.com/arbouch (email: mohamedarbi458@gmail.com)
- Content rights: The app does not bundle third-party recipes or media. Users import content they have the right to use, and the app displays that acknowledgement before saving imported content.
- Advertising: Yes, limited ads on iPhone/iPad.
- In-app purchases: No.
- Account creation: No.
- Encryption: `ITSAppUsesNonExemptEncryption` is false; the app uses only standard HTTPS.
- Age rating: Complete the questionnaire. Recommend 4+ with advertising disclosure if no other sensitive content applies; use 12+ if the questionnaire flags web access or mature content. Do not mark as made for kids.
- Health/medical: The app provides general wellness estimates only and displays a non-medical-advice notice. Do not claim diagnosis, treatment, or medical accuracy.
- Tracking domains in the privacy manifest: `googleads.g.doubleclick.net`, `pagead2.googlesyndication.com`, `www.googleadservices.com`.

### App Review notes

Use the reviewer guide in `REVIEW_NOTES.md`. Provide a note explaining that ads are intentionally limited and may not appear for the first 48 hours and five sessions in release builds. Also explain that test ads can be seen in a debug build.

## Google Play

### Ads

- Contains ads: Yes.
- Ads are provided by Google AdMob on Android. Ads are not shown on web/desktop.
- No ad-free purchase is offered.
- The app is not child-directed and ads are not configured for families.

### Data safety

| Question | Recommended answer |
| --- | --- |
| Does your app collect or share any required user data types? | Yes |
| Data type | Device or other IDs |
| Collected or shared | Collected and shared |
| Purpose | Advertising or marketing, analytics for advertising |
| Optional or required | Required for ads; the app remains usable without granting ATT |
| Data encrypted in transit | Yes |
| Data deletion request | No account; local data is deleted by uninstalling or clearing app storage. Provide [SUPPORT_EMAIL] for questions. |

Do not declare health, fitness, photos, audio, contacts, location, or user content as collected by the developer unless the final implementation changes. Health data is local-only. Photos and voice are processed through the OS/user-selected import flow.

If the self-hosted scraper receives recipe URLs, review whether Play treats the scraper as a service provider. Keep the privacy policy accurate and avoid claiming that no data leaves the device during imports.

### Health apps declaration

Complete the Health apps declaration if the Play Console presents it. Describe Panfolio as a general wellness and recipe tool, not a medical device. It does not diagnose, treat, or monitor a medical condition. It provides estimates and self-entered goals, with a medical disclaimer.

### Content rating

Complete the IARC questionnaire. Expected outcome is Everyone / PEGI 3 or equivalent, with ads disclosed. Recheck if web browsing, social content, or user-generated content changes the questionnaire answers.

### Target audience and families

- Target audience: adults and general household cooks; not primarily children.
- Not opted into Families policy unless the ads and content are reconfigured for child-directed treatment.
- Store listing should not use child-appealing imagery.

### Permissions

- `INTERNET`: imports, scraping, ads, retailer links.
- `RECORD_AUDIO`: voice recipe input and hands-free cooking.
- `com.google.android.gms.permission.AD_ID`: advertising.
- Camera/photo access is handled through the system photo picker/camera intent; no broad storage permission is requested.

### Data deletion

The app has no account and no developer server storing user content. Users delete data by deleting items, clearing app storage, or uninstalling. State this in the Data safety form and provide [SUPPORT_EMAIL].

## Both stores

- Privacy policy must be live at [PRIVACY_POLICY_URL] before submission.
- Replace test AdMob identifiers and configure release signing before producing the submission build.
- Complete an ads/consent test pass in every target region, including ATT denial and UMP privacy-options changes.
- Keep `COMPLIANCE_AUDIT.md`, this file, and the shipped build answers in sync.
