# Décisions techniques

Chaque décision importante, avec sa date et sa raison. Ajouter les nouvelles décisions en bas.

## D1 — Application Android autonome, sans serveur (2026-12-07)

Le document de projet initial (PDF généré par IA) proposait Flutter + FastAPI + OpenTripPlanner +
PostgreSQL/PostGIS. **Rejeté** : ces composants exigent un serveur allumé en permanence ; aucun
hébergement gratuit fiable ne peut faire tourner OpenTripPlanner. L'APK doit fonctionner sur le
téléphone de l'enseignante sans notre ordinateur.

**Choix :** application Flutter autonome. Les données (réseau + lieux) sont préparées une fois sur
le PC par un script Dart et livrées dans l'APK sous forme de fichiers JSON. Le calcul d'itinéraire
se fait sur le téléphone. Seul le fond de carte OpenStreetMap nécessite Internet.

## D2 — Flutter (Dart) (2026-12-07)

Recommandé par le cours, base du dossier de conception, adapté aux débutants, bon support des
cartes via `flutter_map`. Le script de préparation des données est aussi en Dart : un seul langage.

## D3 — Couverture large avec estimations transparentes (2026-12-07)

Priorité à la couverture du réseau (bus, métro, TGM, trains) plutôt qu'aux seuls horaires
officiels. Les durées sont des **estimations**, jamais présentées comme garanties.
Chaque ligne porte une étiquette d'itinéraire (officiel / OSM / complété) et une étiquette de
temps (horaire sourcé daté / hypothèse).

## D4 — Interface en français uniquement (2026-12-07)

Arabe, anglais et notifications abandonnés pour se concentrer sur l'application principale.

## D5 — Pas de tarifs (2026-12-07)

Les prix exacts et les règles de billetterie **ne sont pas implémentés**. Hypothèse générale :
le transport public est l'option économique (moins cher que le taxi). Aucun calcul de taxi.

## D6 — Recherche hors ligne et choix sur la carte (2026-12-07)

- Recherche textuelle **100 % hors ligne** sur ≈ 2 000-3 000 lieux (arrêts, stations, quartiers,
  lieux connus OSM, alias manuels) stockés dans `assets/places.json`. Normalisation (minuscules,
  accents, abréviations, variantes de translittération tunisienne), correspondance par préfixe,
  sous-chaîne et tolérance aux fautes (distance d'édition 1-2). Balayage linéaire : suffisant pour
  quelques milliers d'entrées.
- Choix de points **arbitraires** sur la carte (marqueur A vert, B rouge), déplaçables.
  Arrêts proches trouvés par une grille spatiale (~500 m), rayons 600 m → 1 000 m → 1 500 m max.
  Au-delà : message explicite, aucune connexion inventée.
- **Pas de carte hors ligne** (politique d'usage des tuiles OSM). Hors ligne, le fond est gris mais
  marqueurs, arrêts et trajets restent affichés.

## D7 — Algorithme : routage par fréquences inspiré de RAPTOR (2026-12-07)

Il ne calcule **pas** des départs programmés exacts. Il travaille par tours (1 véhicule, puis
1 correspondance, … jusqu'au maximum autorisé). Monter dans une ligne coûte
« attente moyenne estimée + temps de trajet estimé ». Doit gérer : plusieurs arrêts de départ et
d'arrivée, trajets directs et correspondances, liaisons à pied, plusieurs modes, boucles et
doublons, limite de correspondances, lignes exclues ou sans paramètre approuvé (exclues du calcul,
affichées « ligne non intégrée au calcul »).

## D8 — Paramètres approuvés (2026-12-07)

**Règle : aucune valeur de fréquence/attente non sourcée sans approbation explicite de l'auteur.**
Tous les paramètres seront regroupés dans **un seul fichier de configuration documenté**
(Phase 2), séparé de l'algorithme, chaque valeur portant sa source ou la mention « hypothèse ».

| ID | Paramètre | Valeur | Source / hypothèse | Confiance | Statut |
|---|---|---|---|---|---|
| M0 | Attente moyenne | intervalle / 2 | Hypothèse classique d'arrivée aléatoire | — | Approuvé |
| W1 | Métro léger (intervalle 9 h-16 h) | L1 17 · L2 8 · L3 25 · L4 8 · L5 9 · L6 11 min → attente 9/4/13/4/5/6 min ; service ≈ 04:00-23:15 | Transtu, marche horaire 2019 (S4) | Moyenne-faible | Approuvé — afficher source et date |
| W2 | TGM | 45 min → 23 min | Presse, février 2026 (S9) — **fréquence temporaire**, non garantie | Moyenne | Approuvé |
| W3 | Banlieue Sud (ligne A) | ≈ 16 min (13 en pointe) → 8 min ; 05:00-22:30 | GTFS SNCFT 2020-2021 (S6) — **périmé** | Moyenne-faible | Approuvé — étiqueter « information ancienne » |
| W4 | RFR ligne E | 20 min → 10 min ; ≈ 05:00-19:50 | Presse, mars 2023 (S10) | Faible-moyenne | Approuvé |
| W5 | RFR ligne D | — | Aucune source | — | **Exclue du calcul** |
| W6 | Bus (toutes lignes) | **50 min → 25 min** | **Hypothèse prudente** choisie par l'auteur (la presse 2025-2026 rapporte des intervalles publiés de 30 à 170 min) — pas une fréquence officielle | **Faible** | Approuvé avec modification |
| P1 | Marche | 4,5 km/h ; distance à vol d'oiseau × 1,3 ; accès max 1 500 m | Hypothèse | Moyenne | Approuvé provisoirement |
| P2 | Vitesse bus | 15 km/h | Hypothèse | Faible | Approuvé provisoirement |
| P3 | Vitesse métro | 18 km/h | Hypothèse | Faible-moyenne | Approuvé provisoirement |
| P4 | Vitesse TGM | 25 km/h | Hypothèse | Faible | Approuvé provisoirement |
| P5 | Temps de parcours ligne A | temps réels entre gares | GTFS SNCFT 2020-2021 (S6) | Moyenne | Approuvé provisoirement |
| P6 | Temps de parcours ligne E | Tunis–Bougatfa 12 min | Presse, mars 2023 (S10) | Moyenne | Approuvé provisoirement |
| P7 | Correspondance à pied | ≤ 400 m entre arrêts | Hypothèse | Moyenne | Approuvé provisoirement |

## D9 — Profils de recommandation (2026-12-07)

- **Rapide** : durée totale estimée minimale.
- **Confortable** : durée + pénalité par correspondance, marche comptée double, pénalité pour les
  estimations de confiance faible.
- **Économique** : moins de montées à bord (heuristique grossière), puis durée. **Ne pas affirmer**
  qu'une montée = un ticket, ni que cela calcule un tarif. L'interface indique que les prix et
  règles de billetterie ne sont pas implémentés.

Chaque résultat affiche le détail (marche / attente estimée / trajet) et un badge de fiabilité
égal au maillon le plus faible.

## D10 — Organisation pour la reprise par un coéquipier (2026-12-07)

Git + dépôt GitHub privé, `README.md`, `CLAUDE.md` (lu automatiquement par Claude Code),
`docs/DECISIONS.md`, `docs/PROGRESS.md`, `data/SOURCES.md`. Un commit après chaque étape qui
fonctionne. Code placé dans `C:\wasalni` : le chemin ne doit contenir ni accents ni espaces
(le système de build Android échoue sur les chemins non-ASCII sous Windows).

## D11 — Bibliothèque d'interface `material_ui` (2026-12-07)

Depuis Flutter 3.47, `package:flutter/material.dart` est marqué obsolète au profit du paquet
`material_ui` (utilisé par le modèle `flutter create`). Tout le code de l'interface importe
`package:material_ui/material_ui.dart`. L'attribution OpenStreetMap est un simple texte maison
(`OsmAttribution`) pour ne pas mélanger les deux bibliothèques Material.

## D12 — Fond de carte : tuiles publiques OpenStreetMap (2026-12-07)

Gratuites, sans clé ; nécessitent Internet. Conformément à la politique d'usage d'OSM :
identifiant d'application (`com.aloulouahmed.wasalni`) envoyé, attribution « © contributeurs
OpenStreetMap » toujours visible, usage limité (projet universitaire, quelques utilisateurs).
Pas de carte hors ligne (décision D6).

## D13 — Tracés simplifiés d'arrêt en arrêt (2026-12-07)

Les lignes sont dessinées en reliant leurs arrêts successifs (pas de géométrie des rues), et la
marche en ligne droite pointillée. L'écran de détail l'indique (« Tracé simplifié »).

## D14 — Signature de l'APK (2026-12-07)

Clé RSA 2048 bits créée localement (`android/app/wasalni-release.jks`, mots de passe dans
`android/key.properties`), jamais envoyée sur GitHub. Sans ces fichiers, la compilation de
publication retombe sur la clé de débogage (voir `docs/BUILD.md`). APK universel (≈ 51 Mo) pour
s'installer sur tout téléphone Android 7+.

## D15 — Calcul sur le fil principal (2026-12-07)

Le calcul d'un itinéraire prend ≈ 30-100 ms sur PC et reste court sur téléphone : il est lancé
juste après l'affichage de l'indicateur de chargement, sans isolat séparé (code plus simple).
À revoir si le réseau grossit beaucoup.

## D16 — Refonte de l'interface, version 1.1 (2026-12-07)

Demande du développeur : interface jugée datée. Nouvelle direction « carte d'abord, cartes
flottantes, frise du trajet », système de design centralisé dans `lib/ui/style.dart` et
`lib/ui/widgets/common.dart`. Détails et justification : `docs/DESIGN.md`. Aucun changement du
calcul d'itinéraire ni des données ; aucune nouvelle dépendance.

## D17 — Orientation portrait uniquement (2026-12-07)

La mise en page « carte + cartes flottantes » est conçue pour un téléphone tenu verticalement ;
en paysage, les deux cartes se chevauchaient. Comme la plupart des applications de transport,
Wasalni est verrouillée en portrait (`lib/main.dart`).

## D18 — Analyse de sécurité avec MobSF (2026-12-07)

Outil : MobSF v4.7.1, image Docker officielle, lancée dans Ubuntu 24.04 (WSL 2). C'est gratuit,
local, et aucun fichier n'est envoyé à un service en ligne. L'APK de publication 1.1.0 est
analysé **sans modification** (SHA-256 vérifié par MobSF). Les rapports originaux sont
versionnés dans `deliverables/`, car ils ne contiennent aucun secret (vérifié). Aucune correction
n'est appliquée sans l'accord du développeur. Une correction donnera lieu à un **second scan**,
présenté séparément du scan de référence. Détails : `docs/SECURITE_MOBSF.md`.
