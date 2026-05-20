import 'package:flutter/material.dart';

import '../core/theme.dart';

class StyledDropdown extends StatelessWidget {
  const StyledDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  final String? value;
  final List<String> items;
  final ValueChanged<String?>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppColors.surfaceHigh.withValues(alpha: 0.6),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: hint != null ? Text(hint!, style: dmSans(15, FontWeight.w500)) : null,
          dropdownColor: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(14),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.muted),
          style: dmSans(15, FontWeight.w600, color: AppColors.text),
          items: items
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Text(e, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class ScanModeTile extends StatelessWidget {
  const ScanModeTile({
    super.key,
    required this.id,
    required this.name,
    required this.photos,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String id;
  final String name;
  final int photos;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  IconData get _icon {
    switch (id) {
      case 'quick_check':
        return Icons.bolt_rounded;
      case 'accurate':
        return Icons.center_focus_strong_rounded;
      default:
        return Icons.layers_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: compact ? 140 : null,
        padding: EdgeInsets.all(compact ? 14 : 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.3),
                    AppColors.primaryLight.withValues(alpha: 0.12),
                  ],
                )
              : null,
          color: selected ? null : AppColors.surfaceHigh.withValues(alpha: 0.5),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(_icon, color: selected ? AppColors.accent : AppColors.muted, size: 22),
                const Spacer(),
                if (selected)
                  Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: AppColors.gradientPrimary),
                    ),
                    child: const Icon(Icons.check, size: 12, color: Colors.white),
                  ),
              ],
            ),
            SizedBox(height: compact ? 10 : 12),
            Text(name, style: outfit(compact ? 15 : 16, FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              '$photos photos',
              style: dmSans(12, FontWeight.w500, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class ConnectionPill extends StatelessWidget {
  const ConnectionPill({super.key, required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: (connected ? AppColors.mint : AppColors.damaged).withValues(alpha: 0.12),
        border: Border.all(
          color: (connected ? AppColors.mint : AppColors.damaged).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: connected ? AppColors.mint : AppColors.damaged,
              boxShadow: [
                BoxShadow(
                  color: (connected ? AppColors.mint : AppColors.damaged).withValues(alpha: 0.8),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            connected ? 'AI engine online' : 'Cannot reach server',
            style: dmSans(12, FontWeight.w600,
                color: connected ? AppColors.mint : AppColors.damaged),
          ),
        ],
      ),
    );
  }
}
