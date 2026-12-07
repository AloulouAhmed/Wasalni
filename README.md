# Wasalni

Application Android de planification d'itinéraires en transport public pour le **Grand Tunis**
(bus Transtu, métro léger, TGM, trains de banlieue SNCFT).

> **Question à laquelle l'application répond :**
> « Quel transport prendre, maintenant, pour aller de A à B dans le Grand Tunis ? »

Projet universitaire — SUP'COM, INDP2 A, 2026-2027.

## État du projet

✅ **Version 1.1.0** (interface modernisée) — APK de publication testé sur un Samsung Galaxy A23.
Voir [`docs/PROGRESS.md`](docs/PROGRESS.md) pour l'avancement détaillé.

### Fonctionnalités

| Statut | Fonctionnalité |
|---|---|
| ✅ Complet | Recherche hors ligne de lieux, arrêts, quartiers (fautes de frappe et alias tolérés) |
| ✅ Complet | Départ / arrivée par GPS, par recherche ou par point choisi sur la carte |
| ✅ Complet | Calcul d'itinéraire sur le téléphone, hors ligne : métro 1-6, TGM, lignes SNCFT A et E, 121 lignes de bus Transtu |
| ✅ Complet | Profils Rapide / Économique / Confortable (classement seulement) |
| ✅ Complet | Détail sur la carte, provenance de chaque tracé, source et confiance de chaque durée |
| ✅ Complet | Favoris et recherches récentes, écran « À propos des données » |
| ⚠️ Estimé | Toutes les durées : fréquences moyennes, pas d'horaires réels ; attente bus = hypothèse |
| ⚠️ Partiel | Données de bus 2019-2022 (dernières données ouvertes), certaines lignes absentes |
| ⚠️ Simplifié | Tracés d'arrêt en arrêt ; marche estimée à vol d'oiseau × 1,3 |
| 🌐 Internet | Fond de carte OpenStreetMap seulement |
| ❌ Exclu | Ligne D du RFR, temps réel, prochains départs, tarifs, louages/taxis, arabe/anglais, notifications |

## Principes

- **Application autonome** : aucun serveur. Les données de transport sont intégrées dans l'APK,
  le calcul d'itinéraire se fait sur le téléphone. Seul le fond de carte demande Internet.
- **Gratuit** : uniquement des données ouvertes et des logiciels libres, aucune clé d'API payante.
- **Honnêteté des données** : les durées sont des **estimations**. Chaque ligne et chaque temps
  d'attente indique sa source, sa date et son niveau de confiance. Aucun horaire en temps réel.

## Documentation

| Fichier | Contenu |
|---|---|
| [`CLAUDE.md`](CLAUDE.md) | Instructions pour reprendre le projet avec Claude Code (architecture, règles, état) |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Décisions techniques et paramètres approuvés, avec leurs justifications |
| [`docs/PROGRESS.md`](docs/PROGRESS.md) | Ce qui est fait, en cours, à faire |
| [`data/SOURCES.md`](data/SOURCES.md) | Sources de données : URL, date, licence, problèmes connus |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Architecture, dossiers du code, écrans, planificateur |
| [`docs/DESIGN.md`](docs/DESIGN.md) | Design de l’interface : problèmes de la v1.0, direction, système de design |
| [`docs/SETUP_DEVELOPPEUR.md`](docs/SETUP_DEVELOPPEUR.md) | Reprendre le projet sur un autre PC (pas à pas) |
| [`docs/BUILD.md`](docs/BUILD.md) | Commandes : tests, lancement, APK, signature, données |
| [`docs/SECURITE_MOBSF.md`](docs/SECURITE_MOBSF.md) | Analyse de sécurité MobSF de l’APK 1.1.0 |
| [`docs/TESTS.md`](docs/TESTS.md) | Tests automatiques et liste de tests manuels |
| [`docs/INSTALLATION_APK.md`](docs/INSTALLATION_APK.md) | Installer l’APK sur un téléphone |

## Installation (développeurs)

**Nouveau sur le projet ?** Suivre [`docs/SETUP_DEVELOPPEUR.md`](docs/SETUP_DEVELOPPEUR.md) :
prérequis, installation de Flutter et du SDK Android, clonage, tests, APK de debug, installation
sur un téléphone (vérifié sur un clone neuf). Commandes détaillées : [`docs/BUILD.md`](docs/BUILD.md).

En bref :

```
git clone https://github.com/AloulouAhmed/Wasalni.git wasalni
cd wasalni
flutter pub get
flutter test
flutter build apk --debug
```

## Installer l'APK (utilisateurs)

Voir [`docs/INSTALLATION_APK.md`](docs/INSTALLATION_APK.md).
