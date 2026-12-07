// Full-screen place search (offline): type a stop, neighbourhood or place.
// Also offers "Ma position" (GPS) and "Choisir sur la carte".
// Pops with the chosen Place, or null.

import 'package:material_ui/material_ui.dart';

import '../../core/place_search.dart';
import '../../data/app_data.dart';
import '../location.dart';
import '../style.dart';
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
  bool _locating = false;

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
    Navigator.pop(context, Place(name: 'Ma position', type: PlaceType.custom, subtitle: 'Position GPS', point: r.point!));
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

  IconData _icon(PlaceType t) => switch (t) {
        PlaceType.station => Icons.tram,
        PlaceType.arret => Icons.directions_bus,
        PlaceType.quartier => Icons.location_city,
        PlaceType.lieu => Icons.place,
        PlaceType.custom => Icons.my_location,
      };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onChanged,
          style: const TextStyle(color: Colors.white, fontSize: 18),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            hintText: widget.isOrigin ? 'Départ : arrêt, quartier, lieu…' : 'Arrivée : arrêt, quartier, lieu…',
            hintStyle: const TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
            ),
        ],
      ),
      body: ListView(
        children: [
          ListTile(
            leading: _locating
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location, color: AppColors.turquoise),
            title: const Text('Ma position'),
            onTap: _locating ? null : _useGps,
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined, color: AppColors.turquoise),
            title: const Text('Choisir sur la carte'),
            onTap: _pickOnMap,
          ),
          const Divider(height: 1),
          if (query.isNotEmpty && _results.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Aucun résultat. Essayez un autre nom (ex. « Bab Saadoun », « Ariana », « Lac 2 ») '
                'ou choisissez le point sur la carte.',
              ),
            ),
          for (final p in _results)
            ListTile(
              leading: Icon(_icon(p.type), color: AppColors.nightBlue),
              title: Text(p.name),
              subtitle: p.subtitle.isEmpty ? null : Text(p.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => Navigator.pop(context, p),
            ),
        ],
      ),
    );
  }
}
