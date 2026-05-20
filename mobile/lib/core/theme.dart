import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette grounded in color psychology for inspection / resale apps:
/// - Slate neutrals: calm, professional, reduces anxiety during assessment
/// - Steel blue: trust, competence, security (common in finance & insurance)
/// - Sage green: positive condition, reassurance ("mint" grade)
/// - Warm bronze: perceived value & approachability (second-hand / resale)
/// - Ochre / dusty red: fair wear & damage without alarm
class AppColors {
  static const bgDeep = Color(0xFF0E1218);
  static const bgMid = Color(0xFF151B24);
  static const surface = Color(0xFF1C2430);
  static const surfaceHigh = Color(0xFF252E3C);
  static const border = Color(0xFF3A4556);
  static const text = Color(0xFFF0F2F5);
  static const textSoft = Color(0xFFB8C0CC);
  static const muted = Color(0xFF7A8699);

  /// Trust / primary UI chrome
  static const primary = Color(0xFF3D6B8C);
  static const primaryLight = Color(0xFF5A8FAF);

  /// Warm CTA — value & action without "discount" red
  static const accent = Color(0xFFC4A77D);
  static const accentDark = Color(0xFF9A7B52);

  /// Condition grades
  static const mint = Color(0xFF5B9A7A);
  static const used = Color(0xFFB8863A);
  static const damaged = Color(0xFFB85C5C);

  static const gradientPrimary = [accentDark, accent];
  static const gradientTrust = [primary, primaryLight];

  // Legacy aliases (avoid breaking scattered refs during migration)
  static const indigo = primary;
  static const cyan = primaryLight;
  static const violet = primaryLight;
}

class AppSpacing {
  static double pageH(double width) => width > 600 ? 28 : 20;

  static double contentWidth(double maxWidth) {
    if (maxWidth <= 0) return 360;
    if (maxWidth > 900) return 520;
    if (maxWidth > 600) return 480;
    return maxWidth;
  }
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bgDeep,
    fontFamily: 'Roboto',
  );

  return base.copyWith(
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      onSurface: AppColors.text,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.text,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: outfit(17, FontWeight.w600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: dmSans(14, FontWeight.w500, color: AppColors.text),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primary.withValues(alpha: 0.25),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => dmSans(
          12,
          FontWeight.w600,
          color: states.contains(WidgetState.selected) ? AppColors.accent : AppColors.muted,
        ),
      ),
    ),
  );
}

TextStyle outfit(double size, FontWeight weight, {Color? color}) {
  try {
    return GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.text,
    );
  } catch (_) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.text,
    );
  }
}

TextStyle dmSans(double size, FontWeight weight, {Color? color}) {
  try {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textSoft,
    );
  } catch (_) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textSoft,
    );
  }
}

Color gradeColor(String? grade) {
  switch (grade) {
    case 'mint':
      return AppColors.mint;
    case 'used':
      return AppColors.used;
    case 'damaged':
      return AppColors.damaged;
    default:
      return AppColors.muted;
  }
}
