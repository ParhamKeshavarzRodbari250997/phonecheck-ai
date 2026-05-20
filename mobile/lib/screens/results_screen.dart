import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/app_background.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key, required this.scan});

  final Map<String, dynamic> scan;

  @override
  Widget build(BuildContext context) {
    final result = scan['result'] as Map<String, dynamic>?;
    final overall = result?['overall'] as Map<String, dynamic>?;
    final grade = overall?['grade'] as String? ?? 'unknown';
    final color = gradeColor(grade);
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppSpacing.pageH(w);
    final maxW = AppSpacing.contentWidth(w);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Scan results')),
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: ListView(
                padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
                physics: const BouncingScrollPhysics(),
                children: [
                  Text(
                    '${scan['brand']} ${scan['phone_model']}',
                    style: dmSans(14, FontWeight.w500, color: AppColors.muted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  _VerdictHero(overall: overall, grade: grade, color: color),
                  const SizedBox(height: 24),
                  const SectionLabel('Breakdown'),
                  const SizedBox(height: 8),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    child: Column(
                      children: [
                        _GradeRow(label: 'Front', data: result?['front'] as Map<String, dynamic>?),
                        _divider(),
                        _GradeRow(label: 'Back', data: result?['back'] as Map<String, dynamic>?),
                        if (result?['edges'] != null)
                          ...(result!['edges'] as List).expand((e) {
                            final m = e as Map<String, dynamic>;
                            return [
                              _divider(),
                              _GradeRow(label: m['name'] as String, data: m),
                            ];
                          }),
                      ],
                    ),
                  ),
                  if (overall?['repair_total_low'] != null) ...[
                    const SizedBox(height: 16),
                    GlassCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.damaged.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.build_circle_outlined, color: AppColors.damaged),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Repair estimate', style: dmSans(12, FontWeight.w500)),
                                const SizedBox(height: 4),
                                Text(
                                  '€${overall!['repair_total_low']} – €${overall['repair_total_high']}',
                                  style: outfit(22, FontWeight.w700, color: AppColors.text),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  GradientButton(
                    label: 'Done',
                    onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider() => Divider(color: AppColors.border.withValues(alpha: 0.6), height: 1);
}

class _VerdictHero extends StatelessWidget {
  const _VerdictHero({required this.overall, required this.grade, required this.color});

  final Map<String, dynamic>? overall;
  final String grade;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.2),
            AppColors.surface.withValues(alpha: 0.9),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 32, offset: const Offset(0, 16)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            overall?['label'] as String? ?? grade.toUpperCase(),
            style: outfit(52, FontWeight.w800, color: color),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              overall?['tag'] as String? ?? '',
              style: dmSans(12, FontWeight.w700, color: color),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            overall?['verdict_text'] as String? ?? '',
            style: dmSans(15, FontWeight.w400).copyWith(height: 1.55),
          ),
          const SizedBox(height: 12),
          Text(
            overall?['action'] as String? ?? '',
            style: outfit(15, FontWeight.w600, color: AppColors.text),
          ),
        ],
      ),
    );
  }
}

class _GradeRow extends StatelessWidget {
  const _GradeRow({required this.label, this.data});

  final String label;
  final Map<String, dynamic>? data;

  @override
  Widget build(BuildContext context) {
    final grade = data?['grade'] as String? ?? '—';
    final conf = ((data?['confidence'] as num?) ?? 0) * 100;
    final c = gradeColor(grade);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          SizedBox(width: 64, child: Text(label, style: dmSans(13, FontWeight.w500))),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 8)],
            ),
          ),
          const SizedBox(width: 10),
          Text(grade.toUpperCase(), style: outfit(14, FontWeight.w700, color: c)),
          const Spacer(),
          Text('${conf.toStringAsFixed(0)}%', style: dmSans(12, FontWeight.w600, color: AppColors.muted)),
        ],
      ),
    );
  }
}
