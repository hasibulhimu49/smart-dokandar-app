import 'package:material_ui/material_ui.dart';

/// Colour tokens from the Dokan Khata design system.
abstract final class AppColors {
  static const primary = Color(0xFF059669);
  static const primaryDark = Color(0xFF047857);
  static const greenBg = Color(0xFFECFDF5);
  static const greenBorder = Color(0xFFA7F3D0);
  static const greenText = Color(0xFF065F46);

  /// Darker than the design's #D97706 so amber figures pass 4.5:1 on white.
  static const amber = Color(0xFFB45309);
  static const amberBg = Color(0xFFFEF3C7);
  static const amberBorder = Color(0xFFFDE68A);
  static const amberText = Color(0xFF92400E);

  static const red = Color(0xFFDC2626);
  static const redBg = Color(0xFFFEE2E2);
  static const redBorder = Color(0xFFFECACA);
  static const redText = Color(0xFF991B1B);

  static const blue = Color(0xFF2563EB);
  static const blueBg = Color(0xFFEFF6FF);
  static const blueBorder = Color(0xFFBFDBFE);

  static const text = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const canvas = Color(0xFFF8FAFC);
  static const section = Color(0xFFF1F5F9);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const fieldBorder = Color(0xFFCBD5E1);
}

/// Semantic colour families used by chips, banners and money figures.
enum Tone {
  green(
    AppColors.primaryDark,
    AppColors.greenBg,
    AppColors.greenBorder,
    AppColors.greenText,
  ),
  amber(
    AppColors.amber,
    AppColors.amberBg,
    AppColors.amberBorder,
    AppColors.amberText,
  ),
  red(AppColors.red, AppColors.redBg, AppColors.redBorder, AppColors.redText),
  blue(AppColors.blue, AppColors.blueBg, AppColors.blueBorder, AppColors.blue),
  grey(AppColors.muted, AppColors.section, AppColors.border, AppColors.muted);

  const Tone(this.color, this.bg, this.border, this.text);
  final Color color;
  final Color bg;
  final Color border;
  final Color text;
}

ThemeData buildTheme() {
  const radius = BorderRadius.all(Radius.circular(12));
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    // The darker brand green: white text on it and green text on white
    // both pass 4.5:1. The lighter green stays for fills and borders.
    primary: AppColors.primaryDark,
    onPrimary: Colors.white,
    secondary: AppColors.amber,
    error: AppColors.red,
    surface: AppColors.card,
    onSurface: AppColors.text,
    outline: AppColors.fieldBorder,
    outlineVariant: AppColors.border,
  );
  OutlineInputBorder border(Color c, [double w = 1.5]) => OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: c, width: w),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'HindSiliguri',
    scaffoldBackgroundColor: AppColors.canvas,
  );
  return base.copyWith(
    // Bengali vowel signs need head-room, so never go below 1.4.
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
      heightFactor: 1.12,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.card,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Color(0x22000000),
      titleSpacing: 4,
      titleTextStyle: TextStyle(
        fontFamily: 'HindSiliguri',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.primaryDark,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(AppColors.fieldBorder),
      enabledBorder: border(AppColors.fieldBorder),
      focusedBorder: border(AppColors.primary, 2),
      errorBorder: border(AppColors.red),
      focusedErrorBorder: border(AppColors.red, 2),
      hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
      errorMaxLines: 2,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.greenBg,
      side: const BorderSide(color: AppColors.border),
      shape: const StadiumBorder(),
      showCheckmark: false,
      labelStyle: const TextStyle(
        fontFamily: 'HindSiliguri',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.greenBg,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 13,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? AppColors.primaryDark
              : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? AppColors.primaryDark
              : AppColors.muted,
        ),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(
        fontFamily: 'HindSiliguri',
        fontSize: 15,
        color: Colors.white,
      ),
    ),
  );
}

/// Shared text styles that are not part of the Material text theme.
abstract final class AppText {
  static const moneyHero = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const money = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const title = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.muted,
  );
  static const muted = TextStyle(fontSize: 13, color: AppColors.muted);
}
