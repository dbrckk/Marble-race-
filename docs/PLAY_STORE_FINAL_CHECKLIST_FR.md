# Marble Race: Lost Tracks — checklist finale de mise en ligne Play Store

État au **21 décembre 2026** — candidat QA `1.216.0-rc` (versionCode 230),
préréglage Play `Android Play` : **1.0.0 (code 230)**, paquet
`com.dbrckk.marble_race`, AAB ARM64.

> **Statut : prêt dans le dépôt, pas encore publié.** La publication exige
> encore la clé de signature, les identifiants AdMob réels, le backend de
> vérification des achats, la politique de confidentialité publique et les
> tests sur appareil réel. Ne pas soumettre tant que la section 5 n'est pas
> entièrement cochée.

## 1. Identité de la fiche

| Champ Play Console | Valeur à saisir |
| --- | --- |
| Nom de l'application | `Marble Race: Lost Tracks` |
| Nom du paquet | `com.dbrckk.marble_race` |
| Version Play | `1.0.0` — versionCode `230` |
| Type d'artefact | Android App Bundle (`.aab`), ARM64 uniquement |
| Modèle économique | Gratuit, achats intégrés facultatifs, publicité récompensée facultative |
| Catégorie | Jeux > Course (à confirmer dans la console) |
| Langues de la fiche | Français (par défaut) + anglais |
| Public visé | Pas destiné spécifiquement aux enfants (à confirmer via le questionnaire) |

## 2. Assets prêts dans le dépôt

Tous les visuels ci-dessous ont été régénérés le 21 décembre 2026 depuis des
rendus Godot 4.5.1 réels du candidat `1.215.0-rc` (rendu logiciel Mesa, pas un
téléphone physique). Les remplacer par des captures d'un appareil Android réel
est recommandé avant la mise en production, sans être bloquant pour la piste
interne.

| Asset Play Console | Fichier | Dimensions / format |
| --- | --- | --- |
| Icône | `docs/store/icon-512.png` | 512×512 PNG RGB, sans transparence |
| Bannière | `docs/store/feature_graphic_1024x500.png` | 1024×500 PNG RGB |
| Capture 01 — menu | `docs/store/phone/01_menu.png` | 1920×1080 PNG RGB |
| Capture 02 — Woodworks | `docs/store/phone/02_woodworks.png` | 1920×1080 PNG RGB |
| Capture 03 — Switchback | `docs/store/phone/03_switchback.png` | 1920×1080 PNG RGB |
| Capture 04 — Gauntlet | `docs/store/phone/04_gauntlet.png` | 1920×1080 PNG RGB |
| Capture 05 — briefing/perks | `docs/store/phone/05_briefing.png` | 1920×1080 PNG RGB |
| Capture 06 — résultats | `docs/store/phone/06_results.png` | 1920×1080 PNG RGB |
| Icône alternative | `docs/store/icon-hero-512.png` | 512×512 PNG RGB, optionnelle |
| Splash intégré | `assets/textures/boot_splash.png` et `docs/store/boot_splash.png` | 1024×512 PNG RGB |

Textes de fiche prêts (nom, description courte ≤ 80 caractères, description
complète FR/EN, mentions 10 % et 4 h/6 h) :
[PLAY_STORE_LISTING_FR_EN.md](PLAY_STORE_LISTING_FR_EN.md).

La vidéo de gameplay `marble-race-gameplay-woodworks-1.207.0-rc-compact.mp4`
(existante hors dépôt, `/opt/data/exports/`) peut servir de référence interne ;
ne pas la présenter comme une vidéo de la build 1.0.0 sans la réenregistrer.

## 3. Ce qui est validé dans le dépôt

| Élément | Preuve / commande |
| --- | --- |
| Suite QA headless | `ci_run2.py` — 107 tests (dont `escape_navigation`, `audio_volume`, `back_navigation`, `hud_focus`, `biome_guide`, `daily_dash`, `freemium_skins`) ; dernier résultat local/CI à reporter dans le compte rendu |
| CI principale | `.github/workflows/verify.yml` verte sur le commit de ce lot |
| Compatibilité SDK natifs | `.github/workflows/play-native-sdk-check.yml` — archive AdMob v5.1.0 + Billing 3.3.0 vérifiées SHA-256, compilation AAB avec clé jetable (non publiable) |
| Service d'achats | `python3 -m unittest discover -s billing_service -p 'test_*.py'` — 8/8 PASS |
| Configuration Play | `(cd ci && python3 -m unittest test_configure_play_store)` — 3/3 PASS |
| Préflight release | `bash ci/play_release_preflight.sh` — bloque volontairement tant que les SDK/secrets/IDs réels manquent (plugins installés par la CI, pas dans l'arbre public) |
| Preset Play | `export_presets.cfg` : `Android Play`, `use_gradle_build=true`, `export_format=1`, `arm64-v8a`, version `1.0.0`, code `229` |
| Version dans les infos de release | `ci/build_play_release.sh` lit désormais le nom/code du preset Play (au lieu de « code 100 » codé en dur) |
| Aucun secret dans le dépôt | `monetization_config.cfg` contient des IDs vides ; les secrets restent dans GitHub/hébergeur |

### Préflight local attendu

```bash
cd /opt/data/projects/marble-race
bash ci/play_release_preflight.sh
# Sortie attendue dans un clone public sans addons :
# PLAY_PREFLIGHT_BLOCKED: Poing Studios AdMob Godot addon is missing
```

C'est normal : les plugins natifs sont installés uniquement dans le workspace
CI par `ci/install_play_dependencies.sh`. La compilation AAB réelle se fait
via le workflow GitHub `Build signed Google Play internal AAB`, après avoir
renseigné les secrets et variables ci-dessous.

## 4. Checklist Play Console (à cocher dans l'ordre)

1. **Créer l'application** : nom `Marble Race: Lost Tracks`, langue par défaut
   français, application gratuite, déclarations initiales (publicités,
   achats intégrés).
2. **Fiche principale** : coller les textes de `PLAY_STORE_LISTING_FR_EN.md`
   (FR + EN), envoyer l'icône 512, la bannière 1024×500 et les six captures
   `docs/store/phone/*.png` ; ajouter la vidéo si une capture réelle est prête.
3. **Politique de confidentialité** : publier une page HTTPS stable à partir
   de `PRIVACY_POLICY_DRAFT_FR.md` après avoir renseigné l'identité légale,
   l'e-mail de contact et le détail des SDK réellement activés ; coller l'URL
   dans la fiche. Ne pas soumettre le brouillon tel quel.
4. **Classification du contenu (IARC)** : répondre au questionnaire (jeu de
   course de billes, pas de violence réaliste, publicité/achats facultatifs,
   contenus générés par les joueurs : non). Récupérer l'identifiant PEGI/IARC.
5. **Public cible et sécurité des familles** : confirmer l'âge cible ; ne pas
   cocher « destiné aux enfants » sans adapter publicité et conception.
6. **Déclaration « Sécurité des données »** : utiliser la matrice de la
   section 5 ci-dessous, strictement cohérente avec le binaire de production.
   Déclarer l'identifiant publicitaire si AdMob est activé, et les données
   d'achat/hash transmises au backend si le service de vérification est actif.
7. **Publicités** : cocher « contient des publicités » (vidéo récompensée
   facultative) et renseigner l'ID application AdMob réel dans le workflow ;
   ne jamais publier les IDs de test Google. L'entrée **PRIVACY OPTIONS** de la
   boutique de skins permet de modifier les choix de consentement UMP ;
   vérifier qu'elle apparaît quand UMP l'exige et qu'un refus désactive les
   vidéos.
8. **Produits intégrés** : créer `random_skin_6h` comme produit ponctuel
   consommable, prix de base cible 2,00 € en France, vérifier le prix local
   affiché et la mention « 10 % par skin » avant paiement.
9. **Signature** : utiliser la clé d'upload permanente de l'éditeur (même
   empreinte SHA-256 pour toutes les releases) ; renseigner les secrets et la
   variable d'empreinte dans GitHub ; ne jamais committer le keystore.
10. **Piste de test interne** : récupérer l'AAB du workflow
    `Build signed Google Play internal AAB` (artefact non publié
    automatiquement), l'uploader sur la piste interne, ajouter les testeurs.
    Pour un compte développeur personnel récent, vérifier aussi l'obligation de
    test fermé (nombre de testeurs et durée) dans la console.
11. **Tests réels obligatoires avant production** : installer depuis Play,
    accepter/refuser le consentement UMP, regarder une vidéo récompensée
    complète et interrompue, acheter en mode test, couper le réseau, relancer
    l'app, vérifier les expirations 4 h/6 h, le remboursement, la reprise
    après arrière-plan, le bouton Retour Android, la rotation, la chaleur et
    la fluidité sur au moins un téléphone.
12. **Déploiement** : déployer en production par étapes (ou 100 % après tests
    internes). Ne jamais publier automatiquement depuis le dépôt : l'AAB est
    un artefact à téléverser manuellement.

## 5. Matrice « Sécurité des données » (à confirmer en console)

| Situation | Données déclarées | Remarques |
| --- | --- | --- |
| Build sans SDK natifs (debug / QA) | Aucune collecte ; sauvegarde locale uniquement | Carrière, réglages, préférences, skin local restent sur l'appareil |
| Production avec AdMob récompensé | Identifiant publicitaire et données d'usage/publicité techniques collectées par Google Mobile Ads | Consentement UMP EEE avant chargement ; choix modifiables via PRIVACY OPTIONS ; lien politique Google |
| Production avec achat `random_skin_6h` | Jeton d'achat et identifiant de paquet envoyés au service de vérification sur HTTPS ; jeton haché côté serveur | Backend isolé, accès restreint, durée de conservation documentée |
| Multijoueur en ligne | Adresse IP et identifiants techniques de session côté hébergeur | Sécurité et fiabilité de la connexion ; ne pas demander de compte |

À aligner avec l'hébergement réel et la politique de confidentialité publiée
avant de cocher « Prêt pour examen ».

## 6. Variables et secrets GitHub à renseigner

Variables (Settings → Secrets and variables → Actions → Variables) :

- `MARBLE_ADMOB_APP_ID` — ID application AdMob réel (`ca-app-pub-…~…`).
- `MARBLE_ADMOB_REWARDED_UNIT_ID` — unité récompensée réelle (`ca-app-pub-…/…`).
- `MARBLE_PLAY_VERIFY_URL` — URL HTTPS du service de vérification, terminée
  par `/verify`.
- `MARBLE_ANDROID_SIGNING_SHA256` — empreinte SHA-256 publique de la clé
  d'upload.

Secrets (Settings → Secrets and variables → Actions → Secrets) :

- `MARBLE_ANDROID_KEYSTORE_BASE64` — keystore d'upload encodé base64.
- `MARBLE_ANDROID_KEY_ALIAS` — alias de la clé.
- `MARBLE_ANDROID_KEY_PASSWORD` — mot de passe de la clé.

Secrets du backend `billing_service` (chez l'hébergeur, jamais dans GitHub) :
`GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`, `MARBLE_DB_PATH`, `PORT`.

## 7. Blocages externes restants (hors dépôt)

- [ ] Identité légale, e-mail de contact et URL HTTPS de la politique de
      confidentialité.
- [ ] Clé d'upload Play permanente + secrets GitHub renseignés.
- [ ] Compte AdMob réel, unité récompensée et flux de consentement UMP.
- [ ] Produit `random_skin_6h` créé dans Play Console avec compte de test.
- [ ] Backend `billing_service` déployé en HTTPS avec volume SQLite persistant
      et compte de service Google Play Developer API.
- [ ] Déclaration Data Safety, classification IARC/PEGI, public cible et pays
      validés dans la console.
- [ ] Installation et parcours complet sur appareil Android réel (voir
      section 4, étape 11).
- [ ] Remplacer, si possible, les captures de rendu logiciel par des captures
      d'appareil réel avant la production.

## 8. Commandes utiles

```bash
# Tests QA locaux (isoler XDG_DATA_HOME ; toujours définir MARBLE_ROOT)
cd /opt/data/projects/marble-race
XDG_DATA_HOME=$(mktemp -d) MARBLE_ROOT=/opt/data/projects/marble-race \
  python3 /opt/data/tools/ci_run2.py --jobs 2

# Tests du service d'achats et de la configuration Play
python3 -m unittest discover -s billing_service -p 'test_*.py'
(cd ci && python3 -m unittest test_configure_play_store)

# Préflight (bloque sans SDK/secrets réels — attendu dans un clone public)
bash ci/play_release_preflight.sh

# Workflow AAB signé (à déclencher dans GitHub Actions après secrets réels)
# Actions → Build signed Google Play internal AAB → Run workflow
```

**Ne pas publier avant que les points 4, 5 et 7 soient validés sur un appareil
réel et que la console affiche « Prêt pour examen ».**
