// Design system of Wasalni: colours, spacing, radii, typography and the
// Material 3 theme. Every screen takes its look from here (docs/DESIGN.md).

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/parameters.dart';

/// Brand and semantic colours.
class AppColors {
  AppColors._();
  static const nightBlue = Color(0xFF14365C); // brand, primary actions
  static const nightBlueDark = Color(0xFF0C2440);
  static const turquoise = Color(0xFF1F9E95); // accent, recommended, "good"
  static const background = Color(0xFFF3F5F8); // screen background (cool grey)
  static const surface = Colors.white; // cards, sheets
  static const surfaceMuted = Color(0xFFEDF0F4); // fields, inner containers
  static const outline = Color(0xFFDDE2E8); // hairlines
  static const ink = Color(0xFF15202E); // main text
  static const inkMuted = Color(0xFF5C6878); // secondary text
  static const inkFaint = Color(0xFF8B95A3); // hints, captions
  static const alert = Color(0xFFD64545); // errors, arrival marker
  static const origin = Color(0xFF2E9E5B); // departure marker
  static const warning = Color(0xFFB7791F); // assumptions, "à vérifier"
  static const warningBg = Color(0xFFFFF5E0);
  static const infoBg = Color(0xFFE6F4F3);
  static const onIndicator = Color(0xFF0B4A45); // icon in selected nav item

  // Kept for compatibility with existing code.
  static const sand = background;
}

/// Spacing scale (multiples of 4) and corner radii.
class Space {
  Space._();
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 20.0, xxl = 24.0;
}

class Radii {
  Radii._();
  static const s = 10.0, m = 14.0, l = 20.0, xl = 28.0;
}

/// Standard soft shadow for floating elements over the map.
const floatingShadow = [
  BoxShadow(color: Color(0x1F0C2440), blurRadius: 24, offset: Offset(0, 8)),
  BoxShadow(color: Color(0x0F0C2440), blurRadius: 4, offset: Offset(0, 1)),
];

Color modeColor(TransportMode mode) => switch (mode) {
  TransportMode.metro => const Color(0xFF2E9E5B),
  TransportMode.tgm => const Color(0xFF1C6FB8),
  TransportMode.bus => const Color(0xFFE07A1F),
  TransportMode.train => const Color(0xFF8A4FBF),
  TransportMode.walk => const Color(0xFF8A94A3),
};

IconData modeIcon(TransportMode mode) => switch (mode) {
  TransportMode.metro => Icons.tram_rounded,
  TransportMode.tgm => Icons.directions_railway_filled_rounded,
  TransportMode.bus => Icons.directions_bus_rounded,
  TransportMode.train => Icons.train_rounded,
  TransportMode.walk => Icons.directions_walk_rounded,
};

/// "≈ 1 h 05" / "≈ 25 min". Always prefixed with ≈: these are estimates.
String formatMinutes(double minutes, {bool approx = true}) {
  final m = minutes.round();
  final text = m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')}' : '$m min';
  return approx ? '≈ $text' : text;
}

String formatMeters(double meters) => meters >= 1000
    ? '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'
    : '${(meters / 10).round() * 10} m';

String formatClock(int minutesAfterMidnight) {
  final h = (minutesAfterMidnight ~/ 60) % 24, m = minutesAfterMidnight % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// Status bar with dark icons, used on light screens and over the map.
const lightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.nightBlue,
    primary: AppColors.nightBlue,
    onPrimary: Colors.white,
    secondary: AppColors.turquoise,
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFD5EFEC),
    onSecondaryContainer: const Color(0xFF0B4A45),
    error: AppColors.alert,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkMuted,
    outline: AppColors.outline,
    outlineVariant: AppColors.outline,
    surfaceContainerHighest: AppColors.surfaceMuted,
  );

  // Typography: Roboto (system font, no download), tighter titles, clear scale.
  final base = Typography.blackMountainView;
  final text = base
      .copyWith(
        headlineMedium: base.headlineMedium!.copyWith(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        headlineSmall: base.headlineSmall!.copyWith(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
        titleLarge: base.titleLarge!.copyWith(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: base.titleMedium!.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
        titleSmall: base.titleSmall!.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
        bodyLarge: base.bodyLarge!.copyWith(fontSize: 16, height: 1.35),
        bodyMedium: base.bodyMedium!.copyWith(fontSize: 14, height: 1.4),
        bodySmall: base.bodySmall!.copyWith(fontSize: 12.5, height: 1.4, color: AppColors.inkMuted),
        labelLarge: base.labelLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
        labelMedium: base.labelMedium!.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
        labelSmall: base.labelSmall!.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.2),
      )
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.m));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: lightStatusBar,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.l),
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 52), shape: rounded, textStyle: text.labelLarge),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: rounded,
        side: const BorderSide(color: AppColors.outline),
        foregroundColor: AppColors.ink,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: text.labelLarge)),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.comfortable,
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.outline)),
        textStyle: WidgetStatePropertyAll(text.labelMedium),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.nightBlue : AppColors.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.ink,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.inkMuted,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: const Color(0xFFD5EFEC),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => text.labelSmall!.copyWith(
          color: s.contains(WidgetState.selected) ? AppColors.ink : AppColors.inkMuted,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.onIndicator : AppColors.inkMuted),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: Space.l),
      iconColor: AppColors.inkMuted,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.outline, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      shape: rounded,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.turquoise),
  );
}
