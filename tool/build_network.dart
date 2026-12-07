// Builds the app's data files from the raw open data.
//
//   Input : data/raw/  (Transtu CSV, SNCFT GTFS, OpenStreetMap extracts)
//           data/aliases.csv (hand-written spelling variants)
//   Output: assets/network.json  — stops + lines used by the route planner
//           assets/places.json   — searchable places for the offline search
//           data/BUILD_REPORT.md — what was imported, cleaned or rejected
//
// Run from the project root:   dart run tool/build_network.dart
//
// This runs on the developer's PC only. It never invents data: every stop and
// line comes from a listed source (data/SOURCES.md); suspicious records are
// either removed with a warning or kept and flagged "à vérifier".

import 'dart:convert';
import 'dart:io';

import 'package:wasalni/core/geo.dart';
import 'package:wasalni/core/text_normalizer.dart';

// ---------------------------------------------------------------- report --
final List<String> report = [];
void note(String line) => report.add(line);

// ----------------------------------------------------------------- stops --
/// A stop being built. Stops of the same mode family with the same search
/// key and close positions are merged (e.g. both sides of the street).
class BuildStop {
  BuildStop(this.name, this.point, this.family);
  final String name;
  GeoPoint point;
  final String family; // 'bus' | 'rail'
  final Set<String> modes = {};
  final Set<String> lineRefs = {};
}

final List<BuildStop> stops = [];
final Map<String, List<int>> _stopsByKey = {};

/// Returns the id of an existing compatible stop, or creates one.
int stopId(String name, GeoPoint p, String mode, {required double mergeMeters}) {
  final family = mode == 'bus' ? 'bus' : 'rail';
  final key = '$family|${searchKey(name)}';
  for (final id in _stopsByKey[key] ?? const <int>[]) {
    if (distanceMeters(stops[id].point, p) <= mergeMeters) {
      stops[id].modes.add(mode);
      return id;
    }
  }
  stops.add(BuildStop(name, p, family)..modes.add(mode));
  _stopsByKey.putIfAbsent(key, () => []).add(stops.length - 1);
  return stops.length - 1;
}

// ----------------------------------------------------------------- lines --
final List<Map<String, dynamic>> lines = [];

void addLine({
  required String id,
  required String mode,
  required String ref,
  required String name,
  required String frequencyKey,
  required String provenance,
  required List<int> stopIds,
  List<String> warnings = const [],
  List<double>? segmentMinutes,
  String? runTimeSource,
}) {
  for (final s in stopIds) {
    stops[s].lineRefs.add(ref);
  }
  lines.add({
    'id': id,
    'mode': mode,
    'ref': ref,
    'name': name,
    'fk': frequencyKey,
    'prov': provenance,
    's': stopIds,
    if (warnings.isNotEmpty) 'warn': warnings,
    if (segmentMinutes != null) 't': [for (final m in segmentMinutes) double.parse(m.toStringAsFixed(1))],
    'tSrc': ?runTimeSource,
  });
}

// --------------------------------------------------------------- helpers --
const Set<String> _smallWords = {'de', 'du', 'des', 'la', 'le', 'les', 'et', 'a', 'au', 'aux', 'el', 'en'};

/// "GARDE NATIONAL AGBA-ALLER" → "Garde National Agba".
String prettyName(String raw) {
  // Direction suffixes ("-ALLER", " RETOUR") are not part of the place name.
  var s = raw.trim().replaceAll(RegExp(r'[\s-]+(ALLER|RETOUR)\s*$', caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'\s+'), ' ');
  final words = s.toLowerCase().split(' ');
  return [
    for (var i = 0; i < words.length; i++)
      (i > 0 && _smallWords.contains(words[i])) || words[i].isEmpty
          ? words[i]
          : words[i][0].toUpperCase() + words[i].substring(1),
  ].join(' ');
}

List<List<String>> readCsv(String path, String separator, {bool latin1Encoding = false}) {
  final bytes = File(path).readAsBytesSync();
  final text = latin1Encoding ? latin1.decode(bytes) : utf8.decode(bytes).replaceFirst('﻿', '');
  return [
    for (final line in const LineSplitter().convert(text))
      if (line.trim().isNotEmpty) line.split(separator),
  ];
}

double median(List<double> v) {
  final s = [...v]..sort();
  return s.isEmpty ? 0 : s[s.length ~/ 2];
}

// ============================================================ BUS (S1) ====
void importBuses() {
  final rows = readCsv('data/raw/transtu/lignes-bus.csv', ';', latin1Encoding: true).skip(1);
  // Group rows by line-direction label, keeping file order.
  final groups = <String, List<List<String>>>{};
  for (final r in rows) {
    if (r.length < 5) continue;
    groups.putIfAbsent(r[0].trim(), () => []).add(r);
  }
  var removedSpikes = 0, removedOutside = 0, flaggedLines = 0, imported = 0;

  for (final entry in groups.entries) {
    final label = entry.key;
    final isReturn = label.toLowerCase().contains('retour');
    final ref = label.replaceAll(RegExp(r'\(\s*retour\s*\)', caseSensitive: false), '').replaceAll(' ', '').trim();
    final sorted = [...entry.value]..sort((a, b) => int.parse(a[1].trim()).compareTo(int.parse(b[1].trim())));

    final names = <String>[];
    final points = <GeoPoint>[];
    final warnings = <String>[];
    for (final r in sorted) {
      final p = GeoPoint(double.parse(r[4].replaceAll(',', '.')), double.parse(r[3].replaceAll(',', '.')));
      if (!GrandTunisArea.contains(p)) {
        removedOutside++;
        warnings.add('Arrêt « ${prettyName(r[2])} » ignoré (coordonnées hors du Grand Tunis)');
        continue;
      }
      names.add(prettyName(r[2]));
      points.add(p);
    }

    // Remove "spikes": a stop far from both neighbours while the neighbours
    // are close to each other = almost certainly a wrong coordinate.
    var i = 1;
    while (i < points.length - 1) {
      final a = distanceMeters(points[i - 1], points[i]);
      final b = distanceMeters(points[i], points[i + 1]);
      final c = distanceMeters(points[i - 1], points[i + 1]);
      if (a > 3000 && b > 3000 && c < 2000) {
        warnings.add('Arrêt « ${names[i]} » ignoré (coordonnées incohérentes)');
        names.removeAt(i);
        points.removeAt(i);
        removedSpikes++;
      } else {
        i++;
      }
    }
    // Remaining long gaps are kept but flagged.
    for (var k = 1; k < points.length; k++) {
      final d = distanceMeters(points[k - 1], points[k]);
      if (d > 3000) {
        warnings.add(
          'Segment de ${(d / 1000).toStringAsFixed(1)} km sans arrêt entre '
          '« ${names[k - 1]} » et « ${names[k]} » (à vérifier)',
        );
      }
    }
    if (points.length < 2) {
      note('- Bus $label : moins de 2 arrêts valides → ligne non importée');
      continue;
    }
    final ids = [for (var k = 0; k < points.length; k++) stopId(names[k], points[k], 'bus', mergeMeters: 150)];
    // Consecutive duplicates (same stop twice in a row) are removed.
    final clean = <int>[];
    for (final s in ids) {
      if (clean.isEmpty || clean.last != s) clean.add(s);
    }
    if (warnings.isNotEmpty) flaggedLines++;
    addLine(
      id: 'bus-$ref-${isReturn ? 'retour' : 'aller'}',
      mode: 'bus',
      ref: ref,
      name: 'Bus $ref : ${names.first} → ${names.last}',
      frequencyKey: 'bus',
      provenance: 'transtu',
      stopIds: clean,
      warnings: warnings,
    );
    imported++;
  }
  final refs = {for (final l in lines.where((l) => l['mode'] == 'bus')) l['ref']};
  note('- Bus (S1) : $imported sens de ligne importés (${refs.length} numéros de ligne).');
  note(
    '  - $removedSpikes arrêts aux coordonnées incohérentes retirés, '
    '$removedOutside arrêts hors Grand Tunis retirés, $flaggedLines sens de ligne marqués « à vérifier ».',
  );
}

// ================================================ METRO + TGM + E (OSM) ====
void importOsmRail() {
  final json = jsonDecode(File('data/raw/osm/rail_routes.json').readAsStringSync());
  final elements = (json['elements'] as List).cast<Map<String, dynamic>>();
  final nodes = {for (final e in elements.where((e) => e['type'] == 'node')) e['id']: e};

  for (final rel in elements.where((e) => e['type'] == 'relation')) {
    final tags = (rel['tags'] as Map).cast<String, String>();
    final title = tags['name:fr'] ?? tags['name'] ?? '';
    final route = tags['route'];
    String? mode, ref, fk;
    if (route == 'light_rail' && title.startsWith('TGM')) {
      mode = 'tgm';
      ref = 'TGM';
      fk = 'tgm';
    } else if (route == 'light_rail' && RegExp(r'^[1-6]$').hasMatch(tags['ref'] ?? '')) {
      mode = 'metro';
      ref = 'M${tags['ref']}';
      fk = 'metro-${tags['ref']}';
    } else if (route == 'train' && tags['ref'] == 'E') {
      mode = 'train';
      ref = 'E';
      fk = 'train-E';
    } else if (route == 'train' && tags['ref'] == 'D') {
      note('- RFR ligne D (OSM ${rel['id']}) : non importée — aucun arrêt dans OSM et exclue du calcul (W5).');
      continue;
    } else {
      continue; // long-distance trains, banlieue sud (taken from GTFS instead)
    }

    final members = (rel['members'] as List).cast<Map<String, dynamic>>();
    final ids = <int>[];
    final points = <GeoPoint>[];
    for (final m in members) {
      if (m['type'] != 'node' || !(m['role'] as String).startsWith('stop')) continue;
      final n = nodes[m['ref']];
      if (n == null) continue;
      final nt = ((n['tags'] ?? {}) as Map).cast<String, String>();
      final name = nt['name:fr'] ?? nt['name'];
      if (name == null) continue;
      final p = GeoPoint((n['lat'] as num).toDouble(), (n['lon'] as num).toDouble());
      final id = stopId(name, p, mode, mergeMeters: 300);
      if (ids.isEmpty || ids.last != id) {
        ids.add(id);
        points.add(p);
      }
    }
    if (ids.length < 2) {
      note('- $title : moins de 2 arrêts → non importée');
      continue;
    }
    List<double>? segments;
    String? runSource;
    if (fk == 'train-E') {
      // P6: Tunis–Bougatfa in 12 min (press, March 2023), spread by distance.
      final d = [for (var k = 1; k < points.length; k++) distanceMeters(points[k - 1], points[k])];
      final total = d.fold<double>(0, (a, b) => a + b);
      segments = [for (final x in d) 12 * x / total];
      runSource = 'Presse, mars 2023 : Tunis–Bougatfa en 12 min (réparti selon la distance)';
    }
    final first = stops[ids.first].name, last = stops[ids.last].name;
    final label = mode == 'metro'
        ? 'Métro $ref'
        : mode == 'tgm'
        ? 'TGM'
        : 'RFR ligne E';
    addLine(
      id: '$fk-${rel['id']}',
      mode: mode,
      ref: ref,
      name: '$label : $first → $last',
      frequencyKey: fk,
      provenance: 'osm',
      stopIds: ids,
      segmentMinutes: segments,
      runTimeSource: runSource,
    );
    note('- $label ($first → $last) : ${ids.length} arrêts (OSM relation ${rel['id']}).');
  }
}

// ============================================ BANLIEUE SUD, line A (S6) ====
void importSncftLineA() {
  Map<String, String> rowMap(List<String> h, List<String> r) => {
    for (var i = 0; i < h.length; i++) h[i].trim(): i < r.length ? r[i].trim() : '',
  };
  List<Map<String, String>> table(String f) {
    final rows = readCsv('data/raw/sncft/$f', ',');
    return [for (final r in rows.skip(1)) rowMap(rows.first, r)];
  }

  final stopsTable = {for (final s in table('stops.txt')) s['stop_id']!: s};
  final trips = table('trips.txt').where((t) => t['route_id'] == '19').toList();
  final byTrip = <String, List<Map<String, String>>>{};
  for (final st in table('stop_times.txt')) {
    byTrip.putIfAbsent(st['trip_id']!, () => []).add(st);
  }
  int minutes(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  // Group trips by their exact stop sequence ("pattern").
  final patterns = <String, List<List<Map<String, String>>>>{};
  for (final t in trips) {
    final seq = [...?byTrip[t['trip_id']]]
      ..sort((a, b) => int.parse(a['stop_sequence']!).compareTo(int.parse(b['stop_sequence']!)));
    if (seq.length < 2) continue;
    patterns.putIfAbsent(seq.map((s) => s['stop_id']).join('>'), () => []).add(seq);
  }
  // Keep the most frequent pattern in each direction (by first stop).
  final best = <String, List<List<Map<String, String>>>>{};
  for (final p in patterns.values) {
    final dir = p.first.first['stop_id']!;
    if (!best.containsKey(dir) || best[dir]!.length < p.length) best[dir] = p;
  }
  for (final p in best.values) {
    final sample = p.first;
    final ids = <int>[];
    for (final s in sample) {
      final st = stopsTable[s['stop_id']]!;
      ids.add(
        stopId(
          st['stop_name']!,
          GeoPoint(double.parse(st['stop_lat']!), double.parse(st['stop_lon']!)),
          'train',
          mergeMeters: 300,
        ),
      );
    }
    // P5: median scheduled time of each segment over all trips of the pattern.
    final segments = [
      for (var k = 1; k < sample.length; k++)
        median([
          for (final trip in p)
            (minutes(trip[k]['arrival_time']!) - minutes(trip[k - 1]['departure_time']!)).toDouble(),
        ]),
    ];
    final first = stops[ids.first].name, last = stops[ids.last].name;
    addLine(
      id: 'train-A-${sample.first['stop_id']}',
      mode: 'train',
      ref: 'A',
      name: 'Banlieue Sud (ligne A) : $first → $last',
      frequencyKey: 'train-A',
      provenance: 'sncft',
      stopIds: ids,
      segmentMinutes: segments,
      runTimeSource: 'SNCFT, horaires GTFS 2020-2021 (médiane de ${p.length} trains) — information ancienne',
    );
    note(
      '- Banlieue Sud ($first → $last) : ${ids.length} gares, ${p.length} trains du motif le plus fréquent (GTFS SNCFT).',
    );
  }
}

// ================================================================ PLACES ====
final List<Map<String, dynamic>> places = [];

void addPlace(String name, String type, String subtitle, GeoPoint p, double weight) {
  places.add({
    'n': name,
    'k': searchKey(name),
    't': type,
    'sub': subtitle,
    'la': double.parse(p.lat.toStringAsFixed(6)),
    'lo': double.parse(p.lon.toStringAsFixed(6)),
    'w': weight,
  });
}

const Map<String, String> _modeLabels = {'metro': 'métro', 'tgm': 'TGM', 'train': 'train'};

void buildStopPlaces() {
  // Group stops by family + search key (bus stops on both sides of a street
  // become one searchable place); split groups farther than 500 m apart.
  final groups = <String, List<List<BuildStop>>>{};
  for (final s in stops) {
    final key = '${s.family}|${searchKey(s.name)}';
    final clusters = groups.putIfAbsent(key, () => []);
    final target = clusters.where((c) => distanceMeters(c.first.point, s.point) < 500).firstOrNull;
    if (target != null) {
      target.add(s);
    } else {
      clusters.add([s]);
    }
  }
  for (final clusters in groups.values) {
    for (final c in clusters) {
      final lat = c.map((s) => s.point.lat).reduce((a, b) => a + b) / c.length;
      final lon = c.map((s) => s.point.lon).reduce((a, b) => a + b) / c.length;
      final refs = c.expand((s) => s.lineRefs).toSet().toList()..sort();
      final modes = c.expand((s) => s.modes).toSet();
      if (c.first.family == 'bus') {
        addPlace(
          c.first.name,
          'arret',
          'Arrêt de bus · ${refs.take(8).join(', ')}${refs.length > 8 ? '…' : ''}',
          GeoPoint(lat, lon),
          1 + refs.length / 20,
        );
      } else {
        final kinds = modes.map((m) => _modeLabels[m] ?? m).join(', ');
        addPlace(c.first.name, 'station', 'Station $kinds · ${refs.join(', ')}', GeoPoint(lat, lon), 3);
      }
    }
  }
}

const Map<String, String> _poiLabels = {
  'university': 'Université / école',
  'college': 'Établissement d’enseignement',
  'hospital': 'Hôpital',
  'clinic': 'Clinique / centre de santé',
  'townhall': 'Mairie',
  'courthouse': 'Tribunal',
  'marketplace': 'Marché',
  'bus_station': 'Gare routière / station de bus',
  'museum': 'Musée',
  'attraction': 'Site touristique',
  'mall': 'Centre commercial',
  'stadium': 'Stade',
  'aerodrome': 'Aéroport',
};

void importOsmPlaces() {
  final json = jsonDecode(File('data/raw/osm/places.json').readAsStringSync());
  final arabic = RegExp(r'[؀-ۿ]');
  var skippedArabic = 0, skippedOutside = 0, added = 0;
  final seen = <String, List<GeoPoint>>{};
  for (final e in (json['elements'] as List).cast<Map<String, dynamic>>()) {
    final t = ((e['tags'] ?? {}) as Map).cast<String, String>();
    var name = t['name:fr'] ?? t['name'];
    if (name == null || arabic.hasMatch(name)) name = t['name:en'];
    if (name == null || arabic.hasMatch(name)) {
      skippedArabic++;
      continue;
    }
    name = name.split(';').first.trim(); // OSM multi-values "A;B"
    final lat = (e['lat'] ?? e['center']?['lat']) as num?;
    final lon = (e['lon'] ?? e['center']?['lon']) as num?;
    if (lat == null || lon == null) continue;
    final p = GeoPoint(lat.toDouble(), lon.toDouble());
    if (!GrandTunisArea.contains(p)) {
      skippedOutside++;
      continue;
    }
    final key = searchKey(name);
    if ((seen[key] ?? const []).any((q) => distanceMeters(p, q) < 300)) continue;
    seen.putIfAbsent(key, () => []).add(p);

    if (t.containsKey('place')) {
      final kind = switch (t['place']) {
        'city' => 'Ville',
        'town' => 'Ville / commune',
        'village' => 'Localité',
        _ => 'Quartier',
      };
      addPlace(name, 'quartier', kind, p, 3);
    } else {
      final category = t['amenity'] ?? t['tourism'] ?? t['shop'] ?? t['leisure'] ?? t['aeroway'] ?? '';
      addPlace(name, 'lieu', _poiLabels[category] ?? 'Lieu', p, 2);
    }
    added++;
  }
  note(
    '- Lieux OSM (S8) : $added ajoutés, $skippedArabic ignorés (nom uniquement en arabe), '
    '$skippedOutside hors zone.',
  );
}

void applyAliases() {
  final file = File('data/aliases.csv');
  if (!file.existsSync()) return;
  var applied = 0;
  for (final line in file.readAsLinesSync().skip(1)) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final parts = line.split(';');
    if (parts.length < 2) continue;
    final alias = parts[0].trim(), canonical = searchKey(parts[1].trim());
    final targets = places.where((p) => p['k'] == canonical).toList();
    if (targets.isEmpty) {
      note('  - Alias « $alias » : lieu « ${parts[1].trim()} » introuvable → ignoré');
      continue;
    }
    for (final p in targets) {
      (p['a'] ??= <String>[]).add(searchKey(alias));
    }
    applied++;
  }
  note('- Alias (data/aliases.csv) : $applied appliqués.');
}

// ================================================================== MAIN ====
void main() {
  note('# Rapport de construction des données');
  note('');
  note('Généré par `dart run tool/build_network.dart` le ${DateTime.now().toIso8601String().substring(0, 16)}.');
  note('');
  note('## Lignes');
  importOsmRail();
  importSncftLineA();
  importBuses();

  note('');
  note('## Lieux pour la recherche');
  buildStopPlaces();
  importOsmPlaces();
  applyAliases();

  // ---- write network.json
  final network = {
    'generatedAt': DateTime.now().toIso8601String().substring(0, 10),
    'stops': [
      for (final s in stops)
        {
          'n': s.name,
          'la': double.parse(s.point.lat.toStringAsFixed(6)),
          'lo': double.parse(s.point.lon.toStringAsFixed(6)),
          'm': s.modes.toList()..sort(),
        },
    ],
    'lines': lines,
  };
  Directory('assets').createSync(recursive: true);
  File('assets/network.json').writeAsStringSync(jsonEncode(network));
  File('assets/places.json').writeAsStringSync(jsonEncode(places));

  note('');
  note('## Résultat');
  note(
    '- `assets/network.json` : ${stops.length} arrêts, ${lines.length} sens de ligne '
    '(${File('assets/network.json').lengthSync() ~/ 1024} Ko).',
  );
  note(
    '- `assets/places.json` : ${places.length} lieux '
    '(${File('assets/places.json').lengthSync() ~/ 1024} Ko).',
  );

  // Detailed per-line warnings at the end of the report.
  note('');
  note('## Avertissements par ligne (affichés dans l’application)');
  for (final l in lines.where((l) => l['warn'] != null)) {
    note('- **${l['name']}**');
    for (final w in l['warn'] as List) {
      note('  - $w');
    }
  }
  File('data/BUILD_REPORT.md').writeAsStringSync('${report.join('\n')}\n');
  stdout.writeln(report.takeWhile((l) => !l.startsWith('## Avertissements')).join('\n'));
}
