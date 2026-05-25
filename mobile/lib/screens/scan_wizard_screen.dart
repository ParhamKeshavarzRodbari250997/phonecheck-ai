import 'dart:io';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/api_client.dart';
import '../widgets/app_background.dart';
import '../widgets/camera_consent.dart';
import 'live_capture_screen.dart';
import 'results_screen.dart';

class ScanWizardScreen extends StatefulWidget {
  const ScanWizardScreen({super.key, required this.api, required this.scan});

  final ApiClient api;
  final Map<String, dynamic> scan;

  @override
  State<ScanWizardScreen> createState() => _ScanWizardScreenState();
}

class _ScanWizardScreenState extends State<ScanWizardScreen> {
  late List<Map<String, dynamic>> _steps;
  final _localPaths = <String, String>{};
  int _index = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _steps = (widget.scan['steps'] as List).cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> get _step => _steps[_index];
  double get _progress => (_index + 1) / _steps.length;

  Future<void> _openCamera() async {
    final allowed = await ensureCameraConsent(context);
    if (!allowed || !mounted) return;

    final path = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => LiveCaptureScreen(
          api: widget.api,
          scanId: widget.scan['id'] as String,
          step: _step,
        ),
      ),
    );
    if (path == null) return;

    setState(() => _busy = true);
    try {
      await widget.api.uploadPhoto(
        scanId: widget.scan['id'] as String,
        stepKey: _step['key'] as String,
        filePath: path,
      );
      setState(() {
        _localPaths[_step['key'] as String] = path;
        _busy = false;
      });
    } catch (e) {
      setState(() => _busy = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is Exception ? e.toString().replaceFirst('Exception: ', '') : '$e')),
        );
      }
    }
  }

  Future<void> _analyze() async {
    setState(() => _busy = true);
    try {
      final result = await widget.api.analyzeScan(widget.scan['id'] as String);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => ResultsScreen(scan: result),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        ),
      );
    } catch (e) {
      setState(() => _busy = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is Exception ? e.toString().replaceFirst('Exception: ', '') : '$e')),
        );
      }
    }
  }

  void _next() {
    if (_index < _steps.length - 1) setState(() => _index++);
  }

  @override
  Widget build(BuildContext context) {
    final key = _step['key'] as String;
    final hasPhoto = _localPaths.containsKey(key);
    final allDone = _steps.every((s) => _localPaths.containsKey(s['key']));
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppSpacing.pageH(w);
    final maxW = AppSpacing.contentWidth(w);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('${widget.scan['brand']} ${widget.scan['phone_model']}'),
      ),
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    _ProgressBar(progress: _progress, label: 'Step ${_index + 1} of ${_steps.length}'),
                    const SizedBox(height: 16),
                    _StepDots(
                      steps: _steps,
                      current: _index,
                      doneKeys: _localPaths.keys.toSet(),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_step['title'] as String, style: outfit(26, FontWeight.w700)),
                            const SizedBox(height: 10),
                            Text(
                              _step['instruction'] as String,
                              style: dmSans(15, FontWeight.w500).copyWith(height: 1.5),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _step['detail'] as String,
                              style: dmSans(13, FontWeight.w400, color: AppColors.muted),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    hasPhoto ? Icons.check_circle_rounded : Icons.center_focus_strong_rounded,
                                    color: hasPhoto ? AppColors.mint : AppColors.cyan,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      hasPhoto
                                          ? 'Photo captured with position check'
                                          : 'Camera turns green when the phone is held correctly',
                                      style: dmSans(13, FontWeight.w500),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _PhotoFrame(
                              path: hasPhoto ? _localPaths[key] : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.cyan, strokeWidth: 2.5),
                        ),
                      )
                    else ...[
                      GradientButton(
                        label: hasPhoto ? 'Retake photo' : 'Open camera',
                        icon: Icons.camera_alt_rounded,
                        onPressed: _openCamera,
                      ),
                      const SizedBox(height: 10),
                      if (allDone)
                        GradientButton(
                          label: 'Run AI analysis',
                          icon: Icons.auto_awesome_rounded,
                          onPressed: _analyze,
                        )
                      else if (hasPhoto && _index < _steps.length - 1)
                        TextButton(
                          onPressed: _next,
                          child: Text(
                            'Continue',
                            style: outfit(15, FontWeight.w600, color: AppColors.cyan),
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress, required this.label});

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: dmSans(12, FontWeight.w600, color: AppColors.muted)),
            Text('${(progress * 100).round()}%', style: dmSans(12, FontWeight.w600, color: AppColors.cyan)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.indigo),
          ),
        ),
      ],
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.steps, required this.current, required this.doneKeys});

  final List<Map<String, dynamic>> steps;
  final int current;
  final Set<String> doneKeys;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(steps.length, (i) {
          final key = steps[i]['key'] as String;
          final done = doneKeys.contains(key);
          final active = i == current;
          return Padding(
            padding: EdgeInsets.only(right: i < steps.length - 1 ? 8 : 0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: active ? 28 : done ? 10 : 8,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: done || active
                    ? const LinearGradient(colors: AppColors.gradientPrimary)
                    : null,
                color: done || active ? null : AppColors.border,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final hasFile = path != null && File(path!).existsSync();
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: hasFile ? AppColors.mint.withValues(alpha: 0.6) : AppColors.border,
            width: hasFile ? 2 : 1,
          ),
          boxShadow: hasFile
              ? [
                  BoxShadow(
                    color: AppColors.mint.withValues(alpha: 0.2),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: hasFile
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(path!), fit: BoxFit.cover),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle, color: AppColors.mint, size: 16),
                          const SizedBox(width: 6),
                          Text('Verified', style: dmSans(11, FontWeight.w600, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Container(
                color: AppColors.surface.withValues(alpha: 0.6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.indigo.withValues(alpha: 0.15),
                        border: Border.all(color: AppColors.indigo.withValues(alpha: 0.3)),
                      ),
                      child: const Icon(Icons.camera_alt_rounded, size: 40, color: AppColors.cyan),
                    ),
                    const SizedBox(height: 16),
                    Text('Live position check', style: outfit(16, FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Border turns green when aligned', style: dmSans(13, FontWeight.w400)),
                  ],
                ),
              ),
      ),
    );
  }
}
