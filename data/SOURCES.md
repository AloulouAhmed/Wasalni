# Sources de données

Toutes les données utilisées par Wasalni, avec leur origine, leur date et leurs limites.
**Règle : aucune donnée ne doit être utilisée si elle n'est pas listée ici.**

Le portail officiel `data.transport.tn` / `catalogue-data.transport.tn` était **inaccessible**
(connexion refusée) lors de nos vérifications du 2026-12-07. Les métadonnées restent visibles
sur le catalogue national `catalog.data.gov.tn` (API CKAN), et plusieurs fichiers ont été
retrouvés dans les archives de l'Internet Archive (Wayback Machine).

Licences : **OTL** (licence ouverte des données publiques tunisiennes) pour les données
Transtu/SNCFT ; **ODbL** pour OpenStreetMap (attribution obligatoire :
« © les contributeurs d'OpenStreetMap »).

## Sources retenues

| # | Donnée | Origine | Date des données | Utilisation | Problèmes connus |
|---|---|---|---|---|---|
| S1 | Itinéraires des lignes de bus Transtu (`lignes-bus.csv`) : 180 sens de ligne ≈ 90 lignes, 4 460 arrêts ordonnés avec coordonnées | Transtu, open data, copie Wayback du 2022-02-02 | ≈ 2019-2022 | Lignes de bus et leurs arrêts | Encodage Windows-1252 ; 58 points hors Grand Tunis ; 47 sauts > 3 km entre arrêts consécutifs ; ≈ 90 lignes sur ~200 du réseau ; peut ne plus refléter le service actuel |
| S2 | Positions des stations de bus Transtu (`stations-bus-05-06.csv`) : 1 690 arrêts, noms FR + AR | Transtu, copie Wayback 2019-11 / 2020-01 | ≈ 2019 | Noms des arrêts, recherche | Séparateur décimal virgule ; doublons ALLER/RETOUR |
| S3 | Stations du métro léger (`stations-metro-05-06.csv`) | Transtu, copie Wayback du 2022-02-15 | ≈ 2019-2022 | Stations métro, recherche | Pas d'appartenance aux lignes |
| S4 | Marche horaire des lignes de métro (`marche-horaire-lignes-metro.csv`) | Transtu, copie Wayback du 2019-11-26 | 2019 | Fréquences et heures de service du métro (paramètre W1) | Ancien (2019) ; la presse signale une dégradation du service depuis |
| S5 | Lignes de métro 1-6 et TGM, arrêts ordonnés dans les deux sens | OpenStreetMap (relations de route) | données vivantes, extraites lors de la préparation | Tracé et ordre des arrêts métro/TGM | — |
| S6 | Horaires SNCFT (GTFS) | Mobility Database `mdb-1016` (copie de `gps.sncft.com.tn/gps/gtfs_ALL.ZIP`) | valide 2020-09-01 → 2021-06-30 | Banlieue Sud (ligne A) : arrêts, temps de parcours, fréquence (W3, P5) | **Périmé** ; 24 Mo (non versionné) |
| S7 | Stations des lignes RFR E et D, ligne A | OpenStreetMap | vivantes | Complément des arrêts ferroviaires | Ligne A et D sans liste d'arrêts dans OSM → complétées manuellement (marquées « complété ») |
| S8 | Lieux connus (quartiers, universités, hôpitaux, musées…) | OpenStreetMap | vivantes | Recherche hors ligne | ≈ 160 quartiers/localités, ≈ 620 lieux |
| S9 | Fréquence TGM 45 min | Presse : Kapitalis (2026-02-19), La Presse (2026-02-21) | février 2026, **temporaire** | Paramètre W2 | Fréquence annoncée comme provisoire |
| S10 | Fréquence ligne E 20 min, Tunis–Bougatfa 12 min, service ≈ 05:00–19:50 | Presse : Webdo, African Manager (mars 2023) | mars 2023 | Paramètres W4, P6 | Ancien, à l'inauguration |

URL exactes des fichiers archivés : à compléter lors de la Phase 2 (script de préparation des données).

## Sources examinées mais non retenues

| Source | Raison |
|---|---|
| GTFS Transtu 2026 (`transtu_gtfs1.zip`) | Inaccessible ; selon une analyse tierce, ne couvre réellement que métro + TGM |
| Horaires bus Transtu (dépôt Ben Arous) | Non archivé ; un seul dépôt |
| `horaires-des-bus.csv` (2020) | Concerne des lignes interurbaines, hors périmètre |
| Horaires TGM (`marche-horaire-tgm.xlsx`, `m.h.tgm.2018.2019.rar`) | Fichiers non archivés |
| Ligne RFR D (Tunis–Gobaâ) | Aucune source de fréquence ; mise en service non confirmée → exclue (W5) |
