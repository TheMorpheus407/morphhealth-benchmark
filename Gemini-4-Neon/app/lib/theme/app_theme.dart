import 'package:flutter/material.dart';

/// Calm, warm mineral-and-sage Material 3 design tokens (P02).
/// Designed for daily clarity, generous contrast (>= 4.5:1), and zero visual stress.
class MorphColors {
  static const Color primaryLight = Color(0xFF2B6759);
  static const Color primaryDark = Color(0xFF82CBB8);

  static const Color canvasLight = Color(0xFFF6F5F0);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE4E2D8);

  static const Color canvasDark = Color(0xFF121615);
  static const Color cardDark = Color(0xFF1B211F);
  static const Color borderDark = Color(0xFF2D3633);

  // Domain accents (muted, harmonious, non-judgmental)
  static const Color nutritionLight = Color(0xFF2B6759);
  static const Color nutritionDark = Color(0xFF82CBB8);

  static const Color waterLight = Color(0xFF2D6C8E);
  static const Color waterDark = Color(0xFF7FC0E2);

  static const Color caffeineLight = Color(0xFF8C5B28);
  static const Color caffeineDark = Color(0xFFE0B078);

  static const Color cycleLight = Color(0xFFA64A5E);
  static const Color cycleDark = Color(0xFFE598A8);
  static const Color spottingLight = Color(0xFFC97A8B);
  static const Color spottingDark = Color(0xFFD69BA8);

  static const Color weightLight = Color(0xFF475C7A);
  static const Color weightDark = Color(0xFF9CB4D4);

  static const Color symptomLight = Color(0xFF765278);
  static const Color symptomDark = Color(0xFFCBA8CE);

  static Color nutrition(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? nutritionDark
          : nutritionLight;

  static Color water(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? waterDark : waterLight;

  static Color caffeine(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? caffeineDark
          : caffeineLight;

  static Color cycle(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? cycleDark : cycleLight;

  static Color spotting(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? spottingDark
          : spottingLight;

  static Color weight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? weightDark
          : weightLight;

  static Color symptom(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? symptomDark
          : symptomLight;

  static Color cardBorder(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? borderDark
          : borderLight;
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: MorphColors.primaryLight,
      brightness: Brightness.light,
      surface: MorphColors.cardLight,
    ).copyWith(
      primary: MorphColors.primaryLight,
      surfaceContainerLowest: MorphColors.cardLight,
      surfaceContainerLow: const Color(0xFFF9F8F4),
      surfaceContainer: const Color(0xFFF1EFE8),
      outlineVariant: MorphColors.borderLight,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: MorphColors.canvasLight,
      appBarTheme: AppBarTheme(
        backgroundColor: MorphColors.canvasLight,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: MorphColors.cardLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: MorphColors.borderLight, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: MorphColors.cardLight,
        indicatorColor: MorphColors.primaryLight.withValues(alpha: 0.14),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF3F2EC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: MorphColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: MorphColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: MorphColors.primaryLight,
            width: 1.6,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: MorphColors.borderLight),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: MorphColors.primaryLight,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MorphColors.borderLight,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: MorphColors.primaryDark,
      brightness: Brightness.dark,
      surface: MorphColors.cardDark,
    ).copyWith(
      primary: MorphColors.primaryDark,
      surfaceContainerLowest: MorphColors.cardDark,
      surfaceContainerLow: const Color(0xFF1E2523),
      surfaceContainer: const Color(0xFF242C29),
      outlineVariant: MorphColors.borderDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: MorphColors.canvasDark,
      appBarTheme: AppBarTheme(
        backgroundColor: MorphColors.canvasDark,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: MorphColors.cardDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: MorphColors.borderDark, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: MorphColors.cardDark,
        indicatorColor: MorphColors.primaryDark.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF212826),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: MorphColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: MorphColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: MorphColors.primaryDark,
            width: 1.6,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: MorphColors.borderDark),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: MorphColors.primaryDark,
        foregroundColor: const Color(0xFF0E231D),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MorphColors.borderDark,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
