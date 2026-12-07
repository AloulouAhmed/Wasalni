// "À propos des données": sources, every routing parameter with its status
// (sourced / assumption) and confidence, and the known limitations.

import 'package:material_ui/material_ui.dart';

import '../../config/parameters.dart';
import '../../data/app_data.dart';
import '../style.dart';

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

  String _hours(FrequencyParameter f) {
    String hm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    return f.serviceStartMinutes == null
        ? 'heures de service inconnues'
        : 'service ${hm(f.serviceStartMinutes!)}–${hm(f.serviceEndMinutes!)}';
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 6),
        child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.nightBlue)),
      );

  Widget _status(bool assumption, Confidence c) => Text(
        '${assumption ? 'Hypothèse' : 'Sourcé'} · confiance ${c.label}',
        style: TextStyle(fontSize: 12, color: assumption ? AppColors.warning : AppColors.turquoise),
      );

  @override
  Widget build(BuildContext context) {
    final n = data.network;
    final counts = <TransportMode, Set<String>>{};
    for (final l in n.lines) {
      counts.putIfAbsent(l.mode, () => {}).add(l.ref);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('À propos des données')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Wasalni calcule des itinéraires dans le Grand Tunis, entièrement sur le téléphone, '
            'par un « routage à base de fréquences inspiré de RAPTOR ». Ce n’est PAS un '
            'calculateur d’horaires : les durées sont des estimations.',
          ),
          _title('Réseau inclus'),
          Text('${n.stops.length} arrêts et stations · '
              '${counts[TransportMode.metro]?.length ?? 0} lignes de métro · '
              'TGM · lignes ferroviaires A et E · '
              '${counts[TransportMode.bus]?.length ?? 0} lignes de bus Transtu.'),
          const SizedBox(height: 4),
          const Text('Non intégré : ligne D du RFR (pas de données fiables), autres lignes de bus absentes '
              'des données ouvertes, louages, taxis, bus privés.'),
          _title('Sources'),
          const Text(
            '• Transtu — données ouvertes (lignes et arrêts de bus, horaires métro 2019), '
            'via data.transport.tn (archives), licence ouverte.\n'
            '• SNCFT — horaires GTFS 09/2020 → 06/2021 (ligne A), Mobility Database.\n'
            '• OpenStreetMap — tracés du métro, du TGM, de la ligne E et lieux '
            '(© contributeurs OpenStreetMap, licence ODbL).\n'
            '• Presse 2023 et 2026 — fréquences TGM et ligne E.',
          ),
          _title('Temps d’attente utilisés'),
          const Text('Attente moyenne = intervalle entre deux passages ÷ 2 (règle M0).',
              style: TextStyle(fontSize: 13)),
          for (final e in RoutingParameters.frequencies.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text('${_frequencyNames[e.key] ?? e.key} : un passage toutes les '
                  '${e.value.headwayMinutes.round()} min → attente ≈ ${e.value.averageWaitMinutes.round()} min'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${e.value.sourceLabel} · ${_hours(e.value)}'),
                  _status(e.value.isAssumption, e.value.confidence),
                ],
              ),
            ),
          _title('Vitesses utilisées (sans temps de trajet sourcé)'),
          for (final e in RoutingParameters.speeds.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text('${e.key.label} : ${e.value.kmPerHour.round()} km/h'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(e.value.sourceLabel), _status(e.value.isAssumption, e.value.confidence)],
              ),
            ),
          const Text(
            'Marche : 4,5 km/h, distance à vol d’oiseau × 1,3 ; arrêts accessibles jusqu’à 1,5 km ; '
            'correspondance à pied jusqu’à 400 m (hypothèses).',
            style: TextStyle(fontSize: 13),
          ),
          _title('Limites'),
          const Text(
            '• Aucune heure de passage réelle n’est connue : l’application n’affiche jamais « prochain départ ».\n'
            '• Les données de lignes datent de 2019-2022 (bus) et 2020-2021 (ligne A) ; '
            'des lignes ont pu changer depuis.\n'
            '• Prix et billets non pris en compte. Le profil Économique privilégie seulement le moins '
            'de véhicules.\n'
            '• Tracés simplifiés d’arrêt en arrêt.\n'
            '• Carte de fond : nécessite Internet. Recherche et calcul : hors ligne.',
          ),
          _title('Version des données'),
          Text('Réseau généré le ${n.generatedAt}.'),
          const SizedBox(height: 24),
          const Text('Projet universitaire SUP’COM 2026-2027 — Ahmed Aloulou.',
              style: TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }
}
