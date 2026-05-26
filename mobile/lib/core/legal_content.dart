import 'legal_config.dart';

/// In-app legal text (mirrors docs/legal/*.html). Shown when offline or from Legal screen.
class LegalContent {
  LegalContent._();

  static String get privacyPolicy => '''
Privacy Policy — PhoneCheck AI
Effective: ${LegalConfig.effectiveDate}

This policy describes how PhoneCheck AI collects, uses, and protects your information when you use our smartphone condition scanning app.

Information we collect
• Account: email address and password (passwords are stored only as secure hashes on our servers).
• Scan data: device brand/model you select, scan mode, timestamps, and condition grades from our analysis.
• Photos: images you capture with the in-app camera of phones you inspect, uploaded for alignment checks and AI analysis.
• Authentication tokens: stored locally in your device's secure storage to keep you signed in.

We do not use advertising or analytics SDKs, and we do not sell your personal information.

Information we do not collect
• Contacts, SMS, call logs, or precise location.
• Photos from your gallery (only in-app camera captures during scans).
• Data from children under 13.

How we use information
• Operate your account and show scan history.
• Run condition scans and display results.
• Maintain security and comply with law.

Camera
Camera access is used only to photograph devices you inspect. We explain this in the app before the camera opens.

Sharing
We do not sell your data. We may use hosting providers under confidentiality obligations, or disclose data when required by law.

Retention & deletion
Data is kept while your account is active. Delete your account in Profile → Delete account, or see our account deletion page. We remove associated scans and photos from active systems within a reasonable period.

Your rights
You may request access, correction, or deletion by contacting ${LegalConfig.privacyEmail}. Rights vary by region (e.g. GDPR, CCPA).

Security
We use HTTPS in production, hashed passwords, and access controls. No system is perfectly secure.

Children
The app is not directed to users under 13.

Contact
PhoneCheck AI — ${LegalConfig.privacyEmail}
''';

  static String get termsOfService => '''
Terms of Service — PhoneCheck AI
Effective: ${LegalConfig.effectiveDate}

By using PhoneCheck AI you agree to these Terms and our Privacy Policy.

The Service
PhoneCheck AI provides automated condition assessments of smartphones from photos you capture. Results are informational only—not professional appraisals or warranties.

Eligibility
You must be at least 13 years old (or the minimum age in your country).

Your account
Keep your credentials secure. You are responsible for activity on your account. You may delete your account at any time.

Acceptable use
Do not use the Service unlawfully, upload content you lack rights to, disrupt our systems, or misrepresent results as official certifications.

Your content
You own photos you submit. You grant us a limited license to process them to operate the Service. The license ends when you delete the content or your account.

Subscriptions
If paid plans are offered via Google Play, Google’s billing terms apply. Pricing and cancellation will be disclosed before purchase.

Disclaimers
THE SERVICE IS PROVIDED "AS IS" WITHOUT WARRANTIES. WE DO NOT GUARANTEE ACCURACY OF SCAN RESULTS.

Liability
TO THE EXTENT PERMITTED BY LAW, OUR LIABILITY IS LIMITED TO THE GREATER OF AMOUNTS YOU PAID IN THE PRIOR 12 MONTHS OR USD \$50.

Termination
We may suspend access for violations. You may stop using the Service anytime.

Changes
We may update these Terms; continued use after notice may constitute acceptance where permitted.

Contact
${LegalConfig.supportEmail} · ${LegalConfig.privacyEmail}
''';
}
