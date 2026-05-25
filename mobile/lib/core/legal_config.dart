/// Legal URLs for Play Console and in-app links.
///
/// Host [docs/legal/](../../docs/legal/) via GitHub Pages or your own domain, then
/// pass URLs at build time:
/// `--dart-define=LEGAL_PRIVACY_URL=https://example.com/legal/privacy-policy.html`
class LegalConfig {
  LegalConfig._();

  static const appName = 'PhoneCheck AI';
  static const developerName = 'PhoneCheck AI';
  static const privacyEmail = 'privacy@phonecheck.app';
  static const supportEmail = 'support@phonecheck.app';

  /// Public privacy policy URL (required by Google Play).
  static const privacyPolicyUrl = String.fromEnvironment(
    'LEGAL_PRIVACY_URL',
    defaultValue: 'https://phonecheck.app/legal/privacy-policy.html',
  );

  static const termsOfServiceUrl = String.fromEnvironment(
    'LEGAL_TERMS_URL',
    defaultValue: 'https://phonecheck.app/legal/terms-of-service.html',
  );

  static const accountDeletionUrl = String.fromEnvironment(
    'LEGAL_DELETION_URL',
    defaultValue: 'https://phonecheck.app/legal/account-deletion.html',
  );

  static const effectiveDate = 'May 24, 2026';
}
