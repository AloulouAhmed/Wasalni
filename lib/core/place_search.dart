// Offline place search (pure Dart).
//
// All searchable places are in assets/places.json (≈ 1 500 entries, built by
// tool/build_network.dart). Each has a precomputed "search key" (see
// text_normalizer.dart). For every query we score all places and keep the
// best ones. A linear scan of a few thousand short strings takes a few
// milliseconds on a phone, so no database or index is needed.

import 'dart:math' as math;

import 'geo.dart';
import 'text_normalizer.dart';

/// Kind of place, used for the icon and for ranking.
enum PlaceType {
  station('station'),
  quartier('quartier'),
  lieu('lieu'),
  arret('arret'),
  custom('custom');

  const PlaceType(this.code);
  final String code;

  static PlaceType parse(String code) => values.firstWhere((t) => t.code == code, orElse: () => lieu);
}

class Place {
  const Place({
    required this.name,
    required this.type,
    required this.subtitle,
    required this.point,
    this.key = '',
    this.aliasKeys = const [],
    this.weight = 1,
  });

  final String name;
  final PlaceType type;
  final String subtitle;
  final GeoPoint point;

  /// Normalised search key of [name].
  final String key;
  final List<String> aliasKeys;

  /// Importance used to break ties (stations, neighbourhoods first).
  final double weight;

  factory Place.fromJson(Map<String, dynamic> j) => Place(
    name: j['n'] as String,
    type: PlaceType.parse(j['t'] as String),
    subtitle: j['sub'] as String? ?? '',
    point: GeoPoint((j['la'] as num).toDouble(), (j['lo'] as num).toDouble()),
    key: j['k'] as String,
    aliasKeys: [for (final a in (j['a'] as List? ?? const [])) a as String],
    weight: (j['w'] as num?)?.toDouble() ?? 1,
  );

  Map<String, dynamic> toJson() => {'n': name, 't': type.code, 'sub': subtitle, 'la': point.lat, 'lo': point.lon};
}

class PlaceSearch {
  PlaceSearch(this.places);

  final List<Place> places;

  /// Returns up to [limit] places matching [query], best first.
  List<Place> search(String query, {int limit = 10}) {
    final q = searchKey(query);
    if (q.isEmpty) return const [];
    final queryWords = q.split(' ');

    final scored = <(Place, double)>[];
    for (final place in places) {
      var best = _score(queryWords, q, place.key);
      for (final alias in place.aliasKeys) {
        best = math.max(best, _score(queryWords, q, alias));
      }
      if (best > 0) scored.add((place, best + place.weight));
    }
    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      return byScore != 0 ? byScore : a.$1.name.length.compareTo(b.$1.name.length);
    });

    // Remove duplicates with the same displayed name and type.
    final seen = <String>{};
    final result = <Place>[];
    for (final (place, _) in scored) {
      if (seen.add('${place.type.code}|${place.name.toLowerCase()}')) result.add(place);
      if (result.length == limit) break;
    }
    return result;
  }

  /// Score of one candidate key: 0 = no match. Every query word must match a
  /// word of the key (exact > prefix > contained > small typo).
  static double _score(List<String> queryWords, String fullQuery, String key) {
    if (key.isEmpty) return 0;
    if (key == fullQuery) return 100;
    final keyWords = key.split(' ');
    var total = 0.0;
    for (final qw in queryWords) {
      var best = 0.0;
      for (final kw in keyWords) {
        best = math.max(best, _wordScore(qw, kw));
      }
      if (best == 0) return 0; // one query word matches nothing → reject
      total += best;
    }
    // Bonus when the key starts with the query (e.g. "ari" → "Ariana").
    if (key.startsWith(fullQuery)) total += 15;
    return total / queryWords.length;
  }

  static double _wordScore(String q, String w) {
    if (q == w) return 50;
    if (w.startsWith(q)) return 40;
    if (q.length >= 3 && w.contains(q)) return 25;
    // Typo tolerance: 1 edit for words of 4+ letters, 2 edits for 8+.
    final allowed = q.length >= 8 ? 2 : (q.length >= 4 ? 1 : 0);
    if (allowed == 0) return 0;
    // Compare with the same-length beginning of the word, so that a typo in
    // a partially typed word still matches ("arianna" ~ "ariana").
    final target = w.length > q.length + allowed ? w.substring(0, q.length) : w;
    final d = _editDistance(q, target, allowed);
    return d <= allowed ? 20 - 5.0 * d : 0;
  }

  /// Damerau-Levenshtein (optimal string alignment) distance, stopping early
  /// once it exceeds [max].
  static int _editDistance(String a, String b, int max) {
    if ((a.length - b.length).abs() > max) return max + 1;
    var prevPrev = List<int>.filled(b.length + 1, 0);
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
      var rowMin = cur[0];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var v = math.min(math.min(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + cost);
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
          v = math.min(v, prevPrev[j - 2] + 1);
        }
        cur[j] = v;
        rowMin = math.min(rowMin, v);
      }
      if (rowMin > max) return max + 1;
      prevPrev = prev;
      prev = cur;
    }
    return prev[b.length];
  }

  /// Nearest named place to [p] (used to describe a point picked on the map).
  Place? nearest(GeoPoint p, {double maxMeters = 1500}) {
    Place? best;
    var bestD = maxMeters;
    for (final place in places) {
      if (place.type == PlaceType.custom) continue;
      final d = distanceMeters(p, place.point);
      if (d < bestD) {
        bestD = d;
        best = place;
      }
    }
    return best;
  }
}
