# Reprendre Wasalni sur un autre ordinateur

Guide pour un membre du groupe qui n'a jamais travaillé sur Wasalni. Testé le 2026-12-07 à partir
d'un clone neuf du dépôt GitHub (voir « Vérification » en bas de page).

## 1. Prérequis

| Outil | Version | Remarque |
|---|---|---|
| Git | récent | <https://git-scm.com> |
| Flutter SDK | **3.50.x stable** (Dart ≥ 3.14.2) | `pubspec.yaml` exige Dart `^3.14.2` |
| Android Studio | récent | fournit le SDK Android et Java (JBR) |
| SDK Android | plateforme 36+, build-tools 36, NDK 28.2.13676358 | voir § 3 |
| Claude Code (facultatif) | — | lit automatiquement `CLAUDE.md` |

Aucun compte payant, aucune clé d'API, aucun serveur ne sont nécessaires.

⚠️ **Windows** : placez le projet dans un chemin **sans accents ni espaces** (ex. `C:\wasalni`) ;
le build Android échoue sinon.

## 2. Installer Flutter

1. Cloner Flutter (branche stable) : `git clone -b stable https://github.com/flutter/flutter.git C:\dev\flutter`
2. Ajouter `C:\dev\flutter\bin` au PATH utilisateur, rouvrir le terminal.
3. `flutter --version` doit afficher 3.50.x / Dart 3.14.x.
4. (Optionnel) N'activer qu'Android : `flutter config --no-enable-web --no-enable-windows-desktop`

## 3. Installer Android Studio et le SDK

1. Installer Android Studio, l'ouvrir une fois (assistant : SDK par défaut).
2. SDK Manager → installer *Android SDK Platform 36*, *Build-Tools 36*, *Command-line Tools*,
   *NDK (Side by side) 28.2.13676358* (cocher « Show Package Details »).
   Versions exigées par Flutter 3.50 (compileSdk/targetSdk 36, NDK 28.2.13676358). Gradle peut
   télécharger le NDK tout seul si les licences sont acceptées, mais l'installer à l'avance
   évite un premier build très long ou bloqué.
3. Accepter les licences : `flutter doctor --android-licenses`
4. `flutter doctor` ne doit plus afficher d'erreur pour Flutter et Android.

## 4. Cloner le dépôt

Le dépôt est privé : le propriétaire doit vous avoir ajouté comme collaborateur
(GitHub → Settings → Collaborators). Puis :

```
cd C:\
git clone https://github.com/AloulouAhmed/Wasalni.git wasalni
cd wasalni
```

Git demande la connexion GitHub la première fois (fenêtre du navigateur).

## 5. Installer les dépendances, vérifier, tester

```
flutter pub get
flutter analyze
flutter test
```

Attendu : « No issues found! » et « All tests passed! » (21 tests).

## 6. Construire et installer l'APK de debug

```
flutter build apk --debug
```

APK : `build\app\outputs\flutter-apk\app-debug.apk`. Le premier build télécharge Gradle et
peut durer 5 à 10 minutes.

Sur un téléphone Android :
1. Paramètres → À propos du téléphone → Informations sur le logiciel → toucher 7 fois
   « Numéro de version » (active les options de développement).
2. Options de développement → activer **Débogage USB**, brancher le câble, accepter
   l'autorisation sur le téléphone.
3. `flutter devices` affiche le téléphone ; puis `flutter run` (ou
   `adb install -r build\app\outputs\flutter-apk\app-debug.apk`).

Sans téléphone : un émulateur Android Studio (Device Manager) fonctionne aussi.

## 7. Ce qui n'est PAS dans le dépôt (volontairement)

| Fichier | Pourquoi | Conséquence |
|---|---|---|
| `android/key.properties`, `android/app/wasalni-release.jks` | clé de signature = secret | `flutter build apk --release` fonctionne quand même et signe avec la clé de debug ; seul le développeur principal produit l'APK officiel (sinon il faut désinstaller l'ancienne version avant d'installer la nouvelle) |
| `android/local.properties`, `android/gradlew*`, `gradle-wrapper.jar` | générés automatiquement par Flutter | rien à faire |
| `build/`, `.dart_tool/`, `dist/` | fichiers générés / APK | rien à faire |

Les données de transport (`data/raw/`) et les données générées (`assets/network.json`,
`assets/places.json`) **sont** dans le dépôt (≈ 1,6 Mo, Git LFS inutile).

## 8. Régénérer les données (seulement si `data/` change)

```
dart run tool/build_network.dart
flutter test
```

Le résultat est identique à `assets/` tant que `data/raw/` ne change pas (vérifié). Seule la
date en tête de `data/BUILD_REPORT.md` change : `git checkout data/BUILD_REPORT.md` l'annule si
rien d'autre n'a changé.
`dart run tool/fetch_osm.dart` re-télécharge les extraits OpenStreetMap (Internet requis ; les
données d'OSM évoluent, le résultat peut donc différer).

## 9. Travailler avec Claude Code

Ouvrir le dossier `C:\wasalni` dans Claude Code : `CLAUDE.md` est lu automatiquement (règles du
projet, architecture, commandes). Lire ensuite `docs/PROGRESS.md` et `docs/DECISIONS.md`.
Les chemins et l'identifiant de téléphone cités dans `CLAUDE.md` sont ceux du PC du développeur
principal : adaptez-les (ex. `flutter devices` pour votre identifiant).

## Vérification (2026-12-07)

Clone neuf depuis GitHub dans un dossier temporaire (commit `daf39d0`) : `flutter pub get` ✅,
`flutter analyze` ✅ (aucun problème), `flutter test` ✅ (21/21), régénération des données ✅
(sorties identiques), `flutter build apk --debug` ✅.
