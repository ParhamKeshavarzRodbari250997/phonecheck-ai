import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme.dart';

/// Prominent in-app disclosure before camera use (Google Play User Data policy).
Future<bool> ensureCameraConsent(BuildContext context) async {
  final status = await Permission.camera.status;
  if (status.isGranted) return true;

  if (!context.mounted) return false;

  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Camera access', style: outfit(18, FontWeight.w700)),
      content: Text(
        'PhoneCheck AI uses your camera only to photograph smartphones you are '
        'inspecting during a scan. Photos are sent to our servers for alignment '
        'checks and condition analysis. We do not access your photo gallery.',
        style: dmSans(14, FontWeight.w400).copyWith(height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text('Not now', style: dmSans(14, FontWeight.w600, color: AppColors.muted)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Continue'),
        ),
      ],
    ),
  );

  if (accepted != true) return false;

  final result = await Permission.camera.request();
  if (result.isGranted) return true;

  if (!context.mounted) return false;

  if (result.isPermanentlyDenied) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Camera blocked', style: outfit(18, FontWeight.w700)),
        content: Text(
          'Enable camera permission in system settings to capture scan photos.',
          style: dmSans(14, FontWeight.w400),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              openAppSettings();
              Navigator.of(ctx).pop();
            },
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
  }

  return false;
}
