# Architecture de Wasalni

Document destiné à la présentation du projet et à la reprise par un coéquipier.

## Vue d'ensemble

```
SUR LE PC (une seule fois, quand les données changent)
  data/raw/  (Transtu, SNCFT GTFS, OpenStreetMap, alias)
      │  dart run tool/build_network.dart
      ▼
  assets/network.json   (arrêts + lignes, ≈ 112 Ko)
  assets/places.json    (lieux cherchables, ≈ 1 500)

DANS LE TÉLÉPHONE (APK, aucun serveur)
  Interface Flutter (lib/ui)
      │ recherche hors ligne ── lib/core/place_search.dart
      │ choix sur la carte  ── lib/ui/screens/map_pick_screen.dart
      ▼
  Planificateur (lib/core/planner.dart)  ← paramètres (lib/config/parameters.dart)
      ▼
  Classement par profil (lib/core/ranking.dart) ─► résultats + carte
```

Seul le **fond de carte** (tuiles OpenStreetMap) utilise Internet. Recherche, calcul et
affichage des résultats fonctionnent hors ligne (la carte reste alors grise).

## Dossiers du code

| Dossier | Rôle | Dépend de Flutter ? |
|---|---|---|
| `lib/config/parameters.dart` | **Tous** les paramètres de calcul (fréquences, vitesses, marche…), chacun avec sa source, son statut (sourcé / hypothèse) et sa confiance | non |
| `lib/core/` | Logique pure : géographie, index spatial, normalisation du texte, recherche, modèle du réseau, planificateur, classement | non (testable avec `flutter test`, utilisable en ligne de commande) |
| `lib/data/` | Chargement des fichiers `assets/`, favoris et recherches récentes (`shared_preferences`) | oui |
| `lib/ui/` | Écrans et composants (texte en français) | oui |
| `tool/` | Scripts PC : téléchargement OSM, construction des données, planificateur en ligne de commande | non |
| `test/` | Tests automatiques | — |

## Les écrans

1. **Itinéraire** (`planner_screen.dart`) : carte plein écran ; carte flottante du haut (Départ /
   Arrivée, inversion, trajets récents) ; carte flottante du bas : heure
   (« Maintenant » ou heure choisie), profil, bouton Rechercher.
2. **Recherche de lieu** (`place_search_screen.dart`) : saisie libre (fautes tolérées),
   « Ma position » (GPS), « Choisir sur la carte ».
3. **Choix sur la carte** (`map_pick_screen.dart`) : on déplace la carte sous une épingle fixe ;
   l'écran indique le nombre d'arrêts à moins de 1,5 km, ou un message si le point est trop loin
   de tout arrêt ou hors du Grand Tunis (validation impossible dans ce dernier cas).
4. **Résultats** (`results_screen.dart`) : jusqu'à 5 options classées selon le profil, avec durée
   ≈, détail marche / attente estimée / trajet, correspondances, fiabilité, avertissements.
   Étoile = ajouter aux favoris.
5. **Détail** (`journey_screen.dart`) : carte plein écran (couleur par mode, marche en pointillés)
   et feuille glissante avec la frise des étapes ;
   pour chaque ligne : provenance du tracé, source de la fréquence, source du temps de trajet,
   avertissements (section dépliable « Sources et fiabilité »).
6. **Mes trajets** (`saved_screen.dart`) : favoris et 10 dernières recherches. Seuls les deux lieux
   sont enregistrés ; l'itinéraire est recalculé à l'ouverture.
7. **À propos des données** (`about_screen.dart`) : sources, tableau de tous les paramètres,
   limites.

## Le planificateur en bref

« Routage à base de fréquences inspiré de RAPTOR » — explication détaillée en tête de
`lib/core/planner.dart` et dans `docs/DECISIONS.md` (D7).

- Pas d'horaires : chaque ligne a un intervalle moyen entre deux passages ; l'attente estimée
  vaut la moitié de cet intervalle (règle M0).
- Recherche par « tours » : tour k = meilleurs moyens d'atteindre chaque arrêt avec k véhicules.
  Entre deux tours, correspondance à pied ≤ 400 m.
- Accès / sortie : plusieurs arrêts autour du départ et de l'arrivée (rayons 600 m, 1 km, 1,5 km).
- Plusieurs recherches (durée, confort, sans bus, sans la ligne principale) pour proposer des
  alternatives variées, puis suppression des doublons.
- Les heures de service connues (métro, lignes A et E) excluent une ligne la nuit ; sinon un
  avertissement « heures de service inconnues » est affiché.
- La ligne D du RFR n'a pas de paramètre de fréquence : elle est exclue automatiquement.

## Choix techniques notables

Voir `docs/DECISIONS.md` (D1 à D17). Design de l’interface : `docs/DESIGN.md`.
