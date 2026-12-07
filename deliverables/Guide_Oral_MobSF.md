# Guide de préparation orale : analyse MobSF de Wasalni

**Document personnel, à ne pas rendre.** Il accompagne la présentation
`Wasalni_MobSF_Analyse_Securite.pdf` (11 diapositives).

Durée conseillée : 8 à 10 minutes, soit environ 1 minute par diapositive.

---

## Les 5 idées à retenir (si tu n'en retiens que 5)

1. **MobSF** est un outil gratuit qui cherche automatiquement les problèmes de sécurité dans une
   application mobile. Nous l'avons utilisé en **analyse statique** : il lit le fichier de
   l'application sans la lancer.
2. Le score est **74/100, note A, « risque faible »**.
3. MobSF donne des **alertes**, pas des certitudes. Nous avons **vérifié chaque résultat** et
   l'avons classé : problème réel, potentiel, informatif ou faux positif.
4. Les 2 vrais points à décider sont des **réglages** :
   - la version minimale d'Android (7.0) ;
   - la sauvegarde des données (allowBackup).
5. **Nous n'avons rien modifié.** Ce sont des **propositions**. Si on corrige, il faudra refaire
   l'APK et une nouvelle analyse.

---

## Diapositive 1 : Titre

**Ce que dit la diapo** : le sujet (analyse de sécurité de Wasalni avec MobSF), la version
analysée (1.1.0) et la date (7 décembre 2026).

**À dire à l'oral** :
> « Je vais vous présenter l'analyse de sécurité de notre application Wasalni. Nous avons utilisé
> MobSF, un outil qui cherche automatiquement les problèmes de sécurité. Je vais montrer ce qu'il
> a trouvé, ce qui est vraiment important, et ce que nous proposons de faire. »

---

## Diapositive 2 : De quoi parle-t-on ?

**Ce que dit la diapo** : à gauche, ce qu'est Wasalni ; à droite, ce qu'est MobSF et ce qu'est
une analyse statique.

**À dire à l'oral** :
> « Wasalni calcule des trajets en bus, métro et train dans le Grand Tunis. Il n'y a pas de
> serveur et pas de compte : tout est calculé sur le téléphone. Internet sert seulement à
> afficher la carte. Les seules données personnelles stockées sont les trajets favoris et
> récents. Il y a donc peu de choses à protéger, ce qui est déjà une bonne chose pour la
> sécurité. »
>
> « MobSF fait une analyse statique : il examine le fichier de l'application sans la lancer,
> comme on relit le plan d'une maison sans la visiter. »

**Termes** :
- **APK** : le fichier qu'on installe sur un téléphone Android (comme un `.exe` sur Windows).
- **Analyse statique** : on lit le fichier sans exécuter l'application.
- **Analyse dynamique** (si on te la demande) : on lance l'application et on observe ce qu'elle
  fait réellement. Nous ne l'avons pas faite.
- **Open source** : le code de l'outil est public et gratuit.

**Questions possibles** :
- *Pourquoi MobSF et pas un autre outil ?* C'est l'outil de référence, gratuit et open source,
  pour analyser des applications Android. Il est cité par l'OWASP, l'organisation de référence
  en sécurité des applications.
- *Pourquoi seulement une analyse statique ?* C'est ce qui était demandé, et c'est la plus
  simple. L'analyse dynamique demande un émulateur spécial (« rooté ») et plus de configuration.

---

## Diapositive 3 : Comment l'analyse a été faite

**Ce que dit la diapo** : les 4 étapes (prendre l'APK, lancer MobSF, analyser, vérifier) et
l'identité de l'APK analysé.

**À dire à l'oral** :
> « Nous avons pris l'APK final, la version 1.1.0, sans le modifier. MobSF a été lancé sur notre
> PC avec Docker, donc rien n'a été envoyé sur Internet. MobSF a produit un score et une liste de
> résultats, puis nous avons vérifié chaque résultat à la main. »
>
> « Pour prouver que c'est bien le bon fichier, nous avons comparé son empreinte SHA-256 :
> c'est la même avant et après l'envoi à MobSF. »

**Termes** :
- **Docker** : un logiciel qui lance un programme dans une « boîte » isolée et déjà configurée.
  On n'a pas besoin d'installer MobSF et toutes ses dépendances à la main.
- **SHA-256 / empreinte** : un code calculé à partir du fichier, comme une carte d'identité. Si
  un seul octet du fichier change, l'empreinte change complètement.
- **minSdk 24** : la plus ancienne version d'Android acceptée (24 = Android 7.0).
- **targetSdk 36** : la version d'Android pour laquelle l'application est faite (la plus récente).
- **Package `com.aloulouahmed.wasalni`** : le nom unique de l'application dans Android.

**Questions possibles** :
- *Pourquoi vérifier à la main ?* MobSF applique des règles automatiques et générales. Il se
  trompe parfois (faux positifs, diapo 9). Un résultat non vérifié pourrait être faux.
- *Comment avez-vous vérifié ?* En regardant le manifeste de l'APK, notre propre code, et le
  code que MobSF affiche quand on clique sur un résultat.

---

## Diapositive 4 : Score MobSF 74/100

**Ce que dit la diapo** : la vraie capture de la fiche de score de MobSF : 74/100, note A,
« Low Risk », 8 éléments.

**À dire à l'oral** :
> « MobSF donne 74 sur 100, note A, risque faible. Il liste 8 éléments : 1 classé "high",
> 3 "medium", 2 "info", 1 "secure" (pas de traqueur) et 1 "hotspot" (les permissions de
> localisation). Attention : ce score est un indicateur calculé automatiquement, pas une
> garantie. Et une alerte n'est pas forcément une vraie faille, c'est pourquoi nous avons tout
> vérifié. »

**Termes** :
- **High / Medium (warning) / Info** : niveaux de gravité donnés par MobSF, du plus au moins
  grave.
- **Secure** : un bon point.
- **Hotspot** : un point à regarder de près, pas forcément un problème (ici, la localisation).
- **Traqueur** : code qui suit l'utilisateur (publicité, statistiques). Il y en a 0.

**Questions possibles** :
- *Comment MobSF calcule-t-il le score ?* À partir du nombre et de la gravité des résultats,
  avec sa propre formule. Il faut donc le voir comme un indicateur, pas comme une mesure
  officielle.
- *74, c'est bien ?* C'est la note A, la meilleure catégorie de MobSF (« risque faible »). Mais
  l'important est de comprendre chaque résultat, pas seulement le chiffre.

---

## Diapositive 5 : Après vérification, 4 catégories

**Ce que dit la diapo** : comment nous avons classé les résultats après vérification.

**À dire à l'oral** :
> « Après vérification, nous avons classé chaque résultat dans 4 catégories :
> - **problème réel** : il existe vraiment dans Wasalni. Il y en a 3, tous de faible risque ;
> - **potentiel** : c'est vrai, mais le risque dépend de conditions peu probables ;
> - **informatif** : bon à savoir, sans danger direct ;
> - **faux positif** : une fausse alerte, le problème n'existe pas dans Wasalni.
>
> Nous avons aussi un point positif : aucun traqueur. Au total, 12 résultats vérifiés. »

**Termes** :
- **Faux positif** : l'outil dit « problème » mais il n'y en a pas (comme une alarme incendie
  qui sonne pour de la vapeur).
- **Bibliothèque** : du code écrit par d'autres (Google, Flutter…) et réutilisé dans notre
  application.

**Questions possibles** :
- *Pourquoi 12 résultats alors que la fiche en montre 8 ?* La fiche de score résume 8 éléments.
  Le rapport complet contient d'autres sections (analyse des bibliothèques, détection d'outils,
  comportements) qui ajoutent des résultats. Nous les avons tous vérifiés.
- *Le résultat « potentiel », c'est quoi ?* Une bibliothèque d'Android (DataStore) est compilée
  sans certaines protections de mémoire. Ce n'est pas notre code. La solution est de garder les
  bibliothèques à jour.
- *Qu'est-ce que les « logs » ?* Des messages techniques que les programmes écrivent pour
  aider au débogage. Notre propre code n'en écrit aucun.

---

## Diapositive 6 : Résultat n° 1, Android 7.0 (minSdk 24)

**Ce que dit la diapo** : la vraie ligne du rapport MobSF (gravité « high ») et les 4 questions :
ce qui est détecté, ce que ça veut dire, pourquoi c'est important, ce que nous proposons.

**À dire à l'oral** :
> « Le seul résultat "high" : l'application peut s'installer sur Android 7.0. Le problème n'est
> pas dans notre code : Android 7, 8 et 9 ne reçoivent plus de mises à jour de sécurité de
> Google, donc c'est le téléphone lui-même qui peut avoir des failles. »
>
> « Pour Wasalni, c'est un choix. Beaucoup d'usagers des transports ont des téléphones anciens.
> Exiger Android 10 serait plus sûr, mais exclurait ces personnes. Nous proposons donc une
> décision à prendre, pas une correction automatique. »

**Termes** :
- **minSdk** : version minimale d'Android acceptée. 24 = Android 7.0, 29 = Android 10.
- **Mise à jour de sécurité** : correctif envoyé par Google pour boucher des failles du système.
- **Manifeste** : le fichier qui décrit l'application à Android (nom, permissions, réglages).

**Questions possibles** :
- *Pourquoi ne pas simplement passer à Android 10 ?* Ce serait plus sûr, mais les téléphones
  Android 7 à 9 ne pourraient plus installer Wasalni. C'est un compromis entre sécurité et
  accessibilité, donc une décision de projet.
- *Pourquoi minSdk 24 au départ ?* C'est la valeur par défaut de Flutter, qui couvre presque
  tous les téléphones Android encore utilisés.
- *Est-ce une faille de Wasalni ?* Non. C'est un risque lié à l'appareil sur lequel
  l'application est installée.

---

## Diapositive 7 : Résultat n° 2, sauvegarde des données (allowBackup)

**Ce que dit la diapo** : la vraie ligne MobSF (gravité « warning ») et les 4 questions.

**À dire à l'oral** :
> « MobSF signale que le réglage allowBackup n'est pas écrit. Par défaut, Android autorise donc
> la sauvegarde des données de l'application, par exemple vers Google Drive ou lors d'un
> changement de téléphone. »
>
> « Pour Wasalni, les seules données sont les trajets favoris et récents. Il n'y a ni mot de
> passe ni compte, mais un favori peut révéler un lieu personnel, comme le domicile. Nous
> proposons d'ajouter `allowBackup="false"`. L'inconvénient : les favoris ne suivront plus
> l'utilisateur sur un nouveau téléphone. »

**Termes** :
- **allowBackup** : réglage Android qui autorise (`true`) ou interdit (`false`) la sauvegarde
  des données de l'application.
- **adb** (dans le texte de MobSF) : un outil de développeur qui permet de contrôler un
  téléphone branché à un PC.

**Questions possibles** :
- *Quelqu'un peut-il voler les données avec adb ?* Il faudrait le téléphone déverrouillé, le
  mode développeur activé et un câble. En plus, depuis Android 12, `adb backup` ne copie plus les
  données des applications récentes comme Wasalni. Le risque est donc faible.
- *Pourquoi ne pas l'avoir corrigé ?* La consigne était d'analyser et de proposer, sans modifier
  l'application analysée. La correction est simple (une ligne dans le manifeste), mais elle a un
  inconvénient pour l'utilisateur : il faut décider.
- *Après la correction, que ferait-on ?* Refaire l'APK, puis une nouvelle analyse MobSF pour
  vérifier que l'alerte a disparu, en gardant cette première analyse comme référence.

---

## Diapositive 8 : Résultat n° 3, permission de localisation

**Ce que dit la diapo** : les 2 permissions de localisation marquées « dangerous » par MobSF,
les 4 questions, et les points positifs.

**À dire à l'oral** :
> « MobSF signale 2 permissions "dangereuses" : la position précise (GPS) et la position
> approximative. "Dangereuse" ne veut pas dire malveillante : c'est la catégorie Android des
> permissions qui touchent à la vie privée, que l'utilisateur doit accepter lui-même. »
>
> « Wasalni en a besoin pour le bouton "Ma position", qui trouve les arrêts proches. La
> permission est demandée seulement quand on appuie sur le bouton. La position reste sur le
> téléphone et n'est envoyée à aucun serveur. On peut aussi utiliser l'application sans elle.
> Nous proposons donc de la garder. »
>
> « Points positifs : aucun traqueur, Internet uniquement en HTTPS, et aucun mot de passe ni clé
> secrète dans l'APK. »

**Termes** :
- **Permission** : autorisation qu'une application demande pour accéder à quelque chose
  (position, caméra…).
- **HTTPS** : connexion Internet chiffrée (le cadenas dans le navigateur).
- **Clé secrète / mot de passe dans l'APK** : une erreur fréquente, quand un développeur laisse
  un mot de passe dans le code. MobSF n'en a trouvé aucun.

**Questions possibles** :
- *Pourquoi demander la position précise et pas seulement l'approximative ?* La position
  approximative peut être fausse d'environ un kilomètre, alors que les arrêts sont à quelques
  centaines de mètres les uns des autres. Depuis Android 12, l'utilisateur peut de toute façon
  choisir de ne donner que la position approximative.
- *Comment savez-vous que la position n'est pas envoyée ?* Le seul serveur contacté par
  l'application est celui des images de la carte (OpenStreetMap). Nous l'avons vérifié dans le
  code et dans la liste des adresses trouvées par MobSF. Le serveur de la carte voit quelle zone
  est affichée, mais pas la position GPS.

---

## Diapositive 9 : Les faux positifs

**Ce que dit la diapo** : pourquoi MobSF donne de fausses alertes, et le tableau des 5 alertes
avec ce qu'elles sont vraiment.

**À dire à l'oral** :
> « Un APK ne contient pas seulement notre code, mais aussi beaucoup de bibliothèques de Google
> et de Flutter. MobSF analyse tout avec des règles générales, donc certaines alertes visent du
> code qui n'est pas le nôtre, ou qui est sans danger. Par exemple :
> - le générateur aléatoire "non sûr" sert seulement à choisir un délai de 5 à 6 secondes dans
>   une bibliothèque Android, rien à voir avec un mot de passe ;
> - la "lecture des SMS" est impossible, car Wasalni ne demande aucune permission SMS. »

**Termes** :
- **Générateur aléatoire non sûr** : une fonction qui produit des nombres « au hasard » mais
  prévisibles. C'est un problème seulement si on s'en sert pour la sécurité (mots de passe,
  chiffrement). Ici, ce n'est pas le cas.
- **Presse-papiers** : l'endroit où va un texte copié (copier-coller).
- **DexGuard** : un outil payant de protection du code. Nous ne l'utilisons pas.
- **R8** : outil gratuit de Google qui réduit et renomme le code à la compilation. Il rend le
  code ressemblant à du DexGuard, d'où la fausse alerte.
- **Composant exporté** : une partie de l'application que d'autres applications peuvent
  appeler. Ici, il est protégé par une permission que seul le système peut avoir.

**Questions possibles** :
- *Comment avez-vous prouvé que c'est un faux positif ?* MobSF montre le code concerné quand
  on clique sur l'alerte. Nous l'avons lu : par exemple, le code « aléatoire » appartient à une
  bibliothèque Android (ProfileInstaller) et calcule un délai.
- *Pourquoi ne pas supprimer ces alertes ?* Ce sont des fausses alertes, il n'y a rien à
  corriger. On les garde dans le rapport pour rester transparent, et on explique pourquoi elles
  ne s'appliquent pas.

---

## Diapositive 10 : Recommandations (non appliquées)

**Ce que dit la diapo** : le tableau des propositions, avec pour chacune la raison,
l'inconvénient et le statut.

**À dire à l'oral** :
> « Nous proposons trois choses :
> 1. interdire la sauvegarde des données, pour protéger les favoris ;
> 2. décider de la version minimale d'Android ;
> 3. mettre à jour régulièrement Flutter et les bibliothèques.
>
> Pour les fausses alertes, il n'y a rien à faire. Important : l'application analysée n'a pas
> été modifiée. Si on applique une correction, il faudra refaire l'APK et une nouvelle analyse
> MobSF pour comparer. »

**Questions possibles** :
- *Pourquoi ne pas avoir tout corrigé directement ?* Pour garder une analyse de référence
  honnête : le rapport correspond exactement à l'APK livré. Chaque correction a aussi un
  inconvénient pour l'utilisateur, donc c'est une décision.
- *Combien de temps prendrait la correction ?* La modification `allowBackup` est une seule ligne
  dans le manifeste. Ensuite, il faut reconstruire l'APK, le tester et refaire l'analyse.
- *Pourquoi mettre à jour les bibliothèques ?* Les failles sont souvent corrigées dans les
  nouvelles versions. C'est la solution au résultat « potentiel ».

---

## Diapositive 11 : Ce qu'il faut retenir

**Ce que dit la diapo** : la conclusion, les limites de l'analyse et les références.

**À dire à l'oral** :
> « En conclusion : score 74/100, et MobSF ne signale aucune faille grave dans notre propre
> code. Il reste deux réglages à décider : la sauvegarde des données et la version minimale
> d'Android. Wasalni a peu de données à protéger, car il n'y a ni serveur ni compte. »
>
> « Cette analyse a des limites. Elle est statique : l'application n'a pas été lancée pendant le
> test. MobSF lit mal le code Dart, le langage de Flutter, donc nous l'avons relu nous-mêmes. Et
> le score est un indicateur, pas une garantie. Merci, je suis prêt pour vos questions. »

**Termes** :
- **Dart / Flutter** : Flutter est l'outil de Google avec lequel Wasalni est construit ; Dart
  est son langage de programmation.
- **OWASP MASVS** : une liste de référence des exigences de sécurité pour les applications
  mobiles.

**Questions possibles** :
- *Votre application est-elle sécurisée ?* Aucune analyse ne peut garantir une sécurité totale.
  Pour cette analyse statique, aucun problème grave n'a été trouvé dans notre code, et le risque
  reste limité car l'application stocke très peu de données.
- *Que feriez-vous avec plus de temps ?* Appliquer `allowBackup="false"` et refaire l'analyse,
  faire une analyse dynamique (lancer l'application et observer son trafic réseau), et suivre
  les mises à jour des bibliothèques.

---

## Questions générales possibles

- **Où est le rapport original de MobSF ?** Dans `deliverables/mobsf_report/` : le rapport JSON
  complet, le PDF produit par MobSF et la fiche de score. Ils n'ont pas été modifiés.
- **Avez-vous modifié l'application pour avoir un meilleur score ?** Non. L'APK analysé est
  exactement la version 1.1.0 livrée (même empreinte SHA-256).
- **Qui a écrit le code signalé par MobSF ?** Les alertes de code concernent des bibliothèques
  (Google, Flutter), pas le code de Wasalni.
- **Où sont les détails techniques ?** Dans `deliverables/Analyse_technique_MobSF.md`, qui détaille
  les 12 résultats.

## Conseils pour l'oral

- Si tu ne connais pas la réponse, dis-le honnêtement, puis dis comment tu vérifierais.
  Par exemple : « je ne suis pas sûr, mais je vérifierais dans le rapport complet de MobSF ».
- Ne dis jamais que l'application est « 100 % sécurisée », ni que les corrections sont faites.
- Montre la capture MobSF à chaque résultat : c'est la preuve que tu n'inventes rien.
