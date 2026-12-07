// The public-transport network loaded from assets/network.json (pure Dart).
//
// assets/network.json is produced on the PC by tool/build_network.dart from the
// raw open data in data/raw/. The phone only reads it.

import '../config/parameters.dart';
import 'geo.dart';

/// Where a line's list of stops comes from (shown to the user).
enum RouteProvenance {
  transtuOpenData('Itinéraire officiel Transtu (données ouvertes ≈ 2019-2022)'),
  sncftGtfs('Itinéraire officiel SNCFT (GTFS 2020-2021)'),
  openStreetMap('Itinéraire OpenStreetMap'),
  completed('Itinéraire complété manuellement — à vérifier');

  const RouteProvenance(this.label);
  final String label;

  static RouteProvenance parse(String code) => switch (code) {
    'transtu' => transtuOpenData,
    'sncft' => sncftGtfs,
    'osm' => openStreetMap,
    _ => completed,
  };
}

/// A stop or station. Its index in [Network.stops] is its identifier.
class Stop {
  const Stop({required this.name, required this.point, required this.modes});

  final String name;
  final GeoPoint point;
  final Set<TransportMode> modes;

  factory Stop.fromJson(Map<String, dynamic> j) => Stop(
    name: j['n'] as String,
    point: GeoPoint((j['la'] as num).toDouble(), (j['lo'] as num).toDouble()),
    modes: {for (final m in (j['m'] as List)) TransportMode.values.byName(m as String)},
  );
}

/// One direction of one line: an ordered list of stops.
class TransitLine {
  TransitLine({
    required this.id,
    required this.mode,
    required this.ref,
    required this.name,
    required this.frequencyKey,
    required this.provenance,
    required this.stopIds,
    required this.warnings,
    this.sourcedSegmentMinutes,
    this.runTimeSource,
  });

  final String id;
  final TransportMode mode;

  /// Short public name, e.g. "23", "M2", "TGM", "A".
  final String ref;

  /// Long name, e.g. "23 : Bab Saadoun → Cité Ettahrir".
  final String name;

  /// Key into RoutingParameters.frequencies. Missing key = excluded line.
  final String frequencyKey;

  final RouteProvenance provenance;
  final List<int> stopIds;

  /// Data-quality warnings found by the build script (shown to the user).
  final List<String> warnings;

  /// Sourced travel time per segment (stop i → i+1), when available
  /// (SNCFT line A, RFR line E). null = estimated from distance and speed.
  final List<double>? sourcedSegmentMinutes;
  final String? runTimeSource;

  /// The approved frequency parameter, or null if the line is excluded.
  FrequencyParameter? get frequency => RoutingParameters.frequencies[frequencyKey];

  bool get isIncludedInRouting => frequency != null;

  factory TransitLine.fromJson(Map<String, dynamic> j) => TransitLine(
    id: j['id'] as String,
    mode: TransportMode.values.byName(j['mode'] as String),
    ref: j['ref'] as String,
    name: j['name'] as String,
    frequencyKey: j['fk'] as String,
    provenance: RouteProvenance.parse(j['prov'] as String),
    stopIds: [for (final s in j['s'] as List) s as int],
    warnings: [for (final w in (j['warn'] as List? ?? const [])) w as String],
    sourcedSegmentMinutes: j['t'] == null ? null : [for (final t in j['t'] as List) (t as num).toDouble()],
    runTimeSource: j['tSrc'] as String?,
  );
}

/// The whole network plus precomputed lookup tables.
class Network {
  Network({required this.stops, required this.lines, required this.generatedAt}) {
    for (var l = 0; l < lines.length; l++) {
      final ids = lines[l].stopIds;
      for (var p = 0; p < ids.length; p++) {
        linesAtStop[ids[p]].add(LinePosition(l, p));
      }
    }
  }

  final List<Stop> stops;
  final List<TransitLine> lines;
  final String generatedAt;

  /// For each stop: which lines pass there, and at which position.
  late final List<List<LinePosition>> linesAtStop = List.generate(stops.length, (_) => <LinePosition>[]);

  factory Network.fromJson(Map<String, dynamic> j) => Network(
    stops: [for (final s in j['stops'] as List) Stop.fromJson(s as Map<String, dynamic>)],
    lines: [for (final l in j['lines'] as List) TransitLine.fromJson(l as Map<String, dynamic>)],
    generatedAt: j['generatedAt'] as String? ?? '',
  );
}

/// "Line number [lineIndex] passes at its [position]-th stop".
class LinePosition {
  const LinePosition(this.lineIndex, this.position);
  final int lineIndex;
  final int position;
}
