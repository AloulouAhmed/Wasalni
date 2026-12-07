// Pick any point on the map: the user moves the map under a fixed pin, sees
// how many stops are within walking distance, then confirms.

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../core/geo.dart';
import '../../core/place_search.dart';
import '../../data/app_data.dart';
import '../style.dart';
import '../widgets/common.dart';

class MapPickScreen extends StatefulWidget {
  const MapPickScreen({super.key, required this.data, required this.isOrigin, this.initial});
  final AppData data;
  final bool isOrigin;
  final GeoPoint? initial;

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  late GeoPoint _center = widget.initial ?? toGeoPoint(tunisCenter);
  bool _moving = false;

  @override
  Widget build(BuildContext context) {
    final inside = GrandTunisArea.contains(_center);
    final nearby = inside ? widget.data.planner.stopGrid.within(_center, RoutingParameters.maxAccessMeters) : const [];
    final nearestPlace = inside ? widget.data.search.nearest(_center, maxMeters: 800) : null;
    final color = widget.isOrigin ? AppColors.origin : AppColors.alert;

    // Status of the chosen point: ok / no stop nearby / outside the area.
    final IconData statusIcon;
    final Color statusColor;
    final String statusTitle;
    final String statusText;
    if (!inside) {
      statusIcon = Icons.block_rounded;
      statusColor = AppColors.alert;
      statusTitle = 'Hors du Grand Tunis';
      statusText = 'Wasalni ne couvre que le Grand Tunis. Déplacez l’épingle.';
    } else if (nearby.isEmpty) {
      final n = widget.data.planner.stopGrid.nearest(_center, maxMeters: 20000);
      statusIcon = Icons.warning_amber_rounded;
      statusColor = AppColors.warning;
      statusTitle = nearestPlace == null ? 'Aucun arrêt proche' : 'Près de ${nearestPlace.name}';
      statusText =
          'Aucun arrêt connu à moins de 1,5 km'
          '${n == null ? '' : ' (le plus proche : ${widget.data.network.stops[n.index].name}, ${formatMeters(n.distanceMeters)})'}'
          '. Aucun itinéraire en transport ne pourra être proposé.';
    } else {
      final first = nearby.first;
      statusIcon = Icons.check_circle_rounded;
      statusColor = AppColors.turquoise;
      statusTitle = nearestPlace == null ? 'Point sur la carte' : 'Près de ${nearestPlace.name}';
      statusText =
          '${nearby.length} arrêt${nearby.length > 1 ? 's' : ''} à moins de 1,5 km · le plus proche : '
          '${widget.data.network.stops[first.index].name} (${formatMeters(first.distanceMeters)} à vol d’oiseau)';
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: toLatLng(_center),
                  initialZoom: widget.initial == null ? 12.5 : 15,
                  minZoom: 9,
                  interactionOptions: mapInteraction,
                  onPositionChanged: (camera, hasGesture) => setState(() {
                    _center = toGeoPoint(camera.center);
                    _moving = hasGesture;
                  }),
                  onMapEvent: (e) {
                    if (e is MapEventMoveEnd || e is MapEventFlingAnimationEnd) setState(() => _moving = false);
                  },
                ),
                children: [
                  osmTiles(),
                  MarkerLayer(
                    markers: [
                      for (final s in nearby.take(30))
                        stopMarker(widget.data.network.stops[s.index].point, AppColors.nightBlue, size: 11),
                    ],
                  ),
                ],
              ),
            ),
            // Fixed pin: its tip is exactly the centre of the map.
            IgnorePointer(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSlide(
                      duration: const Duration(milliseconds: 150),
                      offset: Offset(0, _moving ? -0.12 : 0),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 52,
                        color: color,
                        shadows: const [Shadow(blurRadius: 8, color: Color(0x550C2440))],
                      ),
                    ),
                    const SizedBox(height: 52 - 6), // keeps the tip on the centre
                  ],
                ),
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
                    const SizedBox(width: Space.s),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: floatingShadow,
                      ),
                      child: Text(
                        widget.isOrigin ? 'Choisir le départ' : 'Choisir l’arrivée',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(Space.m),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const OsmAttribution(),
                      FloatingPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TintedIcon(statusIcon, color: statusColor, size: 40),
                                const SizedBox(width: Space.m),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(statusTitle, style: Theme.of(context).textTheme.titleMedium),
                                      const SizedBox(height: 2),
                                      Text(statusText, style: Theme.of(context).textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: Space.s),
                            Text(
                              'Déplacez la carte pour placer l’épingle.',
                              style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.inkFaint),
                            ),
                            const SizedBox(height: Space.m),
                            FilledButton.icon(
                              icon: const Icon(Icons.check_rounded),
                              label: Text(widget.isOrigin ? 'Valider ce départ' : 'Valider cette arrivée'),
                              onPressed: !inside
                                  ? null
                                  : () => Navigator.pop(
                                      context,
                                      Place(
                                        name: nearestPlace == null
                                            ? 'Point sur la carte'
                                            : 'Près de ${nearestPlace.name}',
                                        type: PlaceType.custom,
                                        subtitle: 'Point choisi sur la carte',
                                        point: _center,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
