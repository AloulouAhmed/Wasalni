// Pick any point on the map: the user moves the map under a fixed pin, sees
// how many stops are within walking distance, then confirms.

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

  @override
  Widget build(BuildContext context) {
    final inside = GrandTunisArea.contains(_center);
    final nearby = inside ? widget.data.planner.stopGrid.within(_center, RoutingParameters.maxAccessMeters) : const [];
    final nearestPlace = inside ? widget.data.search.nearest(_center, maxMeters: 800) : null;
    final color = widget.isOrigin ? AppColors.origin : AppColors.alert;

    String status;
    var ok = inside;
    if (!inside) {
      status = 'Ce point est hors du Grand Tunis : Wasalni ne couvre que le Grand Tunis.';
    } else if (nearby.isEmpty) {
      final n = widget.data.planner.stopGrid.nearest(_center, maxMeters: 20000);
      final name = n == null ? '' : ' (le plus proche : ${widget.data.network.stops[n.index].name}, '
          '${formatMeters(n.distanceMeters)})';
      status = 'Aucun arrêt connu à moins de 1,5 km$name. Aucun itinéraire en transport ne pourra être proposé.';
    } else {
      final first = nearby.first;
      status = '${nearby.length} arrêt(s) à moins de 1,5 km. Le plus proche : '
          '${widget.data.network.stops[first.index].name} (${formatMeters(first.distanceMeters)} à vol d’oiseau).';
    }
    if (!inside) ok = false;

    return Scaffold(
      appBar: AppBar(title: Text(widget.isOrigin ? 'Choisir le départ' : 'Choisir l’arrivée')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: toLatLng(_center),
                    initialZoom: widget.initial == null ? 12.5 : 15,
                    minZoom: 9,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                    onPositionChanged: (camera, hasGesture) => setState(() => _center = toGeoPoint(camera.center)),
                  ),
                  children: [
                    osmTiles(),
                    MarkerLayer(markers: [
                      for (final s in nearby.take(30))
                        stopMarker(widget.data.network.stops[s.index].point, AppColors.nightBlue, size: 10),
                    ]),
                    const OsmAttribution(),
                  ],
                ),
                // Fixed pin in the centre: the tip of the pin is the chosen point.
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 44),
                      child: Icon(Icons.location_on, size: 48, color: color),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Déplacez la carte pour placer l’épingle.',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                if (nearestPlace != null) Text('Près de : ${nearestPlace.name}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(status, style: TextStyle(color: (inside && nearby.isNotEmpty) ? AppColors.ink : AppColors.alert)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.check),
                  label: Text(widget.isOrigin ? 'Valider ce départ' : 'Valider cette arrivée'),
                  onPressed: !ok
                      ? null
                      : () => Navigator.pop(
                            context,
                            Place(
                              name: nearestPlace == null ? 'Point sur la carte' : 'Près de ${nearestPlace.name}',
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
    );
  }
}
