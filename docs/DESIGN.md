# Design de l'interface (version 1.1)

## Problèmes de la version 1.0

| Problème | Effet |
|---|---|
| Barre de titre bleu nuit pleine largeur sur chaque écran | aspect daté (« Android 2010 »), place perdue |
| Accueil : carte coupée net par un formulaire blanc plat | carte secondaire, pas de hiérarchie |
| Champs gris rectangulaires, pastilles « chips » contourées | interface générique, peu lisible |
| Résultats : cartes plates, une ligne de texte « Marche · Attente · Trajet » | difficile de comparer les options d'un coup d'œil |
| Détail : liste de texte, sources affichées en vrac | information importante noyée |
| Typographie par défaut, espacements irréguliers | pas de hiérarchie visuelle |
| Icône Flutter par défaut, écran de lancement blanc | application non finie |

## Direction retenue

**« La carte d'abord, des cartes flottantes, une frise du trajet. »**

- **Accueil plein écran** : la carte occupe tout l'écran ; une carte flottante en haut
  (départ/arrivée reliés par un pointillé vert → rouge, bouton inverser), une carte flottante en
  bas (heure, profil, bouton principal). Trajets récents en raccourcis.
- **Surfaces claires** : fond gris très clair `#F3F5F8`, cartes blanches arrondies (20 px) avec
  un fin contour, ombres douces seulement pour ce qui flotte sur la carte.
- **Barres de titre claires** et grands titres sur les onglets (« Mes trajets », « À propos »).
- **Sélecteur de profil** à trois tuiles (icône + libellé) — les libellés ne se coupent jamais.
- **Cartes de résultats** : durée en grand, suite des lignes en badges colorés, **barre
  proportionnelle** (marche grise, attente claire, trajet à la couleur du mode), métriques avec
  icônes, pastilles (correspondances, fiabilité, avertissements).
- **Détail** : carte plein écran + **feuille glissante** (3 positions). Étapes en **frise
  verticale** (rail coloré par mode, pointillés pour la marche, nœuds Départ / Monter /
  Correspondance / Descendre / Arrivée). Les sources restent disponibles dans une section
  dépliable **« Sources et fiabilité »** pour chaque ligne ; les avertissements restent visibles.
- **Identité** : icône adaptative (flèche de navigation blanche sur dégradé bleu nuit →
  turquoise), écran de lancement bleu nuit, écran d'accueil animé.

L'honnêteté des données est inchangée : « ≈ » devant chaque durée, fiabilité toujours visible,
avertissements « Attente bus supposée » / « Heures de service inconnues », aucun « prochain
départ ».

## Système de design (`lib/ui/style.dart`)

| Élément | Valeur |
|---|---|
| Couleur principale | bleu nuit `#14365C` (boutons, sélection) |
| Accent | turquoise `#1F9E95` (recommandé, fiabilité moyenne) |
| Avertissement | ambre `#B7791F` (hypothèses, fiabilité faible) |
| Modes | métro `#2E9E5B`, TGM `#1C6FB8`, bus `#E07A1F`, train `#8A4FBF`, marche `#8A94A3` |
| Espacements | 4 / 8 / 12 / 16 / 20 / 24 |
| Rayons | 10 / 14 / 20 / 28 |
| Police | Roboto (police du système, aucun téléchargement) : titres 800/700, texte 400/500 |

Composants réutilisables (`lib/ui/widgets/common.dart`) : `LineBadge`, `InfoPill`,
`ConfidencePill`, `FloatingPanel`, `MapCircleButton`, `NoticeBox`, `SectionLabel`,
`TintedIcon`, `EmptyState`, `RouteEndpoints`, `RouteConnector`, `JourneyBar`, marqueurs A/B.

## Accessibilité

- Cibles tactiles ≥ 48 dp, contrastes texte ≥ 4,5:1 sur fond clair.
- Libellés lus par TalkBack sur les badges de ligne, champs, profils (état « sélectionné »),
  durées et métriques.
- Aucune information transmise par la couleur seule (texte + icône sur chaque pastille).

## Choix

- Aucune nouvelle dépendance (icône PNG dessinée par un script PowerShell, icône adaptative en
  vecteur XML).
- Application verrouillée en portrait (D17).
