// Home screen, "map first": the map fills the screen, a floating card at the
// top holds departure/arrival, a floating card at the bottom holds the time,
// the profile and the search button.

import 'package:flutter/services.dart';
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

/// Icon of each profile, shared with the results screen.
IconData profileIcon(TravelProfile p) => switch (p) {
  TravelProfile.rapide => Icons.bolt_rounded,
  TravelProfile.economique => Icons.alt_route_rounded,
  TravelProfile.confortable => Icons.airline_seat_recline_normal_rounded,
};

/// Selector Rapide / Économique / Confortable: three equal tiles with the
/// icon above the label (labels never wrap on narrow phones).
class ProfileSelector extends StatelessWidget {
  const ProfileSelector({super.key, required this.value, required this.onChanged});
  final TravelProfile value;
  final ValueChanged<TravelProfile> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(Radii.m + 2)),
      child: Row(
        children: [
          for (final p in TravelProfile.values)
            Expanded(
              child: Semantics(
                selected: p == value,
                button: true,
                label: 'Profil ${p.label}',
                excludeSemantics: true,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    color: p == value ? AppColors.nightBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(Radii.m - 2),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Radii.m - 2),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(p);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Icon(profileIcon(p), size: 20, color: p == value ? Colors.white : AppColors.inkMuted),
                          const SizedBox(height: 2),
                          Text(
                            p.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p == value ? Colors.white : AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.data});
  final AppData data;

  @override
  State<PlannerScreen> createState() => PlannerScreenState();
}

class PlannerScreenState extends State<PlannerScreen> {
  final _map = MapController();
  final _stackKey = GlobalKey();
  final _topPanelKey = GlobalKey();
  final _bottomPanelKey = GlobalKey();
  final _store = SavedTripsStore();
  Place? _origin;
  Place? _destination;

  /// null = "Maintenant".
  TimeOfDay? _time;
  TravelProfile _profile = TravelProfile.rapide;
  List<SavedTrip> _recents = [];

  @override
  void initState() {
    super.initState();
    _loadRecents();
  }

  Future<void> _loadRecents() async {
    final r = await _store.recents();
    if (mounted) setState(() => _recents = r.take(3).toList());
  }

  /// Called from "Mes trajets": fills both fields and launches the search.
  void loadTrip(SavedTrip trip) {
    _fill(trip);
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  void _fill(SavedTrip trip) {
    setState(() {
      _origin = trip.origin;
      _destination = trip.destination;
    });
    _fitMarkers();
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
    HapticFeedback.selectionClick();
    setState(() {
      final o = _origin;
      _origin = _destination;
      _destination = o;
    });
  }

  /// Frames A and B in the part of the map left visible between the two
  /// floating panels (measured, so it adapts to any screen size).
  void _fitMarkers() {
    final pts = [?_origin?.point, ?_destination?.point].map(toLatLng).toList();
    if (pts.isEmpty) return;
    // Wait one frame so the panels have their final size.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
      final top = _topPanelKey.currentContext?.findRenderObject() as RenderBox?;
      final bottom = _bottomPanelKey.currentContext?.findRenderObject() as RenderBox?;
      if (stack == null || top == null || bottom == null || !stack.hasSize) return;
      final topEdge = stack.globalToLocal(top.localToGlobal(Offset(0, top.size.height))).dy;
      final bottomEdge = stack.globalToLocal(bottom.localToGlobal(Offset.zero)).dy;
      try {
        _map.fitCamera(
          CameraFit.coordinates(
            coordinates: pts,
            maxZoom: 15,
            padding: EdgeInsets.fromLTRB(48, topEdge + 64, 48, stack.size.height - bottomEdge + 28),
          ),
        );
      } catch (_) {
        // Map not laid out yet: it keeps its current view.
      }
    });
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
      helpText: 'HEURE DE DÉPART',
      cancelText: 'Annuler',
      confirmText: 'Valider',
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null) setState(() => _time = t);
  }

  Future<void> _search() async {
    if (_origin == null || _destination == null) return;
    final t = _time ?? TimeOfDay.now();
    final trip = SavedTrip(_origin!, _destination!);
    await _store.addRecent(trip);
    if (!mounted) return;
    await Navigator.push(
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
    _loadRecents();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar,
      child: Scaffold(
        body: Stack(
          key: _stackKey,
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _map,
                options: const MapOptions(
                  initialCenter: tunisCenter,
                  initialZoom: 11.3,
                  minZoom: 9,
                  interactionOptions: mapInteraction,
                ),
                children: [
                  osmTiles(),
                  MarkerLayer(
                    markers: [
                      if (_origin != null) letterMarker(_origin!.point, isOrigin: true),
                      if (_destination != null) letterMarker(_destination!.point, isOrigin: false),
                    ],
                  ),
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyedSubtree(key: _topPanelKey, child: _buildTripCard()),
                    if (_recents.isNotEmpty && (_origin == null || _destination == null)) _buildRecents(),
                    const OsmAttribution(alignment: Alignment.centerRight),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(Space.m),
                child: KeyedSubtree(key: _bottomPanelKey, child: _buildOptionsCard()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripCard() {
    final text = Theme.of(context).textTheme;
    return FloatingPanel(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.s, Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _BrandMark(),
              const SizedBox(width: Space.s),
              Text('Wasalni', style: text.titleMedium!.copyWith(letterSpacing: -0.2)),
              const Spacer(),
              const InfoPill('Grand Tunis', icon: Icons.location_city_rounded, color: AppColors.nightBlue),
              const SizedBox(width: Space.s),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(right: Space.m),
                child: RouteConnector(height: 42),
              ),
              Expanded(
                child: Column(
                  children: [
                    _PlaceField(
                      hint: 'D’où partez-vous ?',
                      label: 'Départ',
                      place: _origin,
                      onTap: () => _choose(true),
                    ),
                    const SizedBox(height: Space.s),
                    _PlaceField(
                      hint: 'Où allez-vous ?',
                      label: 'Arrivée',
                      place: _destination,
                      onTap: () => _choose(false),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.xs),
              IconButton(
                tooltip: 'Inverser départ et arrivée',
                icon: const Icon(Icons.swap_vert_rounded),
                onPressed: (_origin == null && _destination == null) ? null : _swap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecents() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(top: Space.s),
        itemCount: _recents.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.s),
        itemBuilder: (context, i) {
          final t = _recents[i];
          return ActionChip(
            avatar: const Icon(Icons.history_rounded, size: 16),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text('${t.origin.name} → ${t.destination.name}', overflow: TextOverflow.ellipsis),
            ),
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
            backgroundColor: AppColors.surface,
            side: BorderSide.none,
            elevation: 2,
            shadowColor: const Color(0x330C2440),
            shape: const StadiumBorder(),
            onPressed: () => _fill(t),
          );
        },
      ),
    );
  }

  Widget _buildOptionsCard() {
    final ready = _origin != null && _destination != null;
    final timeLabel = _time == null ? 'Partir maintenant' : 'Départ à ${formatClock(_time!.hour * 60 + _time!.minute)}';
    return FloatingPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_rounded, size: 20),
                  label: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(timeLabel, style: const TextStyle(fontSize: 14.5)),
                  ),
                  onPressed: _pickTime,
                ),
              ),
              if (_time != null) ...[
                const SizedBox(width: Space.s),
                IconButton.filledTonal(
                  tooltip: 'Partir maintenant',
                  icon: const Icon(Icons.restart_alt_rounded),
                  onPressed: () => setState(() => _time = null),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.m),
          ProfileSelector(value: _profile, onChanged: (p) => setState(() => _profile = p)),
          const SizedBox(height: Space.s),
          Text(
            _profile.explanation,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: Space.m),
          FilledButton.icon(
            icon: const Icon(Icons.search_rounded),
            label: const Text('Rechercher un itinéraire'),
            onPressed: ready ? _search : null,
          ),
        ],
      ),
    );
  }
}

/// Small rounded square logo used in headers.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.nightBlue, AppColors.turquoise],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.near_me_rounded, size: 16, color: Colors.white),
    );
  }
}

class _PlaceField extends StatelessWidget {
  const _PlaceField({required this.hint, required this.label, required this.place, required this.onTap});
  final String hint;
  final String label;
  final Place? place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final empty = place == null;
    return Semantics(
      button: true,
      label: empty ? '$label : $hint' : '$label : ${place!.name}',
      child: Material(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(Radii.m),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.m),
          onTap: onTap,
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            alignment: Alignment.centerLeft,
            child: Text(
              empty ? hint : place!.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: empty ? FontWeight.w500 : FontWeight.w700,
                color: empty ? AppColors.inkFaint : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
