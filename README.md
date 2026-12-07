# Wasalni

Application Android de planification d'itinéraires en transport public pour le **Grand Tunis**
(bus Transtu, métro léger, TGM, trains de banlieue SNCFT).

> **Question à laquelle l'application répond :**
> « Quel transport prendre, maintenant, pour aller de A à B dans le Grand Tunis ? »

Projet universitaire — SUP'COM, INDP2 A, 2026-2027.

## État du projet

🚧 **En construction — Phase 1 (préparation de l'environnement).**
Voir [`docs/PROGRESS.md`](docs/PROGRESS.md) pour l'avancement détaillé.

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

## Installation (développeurs)

Les instructions complètes seront ajoutées à la fin de la Phase 1
(Git, Flutter, Android Studio). Voir `CLAUDE.md` en attendant.
