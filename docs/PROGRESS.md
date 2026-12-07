# Avancement

Mettre à jour ce fichier à la fin de chaque séance de travail.

## Phase 0 — Analyse et plan ✅ (2026-12-07)

- PDF de projet analysé (idée retenue, architecture serveur rejetée — voir D1).
- Sources de données recherchées et évaluées (voir `data/SOURCES.md`).
- MVP, architecture et paramètres approuvés (voir `docs/DECISIONS.md`).

## Phase 1 — Préparation de l'ordinateur ✅

- [x] Git installé (2.56.1) et identité configurée
- [x] Compte GitHub et dépôt privé `AloulouAhmed/Wasalni`
- [x] Dossier du projet `C:\wasalni`, premiers documents
- [x] Premier envoi (push) vers GitHub
- [x] Flutter SDK 3.50.2 (Dart 3.14.2) dans `C:\dev\flutter` (clone Git, branche stable), ajouté au PATH utilisateur
- [x] Android Studio, SDK Android (plateforme 37, build-tools 36), command-line tools, licences acceptées ; émulateur `Medium_Phone_API_37.0` (accélération WHPX OK)
- [x] `flutter doctor` sans erreur (2026-12-07)
- [x] Téléphone réel de test : Samsung Galaxy A23 (SM-A235F), Android 14, débogage USB actif

## Phase 2 — Création du projet et des données ⏳

- [ ] `flutter create`, structure des dossiers
- [ ] Récupération des données brutes (`data/raw/`)
- [ ] Script de préparation `tool/build_network.dart` → `assets/network.json`, `assets/places.json`
- [ ] Fichier unique de paramètres (D8)

## Phase 3 — Implémentation ⏳

- [ ] Planificateur (routage par fréquences inspiré de RAPTOR) + tests
- [ ] Recherche hors ligne
- [ ] Sélection sur la carte
- [ ] Écrans : recherche, résultats, détail + carte, favoris, « À propos des données »

## Phase 4-6 — Tests, APK, présentation ⏳
