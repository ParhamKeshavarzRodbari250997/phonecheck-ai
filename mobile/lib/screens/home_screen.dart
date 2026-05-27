import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/billing_service.dart';
import '../widgets/app_background.dart';
import '../widgets/pickers.dart';
import 'scan_wizard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.api, required this.auth, required this.billing});

  final ApiClient api;
  final AuthService auth;
  final BillingService billing;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> _brands = [];
  List<Map<String, dynamic>> _models = [];
  List<Map<String, dynamic>> _modes = [];
  String? _brand;
  String? _model;
  String _mode = 'standard';
  bool _loading = true;
  bool _starting = false;
  String? _error;
  bool _apiOk = false;
  bool _subscribing = false;

  bool get _canStartNewScan {
    final sub = widget.auth.subscription;
    if (sub == null) return true;
    final v = sub['can_start_new_scan'];
    if (v is bool) return v;
    return true;
  }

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
      await widget.api.health();
      final brands = await widget.api.getBrands();
      final modes = await widget.api.getScanModes();
      if (!mounted) return;
      setState(() {
        _apiOk = true;
        _brands = brands;
        _modes = modes;
        _brand = brands.isNotEmpty ? brands.first : null;
        _loading = false;
      });
      if (_brand != null) await _loadModels(_brand!);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyError(e);
        _loading = false;
        _apiOk = false;
        _modes = const [
          {'id': 'quick_check', 'name': 'Quick', 'photos': 2},
          {'id': 'standard', 'name': 'Standard', 'photos': 6},
          {'id': 'accurate', 'name': 'Accurate', 'photos': 8},
        ];
      });
    }
  }

  String _friendlyError(Object e) {
    final s = e.toString();
    if (s.contains('Connection') || s.contains('SocketException')) {
      return 'Cannot reach the server. Start Django on port 9000:\n'
          'python manage.py runserver 0.0.0.0:9000';
    }
    return s.length > 120 ? '${s.substring(0, 120)}...' : s;
  }

  Future<void> _loadModels(String brand) async {
    try {
      final models = await widget.api.getModels(brand);
      if (!mounted) return;
      setState(() {
        _models = models;
        _model = models.isNotEmpty ? models.first['name'] as String : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    }
  }

  Future<void> _startScan() async {
    if (_brand == null || _model == null || !_apiOk) return;
    if (!_canStartNewScan) return;
    setState(() => _starting = true);
    try {
      final scan = await widget.api.createScan(
        brand: _brand!,
        phoneModel: _model!,
        mode: _mode,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ScanWizardScreen(api: widget.api, scan: scan),
        ),
      );
      await widget.api.getProfile();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_friendlyError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _subscribeMonthly() async {
    if (_subscribing) return;
    if (!BillingService.supportedOnPlatform) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subscriptions are billed through Google Play on Android.')),
      );
      return;
    }
    setState(() => _subscribing = true);
    try {
      await widget.billing.buyMonthlySubscription();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _subscribing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppColors.cyan),
                      const SizedBox(height: 20),
                      Text('Connecting to AI engine…', style: dmSans(14, FontWeight.w500)),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final pad = AppSpacing.pageH(constraints.maxWidth);
                    final contentW = AppSpacing.contentWidth(constraints.maxWidth);

                    return Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator(
                            color: AppColors.cyan,
                            onRefresh: _load,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: EdgeInsets.fromLTRB(pad, 12, pad, 24),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: SizedBox(
                                  width: contentW,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      _HeroHeader(apiOk: _apiOk),
                                      if (_apiOk && !_canStartNewScan) ...[
                                        const SizedBox(height: 16),
                                        GlassCard(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(Icons.workspace_premium_outlined,
                                                      color: AppColors.cyan.withValues(alpha: 0.95)),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Text(
                                                      'You\'ve used your free scans.',
                                                      style: outfit(17, FontWeight.w700),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Subscribe for unlimited scans until your renewal date '
                                                '(prices shown in Play Store).',
                                                style: dmSans(14, FontWeight.w400, color: AppColors.textSoft)
                                                    .copyWith(height: 1.35),
                                              ),
                                              const SizedBox(height: 16),
                                              FilledButton.icon(
                                                onPressed: _subscribing ? null : _subscribeMonthly,
                                                icon: _subscribing
                                                    ? const SizedBox(
                                                        height: 18,
                                                        width: 18,
                                                        child:
                                                            CircularProgressIndicator(strokeWidth: 2),
                                                      )
                                                    : const Icon(Icons.shopping_cart_outlined),
                                                label:
                                                    Text(_subscribing ? 'Opening Play…' : 'Subscribe monthly'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      if (!_apiOk) ...[
                                        const SizedBox(height: 16),
                                        _OfflineBanner(message: _error),
                                      ],
                                      const SizedBox(height: 24),
                                      GlassCard(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            const SectionLabel('Your device'),
                                            Text(
                                              'Select brand and model',
                                              style: dmSans(13, FontWeight.w500),
                                            ),
                                            const SizedBox(height: 16),
                                            const SectionLabel('Brand'),
                                            StyledDropdown(
                                              value: _brand,
                                              items: _brands,
                                              hint: _brands.isEmpty ? 'No brands loaded' : null,
                                              onChanged: _brands.isEmpty
                                                  ? null
                                                  : (v) async {
                                                      setState(() => _brand = v);
                                                      if (v != null) await _loadModels(v);
                                                    },
                                            ),
                                            const SizedBox(height: 14),
                                            const SectionLabel('Model'),
                                            StyledDropdown(
                                              value: _model,
                                              items: _models
                                                  .map((m) => m['name'] as String)
                                                  .toList(),
                                              hint: _models.isEmpty ? 'Pick a brand first' : null,
                                              onChanged: _models.isEmpty
                                                  ? null
                                                  : (v) => setState(() => _model = v),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      const SectionLabel('Scan intensity'),
                                      const SizedBox(height: 10),
                                      _buildModeSelector(constraints.maxWidth),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(pad, 8, pad, 16),
                          child: Align(
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: contentW,
                              child: GradientButton(
                                label: !_apiOk
                                    ? 'Server offline'
                                    : !_canStartNewScan
                                        ? 'Free scans used'
                                        : 'Start scan',
                                icon: Icons.document_scanner_outlined,
                                loading: _starting,
                                onPressed: _apiOk && _model != null && _canStartNewScan
                                    ? _startScan
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildModeSelector(double width) {
    if (_modes.isEmpty) return const SizedBox.shrink();
    if (width > 520) {
      return Row(
        children: _modes.map((m) {
          final id = m['id'] as String;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ScanModeTile(
                id: id,
                name: m['name'] as String,
                photos: m['photos'] as int,
                selected: _mode == id,
                onTap: () => setState(() => _mode = id),
              ),
            ),
          );
        }).toList(),
      );
    }
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _modes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final m = _modes[i];
          final id = m['id'] as String;
          return ScanModeTile(
            id: id,
            name: m['name'] as String,
            photos: m['photos'] as int,
            selected: _mode == id,
            compact: true,
            onTap: () => setState(() => _mode = id),
          );
        },
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.apiOk});

  final bool apiOk;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConnectionPill(connected: apiOk),
        const SizedBox(height: 18),
        Text(
          'PhoneCheck',
          style: outfit(38, FontWeight.w800).copyWith(
            foreground: Paint()
              ..shader = const LinearGradient(
                colors: [AppColors.text, AppColors.accent],
              ).createShader(const Rect.fromLTWH(0, 0, 280, 50)),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'AI-powered condition grading for resale & repair',
          style: dmSans(15, FontWeight.w400).copyWith(height: 1.45),
        ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.damaged.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.damaged.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.damaged, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Server not reachable', style: outfit(15, FontWeight.w700, color: AppColors.damaged)),
                const SizedBox(height: 6),
                Text(
                  message ?? 'Start the Django API on your PC.',
                  style: dmSans(13, FontWeight.w400, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
