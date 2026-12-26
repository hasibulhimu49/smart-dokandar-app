import 'package:material_ui/material_ui.dart';

/// Colour tokens from the Dokan Khata design system.
abstract final class AppColors {
  static const primary = Color(0xFF087C60);
  static const primaryDark = Color(0xFF006E53);

  /// Darkest brand green: the start of the hero gradient.
  static const primaryDeep = Color(0xFF005949);
  static const greenBg = Color(0xFFDEF4EB);
  static const greenBorder = Color(0xFF9ACEBC);
  static const greenText = Color(0xFF09583E);

  static const amber = Color(0xFFA55214);
  static const amberBg = Color(0xFFFFF0DC);
  static const amberBorder = Color(0xFFF3D9B0);
  static const amberText = Color(0xFF834501);

  static const red = Color(0xFFAA3523);
  static const redBg = Color(0xFFFCE9E5);
  static const redBorder = Color(0xFFF1C4BB);
  static const redText = Color(0xFF872D20);

  static const blue = Color(0xFF365A99);
  static const blueBg = Color(0xFFEAF0FF);
  static const blueBorder = Color(0xFFC9D6F2);

  static const text = Color(0xFF173931);
  static const muted = Color(0xFF536E65);
  static const canvas = Color(0xFFF6F9F7);
  static const section = Color(0xFFE6EEE9);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFDFEAE4);
  static const fieldBorder = Color(0xFFDCE7E1);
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
  const radius = BorderRadius.all(Radius.circular(14));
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
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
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
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 4,
      iconTheme: IconThemeData(color: AppColors.primaryDark),
      actionsIconTheme: IconThemeData(color: AppColors.primaryDark),
      titleTextStyle: TextStyle(
        fontFamily: 'HindSiliguri',
        fontSize: 22,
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
        minimumSize: const Size(64, 54),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.text,
        backgroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.fieldBorder),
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
      hintStyle: const TextStyle(color: Color(0xFF7C938B)),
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
      indicatorColor: const Color(0xFFC3EBD9),
      height: 70,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'HindSiliguri',
          fontSize: 14,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(23)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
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
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const money = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const title = TextStyle(fontSize: 19, fontWeight: FontWeight.w700);
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.muted,
  );
  static const muted = TextStyle(fontSize: 14, color: AppColors.muted);
}
