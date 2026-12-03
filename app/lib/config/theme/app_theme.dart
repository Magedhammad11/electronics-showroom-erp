import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Material 3 themes (light + dark) with the ALMAS palette and Cairo font.
abstract final class AppTheme {
  static ThemeData light({bool useGoogleFonts = true}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.light,
      primary: AppColors.navy,
      onPrimary: const Color(0xFFFFFFFF),
      secondary: AppColors.gold,
      onSecondary: AppColors.navyDark,
      tertiary: AppColors.iceBlue,
      onTertiary: const Color(0xFFFFFFFF),
      error: AppColors.danger,
      surface: const Color(0xFFFFFFFF),
    );
    return _build(scheme, AppColors.lightBackground, useGoogleFonts);
  }

  static ThemeData dark({bool useGoogleFonts = true}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.dark,
      primary: AppColors.goldLight,
      onPrimary: AppColors.navyDark,
      secondary: AppColors.gold,
      onSecondary: AppColors.navyDark,
      tertiary: AppColors.iceBlue,
      onTertiary: AppColors.navyDark,
      error: const Color(0xFFFF8A80),
      surface: AppColors.darkSurface,
    );
    return _build(scheme, AppColors.darkBackground, useGoogleFonts);
  }

  static ThemeData _build(
    ColorScheme scheme,
    Color background,
    bool useGoogleFonts,
  ) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
    );
    final textTheme = useGoogleFonts
        ? GoogleFonts.cairoTextTheme(base.textTheme)
        : base.textTheme;
    final radius = BorderRadius.circular(14);

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.brightness == Brightness.light
            ? AppColors.navy
            : AppColors.navyDark,
        foregroundColor: const Color(0xFFFFFFFF),
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: const Color(0xFFFFFFFF),
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .5)),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: .35),
        border: OutlineInputBorder(borderRadius: radius),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.brightness == Brightness.light
            ? AppColors.navy
            : AppColors.navyDark,
        indicatorColor: AppColors.gold.withValues(alpha: .25),
        selectedIconTheme: const IconThemeData(color: AppColors.goldLight),
        unselectedIconTheme: const IconThemeData(color: Color(0xCCFFFFFF)),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.goldLight,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: const Color(0xCCFFFFFF),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: AppColors.gold.withValues(alpha: .35),
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.navyDark,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .6),
        space: 1,
      ),
    );
  }
}
