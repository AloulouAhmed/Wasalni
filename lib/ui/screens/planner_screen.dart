// Home screen: map + departure/arrival fields + time + profile → Rechercher.

import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/place_search.dart';
import '../../core/ranking.dart';
import '../../data/app_data.dart';
import '../../data/saved_trips.dart';
import '../style.dart';
import '../widgets/common.dart';
import 'place_search_screen.dart';
import 'results_screen.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.data});
  final AppData data;

  @override
  State<PlannerScreen> createState() => PlannerScreenState();
}

class PlannerScreenState extends State<PlannerScreen> {
  final _map = MapController();
  Place? _origin;
  Place? _destination;

  /// null = "Maintenant".
  TimeOfDay? _time;
  TravelProfile _profile = TravelProfile.rapide;

  /// Called from "Mes trajets": fills both fields and launches the search.
  void loadTrip(SavedTrip trip) {
    setState(() {
      _origin = trip.origin;
      _destination = trip.destination;
    });
    _fitMarkers();
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  Future<void> _choose(bool isOrigin) async {
    final place = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PlaceSearchScreen(data: widget.data, isOrigin: isOrigin, initial: isOrigin ? _origin : _destination),
      ),
    );
    if (place == null) return;
    setState(() => isOrigin ? _origin = place : _destination = place);
    _fitMarkers();
  }

  void _swap() {
    setState(() {
      final o = _origin;
      _origin = _destination;
      _destination = o;
    });
  }

  void _fitMarkers() {
    final pts = [?_origin?.point, ?_destination?.point].map(toLatLng).toList();
    if (pts.isEmpty) return;
    try {
      if (pts.length == 1) {
        _map.move(pts.first, 14);
      } else {
        _map.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.all(50)));
      }
    } catch (_) {
      // Map not laid out yet: ignore, it will show the default view.
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
      helpText: 'Heure de départ',
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null) setState(() => _time = t);
  }

  void _search() {
    if (_origin == null || _destination == null) return;
    final now = TimeOfDay.now();
    final t = _time ?? now;
    final trip = SavedTrip(_origin!, _destination!);
    SavedTripsStore().addRecent(trip);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          data: widget.data,
          trip: trip,
          departureMinutes: t.hour * 60 + t.minute,
          departureIsNow: _time == null,
          initialProfile: _profile,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _origin != null && _destination != null;
    final timeLabel = _time == null
        ? 'Maintenant'
        : 'Départ à ${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Wasalni — Grand Tunis')),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: const MapOptions(
                initialCenter: tunisCenter,
                initialZoom: 11.5,
                minZoom: 9,
                interactionOptions: InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              ),
              children: [
                osmTiles(),
                MarkerLayer(markers: [
                  if (_origin != null) letterMarker(_origin!.point, isOrigin: true),
                  if (_destination != null) letterMarker(_destination!.point, isOrigin: false),
                ]),
                const OsmAttribution(),
              ],
            ),
          ),
          Material(
            elevation: 8,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            _PlaceField(
                              label: 'Départ',
                              place: _origin,
                              color: AppColors.origin,
                              onTap: () => _choose(true),
                            ),
                            const SizedBox(height: 8),
                            _PlaceField(
                              label: 'Arrivée',
                              place: _destination,
                              color: AppColors.alert,
                              onTap: () => _choose(false),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Inverser départ et arrivée',
                        icon: const Icon(Icons.swap_vert),
                        onPressed: _swap,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.schedule, size: 18),
                        label: Text(timeLabel),
                        onPressed: _pickTime,
                      ),
                      if (_time != null)
                        IconButton(
                          tooltip: 'Partir maintenant',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _time = null),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final p in TravelProfile.values)
                        ChoiceChip(
                          label: Text(p.label),
                          selected: _profile == p,
                          onSelected: (_) => setState(() => _profile = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    icon: const Icon(Icons.search),
                    label: const Text('Rechercher un itinéraire'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: ready ? _search : null,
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

class _PlaceField extends StatelessWidget {
  const _PlaceField({required this.label, required this.place, required this.color, required this.onTap});
  final String label;
  final Place? place;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.sand,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.circle, size: 12, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                place?.name ?? '$label : arrêt, quartier, lieu…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: place == null ? Colors.black45 : AppColors.ink, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
