# Wasalni : analyse de sécurité statique avec MobSF

Date : 2026-12-07. Analyse **statique** uniquement : l'APK est examiné sans être exécuté.

## 1. Ce qui a été analysé

| Élément | Valeur |
|---|---|
| Fichier | `dist/Wasalni-1.1.0.apk` (APK de publication, non modifié avant l'analyse) |
| Paquet / version | `com.aloulouahmed.wasalni`, versionName 1.1.0, versionCode 2 |
| Taille | 54 260 734 octets (51,75 Mo selon MobSF) |
| SHA-256 de l'APK | `c2259069ce772de35c355686325c86487281f8ae5c79e5151a26e2df1c5c09a8` |
| MD5 (identifiant du scan MobSF) | `88b3b818927dfd30ea2013266dfcc3c5` |
| SDK | minSdk 24 (Android 7.0), targetSdk 36 |
| Signature | schéma v2, RSA 2048, certificat auto-signé `CN=Wasalni, OU=SUPCOM, O=Projet universitaire, C=TN`, valide jusqu'en 2054. SHA-256 du certificat : `b96850061ec2241d9129d8c7bdaee2afe7a5680d4088ebb60ffa8f96ea9945ae` |
| Code source correspondant | commit `daf39d0` (version 1.1.0) |

## 2. Méthode

1. **Outil** : Mobile Security Framework (MobSF) **v4.7.1**, image Docker officielle
   `opensecurity/mobile-security-framework-mobsf:latest`
   (digest `sha256:bb8d02838c961ad503b7c39a28e5e1590cfe545e9d9496611d23a273a1bc659f`).
   Docker Engine tourne dans Ubuntu 24.04 (WSL 2) sous Windows 11. Tout est local et gratuit.
2. **Scan de référence** : l'APK est envoyé tel quel par l'API REST de MobSF (`/api/v1/upload`
   puis `/api/v1/scan`). MobSF a confirmé le même SHA-256 que le fichier d'origine. Les rapports
   ont été récupérés par `/api/v1/report_json`, `/api/v1/download_pdf` et `/api/v1/scorecard`.
3. **Captures d'écran** : une deuxième instance de MobSF, identique mais sans écran de connexion
   (`MOBSF_DISABLE_AUTHENTICATION=1`), a analysé le **même** APK (même hachage). Sa fiche de
   score est identique à celle du scan de référence (comparaison automatique). Les captures
   viennent de cette instance.
4. **Vérification manuelle** de chaque résultat : manifeste fusionné (`aapt dump xmltree`), code
   Dart et Kotlin du projet, et code Java décompilé affiché par MobSF (`/api/v1/view_source`).

Fichiers produits (`deliverables/`) :
- `mobsf_report/MobSF_Wasalni-1.1.0_report.json` : rapport complet ;
- `mobsf_report/MobSF_Wasalni-1.1.0_report.pdf` : rapport PDF de MobSF ;
- `mobsf_report/MobSF_Wasalni-1.1.0_scorecard.json` : fiche de score ;
- `screenshots/` : captures de l'interface de MobSF.

Le rapport ne contient ni secret, ni mot de passe, ni donnée personnelle (vérifié par recherche).

## 3. Résultat global

**Score de sécurité MobSF : 74/100, note A, « Low Risk ».**

| Catégorie MobSF | Résultat |
|---|---|
| Fiche de score | 1 élevé (high), 3 moyens (medium), 2 info, 1 sécurisé, 1 point d'attention (hotspot) |
| Manifeste | 1 high, 2 warning |
| Code | 0 high, 1 warning, 2 info |
| Bibliothèques natives (`.so`) | 12 fichiers, dont `libapp.so` et `libdatastore_shared_counter.so` signalés (voir F9) |
| Configuration réseau | aucun problème trouvé |
| Certificat | 1 info (application signée) |
| Secrets codés en dur | aucun |
| Base Firebase | aucune |
| Traqueurs | **0 sur 432** connus |
| Composants exportés | 1 récepteur (`ProfileInstallReceiver`) ; activité principale = lanceur |
| Permissions | INTERNET (normale), ACCESS_FINE_LOCATION et ACCESS_COARSE_LOCATION (dangereuses) |
| Domaines | aucun domaine signalé comme malveillant ; le seul serveur réellement appelé par l'application est `tile.openstreetmap.org` (HTTPS) |
| APKiD | « DexGuard », « Resources Confusion », « Anti-VM » (voir F10) ; compilateur R8 |

## 4. Classement des résultats

Légende : **Confirmé** = vrai et applicable à Wasalni · **Potentiel** = vrai mais risque
conditionnel ou indirect · **Info** = observation sans risque direct · **Faux positif / N.A.** =
faux, ou ne concerne pas le code de Wasalni.

| # | Résultat MobSF | Gravité MobSF | Classement | Risque réel pour Wasalni |
|---|---|---|---|---|
| F1 | Installable sur Android 7.0 (minSdk 24) | high | Confirmé (choix de compatibilité) | faible à moyen |
| F2 | `android:allowBackup` absent (sauvegarde autorisée) | warning | Confirmé | faible |
| F3 | Récepteur `ProfileInstallReceiver` exporté, protégé par `DUMP` | warning | Faux positif / N.A. | nul |
| F4 | Générateur aléatoire non sécurisé | warning | Faux positif | nul |
| F5 | L'application écrit dans les journaux (logs) | info | Info | très faible |
| F6 | Copie dans le presse-papiers | info | N.A. (fonction du moteur Flutter) | nul |
| F7 | Aucun traqueur | secure | Point positif confirmé | — |
| F8 | 2 permissions « critiques » de localisation | hotspot | Confirmé, justifié | faible |
| F9 | `.so` sans stack canary / sans RELRO | high (tableau binaire) | `libapp.so` : N.A. ; `libdatastore…` : Potentiel | très faible |
| F10 | APKiD : DexGuard, Resources Confusion, Anti-VM | — | Faux positif | nul |
| F11 | Comportement « lire les SMS » | info | Faux positif | nul |
| F12 | Signature v2 seulement | info | Info | nul |

## 5. Détail des résultats

### F1 : installable sur un Android ancien non mis à jour (minSdk 24) · high
- **Détecté** : `minSdk=24`, donc l'APK s'installe sur Android 7.0 à 9, qui ne reçoivent plus de
  correctifs de sécurité. MobSF conseille minSdk 29 (Android 10).
- **Signification** : ce n'est pas une faille dans le code de Wasalni. C'est l'appareil qui peut
  être vulnérable (failles du système, du WebView…).
- **Pour Wasalni** : l'application n'a ni compte, ni paiement, ni donnée sensible côté serveur.
  Sur un vieux téléphone, la donnée la plus sensible est la position et les trajets favoris. Le
  choix de minSdk 24 est fait par Flutter et permet de toucher plus d'usagers des transports,
  souvent équipés de téléphones anciens.
- **Risque réel** : faible à moyen, et il dépend de l'appareil de l'utilisateur.
- **Solution possible** : `minSdk = 29` dans `android/app/build.gradle.kts`. Conséquence : les
  téléphones Android 7 à 9 ne peuvent plus installer l'application. **C'est une décision produit**
  (sécurité contre accessibilité).
- **Statut** : non implémenté.

### F2 : sauvegarde des données autorisée (`allowBackup` absent) · warning
- **Détecté** : l'attribut `android:allowBackup` est absent du manifeste, donc il vaut `true`.
- **Données concernées** : uniquement les **favoris et trajets récents** (noms de lieux et
  coordonnées), stockés par `shared_preferences` (`lib/data/saved_trips.dart`). Aucun mot de
  passe, aucun jeton, aucun compte.
- **Pour Wasalni** : Wasalni cible Android 16 (targetSdk 36). Depuis Android 12, `adb backup`
  n'extrait plus les données des applications qui ciblent l'API 31 ou plus, sauf si elles sont
  débogables (l'APK de publication ne l'est pas). Restent la sauvegarde Google Drive et le
  transfert vers un nouveau téléphone. Les favoris peuvent néanmoins révéler des lieux
  personnels (domicile, travail).
- **Risque réel** : faible.
- **Solution** : ajouter `android:allowBackup="false"` sur `<application>` dans
  `android/app/src/main/AndroidManifest.xml`. Option plus fine : des règles
  `android:dataExtractionRules` qui excluent seulement `shared_preferences`.
  Conséquence : les favoris ne suivent plus l'utilisateur sur un nouveau téléphone.
- **Statut** : **proposé, non implémenté** (modification simple, en attente de validation).

### F3 : récepteur exporté `ProfileInstallReceiver` · warning
- **Détecté** : `androidx.profileinstaller.ProfileInstallReceiver`, `exported=true`, protégé par
  la permission `android.permission.DUMP`.
- **Signification** : ce composant AndroidX est ajouté automatiquement. Il sert aux outils de
  développement à installer un profil d'optimisation du démarrage. La permission `DUMP` est de
  niveau *signature | privileged | development* : une application tierce ne peut pas l'obtenir.
  Seuls le système et `adb shell` peuvent envoyer ce message.
- **Classement** : faux positif / non applicable. MobSF demande seulement de vérifier le niveau de
  protection, et ce niveau est sûr.
- **Solution** : aucune nécessaire. (On pourrait retirer le composant par fusion de manifeste,
  mais l'application démarrerait alors un peu moins vite.) **Statut** : rien à faire.

### F4 : générateur aléatoire non sécurisé · warning (CWE-330)
- **Détecté** : `java.util.Random` dans `defpackage/to.java` (nom obscurci par R8).
- **Vérification du code décompilé** : il s'agit du code d'AndroidX ProfileInstaller
  (`ProfileInstallerInitializer`). Le nombre aléatoire choisit un **délai** (5 à 6 s) avant une
  tâche de fond. Aucun usage cryptographique, aucun secret.
- **Classement** : faux positif. **Statut** : rien à faire.

### F5 : l'application écrit dans les journaux · info (CWE-532)
- **Détecté** : 78 fichiers Java contiennent des appels `Log.*`. Ce sont des bibliothèques :
  moteur Flutter, AndroidX, geolocator, et les messages d'erreur de `GeneratedPluginRegistrant`.
- **Vérification** : le code Dart de Wasalni (`lib/`) ne contient aucun `print` ni `debugPrint`,
  et `MainActivity.kt` est vide.
- **Risque réel** : très faible. Aucune donnée personnelle n'est écrite dans les journaux par le
  code de l'application.
- **Solution** : aucune nécessaire. On pourrait supprimer tous les `Log` par une règle R8, mais
  cela compliquerait le diagnostic. Règle à garder : ne jamais journaliser la position ou les
  trajets. **Statut** : rien à faire.

### F6 : copie dans le presse-papiers · info
- **Détecté** : `defpackage/kg.java` et `defpackage/oq.java` utilisent `ClipboardManager`.
- **Vérification** : c'est le moteur Flutter (`Clipboard.setData` / `hasStrings`) qui gère
  copier-coller dans les champs de texte, et seulement à la demande de l'utilisateur. Wasalni ne
  copie rien de lui-même.
- **Classement** : non applicable. **Statut** : rien à faire.

### F7 : aucun traqueur · secure
MobSF ne trouve aucun des 432 traqueurs connus : pas de publicité, pas d'analytics, pas de
Firebase. Cela confirme le choix « aucun serveur, aucun service tiers » du projet.

### F8 : permissions de localisation (FINE et COARSE) · hotspot
- **Détecté** : `ACCESS_FINE_LOCATION` et `ACCESS_COARSE_LOCATION`, permissions « dangereuses ».
- **Usage réel** : uniquement le bouton « Ma position » (`lib/ui/location.dart`), pour trouver
  les arrêts proches. La permission est demandée au moment de l'utilisation, pas au démarrage.
  L'application reste utilisable sans elle (recherche ou choix sur la carte). La position est
  traitée **sur le téléphone** et n'est envoyée à aucun serveur. Depuis Android 12, l'utilisateur
  peut aussi n'accorder qu'une position approximative.
- **Point de vie privée** : le fond de carte est téléchargé depuis `tile.openstreetmap.org`. Ce
  serveur voit donc l'adresse IP et la zone de carte affichée, mais pas la position GPS.
- **Risque réel** : faible, et la permission est justifiée.
- **Solution** : garder les deux permissions. Retirer FINE dégraderait la recherche des arrêts
  proches, car la position approximative d'Android 12 et plus n'est précise qu'à l'échelle du kilomètre,
  alors que les arrêts sont distants de quelques centaines de mètres.
  **Statut** : rien à faire. L'usage est expliqué dans l'écran « À propos ».

### F9 : bibliothèques natives sans stack canary / sans RELRO
- **Détecté** : `libapp.so` (4 architectures) sans stack canary, « No RELRO » et sans FORTIFY.
  `libdatastore_shared_counter.so` sans stack canary et sans FORTIFY. `libflutter.so` et
  `libdartjni.so` sont correctement durcis. Ces lignes ne comptent pas dans la fiche de score.
- **Signification** :
  - `libapp.so` est le **code Dart compilé à l'avance (AOT)** par Flutter. Ce n'est pas du C ou du
    C++ : le compilateur Dart ne produit ni canaris de pile ni RELRO, et ces protections visent
    les débordements de mémoire typiques du C. Le code Dart vérifie les bornes des tableaux.
    Le résultat est connu sur toutes les applications Flutter : **non applicable**.
  - `libdatastore_shared_counter.so` vient d'AndroidX DataStore, ajouté par
    `shared_preferences_android`. C'est un composant tiers : **potentiel**, risque très faible.
- **Solution** : mettre à jour régulièrement les dépendances (`flutter pub upgrade`, nouvelles
  versions de Flutter). Le code de Wasalni n'a rien à corriger.
- **Statut** : rien à faire maintenant ; à suivre lors des mises à jour.

### F10 : APKiD, « DexGuard », « Resources Confusion », « Anti-VM »
- **Détecté** : APKiD signale un « packer DexGuard », une manipulation des ressources et une
  vérification `Build.FINGERPRINT` (détection d'émulateur).
- **Vérification** : le projet n'utilise **pas** DexGuard, qui est un produit commercial absent du
  build. Le seul outil est **R8**, l'outil gratuit d'Android activé par défaut par Flutter en mode
  publication (APKiD l'indique aussi : « compiler r8 »). Les noms de classes raccourcis et les
  ressources renommées par R8 déclenchent ces signatures. La vérification `Build.FINGERPRINT` vient
  d'une bibliothèque, pas du code de Wasalni.
- **Classement** : faux positif. **Statut** : rien à faire.

### F11 : comportement « Get messages in the SMS inbox » · info
- **Détecté** : règle de comportement 00191 dans `defpackage/vw.java`.
- **Vérification** : `vw.java` est l'adaptateur de suggestions du `SearchView` d'AppCompat, qui fait
  des requêtes génériques sur un `Cursor`. L'application ne demande **aucune** permission SMS, donc
  elle ne peut pas lire les SMS.
- **Classement** : faux positif. **Statut** : rien à faire.

### F12 : schéma de signature v2 seulement · info
v2 est pris en charge depuis Android 7.0, qui est justement le minimum de l'application ; v1
n'est donc pas nécessaire. La clé RSA de 2048 bits est valide jusqu'en 2054, ce qui suffit. La
clé privée et ses mots de passe ne sont **pas** dans le dépôt (`*.jks` et `key.properties` sont
ignorés par Git ; vérifié).

## 6. Observations complémentaires (ce ne sont pas des résultats MobSF)

- **Réseau** : `targetSdk 36` interdit le trafic HTTP en clair par défaut. La seule URL contactée
  est en HTTPS. Un fichier `network_security_config.xml` explicite n'apporterait presque rien.
- **Code Dart non obscurci** : les noms de classes Dart restent lisibles dans `libapp.so`. On
  pourrait construire avec `flutter build apk --release --obfuscate --split-debug-info=<dossier>`
  et garder les symboles en privé. L'intérêt est faible : l'application ne contient aucun secret,
  et l'obscurcissement ne fait que ralentir l'analyse inverse.
- **Pas de `debuggable`**, pas de `usesCleartextTraffic`, pas de fournisseur de contenu exporté,
  pas de service exporté.

## 7. Recommandations (par priorité)

| Priorité | Action | Fichier | Effet sur l'application | Statut |
|---|---|---|---|---|
| 1 | `android:allowBackup="false"` (ou `dataExtractionRules`) | `android/app/src/main/AndroidManifest.xml` | les favoris ne sont plus sauvegardés ni transférés | proposé |
| 2 | Décider de garder minSdk 24 ou passer à 29 | `android/app/build.gradle.kts` | exclut Android 7 à 9 si 29 | décision produit |
| 3 | Obscurcissement Dart (`--obfuscate --split-debug-info`) | commande de build, `docs/BUILD.md` | aucun ; symboles à conserver en privé | optionnel |
| 4 | Mettre à jour Flutter et les dépendances régulièrement | `pubspec.yaml` | — | continu |
| — | F3, F4, F6, F10, F11 | — | — | rien à faire (faux positifs) |

**Aucune correction n'a été appliquée.** L'APK analysé et le code restent ceux de la version
1.1.0. Si une correction est validée, il faudra reconstruire l'APK et lancer un **second** scan
MobSF, présenté séparément de ce scan de référence.

## 8. Limites de l'analyse

- **Statique seulement** : MobSF lit l'APK sans l'exécuter. Il ne voit pas le comportement réel à
  l'exécution (trafic réseau, stockage). Une analyse dynamique demanderait un émulateur rooté.
- **Code Dart compilé** : MobSF analyse surtout le Java/Kotlin décompilé. Le code Dart de Wasalni,
  qui est l'essentiel de la logique, n'est presque pas analysé. Il a été relu à part.
- **Règles génériques** : beaucoup de résultats concernent des bibliothèques (Flutter, AndroidX),
  d'où des faux positifs qu'il faut vérifier un par un.
- **Le score n'est pas une preuve** : 74/100 est une heuristique de MobSF. Ce n'est ni une
  certification ni un audit complet (pas de test d'intrusion, pas de revue des dépendances).

## 9. Références

- MobSF : <https://github.com/MobSF/Mobile-Security-Framework-MobSF> ; documentation :
  <https://mobsf.github.io/docs/>
- OWASP MASVS : <https://mas.owasp.org/MASVS/> ; OWASP MASTG : <https://mas.owasp.org/MASTG/>
- CWE-330 : <https://cwe.mitre.org/data/definitions/330.html> ; CWE-532 :
  <https://cwe.mitre.org/data/definitions/532.html>
- Android, sauvegarde : <https://developer.android.com/identity/data/autobackup>
- Android, sécurité réseau : <https://developer.android.com/privacy-and-security/security-config>
- Flutter, obscurcissement : <https://docs.flutter.dev/deployment/obfuscate>
- APKiD : <https://github.com/rednaga/APKiD>
