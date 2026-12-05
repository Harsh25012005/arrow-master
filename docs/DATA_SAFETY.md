# Google Play Data Safety Reference — Arrow Master (`com.arrowmaster.arrow_master`)

Last updated: 2026-12-04

Fill out the **Data safety** form in Google Play Console using this reference when preparing your store listing. Note that final accuracy depends on the third-party SDK configurations (AdMob, Firebase, Play Billing) enabled in your release build.

## 1. Account & User-Provided Data
- **Personal info (Name, Email, Phone, User IDs)**: **NOT collected**. Player nickname & 6-digit display ID are stored **locally on the device only** (`SharedPreferences` / Android Auto Backup) and are never uploaded to developer servers.
- **Account deletion**: Not applicable (no account creation). Users can clear all local progress at any time via **Settings -> Reset progress**.

## 2. Data Collected by Integrated SDKs (Release Builds)

| Category | Type | Purpose | Collected | Shared | Ephemeral | User Control |
| --- | --- | --- | --- | --- | --- | --- |
| **App activity** | App interactions (level start/win/fail, hints, tutorial steps, shop purchases) | Analytics | Yes (anonymous, no PII) | No | No | Opt-out via **Settings -> Share anonymous usage data** |
| **App info & performance** | Crash logs, diagnostics | Analytics, App functionality | Yes (Firebase Crashlytics) | No | No | Opt-out via **Settings -> Share anonymous usage data** |
| **Financial info** | Purchase history (Google Play Billing SKU / order tokens) | App functionality, Fraud prevention | Yes (handled by Google Play) | No | No | Managed by Google Play Store |
| **Device or other IDs** | Advertising ID (AAID) & Ad interaction signals | Advertising or marketing | Yes (Google Mobile Ads / AdMob) | Yes (AdMob network) | Partial | UMP GDPR/Privacy consent dialog + **Settings -> About -> Privacy settings** |

## 3. Permissions Declared
- `INTERNET` / `ACCESS_NETWORK_STATE`: AdMob ads, Play Billing, Firebase Crashlytics/Analytics, Google Fonts fallback download.
- `com.android.vending.BILLING`: Google Play In-App Purchases.
- `android.permission.POST_NOTIFICATIONS` (Android 13+): Requested **only** after the user claims their first Daily Reward, solely for optional max-1/day local reminders (disable anytime in **Settings -> Reminders**).
- `com.google.android.gms.permission.AD_ID`: Required by Google Mobile Ads SDK for Android 13+ Play compliance.

## 4. Local Backup
- Android Auto Backup (`allowBackup="true"`) backs up `FlutterSharedPreferences.xml` and DataStore preference files so campaign levels, stars, coins, gems, keys, streaks, themes, quests, and achievements survive reinstall/device transfer.
- Transient caches and temporary share PNGs (`arrow_master_share.png`) are excluded.

## 5. Privacy Policy URL
- Placeholder configured in `lib/core/config/legal_config.dart`:
  `https://arrowmaster.example.com/privacy-policy`
- **Action before publishing**: Replace `LegalConfig.privacyPolicyUrl`, `LegalConfig.supportEmail`, and `LegalConfig.playStoreUrl` with your live hosted pages and upload your privacy policy URL in Play Console.
