// Developer tool: plan a journey from the command line, without the phone.
//
//   dart run tool/plan_cli.dart "Ariana" "Bardo" [HH:MM] [rapide|economique|confortable]
//
// Uses exactly the same search and planner code as the app.

import 'dart:convert';
import 'dart:io';

import 'package:wasalni/core/network.dart';
import 'package:wasalni/core/place_search.dart';
import 'package:wasalni/core/planner.dart';
import 'package:wasalni/core/ranking.dart';

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('Usage: dart run tool/plan_cli.dart "Départ" "Arrivée" [HH:MM] [profil]');
    exit(64);
  }
  final network = Network.fromJson(jsonDecode(File('assets/network.json').readAsStringSync()) as Map<String, dynamic>);
  final places = PlaceSearch([
    for (final p in jsonDecode(File('assets/places.json').readAsStringSync()) as List)
      Place.fromJson(p as Map<String, dynamic>),
  ]);
  final from = places.search(args[0]).first;
  final to = places.search(args[1]).first;
  final time = args.length > 2 ? args[2].split(':').map(int.parse).toList() : [8, 0];
  final profile = args.length > 3 ? TravelProfile.values.byName(args[3]) : TravelProfile.rapide;

  stdout.writeln('De : ${from.name} (${from.subtitle})');
  stdout.writeln('À  : ${to.name} (${to.subtitle})');
  final sw = Stopwatch()..start();
  final result = FrequencyPlanner(network).plan(
    PlannerQuery(
      origin: from.point,
      destination: to.point,
      departureMinutes: time[0] * 60 + time[1],
      originName: from.name,
      destinationName: to.name,
    ),
  );
  sw.stop();
  if (result.failure != null) stdout.writeln('Échec : ${result.failure!.message}');
  final ranked = rankJourneys(result.journeys, profile);
  stdout.writeln('${ranked.length} option(s), profil ${profile.label}, calcul ${sw.elapsedMilliseconds} ms\n');
  for (final j in ranked) {
    stdout.writeln(
      '≈ ${j.totalMinutes.round()} min  (marche ${j.walkMinutes.round()}, '
      'attente ≈ ${j.waitMinutes.round()}, trajet ≈ ${j.rideMinutes.round()}) · '
      '${j.transferCount} corresp. · confiance ${j.confidence.label}',
    );
    for (final l in j.legs) {
      stdout.writeln(
        l.isWalk
            ? '   🚶 ${l.meters.round()} m : ${l.fromName} → ${l.toName}'
            : '   ${l.line!.ref.padRight(4)} ${l.fromName} → ${l.toName} (${l.stopCount} arrêts, '
                  'attente ≈ ${l.waitMinutes.round()} min, ${l.minutes.round()} min)',
      );
    }
    stdout.writeln('');
  }
}
