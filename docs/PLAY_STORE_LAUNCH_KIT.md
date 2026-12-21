# Marble Race: Lost Tracks — kit de lancement Google Play

État au **21 décembre 2026** — candidat QA `1.218.0-rc` (versionCode 232).

Ce document rassemble ce qui est **prêt dans le code** et ce qui reste
**obligatoirement à faire par l'éditeur** avant une publication Play. Il ne
remplace pas les guides détaillés : voir
[PLAY_STORE_V1_FR.md](PLAY_STORE_V1_FR.md) pour la procédure technique,
[PLAY_STORE_LISTING_FR_EN.md](PLAY_STORE_LISTING_FR_EN.md) pour les textes de
fiche (corrigés à 30 billes et complétés avec le Défi du jour) et
[PLAY_STORE_FINAL_CHECKLIST_FR.md](PLAY_STORE_FINAL_CHECKLIST_FR.md) pour
l'état de validation et la liste finale des actions éditeur.

## 1. Ce qui est livré dans le dépôt

| Élément | Fichier | Statut |
| --- | --- | --- |
| Mode **Défi du jour** (circuit, tracé et bonus imposés par la date, série locale, partage presse-papiers) | `scripts/daily_dash.gd`, `scripts/career.gd`, `scripts/game.gd`, `scripts/hud.gd` | Prêt, testé (`tests/daily_dash.gd`, ajouté à `verify.yml`) |
| Refonte du menu principal (titre, cartes de circuit par biome, jetons de statistiques, carte Défi du jour, conseil contextuel) | `scripts/hud.gd` | Prêt |
| Bouton **SHARE RESULT** sur l'écran de résultats + résumé quotidien | `scripts/hud.gd` | Prêt |
| Vignette d'objectif + étalonnage colorimétrique léger | `scripts/game.gd` | Prêt, sans nouveau pass de post-traitement |
| Textes de fiche Play FR/EN corrigés (30 billes, Défi du jour) | `docs/PLAY_STORE_LISTING_FR_EN.md` | Prêt |
| Captures de référence rendues depuis le jeu | `docs/store/` | Voir section 3 |
| Icône 512×512 | `assets/textures/icon.png` (+ rendu alternatif `docs/store/icon-hero-512.png`) | Candidat à choisir |
| Bannière 1024×500 | `docs/store/feature_graphic_1024x500.png` | Générée à partir du rendu réel |

Aucun achat ni publicité n'est requis pour jouer. Les skins temporaires
restent 100 % cosmétiques et les probabilités affichées restent « 10 % par
skin ».

## 2. Défi du jour — fonctionnement et garde-fous

- **Déterminisme** : la date civile (jour depuis le 01/01/1970, calcul
  arithmétique sans fuseau) est hachée pour choisir parmi 3 circuits, 3 tracés
  et 6 bonus. Tout le monde reçoit donc le même défi le même jour, hors ligne,
  sans compte ni serveur.
- **Progression isolée** : un Défi du jour ne modifie jamais courses
  terminées, meilleurs temps, étoiles, déblocages, maîtrise, médailles, ligue,
  secteurs, fantômes ni le compteur de départs. Il n'écrit que le record
  quotidien (`[daily]` dans la sauvegarde carrière) et la série.
- **Série** : premier finish du jour = série +1 si la veille a été jouée,
  sinon série remise à 1 ; un jour manqué l'éteint ; une horloge remise en
  arrière ne réduit ni n'augmente la série. Les essais suivants du même jour
  peuvent seulement améliorer le temps ; un échec ne casse pas la série.
- **Circuit verrouillé** : le défi peut porter sur un circuit encore verrouillé
  en solo ; c'est un aperçu qui ne débloque rien et le retour au menu restaure
  le circuit du joueur.
- **Partage** : le bouton `SHARE RESULT` copie un texte court et sans divulgation
  (« MARBLE RACE: LOST TRACKS - DAILY DASH … / circuit · tracé · bonus /
  temps · rang / série / Can you beat my time? ») dans le presse-papiers
  système. Aucune donnée n'est envoyée sur le réseau.
- **Sauvegardes** : les anciennes sauvegardes sans section `[daily]` se chargent
  avec des valeurs nulles ; le format de transfert de carrière reste compatible.

## 3. Assets Play Store

Les captures sont rendues par le jeu lui-même avec le moteur Godot 4.5.1
(rendu logiciel Mesa pour la préparation ; ce ne sont pas des captures d'un
téléphone réel). Elles servent de référence visuelle et de base de fiche ;
remplacer par des captures d'écran d'un appareil Android réel dès qu'il est
disponible. Les captures 1920×1080, la bannière, l'icône héros, le splash et
le jeu d'écrans ont été régénérés le 21 décembre 2026 depuis les captures
1280×720 du candidat `1.215.0-rc` (éclairage lumen/patine, menu à 8 options).

| Fichier | Usage |
| --- | --- |
| `docs/store/feature_graphic_1024x500.png` | Bannière Play (obligatoire) |
| `docs/store/icon-512.png` | Icône Play (obligatoire). L'icône vectorielle existante (bille orange/turquoise, contraste fort à 64 px) reste recommandée. `icon-hero-512.png` = alternative rendue en 3D depuis le shader de verre du jeu |
| `assets/textures/boot_splash.png` | Écran de démarrage Godot configuré dans `project.godot` (remplace le splash Godot par défaut) |
| `docs/store/phone/01_menu.png` | Menu principal, état de milieu de partie |
| `docs/store/phone/02_woodworks.png` | Course Woodworks |
| `docs/store/phone/03_switchback.png` | Course Switchback (glace) |
| `docs/store/phone/04_gauntlet.png` | Course Gauntlet (forge) |
| `docs/store/phone/05_briefing.png` | Briefing + choix du bonus + carte réelle |
| `docs/store/phone/06_results.png` | Résultats et partage |

Règles Play : PNG/JPG sans bordure transparente, pas de texte non vérifié, pas
de fausse récompense. Les captures 16:9 (1280×720 minimum) sont acceptées.

## 4. Actions éditeur obligatoires avant publication

1. **Signature et AAB** : renseigner les secrets GitHub
   (`MARBLE_ANDROID_KEYSTORE_BASE64`, `MARBLE_ANDROID_KEY_ALIAS`,
   `MARBLE_ANDROID_KEY_PASSWORD`, `MARBLE_ANDROID_SIGNING_SHA256`) puis lancer
   le workflow **Build signed Google Play internal AAB** et tester la piste
   interne. Utiliser la même clé d'upload que la fiche existante.
2. **SDK natifs** : dépendances Gradle AdMob (Poing Studios) et
   GodotGooglePlayBilling, consentement UMP avant toute publicité. Renseigner
   `rewarded_unit_id` (vidéo skin 4 h) et, si souhaité, `interstitial_unit_id`
   (pause publicitaire cadencée entre courses solo terminées) dans
   `monetization_config.cfg` ; sans ID, le placement correspondant reste inactif.
3. **Produit Play** : `random_skin_6h`, produit ponctuel consommable, prix cible
   2 € en France ; vérifier le prix local affiché.
4. **Backend de vérification** : héberger `billing_service/` (HTTPS, volume
   SQLite persistant) et renseigner `MARBLE_PLAY_VERIFY_URL`.
5. **Play Console** : fiche FR + EN (documents ci-dessus), icône 512, bannière
   1024×500, au moins 2 captures, classification IARC, publicité déclarée,
   Data Safety, politique de confidentialité HTTPS publique, e-mail d'assistance.
6. **Tests réels** : performance, chaleur et ressenti tactile sur au moins un
   appareil, consentement, achat test, expiration 4 h/6 h, remboursement,
   reprise après arrière-plan. Vérifier aussi PRIVACY OPTIONS (UMP) dans la
   boutique.

## 5. Déclaration Data Safety (brouillon à confirmer en console)

- **Sans publicités ni achats activés** : aucune donnée collectée ni partagée ;
  aucune donnée de jeu envoyée ; tout est local (carrière, réglages, skins).
- **Avec AdMob activé** : Google Mobile Ads peut collecter l'identifiant
  publicitaire et des données d'usage/publicité — à déclarer comme collectées
  par un tiers. Prévoir le consentement UMP (EEE) et la mention dans la
  politique de confidentialité.
- **Achats via Google Play** : les jetons d'achat transitoires sont vérifiés
  par le backend ; ne pas déclarer de données personnelles stockées par le jeu
  au-delà du jeton haché côté serveur (à aligner avec l'hébergement réel).

## 6. Boucle virale et rétention — ce qui est en place, ce qui vient après

**En place**
- Défi du jour + série de jours : raison de revenir chaque jour et de comparer.
- Partout multi-joueurs : 30 billes, 29 rivaux, modes en ligne.
- Progression longue : maîtrise, ligue, médailles de précision, styles de bille.
- Partage de résultat par presse-papiers sur l'écran de résultats.
- Emplacement interstitiel cadencé (facultatif, inactif sans SDK ni ID) : un
  candidat toutes les 3 courses solo terminées, au moins 3 min d'écart, 5 par
  session maximum, jamais en ligne, jamais après un abandon ni un simple retour
  au menu ; consentement UMP obligatoire, compteurs non persistés.

**Prochaines étapes (hors de ce dépôt, nécessitent un backend ou un store)**
1. **Classement quotidien mondial** : le serveur existant (`server/`) peut
   stocker le meilleur temps du jour par joueur ; le jeu n'envoie qu'un
   résultat validé côté autorité.
2. **Notifications locales** « Ta série de X jours t'attend » (Android 13+ :
   permission `POST_NOTIFICATIONS`).
3. **Défi entre amis** : lien profond (App Link) qui ouvre le même défi par date.
4. **Vidéo de partie automatique** : partage d'écran/clip de 10 s à la fin.
5. **Événements saisonniers** : semaine à thème (nouveau skin temporaire ou
   tracé remixé).

## 7. KPI à suivre dès la première semaine

- Taux de démarrage du Défi du jour et longueur moyenne de série.
- Rétention J1 / J7 (objectif premier lancement : J1 ≥ 35 %, J7 ≥ 15 %).
- Taux de clic sur `SHARE RESULT` par course terminée.
- Crash-free users > 99,5 % ; FPS p95 par qualité sur les appareils testés.

## 8. Script vidéo 20 s (Shorts / TikTok / Play)

| Temps | Image | Texte / son |
| --- | --- | --- |
| 0–2 s | Gros plan bille lancée dans les escaliers de bois | « 30 billes. Une seule arrive première. » |
| 2–6 s | Vue poursuite, paquet compact qui rebondit | « Chaque choc est réel. » |
| 6–10 s | Bascule sur le pont surélevé | « Prends le raccourci… ou reste sur le tracé. » |
| 10–14 s | Descente dans la glace / passage Forge | « Trois mondes. Neuf tracés. » |
| 14–18 s | Écran de résultat du Défi du jour + partage | « Le même défi pour tout le monde, chaque jour. » |
| 18–20 s | Logo + icône sur fond de course | « Marble Race: Lost Tracks — disponible sur Google Play. » |

Ne pas montrer de fonctionnalité non disponible dans la build publiée
(pas de classement mondial ni de vidéo partagée tant qu'ils ne sont pas livrés).
