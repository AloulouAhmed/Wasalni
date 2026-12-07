// Detail of one journey: map (coloured by mode, walking dashed) + steps.
// Each ride shows where its route comes from and where its timing comes from.

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../core/journey.dart';
import '../../data/app_data.dart';
import '../../data/saved_trips.dart';
import '../style.dart';
import '../widgets/common.dart';

class JourneyScreen extends StatelessWidget {
  const JourneyScreen({super.key, required this.data, required this.trip, required this.journey});
  final AppData data;
  final SavedTrip trip;
  final Journey journey;

  List<LatLng> _legPoints(Leg leg) => leg.isWalk
      ? [toLatLng(leg.fromPoint), toLatLng(leg.toPoint)]
      : [for (final s in leg.stopIds) toLatLng(data.network.stops[s].point)];

  @override
  Widget build(BuildContext context) {
    final allPoints = [for (final leg in journey.legs) ..._legPoints(leg)];
    return Scaffold(
      appBar: AppBar(title: Text('Itinéraire ${formatMinutes(journey.totalMinutes)}')),
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.38,
            child: FlutterMap(
              options: MapOptions(
                initialCameraFit: CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(allPoints),
                  padding: const EdgeInsets.all(40),
                  maxZoom: 16,
                ),
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              ),
              children: [
                osmTiles(),
                PolylineLayer(polylines: [
                  for (final leg in journey.legs)
                    Polyline(
                      points: _legPoints(leg),
                      color: modeColor(leg.mode),
                      strokeWidth: leg.isWalk ? 4 : 6,
                      pattern: leg.isWalk ? StrokePattern.dashed(segments: const [8, 8]) : const StrokePattern.solid(),
                    ),
                ]),
                MarkerLayer(markers: [
                  for (final leg in journey.rides) ...[
                    stopMarker(leg.fromPoint, modeColor(leg.mode)),
                    stopMarker(leg.toPoint, modeColor(leg.mode)),
                  ],
                  letterMarker(trip.origin.point, isOrigin: true),
                  letterMarker(trip.destination.point, isOrigin: false),
                ]),
                const OsmAttribution(),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _Summary(journey: journey),
                const SizedBox(height: 8),
                // Walking legs shorter than 20 m (stop = chosen place) are not worth a step.
                for (final leg in journey.legs)
                  if (!leg.isWalk) _RideStep(leg: leg, data: data) else if (leg.meters >= 20) _WalkStep(leg: leg),
                const SizedBox(height: 8),
                const NoticeBox(
                  'Tracé simplifié : les lignes sont dessinées d’arrêt en arrêt, pas sur les rues réelles. '
                  'La marche est estimée à vol d’oiseau × 1,3 à 4,5 km/h.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.journey});
  final Journey journey;

  @override
  Widget build(BuildContext context) {
    final j = journey;
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Durée totale estimée ${formatMinutes(j.totalMinutes)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text('Marche ${formatMinutes(j.walkMinutes, approx: false)} (${formatMeters(j.walkMeters)}) · '
                'attente estimée ${formatMinutes(j.waitMinutes, approx: false)} · '
                'trajet ${formatMinutes(j.rideMinutes, approx: false)}'),
            const SizedBox(height: 4),
            Text('Fiabilité de l’estimation : ${j.confidence.label}',
                style: TextStyle(color: j.confidence == Confidence.low ? AppColors.warning : AppColors.turquoise)),
          ],
        ),
      ),
    );
  }
}

/// Vertical coloured bar + content, like a timeline.
class _StepFrame extends StatelessWidget {
  const _StepFrame({required this.color, required this.icon, required this.dashed, required this.child});
  final Color color;
  final IconData icon;
  final bool dashed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Icon(icon, color: color),
                Expanded(
                  child: Container(
                    width: dashed ? 2 : 5,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: dashed ? color.withValues(alpha: 0.5) : color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 14), child: child)),
        ],
      ),
    );
  }
}

class _WalkStep extends StatelessWidget {
  const _WalkStep({required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    return _StepFrame(
      color: modeColor(TransportMode.walk),
      icon: Icons.directions_walk,
      dashed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Marcher ${formatMinutes(leg.minutes)} (${formatMeters(leg.meters)})',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('jusqu’à ${leg.toName}', style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }
}

class _RideStep extends StatelessWidget {
  const _RideStep({required this.leg, required this.data});
  final Leg leg;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final line = leg.line!;
    final freq = line.frequency!;
    final direction = data.network.stops[line.stopIds.last].name;
    final rideSource = line.runTimeSource ??
        '${RoutingParameters.speeds[line.mode]!.sourceLabel} '
            '(${RoutingParameters.speeds[line.mode]!.kmPerHour.round()} km/h)';
    const small = TextStyle(fontSize: 12, color: Colors.black54);
    return _StepFrame(
      color: modeColor(line.mode),
      icon: modeIcon(line.mode),
      dashed: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            LineBadge(line: line),
            const SizedBox(width: 8),
            Expanded(child: Text('direction $direction', style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 4),
          Text('Monter à ${leg.fromName}'),
          Text('Attente estimée ${formatMinutes(leg.waitMinutes)} '
              '(un passage toutes les ${freq.headwayMinutes.round()} min environ'
              '${freq.isAssumption ? ', hypothèse' : ''})'),
          Text('Trajet ${formatMinutes(leg.minutes)} · ${leg.stopCount} arrêt${leg.stopCount > 1 ? 's' : ''}'),
          Text('Descendre à ${leg.toName}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Tracé : ${line.provenance.label}', style: small),
          Text('Fréquence : ${freq.sourceLabel}', style: small),
          Text('Temps de trajet : $rideSource', style: small),
          if (freq.serviceStartMinutes == null)
            const Text('Heures de service inconnues : vérifiez sur place.',
                style: TextStyle(fontSize: 12, color: AppColors.warning)),
          for (final w in line.warnings) Text('⚠ $w', style: const TextStyle(fontSize: 12, color: AppColors.warning)),
        ],
      ),
    );
  }
}
