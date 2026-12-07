import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wasalni/config/parameters.dart';
import 'package:wasalni/core/geo.dart';
import 'package:wasalni/core/journey.dart';
import 'package:wasalni/core/network.dart';
import 'package:wasalni/core/planner.dart';
import 'package:wasalni/core/ranking.dart';

/// Small hand-made network to test the algorithm's rules precisely.
Network syntheticNetwork() {
  Map<String, dynamic> stop(String n, double lat, double lon, String m) => {
    'n': n,
    'la': lat,
    'lo': lon,
    'm': [m],
  };
  // Stops ~1.1 km apart along a north-south axis in central Tunis.
  return Network.fromJson({
    'generatedAt': 'test',
    'stops': [
      stop('S0', 36.800, 10.180, 'metro'),
      stop('S1', 36.810, 10.180, 'metro'),
      stop('S2', 36.820, 10.180, 'metro'),
      stop('S3', 36.8201, 10.1810, 'bus'), // ~90 m from S2 → transfer
      stop('S4', 36.840, 10.181, 'bus'),
      stop('X0', 36.800, 10.200, 'train'),
      stop('X1', 36.840, 10.200, 'train'),
    ],
    'lines': [
      {
        'id': 'm2',
        'mode': 'metro',
        'ref': 'M2',
        'name': 'M2',
        'fk': 'metro-2',
        'prov': 'osm',
        's': [0, 1, 2],
      },
      {
        'id': 'b',
        'mode': 'bus',
        'ref': '99',
        'name': 'Bus 99',
        'fk': 'bus',
        'prov': 'transtu',
        's': [3, 4],
      },
      // Line with a key that has no approved parameter → must never be used.
      {
        'id': 'd',
        'mode': 'train',
        'ref': 'D',
        'name': 'D',
        'fk': 'train-D',
        'prov': 'osm',
        's': [5, 6],
      },
    ],
  });
}

void main() {
  group('synthetic network', () {
    final planner = FrequencyPlanner(syntheticNetwork());

    test('direct ride: wait = interval ÷ 2 and ride time from speed', () {
      final r = planner.plan(
        const PlannerQuery(
          origin: GeoPoint(36.800, 10.180),
          destination: GeoPoint(36.820, 10.180),
          departureMinutes: 600,
        ),
      );
      final direct = r.journeys.firstWhere((j) => j.rideCount == 1);
      final ride = direct.rides.single;
      expect(ride.line!.ref, 'M2');
      expect(ride.waitMinutes, RoutingParameters.frequencies['metro-2']!.headwayMinutes / 2);
      final expectedRide = ride.meters / (RoutingParameters.speeds[TransportMode.metro]!.kmPerHour * 1000 / 60);
      expect(ride.minutes, closeTo(expectedRide, 0.01));
    });

    test('transfer metro → bus via a short walk', () {
      final r = planner.plan(
        const PlannerQuery(
          origin: GeoPoint(36.800, 10.180),
          destination: GeoPoint(36.840, 10.181),
          departureMinutes: 600,
        ),
      );
      final j = r.journeys.firstWhere((j) => j.rideCount == 2);
      expect(j.rides.map((l) => l.line!.ref), ['M2', '99']);
      expect(j.transferCount, 1);
      expect(j.confidence, Confidence.low); // bus wait is a low-confidence assumption
    });

    test('a line without approved parameter is never used', () {
      final r = planner.plan(
        const PlannerQuery(
          origin: GeoPoint(36.800, 10.200),
          destination: GeoPoint(36.840, 10.200),
          departureMinutes: 600,
        ),
      );
      expect(r.journeys.expand((j) => j.rides).where((l) => l.line!.ref == 'D'), isEmpty);
    });

    test('service hours: no métro boarding at 02:00', () {
      final r = planner.plan(
        const PlannerQuery(
          origin: GeoPoint(36.800, 10.180),
          destination: GeoPoint(36.820, 10.180),
          departureMinutes: 120,
        ),
      );
      expect(r.journeys.expand((j) => j.rides).where((l) => l.line!.ref == 'M2'), isEmpty);
    });

    test('points outside Grand Tunis are refused', () {
      final r = planner.plan(
        const PlannerQuery(origin: GeoPoint(35.8, 10.6), destination: GeoPoint(36.82, 10.18), departureMinutes: 600),
      );
      expect(r.failure, PlanFailure.outsideArea);
    });
  });

  group('real network (assets/network.json)', () {
    late FrequencyPlanner planner;
    late Network network;

    setUpAll(() {
      network = Network.fromJson(jsonDecode(File('assets/network.json').readAsStringSync()) as Map<String, dynamic>);
      planner = FrequencyPlanner(network);
    });

    GeoPoint stationPoint(String name) =>
        network.stops.firstWhere((s) => s.name == name && !s.modes.contains(TransportMode.bus)).point;

    List<Journey> plan(String from, String to, {int at = 600}) => planner
        .plan(PlannerQuery(origin: stationPoint(from), destination: stationPoint(to), departureMinutes: at))
        .journeys;

    test('Ariana → Place de la République: direct métro M2 is offered', () {
      final js = plan('Ariana', 'Place de la République');
      expect(js.any((j) => j.rideCount == 1 && j.rides.first.line!.ref == 'M2'), isTrue);
    });

    test('Tunis Marine → La Marsa Plage uses the TGM', () {
      final js = plan('Tunis Marine', 'La Marsa Plage');
      expect(js.any((j) => j.rides.any((r) => r.line!.ref == 'TGM')), isTrue);
    });

    test('Tunis Ville → Hammam Lif uses the Banlieue Sud train', () {
      final js = plan('Tunis Ville', 'Hammam Lif');
      expect(js.any((j) => j.rides.any((r) => r.line!.ref == 'A')), isTrue);
    });

    test('Ben Arous → Ariana: a journey exists, each leg is consistent', () {
      final js = plan('Ben Arous', 'Ariana');
      expect(js, isNotEmpty);
      for (final j in js) {
        expect(j.rideCount, lessThanOrEqualTo(RoutingParameters.maxRides));
        // Legs are chained: each leg starts where the previous one ended.
        for (var i = 1; i < j.legs.length; i++) {
          expect(distanceMeters(j.legs[i - 1].toPoint, j.legs[i].fromPoint), lessThan(1));
        }
        expect(j.totalMinutes, closeTo(j.walkMinutes + j.waitMinutes + j.rideMinutes, 1e-6));
      }
    });

    test('profiles reorder but keep the same estimates', () {
      final js = plan('Ben Arous', 'Ariana');
      final fast = rankJourneys(js, TravelProfile.rapide);
      final eco = rankJourneys(js, TravelProfile.economique);
      expect(fast.first.totalMinutes, lessThanOrEqualTo(fast.last.totalMinutes));
      expect(eco.first.rideCount, lessThanOrEqualTo(eco.last.rideCount));
    });

    test('planning is fast enough on a phone-sized budget', () {
      final sw = Stopwatch()..start();
      plan('Intilaka', 'El Mourouj 4');
      plan('Bougatfa-Sidi Hassine', 'La Marsa Plage');
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });
  });
}
