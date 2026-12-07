// "Mes trajets": favourite trips and recent searches (stored on the phone).

import 'package:material_ui/material_ui.dart';

import '../../data/saved_trips.dart';
import '../style.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, required this.visible, required this.onOpen});

  /// true when this tab is shown (the lists are reloaded each time).
  final bool visible;
  final void Function(SavedTrip trip) onOpen;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final _store = SavedTripsStore();
  List<SavedTrip> _favourites = [];
  List<SavedTrip> _recents = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(SavedScreen old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) _reload();
  }

  Future<void> _reload() async {
    final f = await _store.favourites();
    final r = await _store.recents();
    if (mounted) {
      setState(() {
        _favourites = f;
        _recents = r;
      });
    }
  }

  Widget _tile(SavedTrip t, {required bool favourite}) => ListTile(
        leading: Icon(favourite ? Icons.star : Icons.history, color: favourite ? AppColors.warning : Colors.black45),
        title: Text('${t.origin.name} → ${t.destination.name}', maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: favourite
            ? IconButton(
                tooltip: 'Retirer des favoris',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await _store.toggleFavourite(t);
                  _reload();
                },
              )
            : null,
        onTap: () => widget.onOpen(t),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes trajets')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Favoris', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          if (_favourites.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Aucun favori. Touchez l’étoile ☆ sur l’écran des itinéraires pour en ajouter.'),
            ),
          for (final t in _favourites) _tile(t, favourite: true),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Recherches récentes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (_recents.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await _store.clearRecents();
                      _reload();
                    },
                    child: const Text('Effacer'),
                  ),
              ],
            ),
          ),
          if (_recents.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Aucune recherche récente.'),
            ),
          for (final t in _recents) _tile(t, favourite: false),
        ],
      ),
    );
  }
}
