import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

const brandColor = Color(0xFF4E7DF0);
const accentColor = Color(0xFF1FC7A6);
const dangerColor = Color(0xFFE05858);
const warningColor = Color(0xFFE7A23A);

const bgColor = Color(0xFFF2F4F8);
const cardColor = Color(0xFFFFFFFF);
const cardBorderColor = Color(0xFFE6E9F0);
const textPrimary = Color(0xFF1C1E22);
const textSecondary = Color(0xFF7A8494);
const textTertiary = Color(0xFFA2AAB8);
const softBlue = Color(0xFFEAF0FE);
const softGreen = Color(0xFFE8F8F3);
const softGray = Color(0xFFE9ECF1);

const appSystemUiOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: bgColor,
  systemNavigationBarDividerColor: bgColor,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarContrastEnforced: false,
);

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: brandColor,
        brightness: Brightness.light,
      ).copyWith(
        surface: cardColor,
        surfaceContainer: const Color(0xFFF7F8FB),
        surfaceContainerHigh: const Color(0xFFEFF2F7),
        primary: brandColor,
        secondary: accentColor,
        error: dangerColor,
        onSurface: textPrimary,
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: Brightness.light,
    scaffoldBackgroundColor: bgColor,
    splashFactory: InkSparkle.splashFactory,
  );
  final text = base.textTheme.copyWith(
    displaySmall: base.textTheme.displaySmall?.copyWith(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.0,
      color: textPrimary,
    ),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.7,
      color: textPrimary,
    ),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: textPrimary,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      color: textPrimary,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: textPrimary,
    ),
    titleSmall: base.textTheme.titleSmall?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: textPrimary,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(
      fontSize: 17,
      height: 1.55,
      color: textPrimary,
    ),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(
      fontSize: 15.5,
      height: 1.5,
      color: textPrimary,
    ),
    bodySmall: base.textTheme.bodySmall?.copyWith(
      fontSize: 14,
      height: 1.4,
      color: textSecondary,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 14),
  );
  return base.copyWith(
    scaffoldBackgroundColor: bgColor,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: bgColor,
      foregroundColor: textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: appSystemUiOverlayStyle,
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: cardColor,
      indicatorColor: softBlue,
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: cardBorderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: brandColor, width: 1.6),
      ),
      labelStyle: const TextStyle(fontSize: 16, color: textSecondary),
      hintStyle: const TextStyle(color: textTertiary, fontSize: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: textPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFDDE1E8),
        disabledForegroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        backgroundColor: cardColor,
        foregroundColor: textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: const BorderSide(color: cardBorderColor),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: brandColor,
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      showCloseIcon: true,
      backgroundColor: const Color(0xFF23262C),
      contentTextStyle: const TextStyle(fontSize: 15.5, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: const DividerThemeData(color: cardBorderColor, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? accentColor
            : const Color(0xFFD8DDE5),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: brandColor),
  );
}
