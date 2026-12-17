import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Rakamlar sayaç artarken titremesin diye sabit genişlikli (tokens.md §3).
const tabularFigures = [FontFeature.tabularFigures()];

/// Material 3 teması; açık/koyu yalnız şema ve besin renklerinde ayrışır.
ThemeData buildTheme(Brightness brightness) {
  final cs = brightness == Brightness.light ? lightScheme : darkScheme;
  final br = brightness == Brightness.light
      ? BesinRenkleri.light
      : BesinRenkleri.dark;

  final base = Typography.material2021().black.apply(
        fontFamily: 'Roboto',
        bodyColor: cs.onSurface,
        displayColor: cs.onSurface,
      );
  final textTheme = base.copyWith(
    displaySmall: base.displaySmall!.copyWith(
      fontSize: 40,
      height: 44 / 40,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      fontFeatures: tabularFigures,
    ),
    headlineSmall: base.headlineSmall!.copyWith(
        fontSize: 24, height: 32 / 24, fontWeight: FontWeight.w500),
    titleLarge: base.titleLarge!.copyWith(
        fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w500),
    titleMedium: base.titleMedium!.copyWith(
        fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w500),
    titleSmall: base.titleSmall!.copyWith(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        fontFeatures: tabularFigures),
    labelMedium: base.labelMedium!.copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        fontFeatures: tabularFigures),
    // Tasarım kuralı: 12 dp altında metin yok.
    labelSmall: base.labelSmall!.copyWith(
        fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: cs,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: cs.surface,
    textTheme: textTheme,
    extensions: [br],
    appBarTheme: AppBarTheme(
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: cs.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cs.surfaceContainer,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      indicatorColor: cs.secondaryContainer,
      // Seçili sekme etiketi kalın (maket): renk tek başına ayrım olmasın.
      labelTextStyle: WidgetStateProperty.resolveWith((states) =>
          textTheme.labelSmall!.copyWith(
            color: cs.onSurface,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          )),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: cs.primaryContainer,
      foregroundColor: cs.onPrimaryContainer,
      elevation: 3,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: cs.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cs.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: cs.inverseSurface,
      contentTextStyle:
          textTheme.bodyMedium!.copyWith(color: cs.onInverseSurface),
      actionTextColor: cs.inversePrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: cs.outline),
      selectedColor: cs.secondaryContainer,
      labelStyle: textTheme.labelLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerHigh,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cs.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cs.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cs.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cs.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: cs.error, width: 2),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? cs.secondaryContainer : null),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? cs.onSecondaryContainer
                : cs.onSurface),
      ),
    ),
  );
}
