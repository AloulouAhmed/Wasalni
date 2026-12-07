# Avancement

Mettre à jour ce fichier à la fin de chaque séance de travail.

## Phase 0 — Analyse et plan ✅ (2026-12-07)

- PDF de projet analysé (idée retenue, architecture serveur rejetée — voir D1).
- Sources de données recherchées et évaluées (voir `data/SOURCES.md`).
- MVP, architecture et paramètres approuvés (voir `docs/DECISIONS.md`).

## Phase 1 — Préparation de l'ordinateur ✅

- [x] Git, compte GitHub, dépôt privé `AloulouAhmed/Wasalni`
- [x] Flutter SDK 3.50.2 (Dart 3.14.2) dans `C:\dev\flutter`
- [x] Android Studio, SDK Android, NDK 28.2, émulateur `Medium_Phone_API_37.0`
- [x] Téléphone réel de test : Samsung Galaxy A23 (SM-A235F), Android 14, débogage USB actif

## Phase 2 — Projet et données ✅ (2026-12-07)

- [x] `flutter create` (Android uniquement), dépendances : flutter_map, latlong2, geolocator,
      shared_preferences
- [x] Données brutes dans `data/raw/` (Transtu, SNCFT GTFS, OSM) — voir `data/SOURCES.md`
- [x] `tool/build_network.dart` → `assets/network.json` (961 arrêts, 198 sens de lignes),
      `assets/places.json` (1 536 lieux), rapport `data/BUILD_REPORT.md`
- [x] Fichier unique de paramètres `lib/config/parameters.dart` (D8)

## Phase 3 — Implémentation ✅ (2026-12-07)

- [x] Planificateur (routage par fréquences inspiré de RAPTOR) + tests
- [x] Recherche hors ligne (fautes tolérées, alias)
- [x] Sélection sur la carte (épingle, arrêts proches, messages « trop loin » / « hors zone »)
- [x] Écrans : itinéraire, recherche, résultats, détail + carte, Mes trajets, À propos des données
- [x] GPS « Ma position »

## Version 1.1 — Refonte de l’interface ✅ (2026-12-07)

- [x] Système de design (couleurs, typographie, espacements, composants) — `docs/DESIGN.md`
- [x] Accueil « carte d’abord » avec cartes flottantes, sélecteur de profil, trajets récents
- [x] Recherche, choix sur la carte, résultats (barre proportionnelle), détail (feuille glissante + frise)
- [x] Mes trajets, À propos, écran de lancement, icône de l’application
- [x] Vérifié sur le Samsung A23 (APK de publication)

## Phase 4-5 — Tests et APK ✅ (2026-12-07)

- [x] 21 tests automatiques, `flutter analyze` sans remarque
- [x] Essais sur le Samsung A23 (voir `docs/TESTS.md`)
- [x] Clé de signature créée (hors Git), APK de publication signé : `flutter build apk --release`
- [x] APK installé et lancé sur le téléphone sans le PC

## À faire / pistes

- [ ] Essais complets par le développeur sur son téléphone (liste dans `docs/TESTS.md`)
- [ ] Transmettre l'APK à l'enseignante (`docs/INSTALLATION_APK.md`)
- [ ] Phase 6 : support de présentation (architecture : `docs/ARCHITECTURE.md`)
- [ ] Pistes non prévues dans le MVP : tracés suivant les rues, données de bus plus récentes si
      Transtu en publie, ligne D si des données fiables apparaissent
