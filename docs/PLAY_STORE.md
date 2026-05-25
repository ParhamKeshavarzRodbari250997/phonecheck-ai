# Google Play submission checklist — PhoneCheck AI

Use this guide when publishing **PhoneCheck AI** (`com.phonecheck.phonecheck_app`).

## 1. Host legal pages (required)

Play Console needs **public HTTPS URLs** (not PDF, not geofenced, not editable Google Docs).

1. Enable [GitHub Pages](https://pages.github.com/) for this repo (branch `main`, folder `/docs` or `/docs/legal`).
2. After deploy, your URLs will look like:
   - `https://<username>.github.io/<repo>/legal/privacy-policy.html`
   - `https://<username>.github.io/<repo>/legal/terms-of-service.html`
   - `https://<username>.github.io/<repo>/legal/account-deletion.html`
3. Update `mobile/lib/core/legal_config.dart` (or build with `--dart-define`):
   ```bash
   flutter build appbundle \
     --dart-define=LEGAL_PRIVACY_URL=https://YOUR_DOMAIN/legal/privacy-policy.html \
     --dart-define=LEGAL_TERMS_URL=https://YOUR_DOMAIN/legal/terms-of-service.html \
     --dart-define=LEGAL_DELETION_URL=https://YOUR_DOMAIN/legal/account-deletion.html \
     --dart-define=API_BASE_URL=https://api.yourproductiondomain.com
   ```
4. Replace placeholder emails in `docs/legal/*.html` and `legal_config.dart` with your real support addresses.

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

1. **Signing:** Configure release keystore in `mobile/android/app/build.gradle.kts` (replace debug signing).
2. **API URL:** Set `API_BASE_URL` to your production HTTPS backend.
3. **Cleartext:** Set `android:usesCleartextTraffic="false"` in release manifest or remove for production.
4. **Remove dev LAN instructions** from user-facing error strings if desired.

## 7. Reviewer test account

Create a dedicated account, e.g. `play.review@yourdomain.com`, and add credentials under **App content → App access**.

## 8. In-app compliance (already implemented)

- Privacy Policy & Terms accessible from login, signup, and profile
- Camera disclosure dialog before first camera use per scan session
- Account deletion in Profile
- Account deletion web page for Play Console URL field

## 9. Optional but recommended

- Add `DATA_SAFETY.md` export from Play Console after first submission for your records
- Enable Play App Signing
- Set up closed testing track before production
