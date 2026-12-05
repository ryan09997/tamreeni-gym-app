// نظام الألوان والخطوط (انظر DESIGN.md).
import 'package:flutter/material.dart';

const kFont = 'IBMPlexSansArabic';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color canvas, card, cardStrong, hairline, ink, inkMuted, accent, accentTint;
  final Color peachTint, peachInk, butterTint, butterInk, danger;
  // ألوان الحلقات (على طريقة Apple Fitness)
  final Color ringMove, ringExercise, ringStand;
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
    required this.ringMove,
    required this.ringExercise,
    required this.ringStand,
  });

  // فاتح: خلفية رمادية فاتحة وبطاقات بيضاء بلا حدود، وأزرق Apple للأفعال.
  static const light = AppColors(
    canvas: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    cardStrong: Color(0xFFE9E9EE),
    hairline: Color(0xFFDCDCE1),
    ink: Color(0xFF1D1D1F),
    inkMuted: Color(0xFF6E6E73),
    accent: Color(0xFF0066CC),
    accentTint: Color(0xFFE5F0FB),
    peachTint: Color(0xFFFFEFE3),
    peachInk: Color(0xFFB34700),
    butterTint: Color(0xFFFFF6DA),
    butterInk: Color(0xFF7D5800),
    danger: Color(0xFFD70015),
    ringMove: Color(0xFFFA114F),
    ringExercise: Color(0xFF4CC417),
    ringStand: Color(0xFF00A7D8),
  );

  // داكن: أسود حقيقي وبطاقات رمادية داكنة.
  static const dark = AppColors(
    canvas: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    cardStrong: Color(0xFF2C2C2E),
    hairline: Color(0xFF38383A),
    ink: Color(0xFFF5F5F7),
    inkMuted: Color(0xFF98989D),
    accent: Color(0xFF2997FF),
    accentTint: Color(0xFF0B2A4A),
    peachTint: Color(0xFF3A2414),
    peachInk: Color(0xFFFFB37A),
    butterTint: Color(0xFF352C0E),
    butterInk: Color(0xFFFFD666),
    danger: Color(0xFFFF6961),
    ringMove: Color(0xFFFA114F),
    ringExercise: Color(0xFFA6FF00),
    ringStand: Color(0xFF00F0FF),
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

/// تمرير مرن (يرتد عند الأطراف) في كل المنصات، مثل iOS.
class SmoothScroll extends MaterialScrollBehavior {
  const SmoothScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.light ? AppColors.light : AppColors.dark;
  final scheme = ColorScheme(
    brightness: b,
    primary: c.accent,
    onPrimary: Colors.white,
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
    displayMedium: s(44, FontWeight.w700, h: 1.1),
    displaySmall: s(36, FontWeight.w700, h: 1.15),
    headlineMedium: s(30, FontWeight.w700, h: 1.2),
    headlineSmall: s(24, FontWeight.w700, h: 1.25),
    titleLarge: s(21, FontWeight.w600),
    titleMedium: s(18, FontWeight.w600),
    titleSmall: s(16, FontWeight.w600),
    bodyLarge: s(17, FontWeight.w400, h: 1.55),
    bodyMedium: s(16, FontWeight.w400, h: 1.55),
    bodySmall: s(13.5, FontWeight.w500, color: c.inkMuted, h: 1.45),
    labelLarge: s(17, FontWeight.w600),
    labelMedium: s(14, FontWeight.w500),
    labelSmall: s(12.5, FontWeight.w500, color: c.inkMuted),
  );
  final onInk = b == Brightness.dark ? Colors.black : Colors.white;
  const pill = StadiumBorder();
  const cupertino = CupertinoPageTransitionsBuilder();
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    fontFamily: kFont,
    textTheme: text,
    scaffoldBackgroundColor: c.canvas,
    extensions: [c],
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.ink.withValues(alpha: 0.05),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: cupertino,
      TargetPlatform.iOS: cupertino,
      TargetPlatform.windows: cupertino,
      TargetPlatform.macOS: cupertino,
      TargetPlatform.linux: cupertino,
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: c.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleMedium,
      iconTheme: IconThemeData(color: c.accent, size: 26),
    ),
    dividerTheme: DividerThemeData(color: c.hairline, thickness: 0.6, space: 1),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(56, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: pill,
        elevation: 0,
        textStyle: text.labelLarge,
        backgroundColor: c.accent,
        foregroundColor: scheme.onPrimary,
        iconSize: 22,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(56, 56),
        shape: pill,
        elevation: 0,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(52, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: pill,
        backgroundColor: c.cardStrong,
        foregroundColor: c.ink,
        side: BorderSide.none,
        textStyle: text.labelLarge,
        iconSize: 22,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accent,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w500),
        minimumSize: const Size(48, 48),
        shape: pill,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48), iconSize: 24),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.accent,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      highlightElevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      extendedTextStyle: text.labelLarge,
      shape: pill,
      extendedSizeConstraints: const BoxConstraints.tightFor(height: 56),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.cardStrong,
      selectedColor: c.accent,
      disabledColor: c.cardStrong,
      side: BorderSide.none,
      shape: pill,
      showCheckmark: false,
      // لون النص يتبع حالة الاختيار: أبيض على الأزرق، وعادي على الرمادي.
      labelStyle: text.labelMedium?.copyWith(
        fontSize: 15,
        color: WidgetStateColor.resolveWith((st) => st.contains(WidgetState.selected) ? Colors.white : c.ink),
      ),
      secondaryLabelStyle: text.labelMedium?.copyWith(fontSize: 15, color: Colors.white),
      checkmarkColor: Colors.white,
      iconTheme: IconThemeData(color: c.accent, size: 18),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.card : c.cardStrong),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ink : c.inkMuted),
        textStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.cardStrong,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: text.bodyMedium?.copyWith(color: c.inkMuted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.accent, width: 2)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.card.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: 0,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => text.labelSmall?.copyWith(
            fontSize: 12,
            color: s.contains(WidgetState.selected) ? c.accent : c.inkMuted,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          )),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.accent : c.inkMuted, size: 28)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.titleLarge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.canvas,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: c.inkMuted.withValues(alpha: 0.4),
      dragHandleSize: const Size(40, 5),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      showDragHandle: true,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: text.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: onInk),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFF34C759) : c.inkMuted.withValues(alpha: 0.32)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent, linearTrackColor: c.cardStrong),
    listTileTheme: ListTileThemeData(
      iconColor: c.accent,
      titleTextStyle: text.bodyLarge,
      subtitleTextStyle: text.bodySmall,
      minVerticalPadding: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    ),
    expansionTileTheme: const ExpansionTileThemeData(shape: RoundedRectangleBorder(), collapsedShape: RoundedRectangleBorder()),
  );
}
