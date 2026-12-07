// Results: candidate journeys ranked by the chosen profile.
// Every duration is an ESTIMATE (≈) and the reliability is always shown.

import 'package:material_ui/material_ui.dart';

import '../../core/journey.dart';
import '../../core/planner.dart';
import '../../core/ranking.dart';
import '../../data/app_data.dart';
import '../../data/saved_trips.dart';
import '../style.dart';
import '../widgets/common.dart';
import 'journey_screen.dart';
import 'planner_screen.dart' show ProfileSelector;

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
      final r = widget.data.planner.plan(
        PlannerQuery(
          origin: widget.trip.origin.point,
          destination: widget.trip.destination.point,
          departureMinutes: widget.departureMinutes,
          originName: widget.trip.origin.name,
          destinationName: widget.trip.destination.name,
        ),
      );
      if (mounted) setState(() => _result = r);
    });
  }

  Future<void> _toggleFavourite() async {
    await _store.toggleFavourite(widget.trip);
    final f = await _store.isFavourite(widget.trip);
    if (!mounted) return;
    setState(() => _favourite = f);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(f ? 'Ajouté à « Mes trajets »' : 'Retiré de « Mes trajets »')));
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final ranked = result == null ? const <Journey>[] : rankJourneys(result.journeys, _profile);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Itinéraires'),
        actions: [
          IconButton(
            tooltip: _favourite ? 'Retirer des favoris' : 'Ajouter aux favoris',
            icon: Icon(
              _favourite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _favourite ? AppColors.warning : null,
            ),
            onPressed: _toggleFavourite,
          ),
          const SizedBox(width: Space.xs),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxl),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RouteEndpoints(origin: widget.trip.origin.name, destination: widget.trip.destination.name),
                  const SizedBox(height: Space.m),
                  InfoPill(
                    widget.departureIsNow
                        ? 'Départ maintenant · ${formatClock(widget.departureMinutes)}'
                        : 'Départ à ${formatClock(widget.departureMinutes)}',
                    icon: Icons.schedule_rounded,
                    color: AppColors.nightBlue,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          ProfileSelector(value: _profile, onChanged: (p) => setState(() => _profile = p)),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xs, Space.s, Space.xs, 0),
            child: Text(_profile.explanation, style: Theme.of(context).textTheme.bodySmall),
          ),
          if (result == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 56),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: Space.m),
                  Text('Calcul des itinéraires…', style: TextStyle(color: AppColors.inkMuted)),
                ],
              ),
            )
          else if (result.journeys.isEmpty)
            _Failure(result: result, departureMinutes: widget.departureMinutes)
          else ...[
            SectionLabel('${ranked.length} option${ranked.length > 1 ? 's' : ''}'),
            for (final (i, j) in ranked.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.m),
                child: JourneyCard(
                  journey: j,
                  recommended: i == 0,
                  profile: _profile,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JourneyScreen(data: widget.data, trip: widget.trip, journey: j),
                    ),
                  ),
                ),
              ),
            const NoticeBox(
              'Durées estimées à partir de fréquences moyennes, pas d’horaires réels : '
              'aucune heure de passage n’est connue.',
              color: AppColors.turquoise,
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
    final details = <String>[];
    final o = result.nearestOriginStop, d = result.nearestDestinationStop;
    if (o != null) details.add('Arrêt connu le plus proche du départ : ${o.name} (${formatMeters(o.meters)}).');
    if (d != null) details.add('Arrêt connu le plus proche de l’arrivée : ${d.name} (${formatMeters(d.meters)}).');
    // Before ≈ 05:00 or after ≈ 23:30 the métro and trains are outside their sourced service hours.
    if (departureMinutes < 300 || departureMinutes > 1410) {
      details.add(
        'À cette heure, le métro et les trains (lignes A et E) sont exclus (hors de leurs heures de service '
        'connues). Essayez une heure de départ en journée.',
      );
    }
    details.add(
      'Les données de lignes disponibles ne couvrent pas tout le réseau ; essayez un point plus proche '
      'd’une station de métro, du TGM ou d’une ligne de bus.',
    );
    return Padding(
      padding: const EdgeInsets.only(top: Space.l),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            children: [
              const TintedIcon(Icons.wrong_location_rounded, color: AppColors.alert, size: 56),
              const SizedBox(height: Space.m),
              Text(
                result.failure?.message ?? PlanFailure.noJourney.message,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.m),
              for (final line in details)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Text(line, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
                ),
            ],
          ),
        ),
      ),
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
    final text = Theme.of(context).textTheme;
    final total = j.totalMinutes.round();
    final firstWalk = j.legs.first.isWalk ? j.legs.first.minutes.round() : 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.l),
        side: recommended
            ? const BorderSide(color: AppColors.turquoise, width: 2)
            : const BorderSide(color: AppColors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Duration (big) + "Recommandé".
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '≈ ',
                            style: text.titleMedium!.copyWith(color: AppColors.inkFaint),
                          ),
                          if (total >= 60) ...[
                            TextSpan(text: '${total ~/ 60}', style: text.headlineSmall),
                            TextSpan(text: ' h ', style: text.titleMedium),
                            TextSpan(text: (total % 60).toString().padLeft(2, '0'), style: text.headlineSmall),
                          ] else ...[
                            TextSpan(text: '$total', style: text.headlineSmall),
                            TextSpan(text: ' min', style: text.titleMedium),
                          ],
                        ],
                      ),
                      semanticsLabel: 'Durée estimée ${formatMinutes(j.totalMinutes, approx: false)}',
                    ),
                  ),
                  if (recommended)
                    const InfoPill(
                      'Recommandé',
                      icon: Icons.verified_rounded,
                      color: Colors.white,
                      background: AppColors.turquoise,
                    ),
                ],
              ),
              const SizedBox(height: Space.m),
              // Sequence of lines.
              Wrap(
                spacing: 4,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (rides.isEmpty) ...[
                    const LineBadge(large: true),
                    Text(' À pied uniquement', style: text.titleSmall),
                  ] else ...[
                    if (firstWalk >= 1) ...[
                      const Icon(Icons.directions_walk_rounded, size: 18, color: AppColors.inkMuted),
                      Text('$firstWalk', style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkFaint),
                    ],
                    for (final (i, r) in rides.indexed) ...[
                      if (i > 0) const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkFaint),
                      LineBadge(line: r.line, large: true),
                    ],
                  ],
                ],
              ),
              const SizedBox(height: Space.m),
              JourneyBar(journey: j),
              const SizedBox(height: Space.m),
              // Breakdown.
              Wrap(
                spacing: Space.l,
                runSpacing: Space.xs,
                children: [
                  _Metric(Icons.directions_walk_rounded, 'Marche', j.walkMinutes),
                  _Metric(Icons.hourglass_bottom_rounded, 'Attente estimée', j.waitMinutes),
                  _Metric(Icons.route_rounded, 'Trajet', j.rideMinutes),
                ],
              ),
              const SizedBox(height: Space.m),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  InfoPill(
                    rides.isEmpty
                        ? 'Aucun véhicule'
                        : j.transferCount == 0
                        ? 'Direct'
                        : '${j.transferCount} correspondance${j.transferCount > 1 ? 's' : ''}',
                    icon: rides.isEmpty || j.transferCount == 0
                        ? Icons.arrow_forward_rounded
                        : Icons.compare_arrows_rounded,
                    color: AppColors.nightBlue,
                  ),
                  ConfidencePill(j.confidence),
                  if (j.usesAssumedWait)
                    const InfoPill('Attente bus supposée', icon: Icons.help_outline_rounded, color: AppColors.warning),
                  if (j.hasUnknownServiceHours)
                    const InfoPill(
                      'Heures de service inconnues',
                      icon: Icons.schedule_rounded,
                      color: AppColors.warning,
                    ),
                ],
              ),
              if (profile == TravelProfile.economique) ...[
                const SizedBox(height: Space.s),
                Text('Prix non pris en compte.', style: text.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.label, this.minutes);
  final IconData icon;
  final String label;
  final double minutes;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label ${formatMinutes(minutes, approx: false)}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.inkMuted),
            const SizedBox(width: 4),
            Text(
              '$label ${formatMinutes(minutes, approx: false)}',
              style: const TextStyle(fontSize: 13, color: AppColors.inkMuted, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
