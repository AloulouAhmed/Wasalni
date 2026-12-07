// "Mes trajets": favourite trips and recent searches (stored on the phone).

import 'package:material_ui/material_ui.dart';

import '../../data/saved_trips.dart';
import '../style.dart';
import '../widgets/common.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(toolbarHeight: 72, title: Text('Mes trajets', style: Theme.of(context).textTheme.headlineSmall)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxl),
        children: [
          const SectionLabel('Favoris'),
          if (_favourites.isEmpty)
            const Card(
              child: EmptyState(
                icon: Icons.star_outline_rounded,
                title: 'Aucun favori',
                message: 'Touchez l’étoile sur l’écran des itinéraires pour retrouver un trajet ici.',
              ),
            )
          else
            for (final t in _favourites)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: _TripCard(
                  trip: t,
                  favourite: true,
                  onTap: () => widget.onOpen(t),
                  onRemove: () async {
                    await _store.toggleFavourite(t);
                    _reload();
                  },
                ),
              ),
          SectionLabel(
            'Recherches récentes',
            trailing: _recents.isEmpty
                ? null
                : TextButton(
                    onPressed: () async {
                      await _store.clearRecents();
                      _reload();
                    },
                    child: const Text('Effacer'),
                  ),
          ),
          if (_recents.isEmpty)
            const Card(
              child: EmptyState(
                icon: Icons.history_rounded,
                title: 'Aucune recherche récente',
                message: 'Vos 10 dernières recherches apparaîtront ici.',
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, t) in _recents.indexed) ...[
                    if (i > 0) const Divider(indent: Space.l, endIndent: Space.l),
                    _TripCard(trip: t, favourite: false, flat: true, onTap: () => widget.onOpen(t)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip, required this.favourite, required this.onTap, this.onRemove, this.flat = false});

  final SavedTrip trip;
  final bool favourite;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final content = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.xs, Space.m),
        child: Row(
          children: [
            Expanded(
              child: RouteEndpoints(
                origin: trip.origin.name,
                destination: trip.destination.name,
                style: Theme.of(context).textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: 'Retirer des favoris',
                icon: const Icon(Icons.star_rounded, color: AppColors.warning),
                onPressed: onRemove,
              )
            else
              const Padding(
                padding: EdgeInsets.all(Space.m),
                child: Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
              ),
          ],
        ),
      ),
    );
    return flat ? content : Card(clipBehavior: Clip.antiAlias, child: content);
  }
}
