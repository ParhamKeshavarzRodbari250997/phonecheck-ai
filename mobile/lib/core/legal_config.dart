/// Legal URLs for Play Console and in-app links.
///
/// Hosted via GitHub Pages ([docs/legal/](../../../../docs/legal/)).
/// Enable Pages: repo **Settings → Pages → Build from branch `main`, folder `/docs`**.
///
/// Override at build time:
/// ```bash
/// flutter build appbundle --release \
///   --dart-define=API_BASE_URL=https://api.yourdomain.com \
///   --dart-define=LEGAL_PRIVACY_URL=https://yourdomain.com/legal/privacy-policy.html
/// ```
class LegalConfig {
  LegalConfig._();

  static const appName = 'PhoneCheck AI';
  static const developerName = 'PhoneCheck AI';

  /// Contact emails (also used in hosted HTML under docs/legal/).
  static const privacyEmail = 'h.aflaki.manjili@gmail.com';
  static const supportEmail = 'h.aflaki.manjili@gmail.com';

  /// GitHub Pages base (ParhamKeshavarzRodbari250997/phonecheck-ai, /docs folder).
  static const _pagesBase = 'https://parhamkeshavarzrodbari250997.github.io/phonecheck-ai';

  /// Public privacy policy URL (required by Google Play).
  static const privacyPolicyUrl = String.fromEnvironment(
    'LEGAL_PRIVACY_URL',
    defaultValue: '$_pagesBase/legal/privacy-policy.html',
  );

  static const termsOfServiceUrl = String.fromEnvironment(
    'LEGAL_TERMS_URL',
    defaultValue: '$_pagesBase/legal/terms-of-service.html',
  );

  static const accountDeletionUrl = String.fromEnvironment(
    'LEGAL_DELETION_URL',
    defaultValue: '$_pagesBase/legal/account-deletion.html',
  );

  static const effectiveDate = 'May 24, 2026';
}
