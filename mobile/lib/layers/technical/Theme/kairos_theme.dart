import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

const SystemUiOverlayStyle kairosSystemBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
);

const TextStyle kairosFigureStyle = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

ThemeData buildKairosTheme() {
  const colorScheme = ColorScheme.dark(
    primary: KairosColors.primary,
    onPrimary: KairosColors.onPrimary,
    secondary: KairosColors.accent,
    onSecondary: KairosColors.onPrimary,
    error: KairosColors.error,
    onError: KairosColors.onPrimary,
    surface: KairosColors.surface,
    onSurface: KairosColors.text,
    onSurfaceVariant: KairosColors.secondaryText,
    surfaceContainerHighest: KairosColors.surfaceVariant,
    surfaceContainerHigh: KairosColors.surfaceVariant,
    surfaceContainer: KairosColors.surface,
    surfaceContainerLow: KairosColors.surface,
    outline: KairosColors.border,
    outlineVariant: KairosColors.border,
    tertiary: KairosColors.success,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colorScheme, scaffoldBackgroundColor: KairosColors.background);
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: KairosColors.background,
      foregroundColor: KairosColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: KairosColors.text),
    ),
    cardTheme: CardThemeData(
      color: KairosColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: KairosColors.border)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: KairosColors.surfaceVariant,
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: KairosColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10)), borderSide: BorderSide(color: KairosColors.border)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        side: const BorderSide(color: KairosColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: KairosColors.border, space: 1),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: KairosColors.surface, indicatorColor: KairosColors.surfaceVariant),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: KairosColors.surface, showDragHandle: true),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
