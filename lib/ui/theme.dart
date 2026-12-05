// نظام الألوان والخطوط (انظر DESIGN.md).
import 'package:flutter/material.dart';

const kFont = 'IBMPlexSansArabic';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color canvas, card, cardStrong, hairline, ink, inkMuted, accent, accentTint;
  final Color peachTint, peachInk, butterTint, butterInk, danger;
  const AppColors({
    required this.canvas,
    required this.card,
    required this.cardStrong,
    required this.hairline,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentTint,
    required this.peachTint,
    required this.peachInk,
    required this.butterTint,
    required this.butterInk,
    required this.danger,
  });

  static const light = AppColors(
    canvas: Color(0xFFFAF8F3),
    card: Color(0xFFF2EFE7),
    cardStrong: Color(0xFFE7E3D7),
    hairline: Color(0xFFDEDAD0),
    ink: Color(0xFF1F1E1B),
    inkMuted: Color(0xFF66635C),
    accent: Color(0xFF3E7A5A),
    accentTint: Color(0xFFE4EFE7),
    peachTint: Color(0xFFF8E8DC),
    peachInk: Color(0xFF94502C),
    butterTint: Color(0xFFFBF1D4),
    butterInk: Color(0xFF7A5B12),
    danger: Color(0xFFB4483A),
  );

  static const dark = AppColors(
    canvas: Color(0xFF151513),
    card: Color(0xFF1F1E1B),
    cardStrong: Color(0xFF2A2925),
    hairline: Color(0xFF34322E),
    ink: Color(0xFFF2EFE7),
    inkMuted: Color(0xFFA9A59B),
    accent: Color(0xFF86BE9C),
    accentTint: Color(0xFF22332A),
    peachTint: Color(0xFF3A2A20),
    peachInk: Color(0xFFF0B48E),
    butterTint: Color(0xFF3A331C),
    butterInk: Color(0xFFE8CF85),
    danger: Color(0xFFE88A7C),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => t < 0.5 ? this : (other as AppColors? ?? this);
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
  TextTheme get t => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.light ? AppColors.light : AppColors.dark;
  final scheme = ColorScheme(
    brightness: b,
    primary: c.accent,
    onPrimary: b == Brightness.light ? Colors.white : const Color(0xFF10201A),
    secondary: c.accent,
    onSecondary: Colors.white,
    error: c.danger,
    onError: Colors.white,
    surface: c.canvas,
    onSurface: c.ink,
    surfaceContainerLowest: c.canvas,
    surfaceContainerLow: c.card,
    surfaceContainer: c.card,
    surfaceContainerHigh: c.card,
    surfaceContainerHighest: c.cardStrong,
    onSurfaceVariant: c.inkMuted,
    outline: c.hairline,
    outlineVariant: c.hairline,
    primaryContainer: c.accentTint,
    onPrimaryContainer: c.accent,
    secondaryContainer: c.accentTint,
    onSecondaryContainer: c.accent,
  );
  TextStyle s(double size, FontWeight w, {Color? color, double h = 1.4}) =>
      TextStyle(fontFamily: kFont, fontSize: size, fontWeight: w, color: color ?? c.ink, height: h);
  final text = TextTheme(
    displaySmall: s(34, FontWeight.w600, h: 1.15),
    headlineSmall: s(24, FontWeight.w600, h: 1.25),
    titleLarge: s(20, FontWeight.w600),
    titleMedium: s(17, FontWeight.w600),
    titleSmall: s(15, FontWeight.w600),
    bodyLarge: s(16, FontWeight.w400, h: 1.55),
    bodyMedium: s(15, FontWeight.w400, h: 1.55),
    bodySmall: s(12.5, FontWeight.w500, color: c.inkMuted, h: 1.45),
    labelLarge: s(15, FontWeight.w600),
    labelMedium: s(13, FontWeight.w500),
    labelSmall: s(12, FontWeight.w500, color: c.inkMuted),
  );
  final shape14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    fontFamily: kFont,
    textTheme: text,
    scaffoldBackgroundColor: c.canvas,
    extensions: [c],
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: c.hairline, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: c.hairline)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape14,
        textStyle: text.labelLarge,
        backgroundColor: c.accent,
        foregroundColor: scheme.onPrimary,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: shape14,
        backgroundColor: c.cardStrong,
        foregroundColor: c.ink,
        side: BorderSide(color: c.hairline),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.accent, textStyle: text.labelLarge, shape: shape14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.cardStrong,
      selectedColor: c.accentTint,
      side: BorderSide(color: c.hairline),
      shape: const StadiumBorder(),
      labelStyle: text.labelMedium,
      secondaryLabelStyle: text.labelMedium?.copyWith(color: c.accent),
      checkmarkColor: c.accent,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(BorderSide(color: c.hairline)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accentTint : c.card),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : c.ink),
        textStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.canvas,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: text.bodySmall,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.hairline)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.hairline)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.accent, width: 1.5)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.canvas,
      indicatorColor: c.accentTint,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => text.labelSmall?.copyWith(
            color: s.contains(WidgetState.selected) ? c.accent : c.inkMuted,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          )),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.accent : c.inkMuted, size: 24)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.canvas,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: text.titleMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: c.canvas, dragHandleColor: c.hairline),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: c.canvas),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent, linearTrackColor: c.cardStrong),
    listTileTheme: ListTileThemeData(iconColor: c.inkMuted, titleTextStyle: text.bodyMedium, subtitleTextStyle: text.bodySmall),
  );
}
