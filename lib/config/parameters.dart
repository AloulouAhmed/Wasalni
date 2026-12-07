// ============================================================================
//  WASALNI — SINGLE CONFIGURATION FILE FOR ALL ROUTING PARAMETERS
// ============================================================================
//
//  Every number that influences an estimated journey duration lives HERE and
//  nowhere else. The routing algorithm (lib/core/planner.dart) only reads these
//  values; changing a value here never requires changing the algorithm.
//
//  Each value says whether it comes from an identifiable SOURCE (with its date)
//  or is an ASSUMPTION, and its confidence level. These labels are shown to the
//  user in the app ("À propos des données" screen and on each journey).
//
//  Approval rule (docs/DECISIONS.md, D8): no waiting-time or frequency value
//  may be added here without the developer's explicit approval.
//
//  Pure Dart (no Flutter import) so it can be used by tests and tools.
// ============================================================================

/// How much we trust a value. Shown to the user as a reliability badge.
enum Confidence {
  medium('moyenne'),
  low('faible');

  const Confidence(this.label);

  /// French label displayed in the UI.
  final String label;
}

/// Transport modes handled by the app.
enum TransportMode {
  bus('Bus'),
  metro('Métro léger'),
  tgm('TGM'),
  train('Train de banlieue'),
  walk('Marche');

  const TransportMode(this.label);
  final String label;
}

/// A frequency (average interval between two vehicles) for a line or a mode.
class FrequencyParameter {
  const FrequencyParameter({
    required this.id,
    required this.headwayMinutes,
    required this.isAssumption,
    required this.sourceLabel,
    required this.confidence,
    this.serviceStartMinutes,
    this.serviceEndMinutes,
  });

  /// Identifier used in docs/DECISIONS.md (e.g. "W1").
  final String id;

  /// Average interval between two vehicles, in minutes.
  final double headwayMinutes;

  /// true = assumption approved by the developer, false = taken from a source.
  final bool isAssumption;

  /// Human-readable origin of the value, with its date (French, shown in app).
  final String sourceLabel;

  final Confidence confidence;

  /// Sourced service window (minutes after midnight) for departures from the
  /// line's terminus. null = unknown (the app then shows a warning instead of
  /// filtering by time).
  final int? serviceStartMinutes;
  final int? serviceEndMinutes;

  /// Rule M0 (approved): average wait = half the interval between vehicles.
  double get averageWaitMinutes => headwayMinutes * RoutingParameters.waitFactor;
}

/// A riding speed for a mode, used when no sourced travel time exists.
class SpeedParameter {
  const SpeedParameter({
    required this.id,
    required this.kmPerHour,
    required this.isAssumption,
    required this.sourceLabel,
    required this.confidence,
  });

  final String id;
  final double kmPerHour;
  final bool isAssumption;
  final String sourceLabel;
  final Confidence confidence;
}

/// All approved routing parameters (docs/DECISIONS.md, D8).
class RoutingParameters {
  RoutingParameters._();

  // ---------------------------------------------------------------- M0 ----
  /// Average wait = interval × 0.5 (random arrival of the passenger).
  /// Approved assumption (M0).
  static const double waitFactor = 0.5;

  // ---------------------------------------------------------- W1 to W6 ----
  // Keys are the "frequencyKey" written on each line in assets/network.json.
  // A line whose key is NOT in this map is excluded from journey calculations
  // and shown as "ligne non intégrée au calcul" (e.g. RFR line D, W5).

  static const String _metroSource =
      'Transtu, « marche horaire des lignes métro », données ouvertes '
      '(copie archivée du 26/11/2019) — horaires de 2019';

  static const Map<String, FrequencyParameter> frequencies = {
    // W1 — métro léger, per line, daytime interval computed from the 2019
    // Monday–Saturday timetable (S4). Service window = first/last departure.
    'metro-1': FrequencyParameter(
      id: 'W1',
      headwayMinutes: 17,
      isAssumption: false,
      sourceLabel: _metroSource,
      confidence: Confidence.medium,
      serviceStartMinutes: 238,
      serviceEndMinutes: 1414,
    ), // 03:58–23:34
    'metro-2': FrequencyParameter(
      id: 'W1',
      headwayMinutes: 8,
      isAssumption: false,
      sourceLabel: _metroSource,
      confidence: Confidence.medium,
      serviceStartMinutes: 246,
      serviceEndMinutes: 1420,
    ), // 04:06–23:40
    'metro-3': FrequencyParameter(
      id: 'W1',
      headwayMinutes: 25,
      isAssumption: false,
      sourceLabel: _metroSource,
      confidence: Confidence.medium,
      serviceStartMinutes: 320,
      serviceEndMinutes: 1239,
    ), // 05:20–20:39
    'metro-4': FrequencyParameter(
      id: 'W1',
      headwayMinutes: 8,
      isAssumption: false,
      sourceLabel: _metroSource,
      confidence: Confidence.medium,
      serviceStartMinutes: 228,
      serviceEndMinutes: 1396,
    ), // 03:48–23:16
    'metro-5': FrequencyParameter(
      id: 'W1',
      headwayMinutes: 9,
      isAssumption: false,
      sourceLabel: _metroSource,
      confidence: Confidence.medium,
      serviceStartMinutes: 229,
      serviceEndMinutes: 1431,
    ), // 03:49–23:51
    'metro-6': FrequencyParameter(
      id: 'W1',
      headwayMinutes: 11,
      isAssumption: false,
      sourceLabel: _metroSource,
      confidence: Confidence.medium,
      serviceStartMinutes: 220,
      serviceEndMinutes: 1420,
    ), // 03:40–23:40
    // W2 — TGM: 45 min, temporary frequency reported by the press in
    // February 2026 after the works (S9). Not a guaranteed current frequency.
    'tgm': FrequencyParameter(
      id: 'W2',
      headwayMinutes: 45,
      isAssumption: false,
      sourceLabel:
          'Presse (Kapitalis 19/02/2026, La Presse 21/02/2026) : '
          'fréquence provisoire annoncée après les travaux — non garantie',
      confidence: Confidence.medium,
    ),

    // W3 — Banlieue Sud (line A): SNCFT GTFS valid Sep 2020 → Jun 2021 (S6).
    // 65 trains per direction on weekdays → about one every 16 min.
    'train-A': FrequencyParameter(
      id: 'W3',
      headwayMinutes: 16,
      isAssumption: false,
      sourceLabel:
          'SNCFT, horaires GTFS valables 09/2020 → 06/2021 — '
          'information ancienne',
      confidence: Confidence.medium,
      serviceStartMinutes: 270,
      serviceEndMinutes: 1350,
    ), // 04:30–22:30
    // W4 — RFR line E: one train every 20 min at its opening (S10).
    'train-E': FrequencyParameter(
      id: 'W4',
      headwayMinutes: 20,
      isAssumption: false,
      sourceLabel:
          'Presse (Webdo, African Manager), mars 2023, '
          'à la mise en service',
      confidence: Confidence.medium,
      serviceStartMinutes: 300,
      serviceEndMinutes: 1190,
    ), // 05:00–19:50
    // W5 — RFR line D: EXCLUDED (no source, opening not confirmed).
    // Deliberately absent from this map.

    // W6 — Buses: deliberately conservative ASSUMPTION chosen by the developer
    // (press 2025-2026 reports published intervals of 30 to 170 min). This is
    // NOT an official frequency.
    'bus': FrequencyParameter(
      id: 'W6',
      headwayMinutes: 50,
      isAssumption: true,
      sourceLabel:
          'Hypothèse prudente (aucune fréquence officielle par '
          'ligne disponible) — attente moyenne supposée de 25 min',
      confidence: Confidence.low,
    ),
  };

  // ----------------------------------------------------- P2, P3, P4 ----
  // Riding speeds used when no sourced travel time exists for a segment.
  static const Map<TransportMode, SpeedParameter> speeds = {
    TransportMode.bus: SpeedParameter(
      id: 'P2',
      kmPerHour: 15,
      isAssumption: true,
      sourceLabel: 'Hypothèse : vitesse moyenne d’un bus urbain',
      confidence: Confidence.low,
    ),
    TransportMode.metro: SpeedParameter(
      id: 'P3',
      kmPerHour: 18,
      isAssumption: true,
      // Approved confidence "faible-moyenne", rounded to medium like W1.
      sourceLabel: 'Hypothèse : vitesse commerciale du métro léger',
      confidence: Confidence.medium,
    ),
    TransportMode.tgm: SpeedParameter(
      id: 'P4',
      kmPerHour: 25,
      isAssumption: true,
      sourceLabel: 'Hypothèse : vitesse commerciale du TGM',
      confidence: Confidence.low,
    ),
    TransportMode.train: SpeedParameter(
      id: 'P5/P6',
      kmPerHour: 35,
      isAssumption: true,
      sourceLabel:
          'Repli uniquement : les lignes A et E utilisent des temps '
          'de parcours sourcés (GTFS SNCFT 2020-21, presse 2023)',
      confidence: Confidence.low,
    ),
  };
  // P5 (line A run times, SNCFT GTFS 2020-21) and P6 (line E, Tunis–Bougatfa
  // 12 min, press March 2023) are stored per segment in assets/network.json by
  // tool/build_network.dart, with their source.

  // ---------------------------------------------------------------- P1 ----
  /// Walking speed (assumption P1).
  static const double walkKmPerHour = 4.5;

  /// Streets are not straight: walking distance = straight line × 1.3 (P1).
  static const double walkDetourFactor = 1.3;

  /// Successive search radii (metres, straight line) around a chosen point
  /// to find stops; the first radius that finds stops is used (P1).
  static const List<double> accessRadiiMeters = [600, 1000, 1500];

  /// Algorithm setting: a radius is accepted once it contains at least this
  /// many stops; otherwise the next, larger radius is tried.
  static const int minAccessStops = 3;

  /// Beyond this straight-line distance, no stop is considered reachable (P1).
  static const double maxAccessMeters = 1500;

  /// If origin and destination are closer than this, a walk-only option is
  /// also offered.
  static const double walkOnlyMaxMeters = 1500;

  // ---------------------------------------------------------------- P7 ----
  /// Maximum straight-line distance between two stops for a walking transfer.
  static const double maxTransferMeters = 400;

  // --------------------------------------------------- Algorithm limits ----
  /// Maximum number of vehicles in one journey (= 3 transfers).
  static const int maxRides = 4;

  /// Boarding is allowed up to this many minutes after the line's last
  /// sourced departure from its terminus (vehicles reach later stops later).
  static const int serviceEndToleranceMinutes = 30;

  /// Maximum number of journeys shown to the user.
  static const int maxResults = 5;

  // ------------------------------------------ Ranking (profiles, D9) ----
  // These are ranking preferences, not data: they only change the ORDER of
  // the options, never the displayed estimated durations.

  /// "Confortable": each transfer counts as this many extra minutes.
  static const double comfortTransferPenaltyMinutes = 10;

  /// "Confortable": walking minutes count this many times.
  static const double comfortWalkWeight = 2;

  /// "Confortable": extra minutes per ride whose timing confidence is low.
  static const double comfortLowConfidencePenaltyMinutes = 5;
}
