// Result types of the planner: a journey made of legs (pure Dart).

import '../config/parameters.dart';
import 'geo.dart';
import 'network.dart';

/// A walking leg or a ride on one line.
class Leg {
  Leg.walk({
    required this.fromName,
    required this.toName,
    required this.fromPoint,
    required this.toPoint,
    required this.minutes,
    required this.meters,
  }) : line = null,
       stopIds = const [],
       waitMinutes = 0;

  Leg.ride({
    required TransitLine this.line,
    required this.stopIds,
    required this.fromName,
    required this.toName,
    required this.fromPoint,
    required this.toPoint,
    required this.waitMinutes,
    required this.minutes,
    required this.meters,
  });

  /// null for a walking leg.
  final TransitLine? line;

  /// Stops visited by a ride, board stop first, alight stop last.
  final List<int> stopIds;

  final String fromName;
  final String toName;
  final GeoPoint fromPoint;
  final GeoPoint toPoint;

  /// Estimated average wait before boarding (0 for walking).
  final double waitMinutes;

  /// Estimated walking or riding time (excluding the wait).
  final double minutes;

  /// Distance in metres (walking: estimated street distance).
  final double meters;

  bool get isWalk => line == null;
  TransportMode get mode => line?.mode ?? TransportMode.walk;

  /// Number of stops travelled (for rides).
  int get stopCount => stopIds.isEmpty ? 0 : stopIds.length - 1;
}

/// A complete door-to-door option.
class Journey {
  Journey(this.legs);

  final List<Leg> legs;

  Iterable<Leg> get rides => legs.where((l) => !l.isWalk);

  int get rideCount => rides.length;
  int get transferCount => rideCount == 0 ? 0 : rideCount - 1;

  double get walkMinutes => legs.where((l) => l.isWalk).fold(0, (s, l) => s + l.minutes);
  double get walkMeters => legs.where((l) => l.isWalk).fold(0, (s, l) => s + l.meters);
  double get waitMinutes => rides.fold(0, (s, l) => s + l.waitMinutes);
  double get rideMinutes => rides.fold(0, (s, l) => s + l.minutes);
  double get totalMinutes => walkMinutes + waitMinutes + rideMinutes;

  /// Weakest confidence among the values used: each ride's waiting time and
  /// its riding time (sourced run times count as medium). Walk-only = medium.
  Confidence get confidence {
    for (final r in rides) {
      final line = r.line!;
      final waitConfidence = line.frequency?.confidence ?? Confidence.low;
      final rideConfidence = line.sourcedSegmentMinutes != null
          ? Confidence.medium
          : (RoutingParameters.speeds[line.mode]?.confidence ?? Confidence.low);
      if (waitConfidence == Confidence.low || rideConfidence == Confidence.low) {
        return Confidence.low;
      }
    }
    return Confidence.medium;
  }

  bool get usesAssumedWait => rides.any((r) => r.line!.frequency?.isAssumption ?? true);

  /// Rides on lines whose service hours are unknown.
  bool get hasUnknownServiceHours => rides.any((r) => r.line!.frequency?.serviceStartMinutes == null);

  /// Unique signature used to remove duplicate options.
  String get signature =>
      legs.where((l) => !l.isWalk).map((l) => '${l.line!.id}:${l.stopIds.first}>${l.stopIds.last}').join('|');

  Set<TransportMode> get modes => {for (final r in rides) r.mode};
}

/// Why no journey could be produced.
enum PlanFailure {
  outsideArea('Point hors du Grand Tunis.'),
  noOriginStop('Aucun arrêt de transport à moins de 1,5 km du départ.'),
  noDestinationStop('Aucun arrêt de transport à moins de 1,5 km de l’arrivée.'),
  noJourney('Aucun itinéraire trouvé avec au plus 3 correspondances.');

  const PlanFailure(this.message);
  final String message;
}

/// Output of the planner.
class PlanResult {
  PlanResult({required this.journeys, this.failure, this.nearestOriginStop, this.nearestDestinationStop});

  final List<Journey> journeys;
  final PlanFailure? failure;

  /// When a point is too far from any stop: the nearest stop and distance.
  final ({String name, double meters})? nearestOriginStop;
  final ({String name, double meters})? nearestDestinationStop;
}
