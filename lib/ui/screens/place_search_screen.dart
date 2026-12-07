// Full-screen place search (offline): type a stop, neighbourhood or place.
// Also offers "Ma position" (GPS), "Sur la carte" and the recently used places.
// Pops with the chosen Place, or null.

import 'package:material_ui/material_ui.dart';

import '../../core/place_search.dart';
import '../../data/app_data.dart';
import '../../data/saved_trips.dart';
import '../location.dart';
import '../style.dart';
import '../widgets/common.dart';
import 'map_pick_screen.dart';

class PlaceSearchScreen extends StatefulWidget {
  const PlaceSearchScreen({super.key, required this.data, required this.isOrigin, this.initial});
  final AppData data;
  final bool isOrigin;
  final Place? initial;

  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState extends State<PlaceSearchScreen> {
  final _controller = TextEditingController();
  List<Place> _results = const [];
  List<Place> _recentPlaces = const [];
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _loadRecentPlaces();
  }

  /// Distinct places from the recent trips (most recent first).
  Future<void> _loadRecentPlaces() async {
    final trips = await SavedTripsStore().recents();
    final seen = <String>{};
    final places = <Place>[];
    for (final t in trips) {
      for (final p in [t.origin, t.destination]) {
        if (p.name == 'Ma position') continue; // a GPS fix is only valid once
        if (seen.add('${p.name}|${p.point}')) places.add(p);
      }
    }
    if (mounted) setState(() => _recentPlaces = places.take(6).toList());
  }

  void _onChanged(String text) => setState(() => _results = widget.data.search.search(text, limit: 15));

  Future<void> _useGps() async {
    setState(() => _locating = true);
    final r = await currentLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    if (r.point == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r.error!)));
      return;
    }
    Navigator.pop(
      context,
      Place(name: 'Ma position', type: PlaceType.custom, subtitle: 'Position GPS', point: r.point!),
    );
  }

  Future<void> _pickOnMap() async {
    final place = await Navigator.push<Place>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickScreen(data: widget.data, isOrigin: widget.isOrigin, initial: widget.initial?.point),
      ),
    );
    if (place != null && mounted) Navigator.pop(context, place);
  }

  static (IconData, Color) _visual(PlaceType t) => switch (t) {
    PlaceType.station => (Icons.tram_rounded, AppColors.nightBlue),
    PlaceType.arret => (Icons.directions_bus_rounded, const Color(0xFFE07A1F)),
    PlaceType.quartier => (Icons.location_city_rounded, AppColors.turquoise),
    PlaceType.lieu => (Icons.place_rounded, const Color(0xFF8A4FBF)),
    PlaceType.custom => (Icons.push_pin_rounded, AppColors.turquoise),
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _placeTile(Place p, {bool recent = false}) {
    final (icon, color) = recent ? (Icons.history_rounded, AppColors.inkMuted) : _visual(p.type);
    return ListTile(
      leading: TintedIcon(icon, color: color),
      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: p.subtitle.isEmpty
          ? null
          : Text(p.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
      onTap: () => Navigator.pop(context, p),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim();
    final accent = widget.isOrigin ? AppColors.origin : AppColors.alert;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        toolbarHeight: 72,
        title: Padding(
          padding: const EdgeInsets.only(right: Space.l),
          child: TextField(
            controller: _controller,
            autofocus: true,
            onChanged: _onChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: widget.isOrigin ? 'Départ : arrêt, quartier, lieu…' : 'Arrivée : arrêt, quartier, lieu…',
              hintStyle: const TextStyle(color: AppColors.inkFaint, fontWeight: FontWeight.w500),
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: Icon(Icons.circle, size: 12, color: accent),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _controller.clear();
                        _onChanged('');
                      },
                    ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.m),
                borderSide: const BorderSide(color: AppColors.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.m),
                borderSide: const BorderSide(color: AppColors.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.m),
                borderSide: const BorderSide(color: AppColors.nightBlue, width: 1.5),
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.xs, Space.l, Space.xxl),
        children: [
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.my_location_rounded,
                  label: 'Ma position',
                  busy: _locating,
                  onTap: _locating ? null : _useGps,
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: _QuickAction(icon: Icons.map_rounded, label: 'Sur la carte', onTap: _pickOnMap),
              ),
            ],
          ),
          if (query.isEmpty && _recentPlaces.isNotEmpty) ...[
            const SectionLabel('Récents'),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [for (final p in _recentPlaces) _placeTile(p, recent: true)]),
            ),
          ],
          if (query.isEmpty && _recentPlaces.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: Space.xxl),
              child: EmptyState(
                icon: Icons.travel_explore_rounded,
                title: 'Recherche hors ligne',
                message:
                    'Tapez le nom d’une station, d’un arrêt de bus, d’un quartier ou d’un lieu. '
                    'Les fautes de frappe sont tolérées.',
              ),
            ),
          if (query.isNotEmpty && _results.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: Space.xxl),
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Aucun résultat',
                message:
                    'Essayez un autre nom (ex. « Bab Saadoun », « Ariana », « Lac 2 ») '
                    'ou choisissez le point sur la carte.',
              ),
            ),
          if (_results.isNotEmpty && query.isNotEmpty) ...[
            SectionLabel('${_results.length} résultat${_results.length > 1 ? 's' : ''}'),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, p) in _results.indexed) ...[if (i > 0) const Divider(indent: 72), _placeTile(p)],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap, this.busy = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.m),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.m),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 14),
          child: Row(
            children: [
              busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Icon(icon, color: AppColors.turquoise, size: 22),
              const SizedBox(width: Space.s),
              Flexible(
                child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
