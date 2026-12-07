// Recommendation profiles: they only ORDER the candidate journeys; they never
// change the estimated durations shown to the user (pure Dart).

import '../config/parameters.dart';
import 'journey.dart';

enum TravelProfile {
  rapide('Rapide', 'Durée totale estimée la plus courte.'),
  economique(
    'Économique',
    'Le moins de véhicules possible, puis la durée. Heuristique grossière : '
        'les prix et les règles de billetterie ne sont pas pris en compte.',
  ),
  confortable(
    'Confortable',
    'Moins de correspondances et de marche, et préférence pour les durées '
        'les mieux sourcées.',
  );

  const TravelProfile(this.label, this.explanation);
  final String label;
  final String explanation;
}

/// Comfort-adjusted minutes (used for ranking only).
double comfortScore(Journey j) {
  final lowConfidenceRides = j.rides.where((r) {
    final f = r.line!.frequency;
    return f == null ||
        f.confidence == Confidence.low ||
        (r.line!.sourcedSegmentMinutes == null && RoutingParameters.speeds[r.mode]!.confidence == Confidence.low);
  }).length;
  return j.totalMinutes +
      j.transferCount * RoutingParameters.comfortTransferPenaltyMinutes +
      j.walkMinutes * (RoutingParameters.comfortWalkWeight - 1) +
      lowConfidenceRides * RoutingParameters.comfortLowConfidencePenaltyMinutes;
}

/// Sorts journeys for [profile] and keeps at most maxResults.
/// The first one is the recommended option.
List<Journey> rankJourneys(List<Journey> journeys, TravelProfile profile) {
  final list = [...journeys];
  int compare(Journey a, Journey b) {
    switch (profile) {
      case TravelProfile.rapide:
        return a.totalMinutes.compareTo(b.totalMinutes);
      case TravelProfile.economique:
        // Walk-only (0 vehicles) first if available, then fewest vehicles.
        final byRides = a.rideCount.compareTo(b.rideCount);
        return byRides != 0 ? byRides : a.totalMinutes.compareTo(b.totalMinutes);
      case TravelProfile.confortable:
        return comfortScore(a).compareTo(comfortScore(b));
    }
  }

  list.sort(compare);
  return list.take(RoutingParameters.maxResults).toList();
}
