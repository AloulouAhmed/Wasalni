// Basic geographic helpers (pure Dart).

import 'dart:math' as math;

import '../config/parameters.dart';

/// A position on Earth (WGS84 degrees).
class GeoPoint {
  const GeoPoint(this.lat, this.lon);

  final double lat;
  final double lon;

  @override
  String toString() => '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(lat, lon);
}

/// Rough rectangle around Grand Tunis (governorates of Tunis, Ariana,
/// Ben Arous, Manouba). Points outside are refused.
class GrandTunisArea {
  GrandTunisArea._();
  static const double south = 36.55;
  static const double north = 37.10;
  static const double west = 9.80;
  static const double east = 10.45;

  static bool contains(GeoPoint p) => p.lat >= south && p.lat <= north && p.lon >= west && p.lon <= east;
}

const double _earthRadiusMeters = 6371000;

/// Straight-line ("as the crow flies") distance in metres (haversine formula).
double distanceMeters(GeoPoint a, GeoPoint b) {
  const toRad = math.pi / 180;
  final dLat = (b.lat - a.lat) * toRad;
  final dLon = (b.lon - a.lon) * toRad;
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(a.lat * toRad) * math.cos(b.lat * toRad) * math.pow(math.sin(dLon / 2), 2);
  return 2 * _earthRadiusMeters * math.asin(math.sqrt(h));
}

/// Estimated walking distance (metres): straight line × detour factor (P1).
double walkingMeters(double straightLineMeters) => straightLineMeters * RoutingParameters.walkDetourFactor;

/// Estimated walking time (minutes) for a straight-line distance (P1).
double walkingMinutes(double straightLineMeters) =>
    walkingMeters(straightLineMeters) / (RoutingParameters.walkKmPerHour * 1000 / 60);
