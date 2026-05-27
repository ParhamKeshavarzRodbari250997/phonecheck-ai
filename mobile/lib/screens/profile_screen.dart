import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/legal_config.dart';
import '../core/theme.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/billing_service.dart';
import '../widgets/app_background.dart';
import '../screens/legal_screen.dart';
import 'scan_detail_screen.dart';

String _profileScanWord(int n) => n == 1 ? 'scan' : 'scans';

String _profileShortIso(String iso) {
  if (iso.length >= 10) return iso.substring(0, 10);
  return iso;
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.api, required this.auth, required this.billing});

  final ApiClient api;
  final AuthService auth;
  final BillingService billing;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Map<String, dynamic>> _scans = [];
  bool _loading = true;
  String? _error;
  bool _subscribing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.api.getProfile();
      final scans = await widget.api.listScans();
      if (!mounted) return;
      setState(() {
        _scans = scans;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _openScan(Map<String, dynamic> summary) async {
    final id = summary['id'] as String;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScanDetailScreen(api: widget.api, scanId: id),
      ),
    );
    _load();
  }

  Future<void> _logout() async {
    await widget.auth.logout();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openLegal(LegalDocument doc) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LegalScreen(document: doc)),
    );
  }

  Future<void> _deleteAccount() async {
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete account?', style: outfit(18, FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This permanently deletes your account, scan history, and uploaded photos. '
              'This cannot be undone.',
              style: dmSans(14, FontWeight.w400),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                hintText: 'Enter your password to confirm',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.damaged),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();

    if (confirmed != true || !mounted) return;

    try {
      await widget.api.deleteAccount(password: password);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your account has been deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _subscribeMonthly() async {
    if (_subscribing) return;
    if (!BillingService.supportedOnPlatform) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Use the Android app with Google Play to subscribe.')),
      );
      return;
    }
    setState(() => _subscribing = true);
    try {
      await widget.billing.buyMonthlySubscription();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _subscribing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sub = widget.auth.subscription;
    final planLabel = sub?['plan_label'] as String? ?? 'Free';
    final planId = sub?['plan'] as String? ?? 'free';
    final remaining = sub?['free_scans_remaining'];
    final canStart = sub?['can_start_new_scan'] as bool? ?? true;
    final expiresAt = sub?['subscription_expires_at'] as String?;
    final freeLeft = remaining is num ? remaining.round() : null;
    final email = widget.auth.userEmail ?? '';
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppSpacing.pageH(w);
    final maxW = AppSpacing.contentWidth(w);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Profile')),
      body: AppBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.cyan,
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
                : ListView(
                    padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxW),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              GlassCard(
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const LinearGradient(
                                          colors: AppColors.gradientTrust,
                                        ),
                                      ),
                                      child: const Icon(Icons.person_rounded, color: Colors.white),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(email, style: outfit(16, FontWeight.w700)),
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.mint.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(100),
                                              border: Border.all(
                                                color: AppColors.mint.withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  planId == 'monthly'
                                                      ? Icons.workspace_premium_outlined
                                                      : planId == 'unlimited'
                                                          ? Icons.all_inclusive_rounded
                                                          : Icons.redeem_outlined,
                                                  size: 14,
                                                  color: AppColors.mint,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  planLabel,
                                                  style: dmSans(
                                                    12,
                                                    FontWeight.w600,
                                                    color: AppColors.mint,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              GlassCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SectionLabel('Scan access'),
                                    const SizedBox(height: 8),
                                    if (freeLeft != null)
                                      Text(
                                        '$freeLeft free ${_profileScanWord(freeLeft)} remaining',
                                        style: dmSans(14, FontWeight.w500),
                                      ),
                                    if (planId == 'monthly' &&
                                        expiresAt != null &&
                                        expiresAt.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          'Paid plan active · renew by ${_profileShortIso(expiresAt)}',
                                          style:
                                              dmSans(13, FontWeight.w400, color: AppColors.textSoft),
                                        ),
                                      ),
                                    if (!canStart && BillingService.supportedOnPlatform) ...[
                                      const SizedBox(height: 14),
                                      FilledButton.icon(
                                        onPressed: _subscribing ? null : _subscribeMonthly,
                                        icon: _subscribing
                                            ? const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              )
                                            : const Icon(Icons.shopping_cart_outlined),
                                        label: Text(_subscribing ? 'Opening Play…' : 'Subscribe'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              const SectionLabel('Scan history'),
                              if (_error != null) ...[
                                const SizedBox(height: 12),
                                Text(_error!, style: dmSans(13, FontWeight.w500, color: AppColors.damaged)),
                              ],
                              if (_scans.isEmpty && _error == null) ...[
                                const SizedBox(height: 24),
                                Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.history_rounded,
                                        size: 48,
                                        color: AppColors.muted.withValues(alpha: 0.5),
                                      ),
                                      const SizedBox(height: 12),
                                      Text('No scans yet', style: outfit(16, FontWeight.w600)),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Start a scan from the home screen',
                                        style: dmSans(13, FontWeight.w400),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              ..._scans.map((s) => _ScanHistoryTile(
                                    summary: s,
                                    onTap: () => _openScan(s),
                                  )),
                              const SizedBox(height: 28),
                              const SectionLabel('Legal & privacy'),
                              const SizedBox(height: 8),
                              _LegalTile(
                                icon: Icons.privacy_tip_outlined,
                                label: 'Privacy Policy',
                                onTap: () => _openLegal(LegalDocument.privacy),
                              ),
                              _LegalTile(
                                icon: Icons.description_outlined,
                                label: 'Terms of Service',
                                onTap: () => _openLegal(LegalDocument.terms),
                              ),
                              _LegalTile(
                                icon: Icons.delete_forever_outlined,
                                label: 'Account deletion (web)',
                                onTap: () => _openUrl(LegalConfig.accountDeletionUrl),
                              ),
                              const SizedBox(height: 24),
                              OutlinedButton.icon(
                                onPressed: _logout,
                                icon: const Icon(Icons.logout_rounded, size: 20),
                                label: const Text('Sign out'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.muted,
                                  side: BorderSide(color: AppColors.border),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: _deleteAccount,
                                icon: const Icon(Icons.person_remove_rounded, size: 20),
                                label: const Text('Delete account'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.damaged,
                                  side: BorderSide(color: AppColors.damaged.withValues(alpha: 0.5)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _LegalTile extends StatelessWidget {
  const _LegalTile({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 22, color: AppColors.muted),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: outfit(15, FontWeight.w500))),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanHistoryTile extends StatelessWidget {
  const _ScanHistoryTile({required this.summary, required this.onTap});

  final Map<String, dynamic> summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = summary['brand'] as String? ?? '';
    final model = summary['phone_model'] as String? ?? '';
    final status = summary['status'] as String? ?? '';
    final grade = summary['overall_grade'] as String?;
    final photoCount = summary['photo_count'] as int? ?? 0;
    final created = summary['created_at'] as String? ?? '';
    final date = created.length >= 10 ? created.substring(0, 10) : created;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: AppColors.indigo.withValues(alpha: 0.2),
                  ),
                  child: Icon(
                    grade != null ? Icons.verified_rounded : Icons.photo_camera_outlined,
                    color: grade != null ? gradeColor(grade) : AppColors.muted,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$brand $model', style: outfit(15, FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        '$date · $photoCount photos · $status',
                        style: dmSans(12, FontWeight.w400, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                if (grade != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: gradeColor(grade).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      grade.toUpperCase(),
                      style: dmSans(11, FontWeight.w700, color: gradeColor(grade)),
                    ),
                  )
                else
                  const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
