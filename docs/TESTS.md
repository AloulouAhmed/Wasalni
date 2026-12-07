# Tests

## Tests automatiques (`flutter test`)

| Fichier | Ce qui est vérifié |
|---|---|
| `test/text_normalizer_test.dart` | accents, casse, translittérations (ou/u, ch/sh…), mots vides |
| `test/place_search_test.dart` | préfixes, fautes de frappe, alias, classement |
| `test/planner_test.dart` | réseau fictif (direct, correspondance, lignes exclues, heures de service, marche seule) et réseau réel (Ariana → République en M2, Tunis Marine → La Marsa en TGM, Tunis Ville → Hammam-Lif en ligne A, cohérence, profils, rapidité) |

Résultat au 2026-12-07 : 21 tests réussis, `flutter analyze` sans remarque.

## Vérifications faites sur le Samsung Galaxy A23 (2026-12-07)

APK de publication installé seul (sans le PC) :

- [x] Démarrage, carte OSM affichée, attribution visible
- [x] Recherche avec faute de frappe : `ariena` → Ariana
- [x] Ariana → Ben Arous : options M2 → M5 → M1 (≈ 1 h 10, fiabilité moyenne) et une variante
      avec bus 22 (fiabilité faible, « attente bus supposée », « heures de service inconnues »)
- [x] Détail : tracé sur la carte, étapes, provenance du tracé, source de la fréquence et du
      temps de trajet
- [x] Choix sur la carte : nombre d'arrêts proches et arrêt le plus proche affichés

## Liste de tests manuels (avant une démonstration)

1. **Recherche** : `bab saadoun`, `lac 2`, `manouba`, `gare tgm`, une faute (`ariena`).
2. **Ma position** : accepter la permission ; vérifier le message si le GPS est coupé.
3. **Carte** : choisir un point dans le centre-ville (arrêts trouvés), puis très loin en mer ou
   hors du Grand Tunis (message, bouton désactivé).
4. **Profils** : changer Rapide / Économique / Confortable sur l'écran des résultats ; l'ordre
   change, les durées non.
5. **Heure** : choisir 02:00 pour Ariana → Ben Arous → aucun itinéraire, avec un message expliquant
   que le métro et les trains sont hors de leurs heures de service connues.
6. **Favoris** : étoile sur les résultats → onglet « Mes trajets » → toucher le trajet.
7. **Sans Internet** (mode avion) : la recherche et les résultats fonctionnent, la carte est grise.
8. **À propos** : tous les paramètres sont listés avec « Sourcé » / « Hypothèse ».

## Vérifications de la version 1.1 (refonte, 2026-12-07)

APK de publication 1.1.0 sur le Samsung A23 : accueil (carte plein écran, cartes flottantes,
trajets récents, cadrage A/B entre les deux cartes), recherche (fautes tolérées), choix sur la
carte, résultats (barre proportionnelle, pastilles), détail (feuille glissante, frise,
« Sources et fiabilité »), Mes trajets (favori ajouté puis affiché), À propos. 21 tests réussis.
