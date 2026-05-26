# Google Play submission checklist — PhoneCheck AI

Use this guide when publishing **PhoneCheck AI** (`com.phonecheck.phonecheck_app`).

## 1. Host legal pages (required)

Play Console needs **public HTTPS URLs** (not PDF, not geofenced, not editable Google Docs).

1. Push `main` to GitHub. Workflow `.github/workflows/pages.yml` deploys the `docs/` folder.
2. **Settings → Pages → Build and deployment:** Source = **GitHub Actions**.
3. Live URLs (defaults in `mobile/lib/core/legal_config.dart`):
   - https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/privacy-policy.html
   - https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/terms-of-service.html
   - https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/account-deletion.html
4. Contact emails: `h.aflaki.manjili@gmail.com` (privacy & support) in `legal_config.dart` and `docs/legal/*.html`.
5. Release build (see also `mobile/RELEASE_BUILD.md`):
   ```bash
   cd mobile && flutter pub get
   flutter build appbundle --release \
     --dart-define=API_BASE_URL=https://api.yourproductiondomain.com \
     --dart-define=LEGAL_PRIVACY_URL=https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/privacy-policy.html \
     --dart-define=LEGAL_TERMS_URL=https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/terms-of-service.html \
     --dart-define=LEGAL_DELETION_URL=https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/account-deletion.html
   ```

## 2. Play Console → App content

| Declaration | What to enter |
|-------------|----------------|
| **Privacy policy** | URL to `privacy-policy.html` |
| **Data deletion** | URL to `account-deletion.html` (required because the app creates accounts) |
| **Ads** | No, the app does not contain ads |
| **App access** | All functionality requires login; provide test credentials for reviewers |
| **Content rating** | Complete IARC questionnaire (utility / no mature content) |
| **Target audience** | Not designed for children under 13 |
| **News app** | No |
| **COVID-19** | No |
| **Government apps** | No |
| **Financial features** | No (condition grades are informational, not payments) |

## 3. Data safety form (match Privacy Policy)

Answer consistently with `docs/legal/privacy-policy.html`:

| Question | Answer |
|----------|--------|
| Does your app collect or share user data? | **Yes** |
| Is all data encrypted in transit? | **Yes** (production must use HTTPS; disable cleartext for release) |
| Can users request data deletion? | **Yes** — in-app + web page |

**Data types collected**

| Type | Collected | Shared | Purpose | Optional |
|------|-----------|--------|---------|----------|
| Email address | Yes | No | Account management | No |
| Passwords | Yes (hashed server-side) | No | Account management | No |
| Photos | Yes | No | App functionality (device inspection) | No |
| App interactions (scan history, grades) | Yes | No | App functionality | No |
| Device or other IDs | No* | — | — | — |

\* `device_info_plus` is used only locally to pick emulator vs physical-device API URL; it is not sent to our servers.

**Data handling**

- Data is **not sold**
- Data is **not used for advertising**
- Collection is **required** for core features (account + scans)

## 4. Store listing assets

Prepare in Play Console:

- **App name:** PhoneCheck AI
- **Short description** (80 chars): AI-powered smartphone condition scanner for resellers and repair shops.
- **Full description:** Explain scan flow, grades, camera use, account for history.
- **Screenshots:** Phone form factor, login, scan wizard, results, profile.
- **Feature graphic:** 1024×500
- **App icon:** 512×512 (use `mobile` launcher icon source)

## 5. Permissions

Declared in `AndroidManifest.xml`:

- `INTERNET` — API communication
- `CAMERA` — capture inspection photos only

No SMS, call log, location, or storage permissions.

**Permissions declaration:** Camera is core functionality; no separate declaration form unless Play flags it.

## 6. Production build requirements

Before release:

1. **Signing:** Copy `mobile/android/key.properties.example` → `key.properties`, create `upload-keystore.jks` (see `mobile/RELEASE_BUILD.md`). `build.gradle.kts` uses release signing when `key.properties` exists.
2. **API URL:** `--dart-define=API_BASE_URL=https://api.yourproductiondomain.com` (HTTPS required for Play; release builds block cleartext HTTP).
3. **Cleartext:** `mobile/android/app/src/release/AndroidManifest.xml` sets `usesCleartextTraffic="false"`.
4. **Django:** Set `DJANGO_ALLOWED_HOSTS`, CORS, and TLS on the VPS before shipping the app.

## 7. Reviewer test account

Create a dedicated account (e.g. `play.review@gmail.com` or `play.review@yourdomain.com`) with an active subscription if required, and add credentials under **App content → App access**.

## 8. In-app compliance (already implemented)

- Privacy Policy & Terms accessible from login, signup, and profile
- Camera disclosure dialog before first camera use per scan session
- Account deletion in Profile
- Account deletion web page for Play Console URL field

## 9. Optional but recommended

- Add `DATA_SAFETY.md` export from Play Console after first submission for your records
- Enable Play App Signing
- Set up closed testing track before production
