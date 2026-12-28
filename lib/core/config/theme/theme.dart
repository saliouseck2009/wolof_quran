import "package:flutter/material.dart";

import "../../layout/breakpoints.dart";
import "app_color.dart";
import "ramadan_color.dart";
import "readable_inks.dart";
import "seasonal_theme.dart";

/// Builds the app themes. Out of season it is the standard teal and gold
/// look; a [season] swaps the palette and adds its [SeasonalDecor], the
/// component styles stay the same.
class MaterialTheme {
  final SeasonalTheme season;

  const MaterialTheme({this.season = SeasonalTheme.none});

  static final ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColor.primary,
    onPrimary: AppColor.onPrimary,
    primaryContainer: AppColor.primaryContainer,
    onPrimaryContainer: AppColor.onPrimaryContainer,
    secondary: AppColor.secondary,
    onSecondary: AppColor.onSecondary,
    secondaryContainer: AppColor.secondaryContainer,
    onSecondaryContainer: AppColor.onSecondaryContainer,
    tertiary: AppColor.tertiary,
    onTertiary: AppColor.onTertiary,
    tertiaryContainer: AppColor.tertiaryContainer,
    onTertiaryContainer: AppColor.onTertiaryContainer,
    error: AppColor.error,
    onError: AppColor.onError,
    errorContainer: AppColor.errorContainer,
    onErrorContainer: AppColor.onErrorContainer,
    surface: AppColor.surfaceLight,
    onSurface: AppColor.onSurfaceLight,
    surfaceContainerLowest: AppColor.surfaceLight, // Base
    surfaceContainerLow: AppColor.surfaceContainerLight.withValues(alpha: 0.5),
    surfaceContainer: AppColor.surfaceContainerLight,
    surfaceContainerHigh: AppColor.surfaceContainerLight,
    surfaceContainerHighest: AppColor.surfaceContainerHighestLight,
    outline: AppColor.outlineLight,
    outlineVariant: AppColor.outlineVariantLight,
  );

  static final ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColor.primary,
    onPrimary: AppColor.onPrimary,
    primaryContainer: AppColor.primaryContainer,
    onPrimaryContainer: AppColor.onPrimaryContainer,
    secondary: AppColor.secondary,
    onSecondary: AppColor.onSecondary,
    secondaryContainer: AppColor.secondaryContainer,
    onSecondaryContainer: AppColor.onSecondaryContainer,
    tertiary: AppColor.tertiary,
    onTertiary: AppColor.onTertiary,
    tertiaryContainer: AppColor.tertiaryContainer,
    onTertiaryContainer: AppColor.onTertiaryContainer,
    error: AppColor.error,
    onError: AppColor.onError,
    errorContainer: AppColor.errorContainer,
    onErrorContainer: AppColor.onErrorContainer,
    surface: AppColor.surfaceDark,
    onSurface: AppColor.onSurfaceDark,
    surfaceContainerLowest: AppColor.surfaceDark,
    surfaceContainerLow: AppColor.surfaceContainerLowDark,
    surfaceContainer: AppColor.surfaceContainerDark,
    surfaceContainerHigh: AppColor.surfaceContainerHighDark,
    surfaceContainerHighest: AppColor.surfaceContainerHighestDark,
    outline: AppColor.outlineDark,
    outlineVariant: AppColor.outlineVariantDark,
  );

  static final ColorScheme _ramadanLightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: RamadanColor.primary,
    onPrimary: RamadanColor.onPrimary,
    primaryContainer: RamadanColor.primaryContainer,
    onPrimaryContainer: RamadanColor.onPrimaryContainer,
    secondary: RamadanColor.secondary,
    onSecondary: RamadanColor.onSecondary,
    secondaryContainer: RamadanColor.secondaryContainer,
    onSecondaryContainer: RamadanColor.onSecondaryContainer,
    tertiary: RamadanColor.tertiary,
    onTertiary: RamadanColor.onTertiary,
    tertiaryContainer: RamadanColor.tertiaryContainer,
    onTertiaryContainer: RamadanColor.onTertiaryContainer,
    error: AppColor.error,
    onError: AppColor.onError,
    errorContainer: AppColor.errorContainer,
    onErrorContainer: AppColor.onErrorContainer,
    surface: RamadanColor.surfaceLight,
    onSurface: RamadanColor.onSurfaceLight,
    surfaceContainerLowest: RamadanColor.surfaceLight,
    surfaceContainerLow: RamadanColor.surfaceContainerLight.withValues(
      alpha: 0.5,
    ),
    surfaceContainer: RamadanColor.surfaceContainerLight,
    surfaceContainerHigh: RamadanColor.surfaceContainerLight,
    surfaceContainerHighest: RamadanColor.surfaceContainerHighestLight,
    outline: RamadanColor.outlineLight,
    outlineVariant: RamadanColor.outlineVariantLight,
  );

  static final ColorScheme _ramadanDarkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: RamadanColor.primaryDark,
    onPrimary: RamadanColor.onPrimary,
    primaryContainer: RamadanColor.primaryContainer,
    onPrimaryContainer: RamadanColor.onPrimaryContainer,
    secondary: RamadanColor.secondaryDark,
    onSecondary: RamadanColor.onSecondary,
    secondaryContainer: RamadanColor.secondaryContainer,
    onSecondaryContainer: RamadanColor.onSecondaryContainer,
    tertiary: RamadanColor.tertiaryDark,
    onTertiary: RamadanColor.onTertiaryDark,
    tertiaryContainer: RamadanColor.tertiaryContainer,
    onTertiaryContainer: RamadanColor.onTertiaryContainer,
    error: AppColor.error,
    onError: AppColor.onError,
    errorContainer: AppColor.errorContainer,
    onErrorContainer: AppColor.onErrorContainer,
    surface: RamadanColor.surfaceDark,
    onSurface: RamadanColor.onSurfaceDark,
    surfaceContainerLowest: RamadanColor.surfaceDark,
    surfaceContainerLow: RamadanColor.surfaceContainerLowDark,
    surfaceContainer: RamadanColor.surfaceContainerDark,
    surfaceContainerHigh: RamadanColor.surfaceContainerHighDark,
    surfaceContainerHighest: RamadanColor.surfaceContainerHighestDark,
    outline: RamadanColor.outlineDark,
    outlineVariant: RamadanColor.outlineVariantDark,
  );

  static const SeasonalDecor _ramadanDecor = SeasonalDecor(
    season: SeasonalTheme.ramadan,
    skyStart: RamadanColor.skyStart,
    skyEnd: RamadanColor.skyEnd,
    ornament: RamadanColor.ornament,
    glow: RamadanColor.glow,
    onSky: RamadanColor.onSky,
  );

  ThemeData light() => switch (season) {
    SeasonalTheme.none => _theme(_lightScheme),
    SeasonalTheme.ramadan => _theme(_ramadanLightScheme, _ramadanDecor),
  };

  ThemeData dark() => switch (season) {
    SeasonalTheme.none => _theme(_darkScheme),
    SeasonalTheme.ramadan => _theme(_ramadanDarkScheme, _ramadanDecor),
  };

  static ThemeData _theme(ColorScheme colorScheme, [SeasonalDecor? decor]) {
    final baseTextTheme = ThemeData(
      brightness: colorScheme.brightness,
      useMaterial3: true,
    ).textTheme;

    final textTheme = baseTextTheme
        .apply(
          fontFamily: "Poppins",
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        )
        .copyWith(
          displayLarge: baseTextTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
          displayMedium: baseTextTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
          displaySmall: baseTextTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          headlineLarge: baseTextTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: baseTextTheme.bodyLarge?.copyWith(height: 1.6),
          bodyMedium: baseTextTheme.bodyMedium?.copyWith(height: 1.6),
          bodySmall: baseTextTheme.bodySmall?.copyWith(height: 1.5),
        );

    final iconColor = colorScheme.onSurfaceVariant;

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      extensions: [?decor],
      fontFamily: "Poppins",
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        // No systemOverlayStyle: most bars are green, some are light, and each
        // one picks the status bar icons that read on its own color.
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerHighest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primaryInk,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          side: BorderSide(color: colorScheme.outline, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primaryInk,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primaryInk, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.errorInk, width: 1.5),
        ),
        labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHighest,
        labelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSecondary,
        ),
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        iconColor: iconColor,
        textColor: colorScheme.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tileColor: Colors.transparent,
        selectedTileColor: colorScheme.primaryContainer.withValues(alpha: 0.5),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outline.withValues(alpha: 0.2),
        thickness: 1,
        space: 32,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        modalBackgroundColor: colorScheme.surface,
        dragHandleColor: colorScheme.quietInk.withValues(alpha: 0.6),
        // On a tablet a sheet stays a centred column, not a full-width band.
        constraints: const BoxConstraints(maxWidth: ContentWidths.sheet),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: iconColor,
          backgroundColor: Colors.transparent,
          highlightColor: colorScheme.primary.withValues(alpha: 0.1),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.quietInk;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
        checkColor: WidgetStateProperty.all(colorScheme.onPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: colorScheme.outline, width: 1.5),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.outline;
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: colorScheme.primaryInk.withValues(
            alpha: 0.15,
          ),
          selectedForegroundColor: colorScheme.primaryInk,
          foregroundColor: colorScheme.onSurface,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colorScheme.primaryInk,
        selectionColor: colorScheme.primaryInk.withValues(alpha: 0.3),
        selectionHandleColor: colorScheme.primaryInk,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primaryInk,
        circularTrackColor: colorScheme.primaryInk.withValues(alpha: 0.15),
        linearTrackColor: colorScheme.primaryInk.withValues(alpha: 0.15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            );
          }
          return textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colorScheme.onPrimaryContainer);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant);
        }),
      ),
    );
  }
}
