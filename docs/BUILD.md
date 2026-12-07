# Construire, tester et publier l'APK

Toutes les commandes se lancent dans `C:\wasalni` (PowerShell ou Git Bash), Flutter étant dans
le PATH (`C:\dev\flutter\bin`).

## Commandes courantes

| But | Commande |
|---|---|
| Récupérer les dépendances | `flutter pub get` |
| Vérifier le code | `flutter analyze` |
| Tests automatiques | `flutter test` |
| Lancer sur le téléphone branché (mode debug) | `flutter run -d R58T319L43F` (`flutter devices` pour l'identifiant) |
| Tester un trajet sans téléphone | `dart run tool/plan_cli.dart "Ariana" "Ben Arous" 08:00 rapide` |
| Construire l'APK final | `flutter build apk --release` |
| Installer l'APK final sur le téléphone branché | `adb install -r build\app\outputs\flutter-apk\app-release.apk` |

`adb` se trouve dans `%LOCALAPPDATA%\Android\Sdk\platform-tools\`.

## Reconstruire les données

À faire seulement si `data/raw/`, `data/aliases.csv` ou `tool/build_network.dart` changent :

```
dart run tool/fetch_osm.dart        # (facultatif) re-télécharge OSM → data/raw/osm/
dart run tool/build_network.dart    # → assets/network.json, assets/places.json, data/BUILD_REPORT.md
flutter test
```

## Signature de l'APK

- Clé de publication : `android/app/wasalni-release.jks`, mots de passe dans
  `android/key.properties`. **Ces deux fichiers ne sont jamais envoyés sur GitHub**
  (`android/.gitignore`). Ils n'existent que sur le PC du développeur principal.
- **Sauvegarder ces deux fichiers** (clé USB, Drive personnel). Sans eux, une nouvelle version ne
  pourra pas être installée « par-dessus » l'ancienne : il faudrait désinstaller d'abord.
- Si `android/key.properties` est absent (ex. PC d'un coéquipier), `flutter build apk --release`
  fonctionne quand même et signe avec la clé de débogage : suffisant pour tester.

## Taille de l'APK

L'APK « universel » (≈ 51 Mo) contient le code pour tous les processeurs Android et s'installe
sur n'importe quel téléphone Android 7+ (API 24+). Pour un fichier plus petit réservé aux
téléphones récents (arm64) : `flutter build apk --release --split-per-abi`
(fichier `app-arm64-v8a-release.apk`, ≈ 20 Mo).
