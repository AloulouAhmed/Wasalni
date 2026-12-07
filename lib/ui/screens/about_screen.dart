// "À propos des données": sources, every routing parameter with its status
// (sourced / assumption) and confidence, and the known limitations.

import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../data/app_data.dart';
import '../style.dart';
import '../widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.data});
  final AppData data;

  static const _frequencyNames = {
    'metro-1': 'Métro 1',
    'metro-2': 'Métro 2',
    'metro-3': 'Métro 3',
    'metro-4': 'Métro 4',
    'metro-5': 'Métro 5',
    'metro-6': 'Métro 6',
    'tgm': 'TGM',
    'train-A': 'Banlieue Sud (ligne A)',
    'train-E': 'RFR ligne E',
    'bus': 'Bus Transtu (toutes lignes)',
  };

  static TransportMode _modeOf(String key) => key.startsWith('metro')
      ? TransportMode.metro
      : key == 'tgm'
      ? TransportMode.tgm
      : key.startsWith('train')
      ? TransportMode.train
      : TransportMode.bus;

  String _hours(FrequencyParameter f) => f.serviceStartMinutes == null
      ? 'heures de service inconnues'
      : 'service ${formatClock(f.serviceStartMinutes!)}–${formatClock(f.serviceEndMinutes!)}';

  Widget _status(bool assumption, Confidence c) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      InfoPill(
        assumption ? 'Hypothèse' : 'Sourcé',
        icon: assumption ? Icons.help_outline_rounded : Icons.verified_outlined,
        color: assumption ? AppColors.warning : AppColors.turquoise,
      ),
      ConfidencePill(c),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final n = data.network;
    final text = Theme.of(context).textTheme;
    final counts = <TransportMode, Set<String>>{};
    for (final l in n.lines) {
      counts.putIfAbsent(l.mode, () => {}).add(l.ref);
    }

    Widget stat(String value, String label, Color color) => Expanded(
      child: Column(
        children: [
          Text(value, style: text.headlineSmall!.copyWith(color: color)),
          Text(label, style: text.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(toolbarHeight: 72, title: Text('À propos des données', style: text.headlineSmall)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxl),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const NoticeBox(
                    'Wasalni calcule les itinéraires entièrement sur le téléphone, par un « routage à base de '
                    'fréquences inspiré de RAPTOR ». Ce n’est PAS un calculateur d’horaires : les durées sont '
                    'des estimations.',
                    color: AppColors.turquoise,
                  ),
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      stat('${n.stops.length}', 'arrêts et stations', AppColors.nightBlue),
                      stat(
                        '${counts[TransportMode.metro]?.length ?? 0}',
                        'lignes de métro',
                        modeColor(TransportMode.metro),
                      ),
                      stat('${counts[TransportMode.bus]?.length ?? 0}', 'lignes de bus', modeColor(TransportMode.bus)),
                    ],
                  ),
                  const SizedBox(height: Space.m),
                  Text('Aussi : TGM et lignes ferroviaires A et E.', style: text.bodySmall),
                  const SizedBox(height: Space.xs),
                  Text(
                    'Non intégré : ligne D du RFR (pas de données fiables), lignes de bus absentes des données '
                    'ouvertes, louages, taxis, bus privés.',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SectionLabel('Sources'),
          const Card(
            child: Column(
              children: [
                _SourceTile(
                  Icons.directions_bus_rounded,
                  'Transtu — données ouvertes',
                  'Lignes et arrêts de bus, horaires métro 2019 (data.transport.tn, archives), licence ouverte',
                ),
                Divider(indent: 72),
                _SourceTile(
                  Icons.train_rounded,
                  'SNCFT — horaires GTFS',
                  'Validité 09/2020 → 06/2021 (ligne A), via Mobility Database',
                ),
                Divider(indent: 72),
                _SourceTile(
                  Icons.map_rounded,
                  'OpenStreetMap',
                  'Tracés du métro, du TGM, de la ligne E et lieux — © contributeurs OpenStreetMap, ODbL',
                ),
                Divider(indent: 72),
                _SourceTile(Icons.newspaper_rounded, 'Presse 2023 et 2026', 'Fréquences du TGM et de la ligne E'),
              ],
            ),
          ),
          const SectionLabel('Temps d’attente utilisés'),
          Padding(
            padding: const EdgeInsets.only(left: Space.xs, bottom: Space.s),
            child: Text('Attente moyenne = intervalle entre deux passages ÷ 2 (règle M0).', style: text.bodySmall),
          ),
          Card(
            child: Column(
              children: [
                for (final (i, e) in RoutingParameters.frequencies.entries.indexed) ...[
                  if (i > 0) const Divider(indent: Space.l, endIndent: Space.l),
                  Padding(
                    padding: const EdgeInsets.all(Space.l),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LineBadge(mode: _modeOf(e.key)),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_frequencyNames[e.key] ?? e.key, style: text.titleSmall),
                              const SizedBox(height: 2),
                              Text(
                                'Un passage toutes les ${e.value.headwayMinutes.round()} min → attente '
                                '≈ ${e.value.averageWaitMinutes.round()} min · ${_hours(e.value)}',
                                style: const TextStyle(fontSize: 13.5),
                              ),
                              const SizedBox(height: 2),
                              Text(e.value.sourceLabel, style: text.bodySmall),
                              const SizedBox(height: Space.s),
                              _status(e.value.isAssumption, e.value.confidence),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SectionLabel('Vitesses (sans temps de trajet sourcé)'),
          Card(
            child: Column(
              children: [
                for (final (i, e) in RoutingParameters.speeds.entries.indexed) ...[
                  if (i > 0) const Divider(indent: Space.l, endIndent: Space.l),
                  Padding(
                    padding: const EdgeInsets.all(Space.l),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LineBadge(mode: e.key),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e.key.label} : ${e.value.kmPerHour.round()} km/h', style: text.titleSmall),
                              const SizedBox(height: 2),
                              Text(e.value.sourceLabel, style: text.bodySmall),
                              const SizedBox(height: Space.s),
                              _status(e.value.isAssumption, e.value.confidence),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: Text(
              'Marche : 4,5 km/h, distance à vol d’oiseau × 1,3 ; arrêts accessibles jusqu’à 1,5 km ; '
              'correspondance à pied jusqu’à 400 m (hypothèses).',
              style: text.bodySmall,
            ),
          ),
          const SectionLabel('Limites'),
          const Card(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: Space.s),
              child: Column(
                children: [
                  _Limit(
                    'Aucune heure de passage réelle n’est connue : l’application n’affiche jamais '
                    '« prochain départ ».',
                  ),
                  _Limit(
                    'Les données de lignes datent de 2019-2022 (bus) et 2020-2021 (ligne A) ; des lignes ont '
                    'pu changer depuis.',
                  ),
                  _Limit(
                    'Prix et billets non pris en compte. Le profil Économique privilégie seulement le moins '
                    'de véhicules.',
                  ),
                  _Limit('Tracés simplifiés d’arrêt en arrêt.'),
                  _Limit('Carte de fond : nécessite Internet. Recherche et calcul : hors ligne.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xl),
          Center(child: Text('Réseau généré le ${n.generatedAt}', style: text.bodySmall)),
          const SizedBox(height: Space.xs),
          Center(
            child: Text(
              'Projet universitaire SUP’COM 2026-2027 — Ahmed Aloulou',
              style: text.bodySmall!.copyWith(color: AppColors.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
      leading: TintedIcon(icon),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _Limit extends StatelessWidget {
  const _Limit(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.remove_circle_outline_rounded, size: 16, color: AppColors.inkFaint),
          ),
          const SizedBox(width: Space.m),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4))),
        ],
      ),
    );
  }
}
