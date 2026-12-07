# Sécurité : analyse MobSF de l'APK 1.1.0

Résumé. Le détail complet se trouve dans
[`deliverables/Analyse_technique_MobSF.md`](../deliverables/Analyse_technique_MobSF.md) et la
présentation dans `deliverables/Wasalni_MobSF_Analyse_Securite.pdf`.

- **Outil** : MobSF v4.7.1 (image Docker officielle, dans WSL 2), analyse statique, le 2026-12-07.
- **APK** : `Wasalni-1.1.0.apk`, SHA-256 `c2259069…c09a8`, non modifié avant l'analyse.
- **Score** : 74/100, note A, « Low Risk ». 0 traqueur, 0 secret, aucun problème de configuration
  réseau.
- **Résultats confirmés** :
  - minSdk 24 : installable sur Android 7 à 9, sans correctifs (choix de compatibilité) ;
  - `allowBackup` absent : favoris et trajets récents sauvegardables ;
  - permissions de localisation : justifiées par « Ma position ».
- **Faux positifs vérifiés dans le code décompilé** : générateur aléatoire (AndroidX
  ProfileInstaller), récepteur protégé par `DUMP`, presse-papiers (moteur Flutter),
  « DexGuard » (c'est en fait R8), « SMS » (SearchView), `libapp.so` sans canari (code Dart AOT).
- **Corrections** : aucune appliquée. Proposée : `android:allowBackup="false"`, en attente de
  validation. minSdk 29 relève d'une décision produit.

Refaire l'analyse : voir la section « Méthode » du document détaillé. Toute nouvelle analyse après
une correction est un **second scan**, à présenter séparément de ce scan de référence.
