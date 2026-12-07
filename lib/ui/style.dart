// Colours, icons and small formatting helpers shared by all screens.
// Palette from the project's design guidelines ("charte graphique").

import 'package:material_ui/material_ui.dart';

import '../config/parameters.dart';

class AppColors {
  AppColors._();
  static const nightBlue = Color(0xFF14365C); // titles, main buttons
  static const turquoise = Color(0xFF1F9E95); // accent, selection
  static const sand = Color(0xFFF6F4EF); // screen background
  static const ink = Color(0xFF1B2533); // body text
  static const alert = Color(0xFFD64545); // errors, destination marker
  static const origin = Color(0xFF2E9E5B); // departure marker (green "A")
  static const warning = Color(0xFFB7791F); // "à vérifier", assumptions
}

Color modeColor(TransportMode mode) => switch (mode) {
      TransportMode.metro => const Color(0xFF2E9E5B),
      TransportMode.tgm => const Color(0xFF1C6FB8),
      TransportMode.bus => const Color(0xFFE07A1F),
      TransportMode.train => const Color(0xFF8A4FBF),
      TransportMode.walk => const Color(0xFF8A94A3),
    };

IconData modeIcon(TransportMode mode) => switch (mode) {
      TransportMode.metro => Icons.tram,
      TransportMode.tgm => Icons.directions_railway,
      TransportMode.bus => Icons.directions_bus,
      TransportMode.train => Icons.train,
      TransportMode.walk => Icons.directions_walk,
    };

/// "≈ 1 h 05" / "≈ 25 min". Always prefixed with ≈: these are estimates.
String formatMinutes(double minutes, {bool approx = true}) {
  final m = minutes.round();
  final text = m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')}' : '$m min';
  return approx ? '≈ $text' : text;
}

String formatMeters(double meters) =>
    meters >= 1000 ? '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km' : '${(meters / 10).round() * 10} m';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.nightBlue,
    primary: AppColors.nightBlue,
    secondary: AppColors.turquoise,
    error: AppColors.alert,
    surface: Colors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.sand,
    appBarTheme: const AppBarTheme(backgroundColor: AppColors.nightBlue, foregroundColor: Colors.white),
    textTheme: Typography.blackMountainView.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    useMaterial3: true,
  );
}
