// Detail of one journey: full-screen map (coloured by mode, walking dashed)
// with a draggable sheet showing the steps as a vertical timeline.
// Each ride keeps its sources (route provenance, frequency, riding time) in an
// expandable "Sources et fiabilité" section.

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../core/journey.dart';
import '../../data/app_data.dart';
import '../../data/saved_trips.dart';
import '../style.dart';
import '../widgets/common.dart';

/// Width of the timeline rail on the left of the steps.
const _railWidth = 36.0;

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
    final height = MediaQuery.of(context).size.height;
    final allPoints = [for (final leg in journey.legs) ..._legPoints(leg)];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                options: MapOptions(
                  initialCameraFit: CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints(allPoints),
                    // The bottom half of the screen is covered by the sheet.
                    padding: EdgeInsets.fromLTRB(40, 90, 40, height * 0.5 + 20),
                    maxZoom: 16,
                  ),
                  interactionOptions: mapInteraction,
                ),
                children: [
                  osmTiles(),
                  PolylineLayer(
                    polylines: [
                      // White casing under each ride for contrast with the map.
                      for (final leg in journey.rides)
                        Polyline(points: _legPoints(leg), color: Colors.white, strokeWidth: 10),
                      for (final leg in journey.legs)
                        Polyline(
                          points: _legPoints(leg),
                          color: modeColor(leg.mode),
                          strokeWidth: leg.isWalk ? 4 : 6,
                          pattern: leg.isWalk ? StrokePattern.dotted(spacingFactor: 2) : const StrokePattern.solid(),
                        ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      for (final leg in journey.rides) ...[
                        stopMarker(leg.fromPoint, modeColor(leg.mode)),
                        stopMarker(leg.toPoint, modeColor(leg.mode)),
                      ],
                      letterMarker(trip.origin.point, isOrigin: true),
                      letterMarker(trip.destination.point, isOrigin: false),
                    ],
                  ),
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Space.m),
                child: Row(
                  children: [
                    MapCircleButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Retour',
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    const OsmAttribution(alignment: Alignment.topRight),
                  ],
                ),
              ),
            ),
            DraggableScrollableSheet(
              initialChildSize: 0.5,
              minChildSize: 0.22,
              maxChildSize: 0.92,
              snap: true,
              snapSizes: const [0.22, 0.5, 0.92],
              builder: (context, scroll) => Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
                  boxShadow: floatingShadow,
                ),
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxl),
                  children: [
                    const _DragHandle(),
                    _Header(journey: journey),
                    const SizedBox(height: Space.l),
                    const Divider(),
                    const SizedBox(height: Space.l),
                    ..._timeline(),
                    const SizedBox(height: Space.l),
                    const NoticeBox(
                      'Tracé simplifié : les lignes sont dessinées d’arrêt en arrêt, pas sur les rues réelles. '
                      'La marche est estimée à vol d’oiseau × 1,3 à 4,5 km/h.',
                      color: AppColors.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the steps: departure, walks, rides (board → alight), arrival.
  List<Widget> _timeline() {
    final rows = <Widget>[
      _StopNode(name: trip.origin.name, caption: 'Départ', color: AppColors.origin, endpoint: true),
    ];
    // Name of the last stop where a ride ended (null before the first ride).
    String? lastAlightName;
    for (final leg in journey.legs) {
      if (leg.isWalk) {
        // Walking legs shorter than 20 m (stop = chosen place) are not worth a step.
        if (leg.meters >= 20) rows.add(_WalkSegment(leg: leg));
        continue;
      }
      final color = modeColor(leg.mode);
      if (leg.fromName != lastAlightName || rows.last is! _StopNode) {
        rows.add(_StopNode(name: leg.fromName, caption: 'Monter', color: color));
      } else {
        // Same stop as the previous alight: one "Correspondance" node instead of two.
        rows.removeLast();
        rows.add(_StopNode(name: leg.fromName, caption: 'Correspondance', color: color));
      }
      rows.add(_RideSegment(leg: leg, data: data));
      rows.add(_StopNode(name: leg.toName, caption: 'Descendre', color: color));
      lastAlightName = leg.toName;
    }
    rows.add(_StopNode(name: trip.destination.name, caption: 'Arrivée', color: AppColors.alert, endpoint: true));
    return rows;
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.symmetric(vertical: Space.m),
        decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(2)),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.journey});
  final Journey journey;

  @override
  Widget build(BuildContext context) {
    final j = journey;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Durée totale estimée', style: text.bodySmall),
        Text(formatMinutes(j.totalMinutes), style: text.headlineMedium),
        const SizedBox(height: Space.m),
        JourneyBar(journey: j, height: 10),
        const SizedBox(height: Space.m),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeaderStat(
              label: 'Marche',
              value: formatMinutes(j.walkMinutes, approx: false),
              sub: formatMeters(j.walkMeters),
            ),
            _HeaderStat(label: 'Attente estimée', value: formatMinutes(j.waitMinutes, approx: false)),
            _HeaderStat(label: 'Trajet', value: formatMinutes(j.rideMinutes, approx: false)),
          ],
        ),
        const SizedBox(height: Space.m),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ConfidencePill(j.confidence),
            if (j.usesAssumedWait)
              const InfoPill('Attente bus supposée', icon: Icons.help_outline_rounded, color: AppColors.warning),
            if (j.hasUnknownServiceHours)
              const InfoPill('Heures de service inconnues', icon: Icons.schedule_rounded, color: AppColors.warning),
          ],
        ),
      ],
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value, this.sub});
  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          Text(value, style: text.titleMedium),
          if (sub != null) Text(sub!, style: text.bodySmall!.copyWith(color: AppColors.inkFaint)),
        ],
      ),
    );
  }
}

// --------------------------------------------------------- timeline ----

/// A stop on the timeline: a circle on the rail + the stop name.
class _StopNode extends StatelessWidget {
  const _StopNode({required this.name, required this.caption, required this.color, this.endpoint = false});
  final String name;
  final String caption;
  final Color color;
  final bool endpoint;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: _railWidth,
          child: Center(
            child: Container(
              width: endpoint ? 18 : 16,
              height: endpoint ? 18 : 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: endpoint ? color : Colors.white,
                border: Border.all(color: endpoint ? Colors.white : color, width: endpoint ? 3 : 4),
                boxShadow: endpoint ? const [BoxShadow(color: Color(0x330C2440), blurRadius: 4)] : null,
              ),
            ),
          ),
        ),
        const SizedBox(width: Space.s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.inkFaint,
                ),
              ),
              Text(name, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}

/// A segment between two nodes: vertical line on the rail + content.
class _Segment extends StatelessWidget {
  const _Segment({required this.color, required this.dashed, required this.child});
  final Color color;
  final bool dashed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The content decides the height; the rail is stretched along it.
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: _railWidth,
          child: CustomPaint(
            painter: _RailPainter(color: color, dashed: dashed),
          ),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(_railWidth + Space.s, Space.m, 0, Space.m), child: child),
      ],
    );
  }
}

/// Draws the vertical rail: a thick solid line (ride) or dots (walk).
class _RailPainter extends CustomPainter {
  _RailPainter({required this.color, required this.dashed});
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final paint = Paint()..color = color;
    if (dashed) {
      for (var y = 5.0; y < size.height - 2; y += 9) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 3, -2, 6, size.height + 4), const Radius.circular(3)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) => old.color != color || old.dashed != dashed;
}

class _WalkSegment extends StatelessWidget {
  const _WalkSegment({required this.leg});
  final Leg leg;

  @override
  Widget build(BuildContext context) {
    return _Segment(
      color: modeColor(TransportMode.walk),
      dashed: true,
      child: Row(
        children: [
          const Icon(Icons.directions_walk_rounded, color: AppColors.inkMuted, size: 20),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Marcher ${formatMinutes(leg.minutes)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: ' · ${formatMeters(leg.meters)}',
                    style: const TextStyle(color: AppColors.inkMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RideSegment extends StatelessWidget {
  const _RideSegment({required this.leg, required this.data});
  final Leg leg;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final line = leg.line!;
    final freq = line.frequency!;
    final direction = data.network.stops[line.stopIds.last].name;
    final speed = RoutingParameters.speeds[line.mode]!;
    final rideSource = line.runTimeSource ?? '${speed.sourceLabel} (${speed.kmPerHour.round()} km/h)';
    final text = Theme.of(context).textTheme;

    return _Segment(
      color: modeColor(line.mode),
      dashed: false,
      child: Container(
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(Radii.m)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LineBadge(line: line, large: true),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'direction ', style: text.bodySmall),
                        TextSpan(text: direction, style: text.titleSmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            _Fact(
              icon: Icons.hourglass_bottom_rounded,
              text: 'Attente estimée ${formatMinutes(leg.waitMinutes)}',
              detail:
                  'un passage toutes les ${freq.headwayMinutes.round()} min environ'
                  '${freq.isAssumption ? ' (hypothèse)' : ''}',
            ),
            const SizedBox(height: Space.s),
            _Fact(
              icon: Icons.route_rounded,
              text: 'Trajet ${formatMinutes(leg.minutes)}',
              detail: '${leg.stopCount} arrêt${leg.stopCount > 1 ? 's' : ''}',
            ),
            if (freq.serviceStartMinutes == null) ...[
              const SizedBox(height: Space.s),
              const _Fact(
                icon: Icons.schedule_rounded,
                text: 'Heures de service inconnues',
                detail: 'vérifiez sur place',
                color: AppColors.warning,
              ),
            ],
            if (line.warnings.isNotEmpty) ...[
              const SizedBox(height: Space.s),
              for (final w in line.warnings)
                _Fact(icon: Icons.warning_amber_rounded, text: w, color: AppColors.warning),
            ],
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                title: const Text(
                  'Sources et fiabilité',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.nightBlue),
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SourceRow(label: 'Tracé', value: line.provenance.label),
                  _SourceRow(
                    label: 'Fréquence',
                    value:
                        '${freq.sourceLabel}'
                        '${freq.serviceStartMinutes == null ? '' : ' · service ${formatClock(freq.serviceStartMinutes!)}–${formatClock(freq.serviceEndMinutes!)}'}',
                  ),
                  _SourceRow(label: 'Temps de trajet', value: rideSource),
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xs, bottom: Space.s),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        InfoPill(
                          freq.isAssumption ? 'Attente : hypothèse' : 'Attente : sourcée',
                          color: freq.isAssumption ? AppColors.warning : AppColors.turquoise,
                        ),
                        InfoPill(
                          'Confiance attente ${freq.confidence.label}',
                          color: freq.confidence == Confidence.low ? AppColors.warning : AppColors.turquoise,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.detail, this.color = AppColors.ink});
  final IconData icon;
  final String text;
  final String? detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: color == AppColors.ink ? AppColors.inkMuted : color),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: text,
                  style: TextStyle(fontWeight: FontWeight.w600, color: color, fontSize: 13.5),
                ),
                if (detail != null)
                  TextSpan(
                    text: ' · $detail',
                    style: const TextStyle(color: AppColors.inkMuted, fontSize: 13),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.inkFaint,
            ),
          ),
          Text(value, style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted, height: 1.35)),
        ],
      ),
    );
  }
}
