// Downloads the OpenStreetMap extracts used by Wasalni into data/raw/osm/.
//
// Run from the project root:   dart run tool/fetch_osm.dart
//
// This is a ONE-TIME data-collection step done on the developer's PC (never on
// the phone). The results are committed to Git so the build is reproducible
// even if the Overpass servers are busy later.
//
// Data © OpenStreetMap contributors, ODbL licence.

import 'dart:convert';
import 'dart:io';

/// Grand Tunis bounding box used for every query: (south, west, north, east).
const String bbox = '36.60,9.95,37.00,10.40';

/// Public Overpass API servers, tried in order until one answers.
const List<String> overpassServers = [
  'https://overpass-api.de/api/interpreter',
  'https://overpass.private.coffee/api/interpreter',
  'https://overpass.kumi.systems/api/interpreter',
];

/// Each query is saved to data/raw/osm/NAME.json.
final Map<String, String> queries = {
  // Light rail (métro léger 1-6, TGM) and train route relations, with the
  // nodes they reference (stops) so we get stop names and coordinates.
  'rail_routes':
      '''
[out:json][timeout:180];
relation["type"="route"]["route"~"^(tram|light_rail|train|subway)\$"]($bbox)->.r;
.r out body;
node(r.r)->.n;
.n out body;
''',
  // Neighbourhoods, towns and well-known places, for the offline search.
  'places':
      '''
[out:json][timeout:180];
(
  nwr["place"~"^(city|town|suburb|quarter|neighbourhood|village)\$"]["name"]($bbox);
  nwr["amenity"~"^(university|college|hospital|clinic|townhall|courthouse|marketplace|bus_station)\$"]["name"]($bbox);
  nwr["tourism"~"^(museum|attraction)\$"]["name"]($bbox);
  nwr["shop"="mall"]["name"]($bbox);
  nwr["leisure"="stadium"]["name"]($bbox);
  nwr["aeroway"="aerodrome"]["name"]($bbox);
);
out center tags;
''',
};

Future<void> main() async {
  final outDir = Directory('data/raw/osm');
  await outDir.create(recursive: true);
  final client = HttpClient()..userAgent = 'WasalniStudentProject/1.0 (data preparation script)';

  for (final entry in queries.entries) {
    final body = await _runQuery(client, entry.value);
    // Re-encode with indentation so Git diffs stay readable.
    final pretty = const JsonEncoder.withIndent(' ').convert(jsonDecode(body));
    final file = File('${outDir.path}/${entry.key}.json');
    await file.writeAsString(pretty);
    final count = (jsonDecode(body)['elements'] as List).length;
    stdout.writeln('${entry.key}: $count elements -> ${file.path}');
  }
  client.close();
}

Future<String> _runQuery(HttpClient client, String query) async {
  // Public servers are often saturated: retry with exponential backoff.
  for (var round = 0; round < 4; round++) {
    for (final server in overpassServers) {
      for (var attempt = 1; attempt <= 2; attempt++) {
        try {
          final uri = Uri.parse(server);
          final request = await client.postUrl(uri);
          request.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
          request.write('data=${Uri.encodeQueryComponent(query)}');
          final response = await request.close();
          final text = await response.transform(utf8.decoder).join();
          if (response.statusCode == 200 && text.trimLeft().startsWith('{')) {
            return text;
          }
          final preview = text.length > 80 ? text.substring(0, 80) : text;
          stderr.writeln(
            '$server attempt $attempt: HTTP ${response.statusCode} '
            '${preview.replaceAll('\n', ' ')}',
          );
        } catch (e) {
          stderr.writeln('$server attempt $attempt: $e');
        }
        await Future<void>.delayed(Duration(seconds: 15 * (round + 1) * attempt));
      }
    }
  }
  throw Exception('All Overpass servers failed for query.');
}
