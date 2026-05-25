import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../screens/legal_screen.dart';

/// Privacy Policy and Terms links for auth screens (Play Store requirement).
class LegalFooter extends StatelessWidget {
  const LegalFooter({super.key});

  void _open(BuildContext context, LegalDocument doc) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LegalScreen(document: doc)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = outfit(13, FontWeight.w600, color: AppColors.accent);
    final baseStyle = dmSans(13, FontWeight.w400, color: AppColors.muted);

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(
            text: 'Terms of Service',
            style: linkStyle,
            recognizer: TapGestureRecognizer()..onTap = () => _open(context, LegalDocument.terms),
          ),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Privacy Policy',
            style: linkStyle,
            recognizer: TapGestureRecognizer()..onTap = () => _open(context, LegalDocument.privacy),
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
