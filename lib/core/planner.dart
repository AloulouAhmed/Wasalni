// Journey planner: FREQUENCY-BASED ROUTING INSPIRED BY RAPTOR (pure Dart).
//
// Important: this does NOT compute scheduled departures. Most lines have no
// reliable timetable, so each line is described by an average interval
// between vehicles (lib/config/parameters.dart). Boarding a line costs its
// estimated average wait (interval ÷ 2, rule M0) plus the estimated riding
// time. All results are ESTIMATES.
//
// How it works — "rounds", like the RAPTOR algorithm (Delling et al., 2012):
//   round 0 : walk from the origin to every nearby stop (access).
//   round 1 : from those stops, take ONE vehicle → stops reachable directly.
//             Then walk ≤ 400 m to nearby stops (transfer).
//   round 2 : from the stops reached in round 1, take a SECOND vehicle …
//   …         up to RoutingParameters.maxRides vehicles (3 transfers).
// After each round we know the best way to reach every stop with exactly that
// number of vehicles. Finally we walk from the stops near the destination
// (egress). One candidate journey per number of vehicles comes out, so the
// user can compare "direct but slower" with "one transfer but faster".
//
// Each line is scanned at most once per round and only forwards along its
// stop order, so loops and circular lines cannot create infinite journeys.

import '../config/parameters.dart';
import 'geo.dart';
import 'journey.dart';
import 'network.dart';
import 'spatial_grid.dart';

/// How the planner compares two partial journeys while searching.
enum CostMode {
  /// Pure estimated time.
  time,

  /// Time + penalties for walking and low-confidence lines (comfort-oriented
  /// search, to produce a different alternative).
  comfort,
}

class PlannerQuery {
  const PlannerQuery({
    required this.origin,
    required this.destination,
    required this.departureMinutes,
    this.originName = 'Départ',
    this.destinationName = 'Arrivée',
  });

  final GeoPoint origin;
  final GeoPoint destination;

  /// Departure time, minutes after midnight (used only for service hours).
  final int departureMinutes;
  final String originName;
  final String destinationName;
}

class FrequencyPlanner {
  FrequencyPlanner(this.network) {
    stopGrid = SpatialGrid([for (final s in network.stops) s.point]);
    _precomputeRideTimes();
    _precomputeTransfers();
  }

  final Network network;
  late final SpatialGrid stopGrid;

  /// _cumMinutes[line][p] = estimated minutes from the line's first stop to
  /// its p-th stop (prefix sums, so any segment time is one subtraction).
  late final List<List<double>> _cumMinutes;
  late final List<List<double>> _cumMeters;

  /// For each stop: nearby stops reachable on foot (transfer), with minutes.
  late final List<List<({int stop, double minutes, double meters})>> _transfers;

  // ------------------------------------------------------------ setup ----
  void _precomputeRideTimes() {
    _cumMinutes = [];
    _cumMeters = [];
    for (final line in network.lines) {
      final mins = <double>[0];
      final meters = <double>[0];
      final speed = RoutingParameters.speeds[line.mode]!.kmPerHour * 1000 / 60; // m/min
      for (var p = 1; p < line.stopIds.length; p++) {
        final d = distanceMeters(network.stops[line.stopIds[p - 1]].point, network.stops[line.stopIds[p]].point);
        final sourced = line.sourcedSegmentMinutes;
        final segment = (sourced != null && p - 1 < sourced.length) ? sourced[p - 1] : d / speed;
        mins.add(mins.last + segment);
        meters.add(meters.last + d);
      }
      _cumMinutes.add(mins);
      _cumMeters.add(meters);
    }
  }

  void _precomputeTransfers() {
    _transfers = List.generate(network.stops.length, (s) {
      return [
        for (final n in stopGrid.within(network.stops[s].point, RoutingParameters.maxTransferMeters))
          if (n.index != s)
            (stop: n.index, minutes: walkingMinutes(n.distanceMeters), meters: walkingMeters(n.distanceMeters)),
      ];
    });
  }

  /// Stops around [p] (P1): the first radius containing enough stops is used.
  List<NearbyItem> accessStops(GeoPoint p) {
    var found = <NearbyItem>[];
    for (final r in RoutingParameters.accessRadiiMeters) {
      found = stopGrid.within(p, r);
      if (found.length >= RoutingParameters.minAccessStops) break;
    }
    return found;
  }

  // ------------------------------------------------------------- plan ----
  /// Computes candidate journeys. Ranking by profile is done in ranking.dart.
  PlanResult plan(PlannerQuery q) {
    if (!GrandTunisArea.contains(q.origin) || !GrandTunisArea.contains(q.destination)) {
      return PlanResult(journeys: const [], failure: PlanFailure.outsideArea);
    }
    final directMeters = distanceMeters(q.origin, q.destination);
    final walkOnly = directMeters <= RoutingParameters.walkOnlyMaxMeters
        ? Journey([
            Leg.walk(
              fromName: q.originName,
              toName: q.destinationName,
              fromPoint: q.origin,
              toPoint: q.destination,
              minutes: walkingMinutes(directMeters),
              meters: walkingMeters(directMeters),
            ),
          ])
        : null;

    final access = accessStops(q.origin);
    final egress = accessStops(q.destination);
    if (access.isEmpty || egress.isEmpty) {
      ({String name, double meters})? nearestInfo(GeoPoint p) {
        final n = stopGrid.nearest(p, maxMeters: 20000);
        return n == null ? null : (name: network.stops[n.index].name, meters: n.distanceMeters);
      }

      return PlanResult(
        journeys: [?walkOnly],
        failure: walkOnly != null ? null : (access.isEmpty ? PlanFailure.noOriginStop : PlanFailure.noDestinationStop),
        nearestOriginStop: access.isEmpty ? nearestInfo(q.origin) : null,
        nearestDestinationStop: egress.isEmpty ? nearestInfo(q.destination) : null,
      );
    }

    // Several searches with different settings give a varied set of options.
    final candidates = <Journey>[];
    void addAll(Iterable<Journey> js) => candidates.addAll(js);

    final fastest = _search(q, access, egress, CostMode.time, const {}, const {});
    addAll(fastest);
    addAll(_search(q, access, egress, CostMode.comfort, const {}, const {}));
    // Rail-only alternative (métro, TGM, trains) when one exists.
    addAll(_search(q, access, egress, CostMode.time, const {}, {TransportMode.bus}));
    // Alternative avoiding the main line of the fastest option.
    if (fastest.isNotEmpty) {
      final best = fastest.reduce((a, b) => a.totalMinutes <= b.totalMinutes ? a : b);
      final main = best.rides.reduce((a, b) => a.minutes >= b.minutes ? a : b).line!;
      addAll(_search(q, access, egress, CostMode.time, {'${main.mode.name}|${main.ref}'}, const {}));
    }
    if (walkOnly != null) candidates.add(walkOnly);

    // Remove duplicates and options that are clearly unreasonable.
    final unique = <String, Journey>{};
    for (final j in candidates) {
      final key = j.signature.isEmpty ? 'walk' : j.signature;
      final existing = unique[key];
      if (existing == null || j.totalMinutes < existing.totalMinutes) unique[key] = j;
    }
    final list = unique.values.toList();
    if (list.isEmpty) {
      return PlanResult(journeys: const [], failure: PlanFailure.noJourney);
    }
    final best = list.map((j) => j.totalMinutes).reduce((a, b) => a < b ? a : b);
    list.removeWhere((j) => j.totalMinutes > best * 1.8 + 15);
    return PlanResult(journeys: list);
  }

  // ------------------------------------------------------- one search ----
  static const double _inf = double.infinity;

  List<Journey> _search(
    PlannerQuery q,
    List<NearbyItem> access,
    List<NearbyItem> egress,
    CostMode mode,
    Set<String> bannedRefs,
    Set<TransportMode> bannedModes,
  ) {
    final n = network.stops.length;
    const kMax = RoutingParameters.maxRides;

    // Labels per round: estimated elapsed minutes and search cost.
    final time = List.generate(kMax + 1, (_) => List<double>.filled(n, _inf));
    final cost = List.generate(kMax + 1, (_) => List<double>.filled(n, _inf));
    final parent = List.generate(kMax + 1, (_) => List<_Parent?>.filled(n, null));
    final bestCost = List<double>.filled(n, _inf);

    double walkCost(double minutes) =>
        mode == CostMode.comfort ? minutes * RoutingParameters.comfortWalkWeight : minutes;

    // Round 0: access walks.
    var marked = <int>{};
    for (final a in access) {
      final t = walkingMinutes(a.distanceMeters);
      time[0][a.index] = t;
      cost[0][a.index] = walkCost(t);
      bestCost[a.index] = cost[0][a.index];
      parent[0][a.index] = _Parent.access(walkingMeters(a.distanceMeters));
      marked.add(a.index);
    }

    // Egress lookup: stop → straight-line distance to destination.
    final egressMeters = {for (final e in egress) e.index: e.distanceMeters};
    var bestTarget = _inf;

    for (var k = 1; k <= kMax && marked.isNotEmpty; k++) {
      // Lines to scan: those passing through a stop marked in round k-1,
      // starting from the earliest marked position on each line.
      final queue = <int, int>{};
      for (final s in marked) {
        for (final lp in network.linesAtStop[s]) {
          final cur = queue[lp.lineIndex];
          if (cur == null || lp.position < cur) queue[lp.lineIndex] = lp.position;
        }
      }
      final improvedByRide = <int>{};

      for (final entry in queue.entries) {
        final l = entry.key;
        final line = network.lines[l];
        final freq = line.frequency;
        if (freq == null) continue; // excluded line (no approved parameter)
        if (bannedModes.contains(line.mode) || bannedRefs.contains('${line.mode.name}|${line.ref}')) continue;

        final wait = freq.averageWaitMinutes;
        final lowConfidence =
            freq.confidence == Confidence.low ||
            (line.sourcedSegmentMinutes == null && RoutingParameters.speeds[line.mode]!.confidence == Confidence.low);
        final boardingPenalty = mode == CostMode.comfort
            ? RoutingParameters.comfortTransferPenaltyMinutes +
                  (lowConfidence ? RoutingParameters.comfortLowConfidencePenaltyMinutes : 0)
            : 0.0;
        final cum = _cumMinutes[l];
        var boardPos = -1;
        var boardTime = 0.0, boardCost = 0.0;

        for (var p = entry.value; p < line.stopIds.length; p++) {
          final s = line.stopIds[p];
          // 1) Arrive at p by staying on board.
          if (boardPos >= 0) {
            final ride = cum[p] - cum[boardPos];
            final arrT = boardTime + ride, arrC = boardCost + ride;
            if (arrC < cost[k][s] && arrC < bestCost[s] && arrC < bestTarget) {
              time[k][s] = arrT;
              cost[k][s] = arrC;
              parent[k][s] = _Parent.ride(l, boardPos, p, wait);
              bestCost[s] = arrC;
              improvedByRide.add(s);
            }
          }
          // 2) (Re)board at p using the label of the previous round.
          final prevT = time[k - 1][s];
          if (prevT == _inf) continue;
          if (!_inService(freq, q.departureMinutes + prevT + wait)) continue;
          final candT = prevT + wait;
          final candC = cost[k - 1][s] + wait + boardingPenalty;
          final onboardC = boardPos >= 0 ? boardCost + (cum[p] - cum[boardPos]) : _inf;
          if (candC < onboardC) {
            boardPos = p;
            boardTime = candT;
            boardCost = candC;
          }
        }
      }

      // Walking transfers from stops just reached by a vehicle.
      final newlyMarked = <int>{...improvedByRide};
      for (final s in improvedByRide) {
        for (final tr in _transfers[s]) {
          final c = cost[k][s] + walkCost(tr.minutes);
          if (c < cost[k][tr.stop] && c < bestCost[tr.stop] && c < bestTarget) {
            time[k][tr.stop] = time[k][s] + tr.minutes;
            cost[k][tr.stop] = c;
            parent[k][tr.stop] = _Parent.transfer(s, tr.meters);
            bestCost[tr.stop] = c;
            newlyMarked.add(tr.stop);
          }
        }
      }
      // Target pruning: best complete journey cost so far.
      for (final e in egressMeters.entries) {
        if (cost[k][e.key] < _inf) {
          final c = cost[k][e.key] + walkCost(walkingMinutes(e.value));
          if (c < bestTarget) bestTarget = c;
        }
      }
      marked = newlyMarked;
    }

    // One journey per number of vehicles: best egress stop for that round.
    final journeys = <Journey>[];
    for (var k = 1; k <= kMax; k++) {
      int? bestStop;
      var bestC = _inf;
      for (final e in egressMeters.entries) {
        if (cost[k][e.key] == _inf) continue;
        final c = cost[k][e.key] + walkCost(walkingMinutes(e.value));
        if (c < bestC) {
          bestC = c;
          bestStop = e.key;
        }
      }
      if (bestStop != null) {
        journeys.add(_reconstruct(q, k, bestStop, egressMeters[bestStop]!, parent));
      }
    }
    return journeys;
  }

  /// Is boarding allowed at this clock time? Lines without sourced service
  /// hours are always allowed (the UI warns that hours are unknown).
  bool _inService(FrequencyParameter f, double clockMinutes) {
    final start = f.serviceStartMinutes, end = f.serviceEndMinutes;
    if (start == null || end == null) return true;
    final clock = clockMinutes % 1440;
    return clock >= start && clock <= end + RoutingParameters.serviceEndToleranceMinutes;
  }

  Journey _reconstruct(
    PlannerQuery q,
    int round,
    int egressStop,
    double egressStraightMeters,
    List<List<_Parent?>> parent,
  ) {
    final legs = <Leg>[];
    final stops = network.stops;
    // Final walk to the destination.
    legs.add(
      Leg.walk(
        fromName: stops[egressStop].name,
        toName: q.destinationName,
        fromPoint: stops[egressStop].point,
        toPoint: q.destination,
        minutes: walkingMinutes(egressStraightMeters),
        meters: walkingMeters(egressStraightMeters),
      ),
    );
    var cur = egressStop;
    var k = round;
    while (true) {
      final par = parent[k][cur]!;
      switch (par.kind) {
        case _ParentKind.transfer:
          final from = par.fromStop;
          legs.add(
            Leg.walk(
              fromName: stops[from].name,
              toName: stops[cur].name,
              fromPoint: stops[from].point,
              toPoint: stops[cur].point,
              minutes: par.meters / (RoutingParameters.walkKmPerHour * 1000 / 60),
              meters: par.meters,
            ),
          );
          cur = from;
        case _ParentKind.ride:
          final line = network.lines[par.line];
          final ids = line.stopIds.sublist(par.boardPos, par.alightPos + 1);
          legs.add(
            Leg.ride(
              line: line,
              stopIds: ids,
              fromName: stops[ids.first].name,
              toName: stops[ids.last].name,
              fromPoint: stops[ids.first].point,
              toPoint: stops[ids.last].point,
              waitMinutes: par.wait,
              minutes: _cumMinutes[par.line][par.alightPos] - _cumMinutes[par.line][par.boardPos],
              meters: _cumMeters[par.line][par.alightPos] - _cumMeters[par.line][par.boardPos],
            ),
          );
          cur = ids.first;
          k -= 1;
        case _ParentKind.access:
          legs.add(
            Leg.walk(
              fromName: q.originName,
              toName: stops[cur].name,
              fromPoint: q.origin,
              toPoint: stops[cur].point,
              minutes: par.meters / (RoutingParameters.walkKmPerHour * 1000 / 60),
              meters: par.meters,
            ),
          );
          return Journey(legs.reversed.where((l) => !l.isWalk || l.meters >= 1).toList());
      }
    }
  }
}

enum _ParentKind { access, ride, transfer }

/// How a stop was reached in a given round (used to rebuild the journey).
class _Parent {
  _Parent.access(this.meters)
    : kind = _ParentKind.access,
      line = -1,
      boardPos = -1,
      alightPos = -1,
      wait = 0,
      fromStop = -1;
  _Parent.ride(this.line, this.boardPos, this.alightPos, this.wait)
    : kind = _ParentKind.ride,
      meters = 0,
      fromStop = -1;
  _Parent.transfer(this.fromStop, this.meters)
    : kind = _ParentKind.transfer,
      line = -1,
      boardPos = -1,
      alightPos = -1,
      wait = 0;

  final _ParentKind kind;
  final int line, boardPos, alightPos, fromStop;
  final double wait;
  final double meters;
}
