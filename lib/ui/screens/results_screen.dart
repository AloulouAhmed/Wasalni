// Results: candidate journeys ranked by the chosen profile.
// Every duration is an ESTIMATE (≈) and the reliability is always shown.

import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../core/journey.dart';
import '../../core/planner.dart';
import '../../core/ranking.dart';
import '../../data/app_data.dart';
import '../../data/saved_trips.dart';
import '../style.dart';
import '../widgets/common.dart';
import 'journey_screen.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    super.key,
    required this.data,
    required this.trip,
    required this.departureMinutes,
    required this.departureIsNow,
    required this.initialProfile,
  });

  final AppData data;
  final SavedTrip trip;
  final int departureMinutes;
  final bool departureIsNow;
  final TravelProfile initialProfile;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late TravelProfile _profile = widget.initialProfile;
  PlanResult? _result;
  bool _favourite = false;
  final _store = SavedTripsStore();

  @override
  void initState() {
    super.initState();
    _store.isFavourite(widget.trip).then((f) => mounted ? setState(() => _favourite = f) : null);
    // Let the loading indicator appear, then compute (≈ 0.1–0.5 s).
    Future.delayed(const Duration(milliseconds: 50), () {
      final r = widget.data.planner.plan(PlannerQuery(
        origin: widget.trip.origin.point,
        destination: widget.trip.destination.point,
        departureMinutes: widget.departureMinutes,
        originName: widget.trip.origin.name,
        destinationName: widget.trip.destination.name,
      ));
      if (mounted) setState(() => _result = r);
    });
  }

  Future<void> _toggleFavourite() async {
    await _store.toggleFavourite(widget.trip);
    final f = await _store.isFavourite(widget.trip);
    if (!mounted) return;
    setState(() => _favourite = f);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(f ? 'Ajouté à « Mes trajets »' : 'Retiré de « Mes trajets »')),
    );
  }

  String get _timeText {
    final h = (widget.departureMinutes ~/ 60).toString().padLeft(2, '0');
    final m = (widget.departureMinutes % 60).toString().padLeft(2, '0');
    return widget.departureIsNow ? 'maintenant ($h:$m)' : 'à $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Itinéraires'),
        actions: [
          IconButton(
            tooltip: _favourite ? 'Retirer des favoris' : 'Ajouter aux favoris',
            icon: Icon(_favourite ? Icons.star : Icons.star_border),
            onPressed: _toggleFavourite,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text('${widget.trip.origin.name}  →  ${widget.trip.destination.name}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text('Départ $_timeText', style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final p in TravelProfile.values)
                ChoiceChip(label: Text(p.label), selected: _profile == p, onSelected: (_) => setState(() => _profile = p)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(_profile.explanation, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ),
          if (result == null)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else if (result.journeys.isEmpty)
            _Failure(result: result, departureMinutes: widget.departureMinutes)
          else ...[
            const NoticeBox(
              'Durées estimées : calcul à partir de fréquences moyennes, pas d’horaires réels. '
              'Aucune heure de passage n’est connue.',
            ),
            const SizedBox(height: 8),
            for (final (i, j) in rankJourneys(result.journeys, _profile).indexed)
              JourneyCard(
                journey: j,
                recommended: i == 0,
                profile: _profile,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => JourneyScreen(data: widget.data, trip: widget.trip, journey: j)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.result, required this.departureMinutes});
  final PlanResult result;
  final int departureMinutes;

  @override
  Widget build(BuildContext context) {
    final lines = <String>[result.failure?.message ?? PlanFailure.noJourney.message];
    final o = result.nearestOriginStop, d = result.nearestDestinationStop;
    if (o != null) lines.add('Arrêt connu le plus proche du départ : ${o.name} (${formatMeters(o.meters)}).');
    if (d != null) lines.add('Arrêt connu le plus proche de l’arrivée : ${d.name} (${formatMeters(d.meters)}).');
    // Before ≈ 05:00 or after ≈ 23:30 the métro and trains are outside their sourced service hours.
    if (departureMinutes < 300 || departureMinutes > 1410) {
      lines.add('À cette heure, le métro et les trains (lignes A et E) sont exclus (hors de leurs heures de service '
          'connues). Essayez une heure de départ en journée.');
    }
    lines.add('Les données de lignes disponibles ne couvrent pas tout le réseau ; essayez un point plus proche '
        'd’une station de métro, du TGM ou d’une ligne de bus.');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: NoticeBox(lines.join('\n\n'), icon: Icons.error_outline, color: AppColors.alert),
    );
  }
}

/// Summary card for one journey.
class JourneyCard extends StatelessWidget {
  const JourneyCard({
    super.key,
    required this.journey,
    required this.recommended,
    required this.profile,
    required this.onTap,
  });

  final Journey journey;
  final bool recommended;
  final TravelProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final j = journey;
    final rides = j.rides.toList();
    final lowConf = j.confidence == Confidence.low;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: recommended ? const BorderSide(color: AppColors.turquoise, width: 2) : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (recommended)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('Recommandé (${profile.label})',
                      style: const TextStyle(color: AppColors.turquoise, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: rides.isEmpty
                          ? [const LineBadge(), const Text(' À pied uniquement')]
                          : [
                              for (final (i, r) in rides.indexed) ...[
                                if (i > 0) const Icon(Icons.chevron_right, size: 18, color: Colors.black38),
                                LineBadge(line: r.line),
                              ],
                            ],
                    ),
                  ),
                  Text(formatMinutes(j.totalMinutes),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.nightBlue)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Marche ${formatMinutes(j.walkMinutes, approx: false)} · '
                'Attente estimée ${formatMinutes(j.waitMinutes, approx: false)} · '
                'Trajet ${formatMinutes(j.rideMinutes, approx: false)}',
                style: const TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _Tag(rides.isEmpty
                      ? 'Aucun véhicule'
                      : j.transferCount == 0
                          ? 'Direct'
                          : '${j.transferCount} correspondance${j.transferCount > 1 ? 's' : ''}'),
                  _Tag('Fiabilité : ${j.confidence.label}', color: lowConf ? AppColors.warning : AppColors.turquoise),
                  if (j.usesAssumedWait) const _Tag('Attente bus supposée', color: AppColors.warning),
                  if (j.hasUnknownServiceHours) const _Tag('Heures de service inconnues', color: AppColors.warning),
                ],
              ),
              if (profile == TravelProfile.economique)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Prix non pris en compte.', style: TextStyle(fontSize: 11, color: Colors.black54)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.color = Colors.black54});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: color)),
    );
  }
}
