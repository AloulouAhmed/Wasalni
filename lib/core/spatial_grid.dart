// Spatial grid index: finds the items near a point quickly.
//
// The map is cut into square cells (~500 m). Each item is stored in the cell
// that contains it. To find items within R metres of a point we only look at
// the cells overlapping the circle, instead of checking every item.

import 'dart:math' as math;

import 'geo.dart';

/// One search result: the item index and its straight-line distance.
class NearbyItem {
  const NearbyItem(this.index, this.distanceMeters);
  final int index;
  final double distanceMeters;
}

class SpatialGrid {
  /// Builds the index for [points] (item i is at points[i]).
  SpatialGrid(this.points, {this.cellDegrees = 0.005}) {
    for (var i = 0; i < points.length; i++) {
      _cells.putIfAbsent(_key(_cellLat(points[i].lat), _cellLon(points[i].lon)), () => []).add(i);
    }
  }

  final List<GeoPoint> points;

  /// Cell size in degrees (0.005° ≈ 550 m north-south, ≈ 450 m east-west here).
  final double cellDegrees;

  final Map<int, List<int>> _cells = {};

  int _cellLat(double lat) => (lat / cellDegrees).floor();
  int _cellLon(double lon) => (lon / cellDegrees).floor();
  int _key(int row, int col) => row * 100000 + col;

  /// All items within [radiusMeters] of [center], nearest first.
  List<NearbyItem> within(GeoPoint center, double radiusMeters) {
    // Degrees spanned by the radius (longitude degrees shrink with latitude).
    final dLat = radiusMeters / 111320;
    final dLon = radiusMeters / (111320 * math.cos(center.lat * math.pi / 180));
    final r0 = _cellLat(center.lat - dLat), r1 = _cellLat(center.lat + dLat);
    final c0 = _cellLon(center.lon - dLon), c1 = _cellLon(center.lon + dLon);

    final result = <NearbyItem>[];
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final cell = _cells[_key(r, c)];
        if (cell == null) continue;
        for (final i in cell) {
          final d = distanceMeters(center, points[i]);
          if (d <= radiusMeters) result.add(NearbyItem(i, d));
        }
      }
    }
    result.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return result;
  }

  /// The single nearest item within [maxMeters], or null.
  NearbyItem? nearest(GeoPoint center, {double maxMeters = 5000}) {
    for (final radius in [300.0, 1000.0, maxMeters]) {
      final found = within(center, radius);
      if (found.isNotEmpty) return found.first;
    }
    return null;
  }
}
