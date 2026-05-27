# Release build — PhoneCheck AI (Android)

## 1. Publish legal pages (one-time)

1. Push to `main` on GitHub (`ParhamKeshavarzRodbari250997/phonecheck-ai`).
2. **Settings → Pages → Build and deployment:** Source = **GitHub Actions** (workflow `.github/workflows/pages.yml`).
3. After the workflow succeeds, verify:
   - https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/privacy-policy.html
   - https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/terms-of-service.html
   - https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/account-deletion.html

## 2. Release signing

```powershell
cd mobile\android
copy key.properties.example key.properties
# Edit key.properties, then create keystore (store path relative to android/):
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`key.properties` and `*.jks` are gitignored.

## 3. Production API + legal URLs

When HTTPS is live on your API domain:

```powershell
cd mobile
flutter pub get
flutter build appbundle --release `
  --dart-define=API_BASE_URL=https://api.YOUR_DOMAIN.com `
  --dart-define=LEGAL_PRIVACY_URL=https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/privacy-policy.html `
  --dart-define=LEGAL_TERMS_URL=https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/terms-of-service.html `
  --dart-define=LEGAL_DELETION_URL=https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai/legal/account-deletion.html
```

APK (sideload / testing):

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://api.YOUR_DOMAIN.com
```

Until HTTPS is configured, you can test with the VPS (cleartext only works in **debug** profile; release blocks HTTP):

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://95.179.242.147
```

## 4. Play Console

See [docs/PLAY_STORE.md](../docs/PLAY_STORE.md).
