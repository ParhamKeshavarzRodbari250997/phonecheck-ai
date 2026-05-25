import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/legal_config.dart';
import '../core/legal_content.dart';
import '../core/theme.dart';
import '../widgets/app_background.dart';

enum LegalDocument { privacy, terms }

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.document});

  final LegalDocument document;

  String get _title => document == LegalDocument.privacy ? 'Privacy Policy' : 'Terms of Service';

  String get _body =>
      document == LegalDocument.privacy ? LegalContent.privacyPolicy : LegalContent.termsOfService;

  String get _publicUrl => document == LegalDocument.privacy
      ? LegalConfig.privacyPolicyUrl
      : LegalConfig.termsOfServiceUrl;

  Future<void> _openPublicUrl(BuildContext context) async {
    final uri = Uri.tryParse(_publicUrl);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open link. View the full text below.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppSpacing.pageH(w);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(_title)),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 32),
            children: [
              Text(
                '${LegalConfig.appName} · Updated ${LegalConfig.effectiveDate}',
                style: dmSans(13, FontWeight.w500, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _openPublicUrl(context),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Open full version online'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: BorderSide(color: AppColors.accent.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 20),
              SelectableText(
                _body.trim(),
                style: dmSans(14, FontWeight.w400).copyWith(height: 1.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
