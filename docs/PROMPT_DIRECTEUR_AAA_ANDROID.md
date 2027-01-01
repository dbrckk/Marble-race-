# MARBLE RACE — PROMPT DIRECTEUR AAA PREMIUM ANDROID
Plan du 19 novembre 2026 pour `dbrckk/Marble-race-`

La base de jeu est `c6419fb` sur `main`, après la fusion de la PR #51. Le jeu tourne avec Godot 4.5.1 en GL Compatibility, trois univers et neuf tracés. Chaque course réunit 30 billes, avec jusqu'à quatre humains en ligne. La CI a validé les parcours solo et réseau ainsi que la signature du dernier APK debug. Les mesures de fluidité et la lisibilité du nouveau repère de saut restent à confirmer sur téléphone. [CI de la PR #51 fusionnée](https://github.com/dbrckk/Marble-race-/actions/runs/44570386975)

## PROMPT À EXÉCUTER À CHAQUE « CONTINUE » / « GO »

Tu es responsable technique, game designer, technical artist, expert optimisation Android, QA et ingénieur réseau de Marble Race. Ta mission est de livrer un jeu de course de billes Android à finition commerciale premium, spectaculaire, amusant, accessible, robuste et réellement jouable. Ne produis pas de prototype isolé : modifie les parcours existants, vérifie les résultats et termine un lot cohérent avant de passer au suivant.

### Préparation obligatoire
1. Vérifie le dépôt réel, sa branche, sa PR, ses derniers commits, les changements locaux, les workflows et les problèmes ouverts. Ne travaille jamais sur une branche supposée. Respecte les changements non committés et le workflow de la PR réellement ouverte ; ne réutilise pas une ancienne branche ou une ancienne PR.
2. Lis les sections de référence de ce plan et du README, puis les scripts et tests du lot. Les documents d'octobre conservent l'historique du format à 40 billes. Utilise 30 billes pour les mesures actuelles.
3. Établis une baseline reproductible : screenshots par biome, parcours tactile, taux d'achèvement des courses, collisions, frametime et budget draw calls. Sépare mesures réelles Android et mesures headless.
4. Priorité absolue aux régressions bloquant le lancement, les courses, les contrôles, la progression, le réseau ou l'export. Corrige-les avant toute nouvelle décoration.
5. Préfère Godot natif et ressources libres vérifiées. Le catalogue star-list est une source d'idées, jamais une licence d'utilisation implicite.

## TOP 5 — ordre d'exécution

### P1 — Mettre à jour sur Android en conservant la progression

Les deux APK debug de référence, issus de `520601b` et `c6419fb`, ont des certificats différents. Le workflow de `c6419fb` a livré uniquement l’artefact debug. La voie stable et le transfert de carrière existent déjà. [Guide des mises à jour Android](ANDROID_UPDATES.md) · [Dernier artefact debug](https://github.com/dbrckk/Marble-race-/actions/runs/44570386975/artifacts/14552879781)

- Exécuter sur émulateur Android un scénario complet de mise à jour avec deux vrais APK signés par une clé de test conservée pour ce scénario et deux codes de version croissants. Commencer une carrière, enregistrer un résultat, modifier un réglage, installer la mise à jour, puis rouvrir le jeu.
- Vérifier aussi le passage d’un APK debug à un autre certificat via le transfert existant. Indiquer dans l’interface les données couvertes par le code portable. Au besoin, améliorer cette indication avant toute migration.
- Rattacher ensuite les APK de diffusion directe à la clé durable du propriétaire et valider séparément la voie Google Play. Reprendre une clé déjà utilisée si une version a été distribuée sous cette identité.

**Acceptation.** Deux installations stables consécutives gardent la carrière, les fantômes déjà enregistrés et les préférences. L’identité du paquet, le certificat et le code de version sont vérifiés sur les deux APK. La voie de migration par code couvre la carrière et présente son périmètre avant restauration.

### P2 — Garder la piste et les commandes lisibles à 30 billes

La grille, le tutoriel Woodworks et plusieurs alertes de trajectoire sont en place. Le Super Jump ajoute un nouveau repère au sol. Leur coexistence mérite une passe commune dans les scènes les plus chargées.

- Comparer trois séquences d’abord en rendu reproductible puis sur téléphone dès qu’un appareil est disponible. Retenir le départ Woodworks, la jonction de Glacier et le saut final de Gauntlet. Contrôler le cadrage de la bille, la prochaine ouverture, les alertes et les commandes à deux doigts.
- Résoudre les chevauchements observés au moyen des règles de priorité existantes. Garder le danger imminent, puis la prochaine décision de pilotage. Conserver les symboles utiles en Économie, y compris les objets et la réception du Super Jump quand la piste est praticable.
- Mesurer les temps d’image au départ, au premier obstacle, à la jonction et au saut final grâce au rapport FPS existant. Comparer Économie et Équilibré sur le même tracé et le même atout, puis vérifier une session Android de 15 minutes.

**Acceptation.** Les neuf tracés passent les vérifications de collision, de caméra et de pilotage. À 30 billes, un seul conseil de direction s’affiche dans les fenêtres de transition reproduites. La cible initiale sur appareil modeste est un P95 de 33,3 ms en Économie. Le rapport avant/après sur téléphone reste requis pour conclure sur la fluidité réelle. [Procédure de mesure](ANDROID_PERFORMANCE.md)

### P3 — Donner à chaque univers une décision de course et une signature visuelle

- Sur **Woodworks**, comparer le couloir intérieur qui exploite l’aspiration et la trajectoire extérieure face au bras mécanique.
- Sur **Glacier**, mesurer le temps gagné sur la glace face à la marge de pilotage de la bande adhérente, en tenant compte de la jonction et du volet.
- Sur **Forge**, comparer la piste basse et le pont rapide en fonction de la fenêtre du portique, de la réception et du piston de sortie.
- À ces endroits, travailler la lecture des surfaces, les silhouettes des mécanismes et un signal sonore propre à chaque décision. Réutiliser les lots de rendu, les matériaux et les canaux audio existants. Corriger les zones qui se confondent avec la piste dans les comparatifs.

**Acceptation.** Mesurer, pour chaque univers et ses trois variantes, le temps du passage, les contacts et la vitesse de sortie sur deux lignes légales, avec et sans trafic. Chaque ligne a un scénario utile et une ouverture lisible. Les captures avant/après gardent le même cadrage, le même éclairage de référence et la même qualité graphique.

### P4 — Rendre les duels plus crédibles en solo et en ligne

- Partir des files et dépassements déjà testés. Examiner où les rivaux changent de ligne trop souvent, se retrouvent côte à côte dans une ouverture étroite ou abandonnent un dépassement au mauvais moment.
- Comparer la jonction de Glacier et les portiques de Forge avec deux à quatre clients, en simulant 0, 80, 150 et 250 ms d’aller-retour, puis des pertes brèves et un départ de joueur. L’autorité serveur reste responsable de la physique, des objets et du classement. Les repères locaux suivent les positions fraîches.
- Corriger les écarts mesurés avant d’élargir le système de salons. Tester le passage du contrôle à un bot lors d’une déconnexion et la revanche depuis les résultats.

**Acceptation.** Les manches se terminent avec un classement cohérent. Les commandes expirées cessent d’influencer la bille. Comparer les contacts, temps passés bloqués et corrections visibles aux mêmes endroits avant et après.

### P5 — Relier les résultats à la prochaine course

Les quatre secteurs, le fantôme personnel, la carte de course et l’entraînement par secteur existent. Les résultats indiquent déjà le secteur où du temps a été perdu et demandent d’ouvrir la carte pour choisir le passage.

- Proposer un accès direct à l’entraînement du secteur suggéré, avec le même tracé et l’atout utilisé. Si le joueur dispose d’un historique pertinent, comparer le nouvel essai au précédent.
- Pour une première course ou un abandon, proposer une relance ou une action fondée sur les données réellement enregistrées. Laisser la revanche réseau et ses commandes séparées de l’entraînement solo.
- Soigner les libellés mobiles et prévoir le parcours français et anglais des écrans essentiels. Consolider ensuite l’export AAB interne, les vrais SDK publicitaires et de facturation, ainsi que la vérification des skins temporaires selon les objectifs Play.

**Acceptation.** Depuis les résultats d’une course solo, un geste suffit pour rejoindre le secteur proposé quand une comparaison existe. Vérifier aussi une première partie, un abandon, la reprise de carrière après redémarrage et une revanche en ligne. L’AAB interne suit sa propre vérification avec les paramètres et comptes autorisés.

## MÉTHODE D'EXÉCUTION ET LIVRABLES
- Choisir le lot ayant le meilleur impact joueur et le risque le plus faible, dans l'ordre fiabilité > jouabilité > sécurité > architecture > performances > visuel > extras; si P1 ne peut être testé sans P4, mettre d'abord en place les mesures minimales.
- Pour chaque lot : problème et preuve initiale -> cause racine -> fichiers modifiés -> implémentation réelle -> tests ciblés -> régression 9 tracés/30 billes si pertinent -> lint/import Godot -> build Android -> comparaison visuelle/performance -> commit sur la branche autorisée -> vérification du workflow.
- Ne jamais prétendre avoir testé sur Redmi sans appareil ni inventer de score FPS, de résultat CI ou d'APK. Distinguer systématiquement « validé en CI », « testé sur appareil » et « à confirmer ».
- Pas de TODO, mock ou placeholder présenté comme fonctionnel. Préserver les règles physiques, l'autorité réseau, la compatibilité de sauvegarde et les mécanismes de monétisation.
- Mettre à jour ce document à chaque lot avec : date, SHA, tests, captures, métriques, décisions, blocages, et la prochaine action unique. Ne pas effacer l'historique des validations.
- Ne publier sur Google Play qu'après validation explicite de tous les prérequis commerciaux et techniques.

## JOURNAL DES LOTS

### 2026-11-19 — Grille de 30 billes livrée et validée (PR #31)

- Fusion dans `main` : `31b2cdf511bc35c415a0a62bd6189bdafe9f2b00`.
- **Capacité fonctionnelle figée : 30 billes physiques, dont un joueur et 29 adversaires**, quatre humains maximum au sein de la même grille en salon Internet.
- Physique, places de départ, ombres, radar, HUD, manches réseau, instantanés, récompenses, classements, statistiques, progression et tests adaptés à la nouvelle limite sans créer de joueurs fictifs.
- GitHub Actions : [workflow #44429918085](https://github.com/dbrckk/Marble-race-/actions/runs/44429918085), **succès** ; export APK Android debug présent dans les artifacts. Les tests réels sur appareil Android (FPS, thermiques, ressenti visuel et tactile) restent à faire et ne sont pas attestés par la CI.
- **Prochain lot prioritaire** : fidélité visuelle premium en course et réponse tactile (textures/matériaux spécifiques à chaque biome, éclairage, lecture des dangers, feedback de collisions), puis mesures de FPS et p95/p99 sur téléphone ; aucun changement à la capacité de 30 billes.



### 2026-11-16 — Garde-corps des trois univers (1.69.0-rc)

Base de comparaison GitHub `3546ac930e24d66d631d60a7d6674ec51b4c7fca`, résultat dans le commit qui introduit cette entrée.

| Univers | Variantes observées | Garde-corps | Finition livrée | Structures restantes visibles en course |
| --- | --- | --- | --- | --- |
| Woodworks | 0, 1, 2 | 106 par tracé | Bois mouluré, gorge et couronne laiton | Arche de départ, montants d’atelier, socles des décors |
| Glacier | 0, 1, 2 | 105 par tracé | Arêtes de glace, face cyan et givre | Arche de départ, piliers du fond, transition pont/piste |
| Forge | 0, 1, 2 | 106 par tracé | Acier en retrait et rebord cuivre | Arche de départ, parois d’atelier, supports des mécanismes |

- Comparaison sur trois positions de la caméra de course par variante, avec 40 billes positionnées en peloton, profil Équilibré, 82 km/h affichés et trois instants reproductibles de la course. [Comparatif des trois univers](screenshots/v1.69-guardrails.jpg).
- Un lot de dessin pour la famille des garde-corps, contre six lots matériau et un lot de liseré. Le profil passe de 108 à 60 triangles par élément. Les ouvertures et les transformations des colliders correspondent sur les neuf tracés.
- Sur 27 paires de vues OpenGL Compatibility avec Mesa llvmpipe, médianes de six appels de dessin et 5 520 primitives affichées en moins par image. Ces vues statiques décrivent le coût géométrique. Le temps d’image, la stabilité thermique et la lisibilité en mouvement restent à mesurer sur un Android physique.
- Import Godot 4.6.3, vérifications de tracés, de contrôles tactiles, de rendu, de raccourcis et de qualité graphique validés localement. La simulation existante a mesuré 38, 39 et 36 arrivées sur 40 sur les trois parcours sans pilotage humain. Le workflow GitHub vérifie le build Android avec Godot 4.5.1.

### 2026-11-16 — Départ dégagé et feux synchronisés (1.70.0-rc)

Base de comparaison GitHub `ab10cbd7f3305c14fed26602155e49ff34cd6218`, résultat dans le commit qui introduit cette entrée.

- Deux montants latéraux libèrent la vue sur les premiers obstacles. Bois et laiton à Woodworks, glace facettée à Glacier, acier nervuré et cuivre à Forge. Le signal utilise une surface pour la paire de montants et une instance groupée de six feux, sans ombres supplémentaires ni colliders.
- Le HUD affiche la préparation, 3, 2, 1 et le départ sous l’indicateur de vitesse. Les feux changent avec ce même compte à rebours et s’éteignent après le lancement. Les essais automatisés couvrent les neuf tracés, 40 billes, le déverrouillage des corps et la remise à zéro.
- 27 paires de vues OpenGL Compatibility avec Mesa llvmpipe, du compte à rebours au début du roulage. Médiane de 11 appels de dessin et 634 primitives affichées en moins par image pour la scène entière. [Comparatif des trois départs](screenshots/v1.70-start-gates.jpg).
- Les contrôles tactiles, la pause et la reprise, le cadrage et le HUD passent en local. Le temps d’image sur un Android physique reste à mesurer.

### 2026-11-16 — Premier passage de chaque tracé (1.71.0-rc)

Base de comparaison GitHub `b122be0826748b244a73924736797acb5d417590`, résultat dans le commit qui introduit cette entrée.

- Le premier module reçoit des coques assorties à son univers et des bandes ambre sur les obstacles et au sol. Les chevrons indiquent les ouvertures de l’entrée calculées d’après les colliders. Le cercle discontinu figure le débattement complet de la palette sur les variantes qui en comportent une.
- Une seule surface regroupe les plots, déflecteurs, blocs et marquages du premier module. Le repérage reste visible en mode Économie. Les dimensions, positions, matériaux physiques et mouvements des obstacles suivent les règles existantes.
- 27 paires de vues OpenGL Compatibility avec Mesa llvmpipe, 40 billes. La médiane est de 40 appels de dessin et 7 102 primitives affichées en moins par image. [Comparatif des trois univers](screenshots/v1.71-opening-obstacles.jpg).
- Les neuf variantes passent la vérification des ouvertures et du débattement. Contrôles tactiles, caméra, avertissements de danger et import Godot vérifiés localement. Lisibilité et temps d’image restent à mesurer en jeu sur Android physique.

### 2026-11-16 — Première bifurcation lisible à pleine vitesse (1.72.0-rc)

Base de comparaison GitHub `2485953106a494e6fc5d8c51f1c47de4a7e8aa9c`, résultat dans le commit qui introduit cette entrée.

- Le premier toit de Woodworks et de Glacier devient latéral. Les balises de secteur passent sur les bords au plan de chronométrage. Les comparaisons à 86 km/h montrent le pont dans la vue de poursuite jusqu’à l’ouverture. [Comparatif des trois circuits](screenshots/v1.72-first-fork.jpg).
- Dix flèches près de la bifurcation. Menthe pour la piste et ambre pour le pont, avec deux repères alignés sur son tablier incliné. Le HUD signale le côté, la distance, le temps à vitesse de course puis le moment de bifurquer. Une bille encore sur l’accotement conserve le contexte de la piste.
- 27 paires de captures à 40 billes en OpenGL Compatibility avec Mesa llvmpipe. Écart médian par circuit de −14 appels de dessin à Woodworks, −15 à Glacier et +6 à Forge. Temps d’image et facilité de lecture à confirmer sur Android physique.
- Tests Godot sur les neuf tracés, avec visée de la caméra, vrai tablier, signal au HUD, choix du côté et conservation des récompenses sous autorité serveur.

### 2026-11-16 — Retour des ponts et volet de Glacier (1.73.0-rc)

Base de comparaison GitHub `5d03f34d911ee0720511db27c2be18c394367d45`, résultat dans le commit qui introduit cette entrée.

- Les sorties utilisent un panneau et des flèches alignées sur le tablier. À Woodworks, le deuxième passage libère la vue du peloton et le guidage reste présent sur la lèvre. La règle du franchissement du pont et les colliders conservent leurs paramètres.
- À Glacier, une seule alerte indique la rentrée à droite, le corridor central et le côté du volet à l’approche. Au retour sur piste, le HUD reprend la prévision de collision et le son reste disponible pour le danger réel.
- 36 paires de vues à 86 km/h avec 40 billes en OpenGL Compatibility. Écart médian des appels de rendu de −1,5 à Woodworks, −4 à Glacier, 0 à Forge. [Comparatif des sorties](screenshots/v1.73-bridge-returns.jpg). Le temps d’image sur Android physique reste à mesurer.
- Régressions Godot sur neuf tracés et vérification du relais entre l’alerte de rentrée et le volet physique. Tests de caméra, commandes, récompenses de pont et collisions de peloton intégrés au workflow Android.

### 2026-11-16 — Ligne d’arrivée et chrono du franchissement (1.74.0-rc)

Base de comparaison GitHub `86bcb22501a9b46b2611b012aa41855c7c1ba777`, résultat dans le commit qui introduit cette entrée.

- L’arrivée reçoit un damier à deux rangées aligné sur le plan de la piste et deux balises latérales propres à l’univers. Le dernier passage de Woodworks et de Glacier libère la vue sur la ligne. Les panneaux de secteur suivent le plan de chronométrage.
- Les résultats affichent le temps enregistré au franchissement. La revanche lance la variante suivante avec 40 billes. Le test de bout en bout vérifie le résultat affiché et enchaîne une nouvelle course avec le bouton existant.
- 27 paires de vues à 86 km/h avec 40 billes en OpenGL Compatibility. Médiane de 50 appels de rendu et 4 272 primitives affichées en moins par image. [Comparatif des trois arrivées](screenshots/v1.74-finish-line.jpg). Temps d’image sur Android physique à mesurer.

### 2026-11-16 — Dernier obstacle et sprint final (1.75.0-rc)

Base de comparaison GitHub `d4a6ddc38315e40bfe44746974d00eadc855cc23`.

- Le dernier module réunit les finitions des plots, blocs et déflecteurs dans une surface. Leurs bandes au sol suivent les colliders, et la palette conserve un cercle de débattement visible en Économie. Les obstacles conservent leurs positions, dimensions et trajectoires.
- L’alerte de conduite la plus proche prend la place centrale lorsqu’un déflecteur, la palette, le dernier obstacle temporisé, l’évent ou la plaque de glace concerne la trajectoire. Le HUD suspend les annonces secondaires. « FINAL STRAIGHT » se déclenche après le dernier virage relevé, avant le damier.
- 27 paires de vues à 86 km/h avec 40 billes en OpenGL Compatibility sur Mesa llvmpipe. Écarts médians de −44 appels de rendu et −6 986 primitives par image. [Comparatif des trois circuits](screenshots/v1.75-final-approach.jpg). Temps d’image sur Android physique à mesurer.
- Neuf simulations depuis l’entrée du secteur avec 40 billes. Le joueur termine les neuf courses et retrouve son chrono au résultat. Les nombres de billes déjà arrivées à l'ouverture des résultats et les temps du joueur correspondent à la version précédente. Les tests du HUD couvrent les neuf variantes, la priorité du danger et le retour à l’affichage normal après le passage.

### 2026-11-16 — Récupération des blocages dans le dernier secteur (1.76.0-rc)

Base de comparaison GitHub `9b27b799158c7dc42f17d6d62b487f8ce66056aa`.

- Sur la troisième variante de Glacier, les contacts physiques montrent la bille du joueur coincée devant le plot d’entrée du dernier module. Les reprises vers l’avant la renvoyaient contre la même face. Après deux reprises infructueuses dans cette zone, la récupération solo peut soulever la bille et la faire reculer brièvement vers le côté. La direction du joueur reste prioritaire dès qu’il braque au-delà du seuil de récupération. Les positions des obstacles et les règles en ligne sont conservées.
- Le test Godot 4.5.1 reproduit une entrée à 18 m/s avec 40 billes. La bille du joueur, encore bloquée au bout de 60 s avant le correctif, franchit maintenant la ligne à 19,80 s sur ce tracé. Elle termine sur les neuf variantes. Six variantes classent 40 billes et trois en classent 39 dans la fenêtre de 60 s. Certaines billes IA peuvent donc encore rester bloquées dans ce scénario.
- Le test de peloton est intégré à la vérification Android. Les mesures de temps d’image sur téléphone restent à faire.

### 2026-11-16 — Passage du dernier portique de Forge (1.77.0-rc)

Base de comparaison GitHub `6fad6efd6aa56fdf8735dead1f9724295e045a9b`.

- Sur la troisième variante de Forge, une bille IA pouvait se retrouver au contact de la bosse et du plot central, puis revenir contre ces deux colliders après chaque tentative de récupération. La bosse est déplacée après le dernier virage relevé en solo. Elle garde le même profil. Les courses réseau utilisent sa position actuelle côté serveur, y compris si une partie en ligne suit une course solo sur le même tracé.
- Dans le scénario de régression à 40 billes sur Godot 4.5.1, le blocage de 47,5 s a disparu et la plus longue absence de progression sur ce tracé est passée à 11,2 s. Sur les neuf variantes, le joueur franchit l’arrivée et chaque IA termine ou est éliminée dans les 60 s. Six variantes classent 40 billes, trois en classent 39.
- Avec un peloton lancé 14 m plus en amont, les 40 billes ont franchi l’arrivée sur la troisième variante de Forge en 26,95 s. Le même essai a révélé un blocage IA sur Woodworks et un autre sur Glacier. Les vues OpenGL Compatibility, à l’approche de l’obstacle et avant l’arrivée, ont permis de vérifier le déplacement de la bosse en vue de poursuite.

### 2026-11-16 — Passages du peloton sur Woodworks et Glacier (1.78.0-rc)

Base de comparaison GitHub `3dbca0484f5e402f01160885a5eef2235f06eaab`.

- Sur le troisième tracé de Woodworks, la bille se coinçait entre le plot à ressort gauche et le raccord de rambarde. Le plot est avancé de 2,60 m vers l’amont. La mini-carte, la géométrie et les effets de contact suivent le même emplacement.
- Sur le premier tracé de Glacier, le bord de la dernière bosse bloquait une bille entrée dans le peloton. La bosse est déplacée après le virage relevé comme sur Forge. Les trois placements solo sont testés lors des transitions vers le multijoueur puis du retour au même tracé en solo.
- Le test de peloton couvre les neuf variantes et deux entrées supplémentaires à 51 m de l’arrivée, à 18 m/s. Sur ces deux entrées, les 40 billes passent la ligne. La simulation distincte qui a révélé les blocages classe également les 40 billes sur ces deux tracés. Certaines variantes peuvent toujours éliminer des billes.

### 2026-11-16 — Franchissement de l’arrivée et collisions de Forge (1.79.0-rc)

Base de comparaison GitHub `e4eb3e258c61b596d7695205c3a938b3039d84b0`.

- L’autorité de course interpole la position au franchissement dans le sens de la course. Elle vérifie la largeur réelle du tablier, sa hauteur et une marge de 8 m pour les sauts. La régression Godot 4.5.1 couvre les trois circuits avec des billes au sol, en saut, sous le tablier et hors de la largeur.
- Dans une course normale à 40, les contacts du marteau, de la palette et d’un plot de Forge pouvaient pousser une bille sous le tablier. Les marteaux solo de Forge sont reculés de 1,60 m dans le sens de la course. Les scénarios depuis la grille n’observent plus de passage sous le tablier à l’intérieur de la piste sur Forge. Deux sorties latérales restent observées sur la troisième variante. Les courses réseau gardent les positions de mécanismes du serveur déployé.
- Les départs artificiels qui plaçaient des billes dans des obstacles ont été écartés pour diagnostiquer ce défaut. La régression du championnat surveille le passage sous le tablier près de la paire marteau-palette identifiée sur Forge.

### 2026-11-16 — Mesures Android par phase de course (1.80.0-rc)

Base de comparaison GitHub `a9557b001be60c2e47af53b0b8d11d983cd21bb4`.

- Le réglage FPS active un relevé local par phase. Il couvre le départ, le milieu de course et le dernier secteur. Le rapport associe chaque P95 au tracé, au profil et au nombre d’images. Il inclut les images lentes ainsi que les relevés de physique et de rendu.
- L’écran de résultats permet de copier le rapport ou de rejouer le même tracé avec le même atout dans l’autre profil. Le changement de profil est conservé dans les réglages. Le chronométrage saute l’intervalle de pause et compte les saccades en jeu.
- Godot 4.5.1 vérifie la séparation des phases, les pauses, les saccades et la relance de comparaison depuis les résultats. Les mesures sur Redmi restent à faire.

### 2026-11-16 — Première course guidée par les gestes (1.81.0-rc)

Base de comparaison GitHub `812ec7b814dfbbe76747d6338c617776f175d15e`.

- La première course solo sur Woodworks enregistre la direction et le boost au moment où ils sont appliqués à la bille. Les consignes suivent les actions du joueur, même si elles arrivent après les anciennes limites de temps ou dans l’ordre inverse.
- Le guide explique le diamant turbo et les flèches ambrées du pont lorsqu’ils deviennent pertinents. Il se termine après le choix de route et la validation des deux commandes. Le diamant reste facultatif. Le panneau laisse la priorité aux alertes de danger.
- Vérification Godot 4.5.1 avec deux doigts, boost bref entre deux rafraîchissements du HUD, diamant collecté ou dépassé, pont et piste principale, sauvegarde du parcours et isolation multijoueur.

### 2026-11-16 — Signal des pistons de Forge (1.82.0-rc)

Base de comparaison GitHub `61e7064f8f97039b8488d0d646722929275bcb02`.

- Les trois pistons gagnent une tête d’acier nervurée, un socle et un feu d’accotement. Le contour au sol reste fixe autour du piston. Le feu, le marquage et le texte suivent l’horloge du mécanisme, du préavis ambre à la phase rouge puis à la réouverture. La lueur d’un évitement de précision reste sur le contour du piston.
- Le signal décrit l’état actuel du mécanisme. Le HUD continue à prévoir son état au moment du passage du joueur. Les réglages de collision et les règles solo et réseau gardent les trajectoires existantes.
- Godot 4.5.1 vérifie les phases des neuf pistons sur les trois variantes, y compris le passage du préavis à la montée. Les 12 paires de vues en OpenGL Compatibility, caméra de poursuite à une vitesse affichée de 82 km/h, ont chacune le même nombre d’appels de rendu avant et après. [Comparatif du piston au retour du pont](screenshots/v1.82-forge-piston.jpg). Mesures de fluidité sur Redmi en attente.

### 2026-11-16 — Mesurer le départ et la jonction du pont (1.83.0-rc)

Base de comparaison GitHub `f82157d6712bb0d2509e8434d5e9bcb72ed79cfb`.

- Le rapport copiable distingue les cinq premières secondes après GO et les huit mètres de part et d’autre de la jonction du pont. Les deux lignes complètent les trois secteurs du rapport.
- La zone de jonction couvre le même tronçon sur les deux routes. Pour comparer les profils, rejouer le même tracé avec le même atout et suivre la même trajectoire. Chaque fenêtre courte relève au moins une fois les compteurs Godot dès qu’elle enregistre un intervalle.
- Le test du rapport couvre les limites des fenêtres, l’exclusion de la pause, les images lentes et la relance de comparaison. Mesures sur Redmi à effectuer.

### 2026-11-17 — Copie du rapport FPS sur Android (1.84.0-rc)

Base de comparaison GitHub `e533e8dd79f4a68a68347c76630687ca1e2ec93e`.

- Godot 4.5.1 planifie l’écriture du presse-papiers sur le thread Android. La confirmation attend la relecture du rapport complet. En cas d’échec, le rapport reste consultable et sélectionnable dans les résultats.
- Une relance ou un retour au menu invalide la confirmation en cours. La fenêtre du rapport se ferme lors du changement d’écran.

### 2026-11-17 — Ombres directionnelles de Forge en Balanced (1.85.0-rc)

Base de comparaison GitHub `b4cb5f61ebabb3dc93c03d9e657ead284fa2dcb5`.

- Forge passe à deux cascades d’ombres directionnelles sur 33 m en Balanced, avec la première séparation à 9,9 m de la caméra. Le réglage s’applique aussi lorsque Auto sélectionne Balanced.
- Sur Godot 4.5.1 avec Mesa en OpenGL ES, quatre vues fixes et 40 billes sont comparées pour chacun des trois tracés de Forge. Les médianes des appels de rendu passent de 828 à 675 sur la grille, de 1 004 à 825 dans l’ouverture, de 957 à 779 à l’approche du retour du pont et de 915 à 717 après le retour. Les ombres proches restent visibles.
- La régression de profil couvre la relance, Auto, Economy, Ultra et le changement de circuit. Les temps d’image sur Redmi restent à mesurer.

### 2026-11-17 — Ombres des décors hors piste de Forge (1.86.0-rc)

Base de comparaison GitHub `b41dccc954fc2d051db7a559126e75853edca19f`.

- Balanced retire des passes d’ombre les supports sous la piste, l’établi, les garnitures, les étagères, les trophées et les globes des lampes. Les éléments restent visibles. Les ombres des murs et de la poutre continuent de modeler la piste. Ultra retrouve les ombres secondaires.
- Sur 12 vues fixes avec 40 billes et trois tracés, les médianes d’appels de rendu passent de 779 à 726 à l’approche du retour de pont, puis de 717 à 660 après la jonction. Le retrait des ombres des murs et de la poutre modifie fortement l’image et a été écarté.
- La régression couvre la reconstruction du tracé, le changement de profil et le passage à Glacier. Les temps d’image sur Redmi restent à mesurer.

### 2026-11-17 — Maillage des billes éloignées en Balanced (1.87.0-rc)

Base de comparaison GitHub `184f4d075f601c5f9a6dcb16012d7ec1dd0f0bd4`.

- Balanced réutilise la sphère Economy lorsque la bille occupe moins de 22 pixels à la hauteur de référence de 720 px. Elle retrouve le maillage Balanced à 27 pixels. Le joueur, les rivaux à moins de neuf mètres et le rival signalé gardent le détail de près.
- La décision est prise huit fois par seconde à partir de la caméra active. Les billes gardent leur matériau et leur sphère de collision. L’optimisation réduit le nombre de triangles, avec un appel de rendu par bille comme avant.
- Les tests couvrent les deux seuils, le rival signalé et les changements vers Economy et Ultra. Le temps d’image sur Redmi reste à mesurer.

### 2026-11-17 — Comparatif du matériau des billes en peloton

Base de comparaison GitHub `697e7a5f65c50738035844a7a6f52518e9ad2153`.

- Le prototype conditionne le motif animé au skin exclusif et le second reflet au profil. Les maillages, la caméra et l’éclairage sont fixes. Cinq paires de captures avant et après sont identiques pixel par pixel sous Mesa et sur Android 14 émulé avec ANGLE. Elles couvrent les billes ordinaires en Balanced et Economy, puis les dix motifs premium à temps égal sur les trois profils.
- Sous Mesa OpenGL ES logiciel à 960 × 540, la médiane des trois médianes Balanced passe de 9,87 à 9,29 ms. Sur Android émulé, la médiane des trois P95 Balanced passe de 204,8 à 170,3 ms, tandis que les médianes Economy augmentent dans les trois séries. Ces mesures portent sur les intervalles entre images du banc logiciel. Les temps GPU et le gain sur téléphone restent à mesurer.
- Le shader de la version 1.87.0-rc reste en service. L’instrumentation et les résultats sont archivés dans la [PR de comparaison](https://github.com/dbrckk/Marble-race-/pull/8) et le [journal Android](https://github.com/dbrckk/Marble-race-/actions/runs/44047903900).

### 2026-11-17 — Départ de Woodworks et calculs des bots (1.89.0-rc)

Base de comparaison GitHub `bf9cf989d9c2829e02b985cb36a11c26f10a615a`.

- Les bots demandent le bulletin de danger général uniquement lorsqu’ils remplissent déjà les critères du dépassement. Le bulletin du HUD et les prévisions des mécanismes, des portails et des pistes secondaires gardent leur propre cadence.
- Huit départs du premier tracé Woodworks avec 40 billes, en Balanced, dont quatre départs avec le rendu 3D désactivé pour isoler son coût. Mesures prises pendant le compte à rebours, les deux premières secondes et à ±7 m de l’entrée du premier module. Les fenêtres peuvent se recouper. Les compteurs GPU de Godot ne remontent pas de durée exploitable en OpenGL Compatibility sur ce banc.
- Sous Mesa OpenGL ES logiciel à 640 × 360, avec la 3D, la médiane des deux séries de temps de pilotage des bots passe de 0,71 à 0,41 ms par pas au départ et de 0,72 à 0,42 ms au premier module. Les 39 requêtes par pas de simulation deviennent zéro dans les deux fenêtres. La variante avec 3D désactivée confirme la baisse du coût du pilotage. Le rendu domine la durée d’une image sur le banc logiciel. Ces mesures ne quantifient pas un gain de FPS sur téléphone.
- [Banc reproductible et relevés Android](https://github.com/dbrckk/Marble-race-/pull/9).

### 2026-11-17 — Ombres du départ de Woodworks (1.90.0-rc)

Base de comparaison GitHub `bb15ead2a034ba98c7c311abc61a92c87dffd034`.

- En Balanced, Woodworks utilise deux cascades directionnelles jusqu’à 39 m, avec la première séparation à 11,7 m. Les petits supports, étagères et globes restent visibles. Les murs, la poutre, les obstacles et les billes gardent leurs ombres de proximité.
- Sous Godot 4.5.1 en OpenGL ES logiciel, neuf vues fixes couvrent les trois tracés à la grille, dans le premier module et au deuxième secteur. La médiane des appels de rendu passe de 808 à 640, de 908 à 718 et de 840 à 647 selon la vue. La désactivation complète des ombres éclaircit fortement la piste. Les lampes, le brouillard et les ombres de contact ont été isolés séparément.
- La régression vérifie Auto, les profils manuels, une relance et les transitions entre circuits. Les mesures d’appels de rendu ne donnent pas un gain en FPS sur téléphone.

### 2026-11-17 — Verre en mouvement et ombres des billes (1.91.0-rc)

Base de comparaison GitHub `f8af5c7e29428cb6b4b18da5941014c7f013a282`.

- Le shader atténue les bandes et les étincelles lorsque leur fréquence dépasse la résolution locale à l’écran. Les bandes trop fines convergent vers leur couleur moyenne. Les motifs résolus, les reflets de studio et l’animation des motifs premium restent visibles.
- À 640 × 360 sous Mesa OpenGL ES logiciel, les rotations identiques de 40 billes sur 18 images réduisent de 55 à 56 % la dérivée seconde moyenne de luminance à l’intérieur des billes en Balanced et Economy. Les appels de rendu et la géométrie restent identiques dans le comparatif de verre. Cet indicateur mesure la stabilité visuelle de la séquence.
- À la grille de Woodworks en Balanced, réactiver les ombres directionnelles individuelles fait passer la vue de 597 à 677 appels de rendu et de 274 230 à 325 078 triangles. Le jeu conserve le lot d’ombres de contact.
- [Mesures et séquences Android](https://github.com/dbrckk/Marble-race-/pull/11). Le gain de FPS sur téléphone reste à mesurer.

### 2026-11-17 — Mipmaps des matériaux de la piste (1.92.0-rc)

Base de comparaison GitHub `5a45d696d51ab34208258a2025b3736d24454712`.

- Le bois, sa carte de normales et le vernis utilisaient des samplers mipmap sans niveaux générés à l’import. Les trois réglages de texture sont désormais suivis dans Git et la vérification de démarrage contrôle les niveaux importés. Le filtrage réutilise les matériaux existants. Les trois textures ajoutent 1,06 Mio de données décodées pour leurs niveaux de détail.
- À 640 × 360 sous OpenGL ES logiciel, les quatorze poses suivent la caméra de course de Woodworks à 22 m/s. Pour chaque pose, deux décalages latéraux de ±2 mm sollicitent les textures sous le pixel. Sur la zone de bois mesurée, la variation absolue moyenne de luminance passe de 1,33 à 0,42 sur une échelle de 255. Les appels de rendu restent à 644 sur la grille du banc.
- Les variantes à bois et à vernis unis isolent le travail de leurs shaders. Les intervalles entre images fluctuent entre séries sous émulation logicielle. Les FPS sur téléphone restent à mesurer. [Relevés et captures](https://github.com/dbrckk/Marble-race-/pull/12).

### 2026-11-17 — Relief et brillance du bois selon la profondeur (1.93.0-rc)

Base de comparaison GitHub `320bf99ab051a8080d838536b245677ecd8103d7`.

- Le relief et les fibres de rugosité gardent leur intensité dans les 14 premiers mètres de profondeur de vue. Ils s’atténuent jusqu’à 28 m. Au-delà, le shader saute la lecture de la carte de normales et les calculs des fibres. Le bois garde sa couleur et ses mipmaps à toutes les profondeurs.
- Le banc à un plan conserve la même surface affichée à 8 et 36 m à 640 × 360 sous Mesa OpenGL ES logiciel. À 36 m, la médiane des huit médianes d’intervalle passe de 5,18 à 4,37 ms. La variante descend sous la base dans les huit séries. Les variantes sans relief et sans fibres ont été mesurées séparément.
- Quatre cadrages Woodworks couvrent la grille, un plan au ras du bois, le premier obstacle et le deuxième repère. Le premier plan au ras des planches est identique pixel par pixel dans la zone mesurée. Les temps de la scène complète varient selon les séries, les appels de rendu et triangles concordent. [Captures et relevés Android](https://github.com/dbrckk/Marble-race-/pull/13). Les FPS sur téléphone restent à mesurer.

### 2026-11-17 — Radar groupé et classement compact (1.94.0-rc)

Base de comparaison GitHub `d1538c98ce28be01ac8cf6f22e4ca89555b915f5`.

- Le radar échantillonne les 40 positions réelles à 10 Hz. Les 39 points adverses partagent un dessin instancié 2D. La ligne de progression et les deux formes du marqueur joueur sont dessinées séparément. Le classement conserve son contenu sur un panneau plus court.
- Dans les vues Woodworks à 640 × 360, le radar passe de 42 à 4 appels de rendu. La scène entière économise 38 appels et 2 028 triangles sur la grille, près du premier obstacle en vraie course et lors du passage à 79 km/h simulés. Le panneau occupe environ 32 % moins de surface dans les captures.
- Les régressions couvrent les 40 positions, la remise à zéro au redémarrage, les alertes et les commandes à deux doigts. [Validation et captures Android](https://github.com/dbrckk/Marble-race-/pull/14). Les FPS sur téléphone restent à mesurer.

### 2026-11-17 — Contraste des alertes en course (1.95.0-rc)

Base de comparaison GitHub `1f793ab8b4eb3da8c77fb84ac93f71473a7e6787`.

- Un fond sombre ajusté au texte accompagne les alertes de bord, de route, de mécanisme, d’objet rare et de terrain. Le panneau des dangers imminents conserve sa priorité. Les fonds des alertes laissent passer le toucher.
- Le comparatif Woodworks à 640 × 360 couvre la première approche en vraie course, la même pose avec un fond clair de contrôle et une approche du diamant. Sous Mesa OpenGL ES logiciel, le fond ajoute un appel de rendu au premier obstacle et trois dans le cadrage où trois alertes sont visibles.
- [Captures et vérification Android](https://github.com/dbrckk/Marble-race-/pull/15).

### 2026-11-17 — Repère du diamant et dégagement de la piste (1.96.0-rc)

Base de comparaison GitHub `3484ded54bc587d464072a623f01444253a6aa1d`.

- Le repère des objets rares occupe un emplacement fixe sous le classement. Les alertes de pilotage gardent le centre et la priorité en fonction de l’ordre des obstacles. Avec les mêmes positions d’objets, les 1 620 échantillons aux abords des objets sur les neuf tracés à 83 km/h conservent les mêmes fenêtres d’affichage.
- La crête recoupait la ligne du dernier diamant solo de Glacier sur le premier tracé. L’objet se trouve 1,5 m plus tôt, sur la même voie. Le test de collecte au sol échoue désormais dans GitHub Actions si Godot signale une assertion, même si le script affiche son marqueur de fin.

### 2026-11-17 — Lecture du retour des ponts (1.97.0-rc)

Base de comparaison GitHub `76b6635205c88decdba9ed6e4a42bcedec703727`.

- Le texte de duel s’efface pendant le guidage du retour sur la piste. Le losange continue de suivre le rival et le texte revient après la jonction. Le repère de bifurcation garde son comportement à l’entrée du pont.
- À Glacier, l’alerte indique de rejoindre la piste à droite puis de viser le centre. À Forge, le repère de retour et la prévision du piston gardent chacun leur emplacement. Les tests couvrent les trois tracés de ces deux circuits, le guidage hors du pont et les commandes tactiles.

### 2026-11-17 — Caméra de poursuite en peloton et en saut (1.98.0-rc)

Base de comparaison GitHub `ad37972b0d864e11193fc7db3f8938628f3e62ba`.

- La caméra de poursuite réutilise la densité des rivaux sur la même voie. Elle se relève progressivement à l’approche d’un obstacle et vise plus bas en vol pour garder l’atterrissage dans le cadre. Le réglage est propre à la caméra de poursuite.
- Dans 99 poses contrôlées à 83 km/h sur les trois variantes de Woodworks, les billes masquent 85 des 231 points échantillonnés sur les flèches d’entrée, contre 92 auparavant. Le centre du diamant et le sommet de la barrière de gauche gardent une ligne de vue dégagée dans ce banc. À 2,4 m de hauteur de saut, le point de piste à 14 m devant la bille passe d’environ 54,5 % à 52,7 % de la hauteur d’image.
- Le banc utilise les positions des billes et le rayon du modèle physique pour mesurer les masquages. Les régressions du peloton, de l’atterrissage et des trois caméras vérifient les transitions et le pilotage.

### 2026-11-17 — Temps d’image à la grille et au premier obstacle (1.99.0-rc)

Base de comparaison GitHub `68725090e8a42dbc2316cceaee35ea43c479e457`.

- Le rapport FPS ajoute la dernière 1,15 s sur la grille et la traversée à ±4 m de l’entrée du premier obstacle. Le relevé des cinq premières secondes englobe toujours le franchissement quand celui-ci survient dans cette fenêtre. Les nouveaux relevés utilisent le rapport copiable et le bouton de comparaison existants.
- Sur Mesa OpenGL ES logiciel à 640 × 360, dix courses de 40 billes reproduisent la même trajectoire. Le P95 médian par paire au premier obstacle est de 34,8 ms en Economy et de 111,7 ms en Balanced. Les médianes d’appels de rendu sont 358 et 627. En Balanced avec les ombres directionnelles coupées, le P95 est de 92,3 ms. Avec la 3D désactivée, il se situe entre 8,1 et 10,1 ms selon le profil. La comparaison neutralise les plafonds d’images natifs des profils.
- Ces intervalles concernent le banc logiciel. Le banc Android rejoue les 79 mêmes poses pour les deux profils et les variantes d’isolation. [Protocole et résultats](https://github.com/dbrckk/Marble-race-/pull/19). Les mesures sur téléphone physique restent à faire.

### 2026-11-17 — Ombres Balanced de Woodworks (1.100.0-rc)

Base de comparaison GitHub `4fb9b4a5d2812a5b21a86bee2bb5bd3fac03a1e6`.

- Woodworks en Balanced utilise une carte d’ombres directionnelles sur 36 m. Les ombres de contact restent actives sous les billes. Les captures comparatives couvrent la grille, la mise en mouvement et l’entrée du premier obstacle.
- Sur Mesa OpenGL ES logiciel à 640 × 360 et 40 billes, le P95 au premier obstacle passe de 114,0 à 88,8 ms, en prenant la médiane de deux essais par réglage. Avec deux cascades, réduire la portée à 31 m puis à 29 m donne respectivement 105,1 et 98,4 ms. Les médianes d’appels de rendu sont de 626,5 avant et 609 avec la carte unique.
- Les essais isolés des lampes, ombres de contact, du brouillard et du décor donnent des résultats variables selon la phase. [Protocole, mesures et captures Android 14](https://github.com/dbrckk/Marble-race-/pull/20). Les gains sur téléphone physique restent à mesurer.

### 2026-11-17 — Ombres Balanced de Forge (1.101.0-rc)

Base de comparaison GitHub `a3993048c32ed10d07079187acdad0f5c8c6d517`.

- Forge en Balanced utilise une carte d’ombres directionnelles sur 33 m. Cette portée couvre les pistons proches, dont celui situé après le pont. Auto applique le même réglage quand il sélectionne Balanced.
- Les neuf approches de pistons couvrent les trois variantes, avec douze poses de caméra par approche et une référence sans ombre. Sur Mesa OpenGL ES logiciel à 640 × 360, la carte unique réduit de 34 à 64 les appels de rendu médians par approche. La variation temporelle des ombres augmente de 1,55 % en médiane appariée, et de 3,74 % sur l’approche la plus affectée. Le banc fige les pistons en position haute et isole la couche d’ombres directionnelles.
- Le test de qualité adaptative couvre la sélection de Forge, le passage en course et le retour d’Auto à Balanced. [Protocole et captures Android 14](https://github.com/dbrckk/Marble-race-/pull/22).

### 2026-11-17 — Ombres Balanced de Glacier (1.102.0-rc)

Base de comparaison GitHub `204d123f78dd9a8df40d095c41a5ac8712b0cf43`.

- Glacier en Balanced utilise une carte d’ombres à 47 m. Les trois circuits utilisent ainsi une seule carte en Balanced, chacun à la portée mesurée pour son tracé. Les éléments de décor de Glacier conservent leurs ombres.
- Le banc rejoue douze poses de caméra par passage, aux abords de deux zones de glace et au retour du pont sur chacune des trois variantes. À 640 × 360 sous Mesa OpenGL ES, la carte unique économise de 123 à 184 appels de rendu médians par passage, soit 22,8 % en médiane appariée. La variation temporelle des ombres augmente de 1,05 % en médiane appariée. Le comparatif inclut deux cascades à la même portée et une référence sans ombre. [Protocole et captures Android 14](https://github.com/dbrckk/Marble-race-/pull/23).

### 2026-11-17 — Calculs de trafic en peloton (1.103.0-rc)

Base de comparaison GitHub `c88768b238498ada0e98ed6b242c3c753c7b4815`.

- Le [banc Android 14 avec 40 billes](https://github.com/dbrckk/Marble-race-/pull/24) mesure un P95 inférieur de 8,8 à 18,7 % avec les réglages d’ombres livrés. Les gains sur téléphone physique restent à établir.
- Les calculs de trafic lisent la position et la vitesse de chaque rival une fois par examen. La recherche du rival de tête sur Glacier écarte les billes hors de la fenêtre longitudinale avant le calcul latéral. Les règles de franchissement, de freinage et de dépassement utilisent les mêmes seuils.
- Sur un banc local sans rendu avec 40 billes, six répétitions de 7 200 appels par densité donnent un temps médian inférieur de 59 à 69 % pour la recherche du rival de tête et de 41 à 49 % pour le choix de voie. Ce banc mesure ces fonctions isolées. Un comparatif de 57 600 décisions vérifie les voies, la sélection des rivaux et le freinage utilisés au retour du pont.

### 2026-11-17 — Pilotage du peloton sur Forge (1.104.0-rc)

Base de comparaison GitHub `42b289afb1c948a84c4addf8a825e1a328b62fb0`.

- Le pilotage utilise la position et la vitesse au début de son étape et réutilise le centre de la piste pour les vérifications de proximité des rails. La vitesse est relue après une éventuelle impulsion de récupération. La gestion du trafic propre à Glacier s’exécute sur ce circuit.
- Sur un banc CPU sans rendu avec 40 billes, le pilotage est l’étape la plus coûteuse du script de simulation de Forge. Le P95 du pilotage et de la vérification d’arrivée passe de 855 à 756 µs, de 805 à 717 µs et de 792 à 640 µs sur les trois variantes. Le comparatif suit trois courses complètes à pas fixe. Les empreintes des positions et vitesses échantillonnées toutes les 60 étapes, les temps d’arrivée et les classements correspondent.

### 2026-11-17 — Contrôles du pont et animation des pistons (1.105.0-rc)

Base de comparaison GitHub `df7c18cf058b8b0e72d9f5956a25ad75d47dbd26`.

- Les contrôles du pont écartent les billes restées sur la piste principale avant de calculer les coordonnées du tablier. Les vérifications de saut et de récompense calculent ces coordonnées lorsqu’une bille est dans leur fenêtre. Les pistons réutilisent leur phase et leur hauteur d’extension dans la même mise à jour.
- Dans trois courses complètes de Forge avec 40 billes et un pas fixe, le P95 des contrôles du pont passe de 153 à 33 µs, de 132 à 56 µs et de 98 à 47 µs. Les empreintes des trajectoires échantillonnées, les temps d’arrivée et les classements correspondent pour les trois variantes.
- Sur un banc CPU sans rendu de 40 billes placées sur la piste principale, les contrôles du pont passent de 153 à 52 µs près du portail d’entrée et de 120 à 22 µs en amont de la jonction. La fenêtre excluait déjà cette grille à −104 m. Le temps médian du script d’animation des pistons baisse de 16 à 23 % sur le banc. Les positions, textes et couleurs comparés concordent. Les gains de FPS sur téléphone restent à mesurer.

### 2026-11-17 — Prévision des obstacles par les bots (1.106.0-rc)

Base de comparaison GitHub `086e4d09f3f973cf30d11f91701ddd4f2e4277f7`.

- La prévision calcule une fois la phase du mécanisme à l’arrivée de la bille. Un piston enterré libère sa voie. Pour les obstacles qui peuvent bloquer le passage, le calcul réutilise la même formule latérale et la même précision que le collider, en écartant le calcul de hauteur.
- Sur un banc CPU sans rendu, sept répétitions de 3 840 décisions par variante donnent une baisse médiane de 24 à 36 % pour cette fonction sur Forge, et de 35 à 43 % sur les deux autres circuits. Les 77 760 comparaisons autour des seuils de dégagement et de distance donnent des décisions identiques.
- Les trois courses complètes de Forge avec 40 billes donnent les mêmes positions et vitesses échantillonnées, temps d’arrivée et classements. Le P95 de l’ensemble du pilotage et de l’arrivée varie selon le tracé, de 853 à 794 µs, de 947 à 803 µs et de 750 à 765 µs. Les FPS sur téléphone restent à mesurer.

### 2026-11-17 — Anticipation des zones de terrain (1.107.0-rc)

Base de comparaison GitHub `8ee663bfe28989ec555217b7e2de5cdb21673822`.

- Les bots examinent les positions fixes des zones dans l’ordre du parcours et s’arrêtent au-delà de leur horizon. Sur Woodworks et Glacier, la prévision revient immédiatement à la voie choisie pour les profils qui ignorent déjà la zone. Sur Forge, elle calcule l’heure d’arrivée et la phase de l’évent quand sa proximité latérale peut modifier la trajectoire.
- Sur un banc CPU sans rendu, sept répétitions de 6 400 décisions par tracé donnent une baisse médiane du temps de prévision de 63 à 77 % sur Woodworks, de 71 à 76 % sur Glacier et de 38 à 60 % sur Forge. Les 204 120 comparaisons autour des seuils de distance, de largeur, de phase et de vitesse donnent les mêmes décisions.
- Une comparaison à 40 billes sur chacun des neuf tracés retrouve les mêmes trajectoires échantillonnées, temps d’arrivée et classements. Le P95 du pilotage et du contrôle d’arrivée baisse de 7 à 21 % selon le tracé dans ces essais CPU. Le temps d’image sur téléphone reste à mesurer.

### 2026-11-17 — Relance, résultats et fiabilité de la course (1.108.0-rc)

Base de comparaison GitHub `1730ecc614a6cff3797f80d70fd2e3915bf0cc5c`. Le [banc Android émulé et son contrôle CPU](https://github.com/dbrckk/Marble-race-/pull/25) précèdent ce lot.

1. En solo, Recommencer depuis la pause ou les résultats rejoue le même tracé, avec le même avantage et le fantôme correspondant. Les mécanismes reviennent à leur phase de départ. Tracé suivant sélectionne explicitement la variante suivante.
2. En ligne, Quitter demande confirmation et relâche les commandes locales. Reprendre redonne la main pendant que la course continue.
3. Le résultat principal reste visible au-dessus du rapport. Il affiche le rang d’arrivée, le temps à deux décimales et la variante. Une sortie de piste et une limite de temps ont des états distincts en solo. Les premiers du tableau sont réellement arrivés.
4. La carrière est écrite dans un fichier temporaire du même dossier, puis vérifiée et remplacée par renommage. Une écriture volontairement bloquée laisse les octets précédents intacts. La sauvegarde se recharge au format existant après une écriture réussie.
5. Woodworks et Glacier lisent une fois la position des billes éligibles à chaque étape physique. Forge parcourt les évents actifs sans créer ce relevé. Les tests de zone, de force, de recharge et d’anticipation couvrent les trois univers.

Les scénarios locaux couvrent le menu, le premier départ, le rejeu, les résultats, la pause et la sortie, la progression, les secteurs d’arrivée et les neuf tracés. Les écrans de résultats et de confirmation ont été rendus à 640 × 360 en OpenGL Compatibility. La vérification sur téléphone est reportée à la demande de l’utilisateur.

### 2026-11-17 — Écarts au fantôme aux secteurs (1.109.0-rc)

Base `e21135c51b9c30d40bdbb89e67c22494bfe84f95`. Le fantôme solo enregistre les trois temps cumulés de passage avec le tracé et l’avantage déjà associés au replay. En course et dans le bilan, un écart négatif indique une avance. Le bilan compare toujours au fantôme chargé au départ, avant le remplacement éventuel du record. L’affichage fonctionne aussi en Économie, qui masque le modèle 3D.

Les anciens fantômes restent lisibles et comparables à l’arrivée. Ils acquièrent les temps intermédiaires lors d’un nouveau record avec trois passages valides. Aux secteurs, le jeu continue d’afficher les temps habituels tant que le fantôme n’a pas de temps intermédiaires. Les tests de replay et de secteurs couvrent la sauvegarde, la relance, le nouveau record, les courses incomplètes et l’isolement du mode en ligne.

### 2026-11-17 — Bilan des secteurs face au fantôme (1.110.0-rc)

Base `fcdfe07f258bef2ee98b6a89f9fe82c00260fbe2`. Le bilan solo affiche d’entrée les quatre durées au centième, les records de secteur, l’écart à l’arrivée et le secteur où le joueur a perdu le plus de temps. Chaque écart de secteur soustrait les avances ou retards déjà accumulés avant son entrée. Les écarts cumulés aux trois repères restent dans le rapport détaillé. Les anciens fantômes affichent leur écart à l’arrivée. Les résultats en ligne et les abandons gardent leur présentation propre.

### 2026-11-17 — Carte du secteur le plus coûteux (1.111.0-rc)

Base `a53d68b8a718f956e85c1343faed6c1ad576fa58`. Depuis le bilan solo, **View Map** ouvre la carte du tracé terminé. Elle indique la zone, l’entrée et la sortie du secteur où le joueur a perdu le plus de temps face à son fantôme. Les repères correspondent aux positions de course, de la grille du joueur à la ligne d’arrivée. Le bouton de relance reprend le tracé et l’avantage utilisés.

### 2026-11-17 — Repère du secteur à travailler en course (1.112.0-rc)

Base `1fa5a3a5bde78c1f04e5a7a2426723a094b4e372`. Après **Retry Same Layout**, le radar indique l’entrée du secteur identifié dans le bilan ou sur la carte. La distance apparaît à l’approche selon la vitesse de la bille. Le secteur 1 s’annonce pendant le compte à rebours. Les dangers et les notifications de course passent avant ce repère textuel. Le repère utilise le même point d’entrée que la carte et s’efface au franchissement.

### 2026-11-17 — Écart sur le secteur ciblé après relance (1.113.0-rc)

Base `1c54522c9ef74e43cef7cc8607537316848b3183`. Une relance guidée terminée affiche le temps précédent, le temps actuel et le gain ou la perte au centième sur le secteur ciblé. Un redémarrage depuis la pause reprend le même temps de référence. Une nouvelle relance depuis le bilan utilise la course tout juste terminée. Le bilan affiche aussi les écarts au fantôme dans les cases des secteurs.

### 2026-11-17 — Choix du secteur depuis la carte (1.114.0-rc)

Base `26ad686604047b15ea362d6806aadb834ca4a676`. Le bilan ouvre la carte d’une course solo avec quatre secteurs chronométrés. Chaque portion de la piste est tactile et les quatre boutons permettent aussi de choisir un secteur. La carte affiche sa durée, ses repères d’entrée et de sortie et son écart au fantôme lorsqu’il est disponible. La relance depuis la carte reprend le choix du joueur et son chrono de référence.

### 2026-11-17 — Obstacles et approches du secteur choisi (1.115.0-rc)

Base `18c8aa844325b026474448746128f1677f91708f`. Les obstacles du secteur choisi sont numérotés dans l’ordre de la course. Les chevrons reprennent les peintures d’approche des mécanismes et des ponts, les flèches avant la glace ou le bord d’entrée de la zone physique. La liste se met à jour à chaque sélection pour le tracé qui vient d’être couru.

### 2026-11-17 — Repères en course pendant la relance guidée (1.116.0-rc)

Base `809c98300b71292208a25f464cba34cfe4487122`. Le radar et le panneau latéral reprennent le prochain obstacle numéroté de la carte et sa distance d’approche. Les repères suivent la piste principale ou le pont et indiquent le retour sur la piste à la sortie du pont. Ils s’effacent au fil du parcours. Les alertes de danger et les temps intermédiaires prennent la priorité sur le panneau latéral.

### 2026-11-17 — Sensations de course et lisibilité (1.117.0-rc)

Base `28b6d944a329549db2b207eb7b2b629342e734ab`. Captures natives en 640 × 360 avec 40 billes, sur le menu, le briefing, le départ, les premières sections des trois circuits et le bilan de Forge. Le panneau des circuits recouvrait le bouton des skins et les alertes encombraient le centre de la piste. Les options occupent maintenant une grille sous le sélecteur. La caméra de poursuite amortit son écart à la bille pendant la descente. Le joystick indique sa course réelle et le bouton de boost affiche la charge en anneau. Les obstacles d'ouverture et de fin se détachent sur le plateau grâce à des marquages bordés, intégrés aux maillages existants. Les alertes proches ont la priorité quand plusieurs indications se disputent la vue.

### 2026-11-17 — Rendu du peloton par instances (1.118.0-rc)

Base `5240a9d63eb285673069bed74458056b75c40825`. Les 39 adversaires gardent leurs corps physiques et leurs motifs de verre. Leur rendu utilise deux lots selon la taille à l'écran, avec culling par bille. La bille du joueur conserve son matériau pour les skins et le boost. Sur les départs capturés à 640 × 360 en Balanced, les appels de dessin passent de 590 à 552 sur Woodworks, de 719 à 681 sur Glacier et de 636 à 598 sur Forge. Le changement a été comparé avec le rendu GL Compatibility sur ordinateur.

### 2026-11-17 — Passage le plus coûteux après une relance guidée (1.119.0-rc)

Base `126b9e3eba23a635727f63c831576666b4693939`. Chaque secteur comprend quatre passages chronométrés en solo. Le bilan conserve les temps de la course précédente en mémoire et affiche le passage où la relance sur le même tracé a coûté le plus de temps. Le bouton ouvre la carte directement sur la zone surlignée. Les franchissements valides sont interpolés au fil de la course, sur la route ou le pont. Les passages incomplets laissent le bilan de secteur disponible.

### 2026-11-17 — Repère en course du passage ciblé (1.120.0-rc)

Base `2419255f8fbedad49b80b8231923a9f56077f64a`. Une relance du secteur surligné reporte le même intervalle sur le radar. Le panneau d’approche indique la distance à l’entrée puis à la sortie, avec priorité aux alertes de danger. Le repère s’efface après le passage et est rétabli si le joueur recommence depuis la pause.

### 2026-11-17 — Chrono du passage travaillé (1.121.0-rc)

Base `d2ae8dcee1bf26b261b94a18850da5568dd02ca5`. Le bilan solo compare au centième le temps du passage ciblé avec celui de la tentative précédente sur le même tracé. La carte continue de signaler la plus grosse perte de la course qui vient de se terminer. Sur Woodworks, le passage ciblé 4 est passé de 3,56 s à 2,66 s alors que la perte la plus importante concernait le passage 3.

### 2026-11-17 — Briefing plus lisible et alertes de course (1.122.0-rc)

Base `4bcaad09c4fab266557f16fd22bcbb7643e7f57e`. Le briefing affiche les six avantages avant la carte. Le nom du circuit, le tracé, le côté du pont et le conseil de conduite sont agrandis et restent visibles pendant le défilement. En course, les prévisions de passage libre et le texte du duel cèdent la place à la direction du pont et aux dangers pertinents. Aux mêmes positions avant les bifurcations, les lignes centrales passent de 4 à 3 sur Woodworks, de 3 à 2 sur Glacier, et de 4 à 2 sur Forge.

### 2026-11-17 — Bille du joueur repérable dans le peloton (1.123.0-rc)

Base `be40a3fab9a449f2e46ac3d230977e31073f1cf2`. Le repère YOU de taille fixe suit la projection de la bille. Deux arcs contrastés la délimitent au départ ou à proximité d’adversaires, puis disparaissent lorsque le peloton s’écarte. Les trois circuits ont été capturés aux mêmes positions avant et après. Le coût total augmente d’au plus un appel de dessin par image dans les neuf échantillons de bureau comparés. Le plafond conserve son ombre et libère la piste lorsque la caméra s’élève au-dessus du plateau.

### 2026-11-17 — Silhouettes des obstacles mobiles (1.124.0-rc)

Base `09d244a0eae3310b7c52aee819484c92f90a1636`. Les bras de Woodworks sont en bois cerclé, les volets de Glacier ont une silhouette givrée à pans coupés et les pistons de Forge ont une tête nervurée. Chaque obstacle partage deux maillages par biome. Les chevrons de Woodworks et de Glacier utilisent les bonnes couleurs pour le fond sombre et la bande claire. Les six vues appariées en GL Compatibility conservent le même nombre d’appels de dessin.

### 2026-11-17 — Portiques ouverts et supports des circuits (1.125.0-rc)

Base `e19f7c76817b0714284c784d851f8cef6d3a6400`. Les ponts ont des portiques en bois courbé, en lames de glace ou en acier ajouré. Les nouvelles piles des ponts partagent leur maillage avec les piliers des voûtes de la piste principale. Les portiques dégagent l'axe de la caméra, avec des ailes à plus de 1,5 m du centre. Les potelets de précision conservent leurs collisions. Les neuf vues comparées en GL Compatibility gardent le même nombre d'appels de dessin.

### 2026-11-18 — Contact et roulement sur les ponts (1.126.0-rc)

Base `f06548a1b02acfd30bdc43b66d4956390e5a9fdd`. En solo, la sonde d’envol confirme le matériau sur deux relevés du sol. Le son passe en fondu de la piste au bois, à la glace ou à l’acier et revient à la piste au raccord. Le roulement s’atténue en saut. Les passages activent un anneau bref à la surface et la traînée standard reprend la couleur du pont au contact. L’anneau réutilise le lot d’atterrissage existant. Le budget supplémentaire est une voix de roulement pour le joueur local.

### 2026-11-18 — Retour de surface des ponts en ligne (1.127.0-rc)

Base `6be2b1671518d64430fd05a2b56d7c5a925e4146`. Le client estime la vitesse de sa bille à partir des positions horodatées du serveur. La sonde de sol locale reconnaît le matériau du pont et pilote le son, la traînée et les anneaux de passage. Le client suspend le retour de roulement lors d’un retard de plus de 350 ms ou d’une correction importante. Deux clients indépendants vérifient le fondu et les anneaux à l’entrée et à la sortie du pont.

### 2026-11-18 — Mix sonore du peloton et des dépassements (1.128.0-rc)

Base `8f9d4b7514bed84e3c6beb1f7b264fcdcdf9546d`. Le roulement de la bille locale a le même niveau dans les différentes caméras. Le vent baisse dans le peloton et pendant les dépassements confirmés. Les alertes et les impacts forts réduisent brièvement le fond sonore. Un choc important reste audible après un contact léger, et les impacts restent spatialisés. Les voix existantes suffisent au mix.

### 2026-11-18 — Enchaînement turbo, alertes et virages (1.129.0-rc)

Base `2b005f34cd71bc795f8548b301a6848a566ecdb3`. Le vent monte progressivement avec le turbo. Les virages de la piste ou du pont renforcent le son de la bille et réduisent le vent. Le jeu mixe d’abord l’alerte prévue par le HUD et abaisse le son du turbo déjà lancé ou donné par un bonus pendant cette alerte. Il utilise les boucles et les voix audio existantes.

### 2026-11-18 — Glisse et reprise d’adhérence sur Glacier (1.130.0-rc)

Base `158254663ae083a25d51c605817d0c78aef47a54`. Le roulement de la glace démarre après deux contacts avec une plaque ou le pont. La glisse latérale par rapport à l’axe du tracé éclaircit la traînée standard et atténue le vent. Le retour sur une surface plus adhérente produit un son bref et une onde ambrée s’il y a eu une véritable glisse. Les sauts et les corrections réseau ne déclenchent pas de fausse reprise. Les tests couvrent les trois tracés de Glacier avec les collisions existantes.

### 2026-11-18 — Reprise de contrôle après les sauts et virages relevés (1.131.0-rc)

Base `838aba31c66b333726dd8351c3fb74c28786ec03`. Deux appuis stables après la réception d’un saut ou la sortie aval d’un virage relevé font ressortir le roulement et atténuent le vent. L’onde s’aligne sur la pente mesurée sous la bille. La sortie de virage ajoute un bref son propre à chaque circuit. Les effets utilisent la sonde de sol et les voix existantes, avec les positions validées du serveur en ligne.

### 2026-11-18 — Lecture des rampes et des réceptions (1.132.0-rc)

Base `705f8009377ae45344f5203e952036f5d6ebe1b1`. Les rampes de la piste et du pont portent des chevrons d’appel ambrés. Des crochets contrastés marquent une zone de réception sur le tablier correspondant. Le jeu relève le sol en trois points à la construction pour éviter de peindre sur un obstacle ou sur la piste inférieure. Les marquages forment un seul lot de rendu sur tous les profils Android. Les pentes visibles des tabliers et des rampes suivent leurs collisions. Les arbres, cristaux et piliers sont écartés du pont au-delà des garde-corps. La caméra de poursuite relève sa visée selon la vitesse et l’alignement de la bille, avec priorité donnée aux alertes d’obstacle.

### 2026-11-18 — Lecture du raccord entre pont et piste (1.133.0-rc)

Base `8bf2207c919443b30bf146c502253aa3fbab7544`. Des flèches ambrées identifient le retour du pont et des flèches turquoise montrent la ligne intérieure de la piste principale. Chaque flèche turquoise est vérifiée sur le sol et autour des obstacles du tracé à sa construction, dans le lot de rendu existant. L’interface signale les billes qui arrivent sur l’autre voie à la même hauteur et à quelques mètres. Les avertissements urgents conservent leur priorité. Le contrôle utilise le relevé existant du peloton, avec des positions serveur récentes en ligne.

### 2026-11-18 — Obstacles masqués par le peloton (1.134.0-rc)

Base `d2601437af0366e5ee3eafa9b0d2bef5d4641a04`. Le jeu sélectionne une barrière ou un obstacle mobile sur la trajectoire à partir des positions et du cycle existants. Si une bille devant le joueur coupe la ligne de vue de la caméra, un repère ambré pointe vers la position réelle de l’obstacle. Le repère se retire quand la vue se libère ou que le joueur choisit une caméra haute. Le relevé du peloton à 10 Hz suffit à cette vérification. La caméra de poursuite utilise aussi la vitesse issue des positions serveur récentes en ligne.

### 2026-11-18 — Esquive à grande vitesse (1.135.0-rc)

Base `23a6ccffac553b95510f06586d60f32578cd8dd6`. Les chevrons turquoise apparaissent à l’approche d’un obstacle si un passage à portée de braquage est libre au niveau de l’obstacle et sur les huit mètres suivants. Le sondage réutilise le relevé à 10 Hz et les dimensions de la bille. Les mécanismes mobiles sont évalués selon leur position prévue au moment du passage. La caméra de poursuite élargit sa vue vers l’avant à vitesse élevée et cadre légèrement la voie indiquée. Le compteur et les effets de vitesse tiennent compte des positions serveur récentes en ligne. Les effets de bord se fondent progressivement et s’atténuent près d’une alerte.

### 2026-11-18 — Reprise de vitesse après les obstacles (1.136.0-rc)

Base `d3331c2ef5e3ba42dd9658c6eb51fdc49aa7c61c`. Le relevé existant du peloton associe chaque passage à une menace détectée sur la trajectoire et conserve le régime le plus bas jusqu’à la sortie de l’enchaînement. Deux augmentations consécutives de la vitesse au sol déclenchent un retour turquoise bref dans le compteur et les effets de bord. Le vent remonte légèrement dans le même mouvement. Les alertes et les impacts conservent la priorité dans le mix existant. Le turbo, un saut ou la perte des positions serveur interrompent ce retour.

### 2026-11-18 — Entrée sur la glace au milieu du peloton (1.137.0-rc)

Base `c5b1f69522daaf6d8432f02994bde93abba84b72`. Un contact avec la piste suivi de deux relevés sur la glace déclenche une onde bleue au point de contact et l’indication de surface près du compteur. La traînée standard prend brièvement la teinte de la glace. Le mix fait ressortir le roulement en abaissant le vent et les percussions pendant l’attaque du son cristallin. Les sons d’alerte et les chocs gardent la priorité. Le jeu réutilise la sonde de sol, le lot des ondes et les voix audio existants.

### 2026-11-18 — Sens de la dérive sur Glacier (1.138.0-rc)

Base `72a8d357b8531de1d8fcba000f798e4ae65c328e`. Le relevé de sol existant mesure le déplacement latéral par rapport à l’axe de la piste ou du pont. Une dérive continue d’au moins 150 ms affiche une flèche bleue à côté de la bille et rappelle sa direction près du compteur. Un changement de sens retire la flèche avant de confirmer le nouveau sens. Le signal cesse également en saut, sur le sol plus adhérent ou quand les positions serveur ne sont plus assez récentes. Le support reste visible en Économie et laisse libres les commandes tactiles.

### 2026-11-18 — Chocs sur la glace et reprise d’adhérence (1.139.0-rc)

Sur Glacier, un choc entre billes au sol affiche un éclair près de la bille et « HIT » au compteur, accompagné d’un claquement de verre. Le retour sur une surface adhérente affiche « GRIP », avec l’onde ambrée et le son boisé. Le HUD garde ces repères en mode Économie. Les contacts sont filtrés par la vitesse relative dans l’axe du choc. En multijoueur, le serveur détecte le contact et prévient uniquement le joueur concerné via le canal d’événements existant.

### 2026-11-18 — Premier volet de Glacier après la glace (1.140.0-rc)

Le premier volet tient compte du balayage sur toute la fenêtre de passage de la bille. En cas de danger, le HUD indique vers quelle voie se diriger et combien de temps il reste avant le premier contact possible. Il peut afficher la trajectoire du volet dès la reprise d’adhérence ou à la sortie de la plaque. L’alerte sonore est jouée une fois si la trajectoire est menacée et peut avancer sur la glace quand le temps de réaction à la sortie est court. La voie dégagée reçoit un repère calme, la trajectoire incertaine sans vitesse n’affiche pas de compte à rebours.

### 2026-11-18 — Repères de voie au premier volet de Glacier (1.141.0-rc)

Des chevrons ambrés soulignent les portions sèches de la voie centrale. Leur silhouette est vérifiée sur les planches réelles et écartée des obstacles avant le rendu. Les repères réutilisent le lot de peinture des sauts. En caméra de poursuite, le même emplacement reçoit un chevron à l’écran si une autre bille masque le marquage. Le repère s’efface quand la vue se dégage et laisse la priorité aux indications d’évitement existantes. La peinture et le repère restent disponibles en mode Économie.

### 2026-11-18 — Obstacle immédiat après le premier volet de Glacier (1.142.0-rc)

Les obstacles fixes proches de la sortie sont relevés à partir des dimensions de leurs colliders. Le jeu projette la trajectoire au sol jusqu’à 0,8 s pour afficher le premier plot, poteau ou bloc que cette trajectoire risque de rencontrer. Le compte à rebours vise l’entrée dans le volume de contact et peut apparaître avant le volet quand celui-ci laisse la voie libre. Le volet conserve la priorité lorsqu’il menace la trajectoire. Le repère réutilise le HUD et l’indication d’obstacle masqué existants.

### 2026-11-18 — Passage entre les obstacles à la sortie du premier volet (1.143.0-rc)

Sur les trois tracés de Glacier, la caméra de poursuite cadre une ouverture signalée par les chevrons turquoise existants. L’interface indique de quel côté elle se trouve. Le calcul tient compte de la dérive, du temps de réaction et de la capacité de braquage de la bille. Il vérifie le balayage du volet et sonde les colliders jusqu’à la sortie complète du passage. Si le volet menace la trajectoire ou si la bille est encore sur la glace, le repère d’ouverture reste masqué.

### 2026-11-18 — Visibilité du piston et de l’évent au retour du pont de Forge (1.144.0-rc)

Les prévisions du piston et de l’évent utilisent le premier instant où le danger est actif sur la trajectoire. L’alerte du piston couvre tout le passage de la bille, y compris une remontée après le milieu du passage. Un piston orange ou un évent jaune apparaît au-dessus de sa position réelle quand une bille du peloton le masque. Le pont conserve l’annonce du piston en aval et écarte l’évent de la voie principale qu’il contourne.

### 2026-11-18 — Dernière chicane et arrivée de Forge (1.145.0-rc)

Des chevrons turquoise indiquent des ouvertures locales entre les obstacles du dernier module. Les marques tiennent compte du volume d’une bille, de la rampe, du balayage des mécanismes et du dernier évent. Elles font partie du maillage existant et restent visibles en mode Économie. Un chevron à l’écran indique la marque lorsqu’une bille située devant la masque, sous réserve de laisser lisibles les alertes et le repère du joueur. La caméra de poursuite révèle la chicane à l’approche, puis recentre progressivement la vraie ligne d’arrivée après le dernier virage. Les panneaux d’arrivée de Forge sont rehaussés sur leurs deux poteaux latéraux.

### 2026-11-18 — Duels dans le dernier virage de Glacier (1.146.0-rc)

Les deux pans du dernier relevé portent des liserés turquoise côté piste et ambrés côté extérieur. Ils suivent le sol physique et réutilisent le lot des marques de saut, y compris en mode Économie. En caméra de poursuite, la vue se relève à l’approche et se centre sur le duo lorsqu’un duel est confirmé. La ligne d’arrivée entre dans le cadrage à la sortie du relevé. Le cadrage de réception garde la priorité en cas de saut.

### 2026-11-18 — Départ, premier passage et diamant turbo de Woodworks (1.147.0-rc)

La caméra de poursuite tient compte de l’entrée réelle du premier module pour dégager la vue au milieu du peloton. Après les commandes, le guide désigne les chevrons du passage. Un chevron à l’écran peut relayer le marquage s’il est masqué. Le HUD annonce le premier diamant après le module. Un éclair cyan indique sa ligne d’accès quand le peloton la masque et qu’aucun danger proche ne prend la priorité.

### 2026-11-18 — Du premier turbo à la bifurcation de Woodworks (1.148.0-rc)

Dans les derniers dixièmes de seconde, un diamant à portée garde la priorité sur l’annonce de la bifurcation. Quand la bille quitte cette ligne ou ramasse le turbo, le HUD revient au choix du parcours. Des flèches de poursuite reprennent les marquages turquoise de la piste et ambrés du pont quand des billes les masquent. La caméra suit l’axe du pont sur sa partie séparée, puis recommence progressivement à cadrer la piste au retour.

Les flèches ont été déplacées entre les rangées d’obstacles des trois tracés. La flèche ambrée pointe franchement vers le pont après la barrière de droite. Le test d’ouverture vérifie la place d’une bille sur les repères avec les colliders actifs.

### 2026-11-18 — Portes et jonction du pont de Woodworks (1.149.0-rc)

Les trois bandes de précision suivent le tablier et encadrent la largeur réellement prise en compte pour valider une porte. Le HUD annonce le numéro de la prochaine porte et indique comment se recentrer. À la jonction, le repère ambre suit la bille de l’autre voie. En solo, l’alerte compare les temps d’arrivée au raccord des deux voies. Les clients utilisent la proximité des billes répliquées. Le serveur conserve le calcul des portes franchies et des récompenses.

### 2026-11-18 — Retour du pont de Woodworks (1.150.0-rc)

La barrière extérieure rétrécit au raccord. Le bloc de slalom ou le poteau qui empiétait sur l’axe de sortie selon le tracé est décalé vers l’intérieur. Le HUD peut annoncer le premier obstacle sur la trajectoire en conservant la direction de la jonction. Après le raccord, le repère d’évitement indique un passage seulement si la bille peut l’atteindre et que ses colliders le laissent libre. Un avertissement à l’écran signale l’obstacle quand le peloton le masque.

### 2026-11-18 — Bras mobile et dépassements de Woodworks (1.151.0-rc)

Après le pont, la prévision couvre le balayage du bras pendant tout le passage de la bille. La direction d’évitement s’affiche si la bille peut rejoindre le passage et si un rival ne risque pas de l’occuper. Un pictogramme de balayage signale le bras lorsqu’il est masqué. Le repère du rival reste en course pendant l’alerte. Les notifications de dépassement encore actives réapparaissent dès que la trajectoire est libre.

### 2026-11-18 — Reprise de vitesse et dernière montée de Woodworks (1.152.0-rc)

Après le bras, le HUD conserve le suivi de la reprise de vitesse tant que le prochain obstacle reste à distance. Une flèche à côté du compteur accompagne l'accélération mesurée, y compris en mode Économie. La dernière montée porte des liserés sur ses deux pentes physiques. Un pictogramme de pente indique le relief quand une bille masque le marquage, et cède la place aux avertissements de conduite.

### 2026-11-18 — Duels et ligne d’arrivée de Woodworks (1.153.0-rc)

La caméra de poursuite cadre les deux billes et la ligne après la dernière montée. Les panneaux sont rehaussés et le damier est élargi. Le jeu interpole les instants de franchissement entre deux positions physiques pour départager les billes qui terminent dans le même pas. Le photo-finish tient compte de la trajectoire et écarte les rivaux éliminés.

Les tests de franchissement, de cadrage des duels, de variation de parcours et de moments de course passent. Le cadrage et la signalisation sont vérifiés sur des captures des trois tracés. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Photo-finish, classement et revanche (1.154.0-rc)

Le chrono s’arrête au franchissement. Le photo-finish apparaît après confirmation des deux arrivées et son écart au millième reste visible sur le classement, au-dessus des détails. Le bouton de revanche relance le tracé complet. L’entraînement ciblé se lance depuis la carte d’un secteur.

En ligne, les temps du serveur déclenchent le photo-finish. Le classement reste affiché pendant le compte à rebours jusqu’à la prochaine course. Si le salon n’a plus assez de joueurs, l’écran passe à l’attente et affiche le code des salons privés. Les tests couvrent le franchissement sur les trois circuits, la revanche complète, l’entraînement ciblé et le retour automatique sur la grille en ligne. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Aperçu du premier obstacle sur la grille (1.155.0-rc)

Pendant le compte à rebours, la grille affiche le circuit, la variante en cours et la distance entre la bille et l’entrée du premier module. Le schéma montre les mêmes passages que les chevrons menthe peints sur la piste, issus des dimensions des colliders. Au signal de départ, la barre de progression, le radar et les alertes de conduite reprennent leur place.

Les tests couvrent les neuf tracés, la revanche solo, le changement de tracé, la revanche en ligne et la reprise du radar au signal. Deux formats paysage ont servi à vérifier le rendu de la grille et la transition au signal. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Passages libres au premier obstacle (1.156.0-rc)

Sur Switchback et Gauntlet, le repère menthe reprend les ouvertures de la grille et tient compte du braquage disponible. La prévision suit les trajectoires voisines jusqu’à la sortie de la première rangée. Si un rival ferme les passages atteignables, le HUD conseille de garder le turbo pour la sortie. La caméra manuelle et les données réseau trop anciennes écartent le repère. Le client estime les vitesses à partir des positions envoyées par le serveur.

Les tests sur les six variantes couvrent les passages dégagés, les rivaux qui coupent la trajectoire, les billes hors du plan de roulement et l’effacement du repère à l’entrée. Les tests réseau vérifient les vitesses des répliques et l’arrêt du guidage sur des données périmées. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Relance après le premier module (1.157.0-rc)

Sur Gauntlet, le bloc droit du premier slalom et la bordure aval laissent davantage de place au peloton côté intérieur. Sur Switchback et Gauntlet, l’indicateur de reprise suit l’accélération mesurée après la dernière face du module, y compris lorsqu’un marteau prolonge l’obstacle. Le premier volet ou piston se signale à l’approche. Un risque de contact imminent peut prendre la priorité avant la sortie du module.

Sur les deux départs de Gauntlet reproduits à quarante billes avec le même scénario sans braquage, le passage deux mètres après la sortie est mesuré à 3,53 s contre 6,73 s sur la variante 2, et à 9,25 s contre 12,92 s sur la variante 3. Les validations couvrent les six variantes, la reprise sans turbo et l’ordre des avertissements. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Lecture du couloir après le premier piston de Gauntlet (1.158.0-rc)

Un chevron menthe confirme une ligne dégagée ou signale un écart atteignable. Le calcul vérifie le trajet jusqu’au-delà de la prochaine rangée, avec les obstacles physiques et le mouvement des rivaux. Si un obstacle menace la trajectoire et qu’aucune ouverture n’est confirmée, le HUD conseille de garder le turbo. Avant la bifurcation, le guidage repasse à l’indication du pont.

La prévision locale utilise la phase du bras tournant. En ligne, sa zone de balayage complète sert de marge quand la phase du serveur est inconnue. Les trois variantes sont vérifiées avec voie dégagée et voie occupée. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Trafic à la bifurcation de Gauntlet (1.159.0-rc)

Le HUD tient compte du mouvement des billes sur la ligne principale et à l’entrée du pont. Il met en avant la piste lorsque l’entrée du pont est occupée et que la bille est alignée sur la piste. Il rappelle la direction du pont quand la ligne principale est occupée et que le pont reste à portée de braquage. Si le trafic ferme ces options, le conseil est de garder le turbo. En ligne, une prévision dépend de vitesses de répliques suffisamment récentes. Si un obstacle menace la trajectoire avant la bifurcation, le HUD indique le trafic et réserve la consigne de pilotage à l’obstacle. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Du pont au premier portique de Gauntlet (1.160.0-rc)

Une fois la bifurcation franchie vers le pont, le HUD affiche le premier portique et donne le conseil de centrage d’après la courbe réelle. Le conseil reste visible au bord du tablier pendant la transition, puis s’efface au franchissement du portique. Deux lignes de pointillés ambre reprennent la largeur de la zone qui valide le passage. Leur géométrie suit le dévers du pont et réutilise le lot de marquages existant. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Trafic au premier portique de Gauntlet (1.161.0-rc)

Le HUD évalue le mouvement des rivaux sur le tablier avant et juste après le premier portique. Si une bille risque d’occuper le passage pendant le recentrage, le conseil de pilotage cède la place à une alerte qui invite à garder le turbo. Les positions et vitesses latérales sont évaluées par rapport à la courbe du pont. En ligne, un mouvement rival incertain affiche une invitation à surveiller le trafic. L’essai sur téléphone Android reste à faire.

### 2026-11-18 — Relais vers le deuxième portique de Gauntlet (1.162.0-rc)

Le deuxième portique prend le relais dès que la bille franchit le premier. Les pointillés ambre prolongent le couloir sur le tablier. Le HUD conserve l’alerte de trafic pendant la transition et prévient de nouveau du piston de sortie une fois le deuxième portique franchi. La cible affichée suit la position de la bille sur le pont. L’essai sur téléphone Android reste à faire.

### 2026-11-19 — Saut du dernier portique de Gauntlet

Le HUD annonce la rampe, puis utilise la vitesse de la bille pour estimer son alignement et sa hauteur au dernier portique. Le trafic garde la priorité. Le piston de sortie reprend le relais après le franchissement. Le HUD et la pause affichent la capacité réelle de 30 billes.

### 2026-11-19 — Lecture visuelle du dernier saut de Gauntlet

Sur la base `1d648e9`, la caméra de poursuite suit le tablier jusqu’au troisième portique puis rend progressivement le cadrage à la piste principale. La rampe foncée porte des chevrons ambre et les bandes latérales suivent sa face physique. Les crochets de réception se trouvent sur une portion de tablier vérifiée après le portique. Les flèches de retour commencent après la réception. Les matériaux et le marquage réutilisent les lots de rendu existants.

Le dernier portique continue de s’afficher si la bille est déjà en vol avant le bord de la rampe. La prévision de réception commence dans la fenêtre du déclenchement physique. Ce cas a été reproduit à 22 m/s sur le tablier.

Les six suites Godot ciblées couvrent les ponts, les trois variantes de Gauntlet, les contacts, la caméra et le relais du piston. Douze vues comparables par version ont été rendues en GL Compatibility à 1280 × 720. En vol, l’écart horizontal entre le centre du dernier portique et le centre de l’écran est passé d’environ 39 pixels à moins d’un pixel dans les trois variantes. Cette mesure est issue du rendu logiciel sur ordinateur.

### 2026-11-19 — Mesure du saut final de Gauntlet

Le rapport FPS affiche **GAUNTLET BRIDGE JUMP** sur Gauntlet. La fenêtre débute quatre mètres avant le centre de la rampe et se termine cinq mètres après le troisième portique. La mesure suit le tablier et le vol du joueur. Les images de la piste basse restent hors de cette ligne. Le rapport mesure aussi la jonction dans sa fenêtre habituelle.

Avec Godot 4.5.1, la suite de télémétrie vérifie l'approche, le vol, la réception et l'exclusion de la piste basse sur les trois variantes. Les suites de raccourcis, de contact aérien, de chronométrage et de pause passent également.

### 2026-11-19 — Jonction du pont de Glacier

La caméra de poursuite suit le tablier, puis rejoint les flèches peintes sur la piste. L'ajustement se réduit à l'approche de la jonction. Sur les quinze vues comparées par version à 1 280 × 720 dans Godot 4.5.1 GL Compatibility, l'écart horizontal médian de la prochaine flèche au centre de l'écran passe de 18,6 à 6,5 pixels. Ces vues ont été rendues sur ordinateur.

À l'approche de la jonction, le HUD affiche **MAIN TRAFFIC** ou **MAIN PACK** et **SAVE BOOST** si des rivaux convergent vers la sortie. Dès que la jonction se libère, le conseil de centrage et l'annonce du volet reprennent leur place. Les essais couvrent les trois variantes, les deux côtés de la jonction, les caméras manuelles et le passage de deux rivaux à un seul puis à une voie libre.

### 2026-11-19 — Lisibilité des objets rares

Turbo, saut, onde de choc et dash stabilisé ont chacun une silhouette, un symbole et une couleur. Le même symbole s'affiche sur le HUD lorsqu'une bille masque l'approche d'un objet à portée. Les avertissements de danger gardent la priorité et le repère disparaît après une collecte validée. Chaque objet utilise un maillage à une surface, avec son libellé.

Les suites Godot vérifient les neuf tracés, les positions solo et réseau, la collecte réservée aux humains, les avertissements avant un obstacle et le repère du tutoriel au milieu du peloton.

### 2026-11-19 — Activation des quatre objets rares

Le turbo déploie deux traînées cyan, le saut lève des chevrons dorés, l'onde de choc s'étend au sol et le dash stabilisé resserre deux guides verts. Le jeu réutilise deux maillages d'effet et coupe leur rendu en Économie. Une collecte validée déclenche le même retour visuel et sonore en solo et chez le client en ligne. Les doublons réseau n'enclenchent pas une deuxième animation.

Quatre sons courts sont synthétisés à l'initialisation et jouent dans les canaux existants. Les alertes de danger baissent le volume des sons d'activation. Les tests Godot couvrent la collecte, le rayon physique de l'onde, le rejeu réseau, les changements de qualité, la pause et la priorité sonore des dangers.

### 2026-11-19 — Turbo et dash au milieu du peloton

Les traînées cyan du turbo et les guides verts du dash stabilisé suivent la bille pendant l'activation. Le symbole apparaît dans le badge du joueur, y compris en mode Économie, et disparaît à la fin de l'animation. Il tient dans la place habituelle du badge.

Dans un scénario à 30 billes reproduit sur les trois circuits à 1 280 × 720 sur ordinateur, le centre des effets est passé de 50 à 74 pixels d'écart à moins de 5 pixels de la bille, 160 ms après activation. Les tests couvrent le suivi après collecte solo ou confirmation en ligne et le passage par le mode Économie.

### 2026-11-19 — Billes touchées par l'onde de choc

Deux chevrons violets suivent brièvement chaque bille qui reçoit l'impulsion. Ils restent visibles en mode Économie. Le repère se décale près du badge joueur et s'efface s'il masque une alerte de danger. En ligne, le serveur transmet les identifiants des seules billes qu'il a déplacées. Le message de collecte d'origine reste compatible dans les deux sens avec la version précédente.

Les trois circuits ont été capturés à 30 billes en modes Équilibré et Économie. Les essais WebSocket locaux ont vérifié la livraison des impacts, ainsi que le comportement avec un ancien client ou un ancien serveur.

### 2026-11-19 — Réceptions sur les rampes et Super Jump

Les repères peints rendent les zones d’atterrissage des rampes plus lisibles. Après une collecte de Super Jump, un losange doré suit le premier contact prévu avec une surface praticable en caméra de poursuite, en Économie comme en Équilibré. En ligne, il part des instantanés frais après le décollage. Le test physique solo et l’essai à deux clients WebSocket ont réussi. [PR #50](https://github.com/dbrckk/Marble-race-/pull/50) · [PR #51](https://github.com/dbrckk/Marble-race-/pull/51)

### 2026-12-17 — Défi du jour, menu retravaillé et réparation du build (1.164.0-rc)

- Fusion dans `main` : `4222262` (correctif d'inférence `track_fx.gd` : `c21ccb0`). [Workflow GitHub Actions 50181345326](https://github.com/dbrckk/Marble-race-/actions/runs/50181345326) : **succès**.
- **Défi du jour** local et déterministe (`scripts/daily_dash.gd`) : même circuit, tracé et bonus pour tous chaque jour civil, série locale, enregistrement `[daily]` sans effet sur records, déblocages, maîtrise ou ligue ; bouton `SHARE RESULT` sur les résultats.
- Menu principal refondu (titre, cartes de circuit par biome, jetons de statistiques, carte Défi du jour, conseil contextuel), vignette d'objectif et étalonnage colorimétrique léger en course.
- Nouveau test `tests/daily_dash.gd` câblé dans `verify.yml` ; trousseau de lancement Play et captures de fiche ajoutés.
- Validation locale : 61 suites sans tête mappées passent avec un `XDG_DATA_HOME` propre ; l'exécution locale à 4 travailleurs a signalé `arcade_items` sur une assertion de collecte sensible au minutage, non reproduite seule.

### 2026-12-17 — Bibliothèque sonore reconstruite et mix audible (1.165.0-rc)

- Fusion dans `main` : `64c9c5e`. [Workflow GitHub Actions 50185333702](https://github.com/dbrckk/Marble-race-/actions/runs/50185333702) : **succès**.
- `tools/generate_soundtracks.py` synthétise toute la musique et les boucles : trois scores de 12 mesures à 112 BPM (Woodworks fa majeur marimba/Rhodes, Glacier si mineur cloches de verre, Forge ré mineur basse saturée et anvil), thème de menu stéréo, percussion adaptative, boucles stéréo vent/roulement/pont/mécanisme et six repères tonaux (turbo, départ, décompte, point de passage, arrivée, fanfare).
- Boucles rendues en circulaire (queues, réverbération et écho passent la jointure), maîtrisées à une cible EBU R128 mesurée : -16,1 LUFS Woodworks/Glacier, -15,6 Forge, -16,1 menu, -18,4 percussion, -18,3 vent, -19,3 bois, -17,2 à -18,8 ponts, -19,3 mécanisme ; limiteur doux sous -1 dBFS, aucun écrêtage, jointure 0,17–0,43× (bruit seul au-delà).
- Formats : Vorbis 44,1 kHz stéréo pour le menu, la percussion et les boucles ; WAV 22,05 kHz mono (QOA) conservé pour les trois scores dans le budget mémoire existant (`biome_soundtracks` vérifie 567 000 trames par score, empreintes distinctes, < 3,5 Mo).
- `scripts/audio.gd` : `MUSIC_TRIM_DB=20`, `PERC_TRIM_DB=14`, `AIR_TRIM_DB=24`, `ROLL_TRIM_DB=18` rendent le fond audible à côté des impacts ; toutes les règles de priorité, atténuations, fondus, crossfades et sourdine restent inchangées (la montée du vent passe à 26 dB/s pour atteindre sa cible dans la même fenêtre).
- Nouveau test `tests/audio_mix.gd` (niveaux du fond en course, silence sur sourdine) câblé dans `verify.yml`. `biome_soundtracks`, `race_feedback`, `airtime_director`, `pack_dynamics` : succès. Validation locale 61 suites : 60 succès dans l'exécution parallèle, `arcade_items` repasse seul avec un `XDG_DATA_HOME` propre.

### 2026-12-17 — VFX léger : anneau d'allumage du turbo (1.166.0-rc)

- `scripts/airtime_director.gd` : `BOOST_IGNITION` / `BOOST_PULSE_LIFETIME = 0.44 s` réutilise le lot instancié de trois anneaux existant : `boost_ignite()` sonde le vrai sol (une sonde unique à l'appui), trace un anneau cyan (teinte mixée au biome) qui s'étend puis s'efface, et ne fait rien en l'air, en Économie ou si l'appui est maintenu. `scripts/game.gd` appelle le déclencheur uniquement sur un front montant en course.
- Nouveau test `tests/boost_vfx.gd` : appui au sol = une sonde + un anneau (index 0, durée 0.44 s), appui maintenu sans nouvel anneau ni sonde, Économie sans anneau mais boost conservé, bille en l'air sans anneau, expiration de l'anneau. Câblé dans `verify.yml`.
- Aucun nouvel appel de dessin, aucun nouveau corps physique, aucun changement de physique, de réseau ni de classement.

### 2026-12-17 — Publicité interstitielle cadencée et sûre par défaut (1.167.0-rc)

- `scripts/ad_pacing.gd` (logique pure, non persistée) : un candidat après 3 courses solo terminées, au moins 180 s après le précédent, 5 par session maximum ; `note_shown()` remet le compteur et le délai à zéro ; les deltas non finis ou négatifs n'avancent rien.
- `scripts/monetization_bridge.gd` : `interstitial_unit_id` optionnel dans `monetization_config.cfg` ; chargement de l'interstitiel seulement après consentement UMP, initialisation Mobile Ads et présence du singleton/des scripts natifs (sinon inactif, comme le chemin récompensé testé). `can_show_interstitial()` exige consentement, annonce chargée, aucune autre annonce à l'écran. `maybe_show_interstitial(true)` compte la course puis ne montre que si `eligible()` et l'annonce est prête ; `show_interstitial()` appelle `pacing.note_shown()` avant l'affichage et `_interstitial_closed()` détruit l'annonce et recharge.
- `scripts/game.gd` : seul `return_to_menu()` depuis l'écran de résultats d'une course solo terminée (hors ligne, joueur `finished`) appelle `maybe_show_interstitial(true)` ; aucun autre retour au menu, abandon, course en ligne ou DNF ne compte.
- Nouveau test `tests/ad_pacing.gd` câblé dans `verify.yml` : arithmétique de cadencement, plafond par session + remise à zéro au relancement, garde-fous de consentement/chargement/écran occupé, inactivité sans SDK, comptage unique à la sortie des résultats. `freemium_skins`, `end_to_end`, `ui_regression`, `daily_dash`, `smoke`, `race_feedback`, `pause_lifecycle`, `career`, `woodworks_opening` : succès.
- Aucun nouvel appel de dessin, aucune donnée collectée sans SDK, aucun ID en dépôt.

### 2026-12-17 — Finition du menu principal : colonne unifiée et sélection lisible (1.168.0-rc)

- `scripts/hud.gd` : carte de fond `MenuOptionsBacking` (Panel décoratif, `mouse_filter = IGNORE`) derrière la grille des six options pour aligner la colonne droite sur l'emprise du panneau gauche ; les cartes de circuit ne gardent le liseré de biome que sur la tranche gauche (plus de contour complet coloré) ; seule la carte sélectionnée porte un contour ambre complet de 2 px ; légendes de jetons de statistiques à 12 px.
- Vérification : capture 1280×720 du menu (`menu_woodworks`, `menu_glacier`, `menu_forge`, `perks`) relue, `ui_regression`, `touch_controls`, `course_briefing`, `daily_dash`, `smoke`, `ad_pacing` : succès. Aucun changement de zone tactile ni de rect de bouton.

### 2026-12-17 — Kit Play Store rafraîchi depuis la build (1.169.0-rc)

- `tools/capture_showcase.gd` enregistre en plus `race_{0,1,2}_clean.png` : HUD masqué, étiquettes `Label3D` masquées, traitement figé (`PROCESS_MODE_DISABLED`) le temps de la capture puis restauré. `tools/build_store_assets.py` utilise la vue propre pour la bannière 1024×500, avec repli sur `race_0_a.png`.
- `docs/store/` régénéré : `phone/01..06` (1920×1080), `feature_graphic_1024x500.png`, `icon-hero-512.png`, `boot_splash.png` ; icône 512 inchangée. Relecture des captures : menu unifié et carte d'options alignée, bannière sans HUD ni texte fantôme.
- Aucun changement de gameplay, de rendu en jeu ni de test ; le workflow reste à 66 étapes.

### 2026-12-18 — Passe lentille plein écran, FXAA-lite et contraste lumière (1.170.0-rc)

- `shaders/screen_post.gdshader` (nouveau) : un seul quad plein écran sur `CanvasLayer` 0, sous le HUD (`CanvasLayer` 1). Lecture unique du backbuffer (+ 4 sondes de luminance pour l'anti-crénelage FXAA-lite) : courbe S filmique, teinte + split-tone des ombres par biome, vignette radiale, aberration chromatique latérale, grain (Ultra), `pulse` 0→1 piloté par le boost et la vitesse de pointe. En Économie, le nœud est masqué : aucune lecture de backbuffer.
- `scripts/game.gd` : `ScreenFinish` remplacé par `ScreenPost` (`screen_post_rect`, `screen_post_material`), `SCREEN_GRADES` par biome (Woodworks chaud / Glacier cyan-violet / Forge ambre-suie), `_update_screen_pulse(delta)` avec écriture d'uniform par seuil ; `_apply_graphics_quality()` règle les paramètres par palier (Économie masqué, Équilibré FXAA léger + aberration 0,0009, Ultra grain 0,011 + aberration 0,0016).
- Contraste lumière : énergie de la lumière clé 1,26–1,30 et `light_specular` 0,62, énergie ambiante 0,41–0,43, énergie de contre-jour 0,30–0,36 et spéculaire nulle ; réglages d'environnement adoucis pour ne pas doubler la saturation ; ombres de contact plus présentes (alpha 0,56). Aucune lumière, carte d'ombre ni appel de dessin 3D ajouté.
- Nouveau test `tests/screen_post.gd` : couche sous le HUD, `mouse_filter` ignoré, shader attendu, Économie masqué + pulse remis à zéro, valeurs Équilibré/Ultra, rethème par biome via `set_track`, montée/retour du pulse. Captures 1280×720 relues : HUD net, pas de frange, scène plus riche ; réglages affinés (vignette 0,33–0,34, Glacier exposition 1,01, Forge contraste 1,06) après relecture (bords qui s'écrasaient).
- Suites liées : `adaptive_graphics`, `world_depth`, `visual_polish`, `performance_budget`, `smoke`, `ui_regression`, `race_feedback` : succès.

### 2026-12-18 — Projecteur de héros sans ombre (1.171.0-rc)

- `scripts/game.gd` : `PlayerHeroSpot` (`SpotLight3D`, `shadow_enabled=false`, portée 14 m, angle 29°, spéculaire 1,0) créé dans `_make_environment()` ; `HERO_LIGHT_OFFSET`/`HERO_LIGHT_LOOK_AHEAD`/`HERO_LIGHT_COLORS`/`HERO_LIGHT_ENERGIES` par biome (1,50 / 0,85 / 1,15 ; ×1,08 en Ultra ; premier réglage 0,95/0,95/1,05 à 34° jugé trop diffus sur les bois chauds puis resserré). `_apply_graphics_quality()` règle teinte et énergie de base (0 en Économie, spot masqué) ; `_update_hero_light(delta)` activé en `COUNTDOWN`/`RACING` seulement, snap à la première frame active puis suivi amorti (`1-exp(-9 Δ)`), `look_at` vers la piste en avant du joueur, extinction dans les menus, après l'arrivée et en cas d'élimination. Aucune carte d'ombre, aucun appel de dessin.
- Nouveau test `tests/hero_light.gd` : nom/parent, ombre désactivée, masqué au menu, Économie sans spot, énergie du palier, snap puis suivi amorti, orientation vers le sol et vers l'avant, libération à l'arrivée/élimination, rethème par biome et gain Ultra, actif dès le décompte. Câblé dans `verify.yml`.
- Suites liées : `adaptive_graphics`, `world_depth`, `visual_polish`, `performance_budget`, `smoke`, `race_feedback`, `pack_dynamics`, `airtime_director`, `screen_post`, `ui_regression` : 10/10 succès. Captures 1280×720 relues pour valider le pool lumineux.

### 2026-12-18 — Pack PBR authored (scans CC0) pour les surfaces (1.172.0-rc)

- Sources libres CC0 1.0 vérifiées par téléchargement direct : Poly Haven `wood_planks` (albedo/nor_gl/rough 1K JPG) et ambientCG `Ice004` + `Metal011` (Color/NormalGL/Roughness 1K JPG). `tools/build_pbr_pack.py --source <dossier>` fabrique `assets/textures/pbr/{wood,ice,alloy}_detail_albedo_rough.png` (RGBA : albedo retonalisé autour des moyennes procédurales d'origine — bois 0,80, glace 0,90, alliage 0,87 —, A = rugosité étirée dans la bande du fini ; 1024² bois/glace, 512² alliage) et `*_detail_normal.png` (normales OpenGL, gain 1,80/1,85/1,40, brossage anisotrope authored pour l'alliage : stries verticales albedo/rugosité/pente de normale, graine fixe). Retake après relecture des captures : le premier passage (bois contraste 0,95× la déviation source, glace 0,90× avec moyenne 0,87) rendait le pont « flou sans seams » et la piste Glacier olive/muddy ; `sd_gain` ajouté par jeu (bois 2,5×, moyenne 0,82 : relu « PASS, planches réelles » ; glace 0,45×, moyenne 0,93, chroma 0,75, teinte (0,93/0,985/1,05), tuile ~5,6 m ; alliage 0,95×, relu « richesse longitudinale, sheen doux, pas d'artefact »). BUG corrigé après deux relectures « olive/muddy » : la teinte multipliait le rouge après le clip et faisait déborder le canal bleu à l'écriture uint8 (0,60 moyen, écart-type 0,48, pixels jaune-verts) — re-clip après teinte, la glace relue « passe givre clair et froid ». Le caractère glace vient de l'albedo clair + normale (gain 1,85), rugosité/clearcoat et spéculaire.
- `shaders/wood.gdshader` réécrit : un seul couple de samplers `surface_albedo` (source_color, alpha = rugosité) / `surface_normal` (hint_normal) ; mapping planaire en mètres par fini (~3,3 m bois, ~5,6 m glace, ~2,4 m alliage) ; `ALBEDO = timber_color * albedo` (palette calibrée conservée) ; relief lissé à l'horizon, coupé à `visual_quality < 0,5` (Économie) ; `ROUGHNESS` lue dans alpha avec bandes par fini, `CLEARCOAT` glace, `METALLIC 0,32` + `SPECULAR 0,46` alliage ; `SURFACE_NORMAL_STRENGTH = [1,35, 1,5, 1,0]`.
- `scripts/game.gd` : `SURFACE_ALBEDO`/`SURFACE_NORMAL`/`SURFACE_NORMAL_STRENGTH` par biome, `_wood_mat` lie le jeu du fini (`selected_track` si route, sinon 0 pour les pièces/bois) ; `oak_*` retirés du shader (les PNG historiques `oak_albedo/oak_normal` restent présents car `tests/smoke.gd` vérifie leur import), commentaire d'en-tête mis à jour.
- Imports Godot régénérés (`--headless --editor --quit`) avec `mipmaps/generate=true` et `process/fix_alpha_border=false` pour les albedos RGBA.
- Nouveau test `tests/pbr_surfaces.gd` : ressource liée par biome, `surface_finish`, force de normale, résolution 1024/512, mipmaps présents, alpha détecté, rugosité moyenne dans la bande du fini, cache de matériau, bois de salle toujours fini 0, bascule relief Économie/Équilibré. Suites liées : `smoke`, `world_depth`, `visual_polish`, `adaptive_graphics`, `screen_post`, `performance_budget`, `hero_light`, `race_feedback` : 8/8 succès.
- Licence consignée dans `assets/licenses/ASSET-SOURCES.md` (CC0 1.0 ; seuls les PNG packés sont livrés, pas les originaux).

### 2026-12-18 — Relief émaillé des jouets peints : micro-normale procédurale (1.173.0-rc)

- `tools/generate_lacquer_micro.py` produit en plus `assets/textures/lacquer_normal.png` (256², tuile, RNG séparé pour laisser `lacquer_micro.png` identique) : bruit périodique FFT à trois échelles (pelure d'orange 1,6 px, ondulation large 5,5 px, micro-grain 0,8 px) + stries de frottement étirées (1,1×9,0) ; pente RMS normalisée à 0,16, encodage 0,5+0,5n (moyenne 127,5/127,5/253,5, écart 15,4/12,6/1,6 mesuré).
- `shaders/lacquer.gdshader` : `micro_normal` (hint_normal) + `normal_strength` ; échantillonnage `textureGrad` sur les mêmes coordonnées triplanaires `uv*grain` que `micro_texture`, mélange au plat par `detail`, coupé si `visual_quality <= 0,5` ou détail nul : le relief n'ajoute aucun sampler en Économie et zéro appel de dessin.
- `scripts/game.gd` : `LACQUER_NORMAL` préchargé, `_lacquer` lie `micro_normal`, `_configure_lacquer` règle la force par biome (bois 0,55 / glace 0,5 / forge 0,85).
- `.gitignore` : whitelist `!/assets/textures/lacquer_normal.png.import` ; import régénéré avec mipmaps.
- Nouveau test `tests/lacquer_normal.gd` : liaison par biome, `micro_texture` intact, force par biome, cache, bascule `visual_quality` Économie/Équilibré, 256² + mipmaps, normale centrée avec variance non nulle et bleu dominant. Suites liées : `visual_polish`, `world_depth`, `smoke`, `pbr_surfaces`, `adaptive_graphics` : 5/5 succès. Captures 1280×720 relues avant commit.

### 2026-12-18 — Monuments de biome modélisés dans Blender, cuits en MultiMesh (1.174.0-rc)

- **Blender 4.5.18 LTS installé** dans `/opt/data/tools/blender` (archive officielle linux-x64 + bibliothèques X11/GL manquantes `libSM`/`libICE`/`libglvnd` extraites de .deb Debian trixie dans `libs/`, `LD_LIBRARY_PATH`). Mode `--background --factory-startup` validé (`BLENDER_OK`).
- `tools/blender_hero_models.py` (original, exécuté par Blender headless) : tour à colombages bois 10 pans (socle pierre, galerie à poteaux, toiture cuivre à 3 étages, porte/arche, fenêtres chaulées, essieu + moyeu avant aligné sur les pales animées), grappe de cristaux glace 6 pans (bloc étagé + aiguille 5,80 m, 8 spires inclinées, éclats de base, cristaux flottants), fournaise forge (plinthe à boulons, chaudière à 3 cerclages cuivre + rivets, foyer à grille chaude, évents latéraux, tirants, cheminée à colerette et gorge sombre, conduites arrière avec colliers toriques). Matériaux nommés `hex_RRGGBB` → teinte sRGB par sommet.
- Export GLB Y-up, 2 808 / 1 120 / 3 572 sommets après éclatement des normales (tous < 5 000), empreintes 2,01×2,11 / 3,26×2,76 / 2,17×2,17 m (< 5,4), hauteurs 4,94 / 5,80 / 5,05 (≈ HERO_HEIGHTS), centrés sur l'ancre.
- `tools/bake_authored_heroes.gd` fusionne chaque GLB en **un seul ArrayMesh `.res`** (couleur par sommet = nom de matériau → `Color(hex)`, modulation facette identique à l'ancien `_append_tinted`) ; `BiomeSignature.AUTHORED_HEROES` + `_authored_hero(theme)` chargent le `.res` si surface unique avec normale/couleurs/normales valides, sinon repli sur le générateur procédural. MultiMesh 12 instances, matériaux `dark/accent`, pales/colliers/anneaux animés et budget 3 lots GPU inchangés.
- Nouveau test `tests/authored_heroes.gd` : source `.glb` présente, `.res` utilisé et caché, 1 surface, 500 < sommets < 5 000, indices valides couvrant tous les sommets, palette ≥ 8 tons (17/12/17), normales unitaires, empreinte < 5,4 m, hauteur conforme à HERO_HEIGHTS, centrage vertical, unicité des trois maillages, garde de repli. Suites liées : `biome_signature`, `visual_polish`, `world_depth`, `performance_budget`, `smoke`, `adaptive_graphics` : 6/6 succès.
- `tools/preview_authored_heroes.gd` (outil dev, rendu Xvfb/llvmpipe 1280×720) : planche des 3 maillages avec le matériau à couleurs de sommets du jeu. Relectures : tour et fournaise validées (« intentional stylized assets »), cristaux d'abord rejetés (éclats flottants, embouts de neige décalés, base de colonne trop haute) → embouts recalculés sur l'axe des spires, spires ancrées au bas du socle neige (y=-2.42..-2.45), colonne principale descendue à -2.28 ; relecture finale « cohésion forte, ancrée au socle, aucun coin détaché ».
- Aucune nouvelle lumière, aucun nouvel appel de dessin ; `.glb` sources + `.res` cuits versionnés, œuvre originale (le binaire Blender GPL n'est pas redistribué).

### 2026-12-18 — Rotor d'éolienne modélisé dans Blender (1.175.0-rc)

- `tools/blender_hero_models.py` : nouveau constructeur `windmill_sail()` → `assets/models/sail_woodworks.glb` (406 verts Blender) : mât fuselé 3,30 m + pointes à 4 pans (1,78 m), traverse arrière, moyeu cuivre 12 pans + bossage laiton + 4 boulons, par voile : lisses haute/basse et lisse externe, deux rangées de toile crème bicolores, liston côté mât, 3 nervures, gousset cuivre. Palette 8 tons bois/cuivre/toile.
- `tools/bake_authored_heroes.gd` : 4e source, cuit `sail_woodworks.res` — 1 228 verts, 692 triangles, palette 8, AABB 1,09×3,82×0,30 m, centré sur l'axe du moyeu.
- `scripts/biome_signature.gd` : `AUTHORED_SAIL` + `_authored_mesh(path)` factorisé (validation surface unique/normales/couleurs) ; `windmill_blade()` préfère le `.res` cuit et garde l'ancienne pale procédurale en repli ; `_authored_hero()` passe par le même validateur. Les 24 instances animées du détail, le matériau `accent` à couleurs de sommets et les budgets inchangés.
- `tests/authored_heroes.gd` étendu : `.glb` présent, `.res` utilisé et caché, 1 surface, 200 < sommets < 4 000, palette ≥ 6, envergure 3,4–4,2 m, épaisseur < 0,8 m, moyeu centré, ressource manquante → repli nul. Suites liées : `biome_signature`, `smoke`, `visual_polish`, `world_depth`, `performance_budget` : 5/5 succès.
- Aperçu dev du rotor croisé + capture de jeu 1280×720 de contrôle ; kit Play Store re-régénéré.

### 2026-12-18 — Détails animés Glacier & Forge modélisés dans Blender (1.176.0-rc)

- `tools/blender_hero_models.py` : deux constructeurs de plus → `assets/models/detail_ice_branch.glb` (94 verts Blender) : spire 5 pans 2,90 m, manchon minéral bleu foncé, anneau de neige à 7 pans, bandeau givré, épaule de neige bosselée + chapeau blanc, deux bourgeons latéraux ; palette 7 tons glace. `detail_forge_collar.glb` (604 verts Blender) : 4 tores étagés (acier suie, bandeau cuivre, lèvre ambre chaude, cerclage laiton), 3 blocs de serrage cuivre, 21 têtes de boulons en 2 rangées (9 grosses + 12 petites) ; palette 7 tons cuivre/ambre/acier.
- `tools/bake_authored_heroes.gd` : 5e/6e sources → `detail_ice_branch.res` (308 verts, 152 tris, palette 7, 0,90×2,92×0,84 m) et `detail_forge_collar.res` (1 828 verts, 1 112 tris, palette 7, 1,78×0,26×1,74 m), tous < 5 000 sommets.
- `scripts/biome_signature.gd` : `AUTHORED_DETAILS = {1: ice_branch, 2: forge_collar}` ; en biome 1/2, si le `.res` est valide, `accent.albedo_color = WHITE`, `vertex_color_use_as_albedo = true`, `vertex_color_is_srgb = true` (palette par sommet visible) tout en gardant émission/énergie par biome ; sinon repli cône/tore. Les 36 / 24 instances animées, `detail_bases`, `custom_aabb` et l'émission MC restent inchangés ; biome 0 garde le rotor voile authored.
- `tests/authored_heroes.gd` étendu (section scène réelle) : pour biome 1 et 2, `details.multimesh.mesh.resource_path` = `.res` attendu, 1 surface, couleurs = sommets, budget, palette ≥ 5, matériau `vertex_color_use_as_albedo/is_srgb` + émission active, nombre d'instances 36/24, `use_colors` désactivé ; biome 0 = voile + tour authored. Suites liées : `biome_signature`, `smoke`, `visual_polish`, `world_depth`, `performance_budget`, `adaptive_graphics` : 6/6 succès.
- Aperçu dev (spurs courbés + colliers) relu : « assets low-poly intentionnels, pas de pièce détachée », boulons renforcés après relecture (taille + rangée supplémentaire) et épaule de neige ajoutée pour casser l'effet « pointe de flèche ». Capture de jeu 1280×720 de contrôle + kit Play Store re-régénéré.

### 2026-12-18 — Kit d'obstacles (poteaux & blocs) habillé dans Blender (1.177.0-rc)

- Revue art-directeur de la frame Woodworks : les pires éléments restants = kit d'obstacles « flat-colored blockout » (poteaux crème nus, caisses pastel sans relief), lisibilité HUD, encombrement avant. Lot choisi : habiller les **4 batches GPU existants** `PremiumObstacleFinishes` sans toucher collisions, comptes ni draws.
- `tools/blender_hero_models.py` : 4 constructeurs → `detail_bumper_band.glb` (3 tores 18/16 pans : bande chromée, lèvre basse, collier haut + 8 diamants facettés), `detail_bumper_cap.glb` (chapeau étagé 20 pans, lèvre blanche, anneau intérieur gris foncé, dôme central, 6 repères radiaux), `detail_block_top.glb` (espace unité : dalle arrondie, cadre périphérique blanc surélevé, panneau central gris foncé, 4 plots d'angle, boss central + téton), `detail_block_foot.glb` (plinthe biseautée, lèvre haute, 2 bandes moulées sombres, 4 patins d'angle).
- Cuisson (`bake_authored_heroes.gd`) : **460 / 382 / 656 / 624 sommets** (632 / 540 / 400 / 288 tris), 1 surface, palettes 4–5, AABB : bande 2,22×0,25×2,22 m (rayon 1,11 ≤ 1,12 d'origine), cap 1,58×0,24 m, plaque 0,99×1,19×0,99 (relief +0,70 unité), pied 1,00³.
- `scripts/obstacle_finish.gd` : `AUTHORED_MESHES` + `_authored(batch, fallback)` (valide 1 surface + normales + couleurs, sinon primitive d'origine) ; `_make_batch` pose `material_override` (plus `geometry.material`, incompatible ArrayMesh) et `vertex_color_is_srgb = true` ; couleur des semelles éclaircie `#384047` → `#46515e` pour révéler les moulures. `use_colors`, `instance_count` (72 poteaux ×2 bandes, 72 capuchons, 64 plaques, 64 semelles), cast_shadow OFF et `get_child_count()==4` inchangés ; masquage Économie inchangé.
- Nouveau test `tests/obstacle_details.gd` (câblé `verify.yml` + citests) : chemins `.res`, 1 surface, budgets (640/640/900/760), indices complets, normales, palettes ≥ 3, `use_colors` + comptes, matériau sRGB à couleurs de sommets, AABB/silhouettes, repli primitive. Suites liées : `obstacle_details`, `smoke`, `visual_polish`, `performance_budget`, `world_depth`, `adaptive_graphics`, `biome_signature`, `ui_regression` : 8/8 succès.
- Aperçus dev : 1re passe recalée (« trimines trop fines, orientation écrasant les dessus ») → reliefs doublés, cadres/plots éclaircis, rainures assombries, tores 18 pans, diamants affinés → 2e lecture : « **Pass** — lecture jouet/bumper cohérente, pas de casse géométrique ; polissage contraste » → repères/anneaux du capuchon et rainures du pied renforcés.

### 2026-12-18 — Silhouettes de bord de piste en Blender pour les 3 biomes (1.178.0-rc)

- Revue art-directeur : « dark blocky backdrop », « light-green cone », « white shapes » = les deux batches voisins de 36 instances chacun (`SignatureWorldSpires`, `WorldAccentForms`) étaient encore des primitives (cônes 9/5/7 pans + secondaire 2,2 m).
- 6 constructeurs Blender (`tools/blender_hero_models.py`) : `spire_woodworks` (pin : flare racinaire 8 pans, tronc écorce 7 pans, 5 étages de branchages 8/8/8/7/7 pans + pointe pâle 6 pans), `shrub_woodworks` (buisson 5 icosphères + tronc), `spire_glacier` (cristal principal 6 pans 3,55 m, manchon minéral, collier neige 7 pans, bandeau givré, capuchon 6 pans + 3 éclats latéraux ancrés), `shrub_glacier` (petit cristal + 2 bourgeons + capuchon), `spire_forge` (plinthe 8 pans, fût 10 pans, cerclage cuivre, bague chaude, 4 regards lumineux, fût sup. 10 pans, lèvre cuivre, couronne 9 pans, lèvre terre cuite, gorge sombre 9 pans), `crown_forge` (col 9 pans, lèvres cuivre/chaude, évasement 9 pans, 4 ouïes, gorge + lèvre).
- Cuisson (`bake_authored_heroes.gd`, 12 sources) : **328 / 96 / 282 / 204 / 648 / 534 sommets**, 1 surface, palettes 8/6/8/6/10/7, AABB : ≤ 1,64 m de large × 3,76–3,78 m (spires) et ≤ 0,87 × 1,70–2,18 m (accents) — dans les enveloppes d'origine.
- `scripts/track_universes.gd` : `AUTHORED_SPIRES` / `AUTHORED_ACCENTS` + `_authored_silhouette(path)` (1 surface + normales + couleurs, sinon primitive). Matériau peint unique par biome (blanc, couleurs de sommets sRGB, rugosité/métal [0,72,0,30,0,50]/[0,0,10,0,42], émission douce 0,22 pour Glacier/Forge — 0,16 après aperçu, remonté à 0,22 sur relecture « émission discrète ») posé en `material_override`. Le buisson Woodworks passe à l'échelle (0,95, 0,90, 0,95) (empreinte 0,42 < 0,82 m de la grande spire, clearance pont inchangée) ; autres transforms inchangés ; toujours 8 enfants/lot, 36 instances, ombres OFF, visibles en Économie.
- Aperçu dev 3/4 des 6 pièces : « intentionnels, cohérents, approuvés, aucune pièce flottante ni échelle fautive ; émission à renforcer légèrement ».
- Relectures en jeu (3 frames) : Glacier « **Pass** — amas de cristaux délibérés, émission contenue » ; Forge « **Pass** — tours étagées intentionnelles, couronne bien intégrée, pas de wash » ; Woodworks « **Pass** — pins étagés + buissons lisibles, aucune pièce flottante » avec note « vert lime trop saturé, troncs/buissons dans l'ombre » → palette des pins assombrie (4 tons) et buisson adouci après la capture ; test + `world_depth` + `smoke` revalidés.
- Nouveau test `tests/authored_world.gd` (verify.yml + citests) : par biome, chemins `.res` attendus dans les 2 batches, 1 surface, budgets (900/720), indices/normales, palettes ≥ 6, enveloppes d'origine (rayon ≤ 0,84/0,48 ; y ≤ 1,93/2,22), centrage, unicité, matériau peint + émission selon biome, visibilité qualité 0/1/2, 8 batches inchangés, repli si absent. Suites liées : `authored_world`, `world_depth`, `biome_signature`, `smoke`, `visual_polish`, `performance_budget`, `authored_heroes` : 7/7 succès.

### 2026-12-18 — Colonnes de flipper (bumpers) modélisées dans Blender (1.179.0-rc)

- Les 6 poteaux-ressorts physiques présents sur chaque course (`arcade_bumpers.gd`, lot `BouncyLacquerColumns`) étaient de simples cylindres `CylinderMesh` r 0,67 × h 1,34.
- `tools/blender_hero_models.py` : `bumper_column()` → `bumper_column.glb` : plinthe évasée 16 pans, collier chrome, fût laqué 16 pans, 2 gorges usinées (tori 16×4), lèvre chrome, épaule bombée, couronne 14 pans, téton central, **6 boulons de couronne** ; 504 sommets cuits, 964 tris, palette 7 tons chrome/laque, AABB 1,24 × 1,31 × 1,24 m — **entièrement dans le cylindre physique** (r ≤ 0,62 < 0,67 ; y -0,66..+0,65).
- `scripts/arcade_bumpers.gd` : `AUTHORED_COLUMN` + `_authored_column(fallback)` ; `metal.vertex_color_is_srgb = true` quand le maillage cuit est utilisé (les teintes par instance de palier de ressort 0,72→1,0 modulent toujours) ; cylindre d'origine conservé en repli. Les 4 lots (colonnes 6, ceintures 12, chevrons 6, halos 12), 10 enfants, colliders, impulsions et budgets inchangés.
- Aperçu dev (3 finitions biome or/cyan/corail) : « **Pass** — silhouette de bumper de flipper jouet assumée, 7,5–8/10, aucune casse ; chrome peu contrasté, boulons discrets » → fût assombri, gorges plus foncées, boulons et téton agrandis/blanchis.
- Nouveau test `tests/bumper_art.gd` (verify.yml + citests) : par biome, `cylinders.multimesh.mesh.resource_path` = `.res`, 1 surface, 300 < sommets ≤ 720, indices complets, palette ≥ 5, enveloppe du collider (r ≤ 0,68 ; 1,10 < h ≤ 1,36), centrage, matériau laqué + émission, albedo biome inchangé, comptes des 4 lots et 10 enfants. Suites liées : `bumper_art`, `pinball_bumpers`, `arcade_items`, `smoke`, `performance_budget` : 5/5 succès.
- Vues rapprochées en jeu (caméra libre, 3 biomes) : Woodworks « **Yes** — colonne bumper jouet étagée, plinthe/colliers/gorges/dôme/couronne lisibles, posée sur le deck, intégration palette OK » ; Glacier « **Pass** — même lecture en teinte cyan, contraste un peu doux mais silhouette continue, aucun glitch » ; Forge « lisible aux 2/3 (un bloc de parcours masque le côté gauche), pas de casse ni de pièce détachée » (le halo orange est l'anneau de contact existant `SpringContactHalos`).
- Captures vitrine : les poteaux sont hors champ dans les frames standard (stations z -10/-130/-178 en retrait des bords) ; kit Play Store re-régénéré depuis la capture.

### 2026-12-18 — Passe visuelle HUD : pad verre dépoli + cadran de boost usiné (1.180.0-rc)

- Revue art-directeur : « oversized translucent joystick/boost rings », hiérarchie HUD = dernier point faible restant.
- `scripts/touch_controls.gd` (`_draw` / `_draw_boost`, **dessin seul** : entrées, rayons `steering_radius()`, `boost_center_fraction()`, gaucher et états inchangés → aucun test tactile modifié) :
  - **Pad de direction** : halo doux, disque 0,27, zone interne 0,16, cerne clair 2 px doublé d'un sous-trait sombre 3,2 px (lisible sur bois clair), anneau guide 0,26, 4 repères cardinaux 0,54, axe adouci 0,40, bouton 25 px (contre 28) avec backing sombre, remplissage 0,56/0,27, noyau 0,44/0,24, cerne 1,0.
  - **Cadran de boost** : ombre de bezel, puits opaque 0,74, cuvette 0,78 + anneau 0,16, **bordure usinée 24 segments** (2,6 px, 0,36) à l'extérieur, **arc de charge en retrait (rayon − 4,5 px) avec encoche ouverte en tête** (`arc_start = -π/2+0,045`, `sweep = max(0,05, TAU·% − 0,09)`) → à 100 % l'arc ne se soude plus dans la bordure ; teinte saine `#ffdc9c`, recharge `#ff9c89` ; titre BOOST 16 px 0,94, valeur 22 px.
- Vérifications : `touch_controls`, `mobile_coast_steering`, `ui_regression`, `smoke` : PASS. Captures live (crops gauche/droite) : 1re passe « pad plus premium mais contraste limite sur décor clair ; cadran à 100 % fondu dans le bezel » → passe de contraste (sous-trait sombre, repères/anneaux renforcés, ticks déportés à l'extérieur, encoche en tête, puits plus opaque) → relecture finale : « **Ship-ready** — quiet, premium et lisible ensemble ; pas de bloqueur ».
- Aucun nouveau draw call, aucun changement des zones tactiles. Kit Play Store + docs à jour.

### 2026-12-18 — Arrangement des 3 scores enrichi (couches originales) (1.181.0-rc)

- `tools/generate_soundtracks.py` (générateur procédural unique, régénération ciblée `woodland glacier forge`) :
  - **Woodworks** : `sparkle` = **celesta** (cloches courtes `bell ring 0.80`) répondant aux phrases des mesures impaires (1,3,5,7,9,11) deux octaves au-dessus du pad (tons 81/84/86/89…), delay 0,5 temps + reverb circulaire 1,25 s ; `lift` = pad supérieur plus clair (cutoff 2600) sur les mesures 9–12 pour lever le refrain. Mix : `+ sparkle×0,85 + lift×0,95`.
  - **Glacier** : `choir` = pad aérien à l'octave au-dessus des 2 notes hautes de chaque accord (cutoff 3000, vel 0,17, attaque 0,75 s), reverb 2,3 s ; `swell` = risers « aurore » (bruit 600→5200 Hz, 2 temps) résolvant sur la mesure 9 et bouclant vers la mesure 1, reverb 1,3 s. Mix : `+ choir×0,9 + swell×0,8`.
  - **Forge** : `steam` = `steam_hiss()` (bruit 1500–5200 Hz, attaque 12 ms, décroissance exp. 7 s⁻¹) aux débuts de section (mesures 1,5,9) et contretemps 3,75 ; **ghosts snares** vél. 0,26/0,22 aux 16èmes 1,75/3,75 ; **anvils en écho** (415/523 Hz) aux temps 1,5/3,5 des mesures 3,7,11. Mix : `+ steam×0,8`.
- **Mastering** : nouvelles couches HF → Forge mesuré à **0,0 dBTP** (plafond échantillon −1,5 dBFS) ; `write_wav_master` gagne un paramètre `ceiling_db`, Forge passe à **−3,8 dBFS** → **TP −1,0 dBTP**, crête échantillon −3,9 dBFS, **−15,6 LUFS**, crest 11,5, clip 0, seam 0,67×.
- Mesures finales (`audio_diag.py`) : Woodlands **−16,1 LUFS / TP −2,7** (2k–8k 4,9 %, >8k 1,0 %, seam 0,40×) ; Glacier **−16,0 / −3,6** (2k–8k 8,8 %, >8k 0,9 %, seam 0,25×) ; Forge **−15,6 / −1,0** (2k–8k 9,3 %, >8k 6,7 %, seam 0,67×). Tous DC ≈ 0, clip 0.
- Ré-import Godot des 3 WAV (QOA) ; tests audio : `biome_soundtracks`, `audio_mix`, `race_feedback`, `airtime_director` : **4/4 PASS**. Docs/README/ASSET-SOURCES/journal à jour.

### 2026-12-18 — Étiquettes HUD flottantes sur pastilles (1.182.0-rc)

- Dernier reliquat « plain floating labels » de la revue art-directeur : `boost_label` (« DRAFT », au-dessus du cadran de boost) et `duel_label` (rival le plus proche) s'affichaient en texte nu sur la scène 3D.
- `scripts/hud.gd` : nouveau helper `_label_pill(label, accent, alpha)` — `Panel` enfant `LabelPill`, `show_behind_parent`, `mouse_filter = IGNORE`, stylebox `_surface(#101b28, 0.90, bord accent 0.68, rayon 8)` avec `border_width_bottom = 2`, ancres plein-rect + offsets (−12, +12, −3, +3) pour dépasser le texte et suivre son redimensionnement. Appliqué à `boost_label` (accent menthe `#9fe9d9`, alignement vertical centré, contour de texte sombre 3 px) et `duel_label` (accent `#8fe3e0`, alpha 0.84, contour 3 px). Mêmes paires navy/menthe que les chips de conduite existants (`driving_cue_backgrounds`), textes/ancres/visibilité inchangés.
- Vérifications : nouveau test `tests/hud_label_pills.gd` (verify.yml + citests) — `LabelPill` présent, dessiné derrière, `mouse_filter IGNORE`, stylebox navy sombre (alpha ≥ 0.75, luminance < 0.2) à bord arrondi accentué (alpha ≥ 0.4, rayon ≥ 6), offsets débordants, ancres plein-rect, contour texte ≥ 2 px, `boost_label.text` contient toujours « DRAFT ». Suites : `hud_label_pills`, `ui_regression`, `timed_gate_hud`, `slipstream`, `race_moments`, `touch_controls`, `smoke` : **7/7 succès**.
- QA visuelle en jeu (labels forcés visibles, HUD figé pour la capture) : « **Pass** — les deux pastilles lisent comme des chips intentionnelles, contraste fort, centrage propre au-dessus du cadran, aucun clipping ; famille navy cohérente, accent menthe qui rappelle les feux cyan du décor ». Ajustement optionnel noté (liseré or) non retenu pour rester sur l'accent menthe des chips existants.

### 2026-12-18 — Panneaux de secteur 3D modélisés dans Blender (1.183.0-rc)

- Les 6 repères latéraux `SectionMarker_XX` (`course_dressing.gd`, texte Label3D « 03 / 18 » en billboard nu) deviennent de vrais panneaux de bord de piste.
- `tools/blender_hero_models.py` : `sector_sign()` → `sector_sign.glb` — plaque acier 2,66 × 0,90 m biseautée, panneau intérieur ardoise sombre 2,36 × 0,62, 2 liserés haut/bas, 4 rivets cuivre aux angles, bloc couronne, mât 1,48 m + sabot au sol + équerre arrière. Cuit en `sector_sign.res` : **848 sommets, 496 tris, palette 8 tons** acier/ardoise/cuivre, AABB 2,66 × 2,43 × 0,36 m (mât jusqu'à −1,90 m).
- `scripts/course_dressing.gd` : `AUTHORED_SIGN` + `SIGN_YAW = 0,42` ; `Label3D` en `BILLBOARD_DISABLED`, pivoté vers la voie (y = 0,42), décalé de +0,10 m le long de la normale, contour 4 px ; les 6 panneaux sont dessinés par **un seul batch** `SectorSignPlates` (MultiMesh 6 instances, matériau peint blanc + couleurs de sommets sRGB, rugosité 0,46, métal 0,30, ombre OFF) ; primitive boîte conservée en repli. Toujours 6 labels, 44 boîtes statiques, 8 lots de décor ; +1 draw call seulement.
- Nouveau test `tests/sector_signs.gd` (verify.yml + citests) : `.res` attendu, 1 surface, 500 < sommets ≤ 1 200, indices complets, palette ≥ 6 (8), AABB largeur 2,5–2,72 / hauteur 2,2–2,55 / mât au sol, matériau peint, 6 instances, label fixe (billboard off, yaw 0,42, « /  18 », contour ≤ 4), aucun collider, repli. Suites : `sector_signs`, `smoke`, `static_dressing_batches`, `visual_polish`, `performance_budget` : **5/5 succès**.
- Vue en jeu (Woodworks, caméra libre vers le panneau 03) : « **Pass** — plaque complète visible, texte centré avec marges confortables, 4 rivets, mât et sabot posés au sol, orientation vers la voie, aucun z-fighting » ; note « ardoise un peu noire, couronne peu contrastée » → ardoise `#1b242e` → `#232f3c`, couronne éclaircie ; re-cuisson + tests revalidés.

### 2026-12-18 — Poteaux de checkpoint modélisés dans Blender (1.184.0-rc)

- Les 6 poteaux de flanc de checkpoint (`<Biome>SectorPostBatch`, 3 boîtes fusionnées : pilier 0,28×2,2×0,42, plaque 1,28×0,88, lèvre 1,42×0,095) passent en maillage authored.
- `tools/blender_hero_models.py` : `sector_post()` → `sector_post.glb` (origine au sol, face +Z) : embase 0,56×0,24×0,62 + collier, fût 0,28×1,64×0,40 avec 2 bandeaux + cannelure frontale, plaque 1,58×0,92×0,20 biseautée, panneau intérieur ardoise 1,30×0,66 (face avant z = 0,14, sous l'ancre texte à 0,148), 2 joues latérales, 4 rivets, couvercle 1,68×0,075×0,32, berceau torique (R 0,155, r 0,026, y 2,905) où se pose la lentille du beacon (2,82–3,12). Cuit : **1 276 sommets, 760 tris, palette 12**, AABB 1,68×2,93×0,62 m.
- `scripts/game.gd` : `AUTHORED_SECTOR_POST` + `_authored_sector_post(fallback, path)` (1 surface + normales + couleurs) ; `shell.vertex_color_use_as_albedo/is_srgb = true` sur la branche authored (la teinte biome `#564233/#315266/#51383b` peint toujours le poteau) ; `posts.mesh = authored_mesh` sinon `mesh` (boîtes d'origine). Libellés `SECTOR 0X` : `font_size 30`, `pixel_size 0.0082` (étaient 32 / 0,0085). Toujours 6 instances, 1 lot, ombre OFF, ancres `sign_y = 2.38` / z 0,148 inchangées.
- Nouveau test `tests/sector_posts.gd` (verify.yml + citests) : par biome, `<Biome>SectorPostBatch` → `.res`, 1 surface, 700 < sommets ≤ 1 700, indices complets, palette ≥ 6 (12), AABB (largeur 1,50–1,72 ; origine y ≈ 0 ; hauteur 2,82–3,00 sous le beacon ; centrage x ; profondeur ≥ 0,45), face du panneau en y 2,02–2,74 dans x ±0,64 entre z 0,10 et 0,146, matériau = couleur biome + drapeaux sommets, 6 instances, anchor label (2,38 / 0,148), repli. Suites : `sector_posts`, `sculpted_passages`, `smoke`, `visual_polish`, `performance_budget`, `sector_signs` : **6/6 succès**.
- QA en jeu (3 biomes, caméra libre) : 1ʳᵉ passe « **Qualified yes** — poteau lisible, beacon posé, mais `SECTOR 01` trop large/collé au bezel droit » → plaque élargie (1,46→1,58 ; panneau 1,16→1,30 ; joues/rivets/couvercle ajustés) + libellé 32→30 px / 0,0085→0,0082 → relecture : « **Pass** — texte contenu avec marges confortables, beacon bien assis, poteau ancré ».

### 2026-12-18 — Passe de lisibilité : typo HUD + présence des checkpoints (1.185.0-rc)

- Revue art-directeur de la frame Woodworks après tous les lots : « textes HUD secondaires trop petits/faibles ; `4 OVERTAKES!` dans une boîte à moitié vide ; panneaux/poteaux de checkpoint en taches noires ; beacon mat ».
- `scripts/hud.gd` : tailles relevées — `speed_label` 17→19, `remaining_label` 19→21, `leaderboard` 16→18, `network_quality_label` 14→16, `ghost_label` 14→16, `fps_label` 16→17 ; carte de notification resserrée (ancres 0.372–0.456, hauteur 0,084 contre 0,107) en gardant la colonne gauche 0.016–0.268 et les 4 libellés plein-rect.
- `scripts/game.gd` (branche authored de `_edge_checkpoint_markers`) : coque biome éclaircie `lightened(0.28)`, métal 0.62→0.42, rugosité 0.34→0.40 → cadre, panneau, bandeaux et rivets sortent de la silhouette sans perdre l'ardoise sombre.
- `scripts/track_fx.gd` : émission des beacons 1,0→1,25 au repos/reset, pulsation `0.6+wave*1.0` → `0.85+wave*1.05` (0,85–1,90), flash inchangé (+2,3).
- Tests : nouveau `tests/hud_legibility.gd` (verify.yml + citests) — tailles minimales (23/22/19/21/18/16/16), hauteur de carte 0.070–0.088, ancres gauche, libellés ≥ 22 ; `tests/sector_posts.gd` étendu — matériau biome `lightened(0.28)`, métal 0,42 / rugosité 0,40, 6 matériaux de beacon émissifs ≥ 0,8. Suites : `hud_legibility`, `sector_posts`, `hud_label_pills`, `race_moments`, `timed_gate_hud`, `ui_regression`, `sculpted_passages`, `sector_timing`, `smoke`, `rare_item_navigation`, `finish_crossing` : **11/11 succès**.
- QA visuelle : capture HUD live → « **Pass** — hiérarchie claire (23 > 22 > 19), en-tête 21 et TOP RACERS 18 lisibles sans clippage ; observer la liste remplie en course » ; vue libre du poteau → « **Pass / conditional** — plus de tache noire, cadre/panneau/bandeaux lisibles, `SECTOR 01` net, beacon nettement allumé sans éclat ».

### 2026-12-18 — Carte TOP RACERS dès la 1re frame + QA liste remplie / carte resserrée (1.186.0-rc)

- `scripts/hud.gd` : le libellé initial de la carte de classement passe de `LEADERBOARD` à `TOP RACERS` (le tableau vivant remplace le texte dès le 1er tick à 0,11 s ; plus de placeholder transitoire).
- QA en jeu (après ≥14 frames pour laisser `update_hud()` remplir le tableau) : « **Yes** — en-tête `TOP RACERS`, `01 YOU ★`, `02 Saffron`, `03 Mint` tiennent dans la carte arrondie 18 px avec marges confortables, aucune ligne coupée ni collision de bordure » ; le cas 5 lignes (`NN YOU ★` hors top 3) garde la même marge basse que QA précédente.
- QA de la carte resserrée (0,084) avec le plus long appel courant `CLEAN OVERTAKE!  ·  Cinnamon` : « **Yes** — texte complet sur une ligne, marges gauche/droite égales, aucun clippage ni coin serré ».
- `tests/hud_legibility.gd` étendu : en-tête `TOP RACERS` dès la construction (`begins_with`), sonde de largeur du plus long appel ≤ 300 px dans la carte. Suites : `hud_legibility`, `race_moments`, `timed_gate_hud`, `ui_regression`, `smoke` : **5/5 succès**.

### 2026-12-18 — Outil de capture vidéo d'une partie complète (1.187.0-rc)

- `tools/record_gameplay_video.gd` créé : lance une course solo Woodworks (`Grip Tape`), pilote automatiquement la bille joueur (cap sur `track_center_at(z − 7)` via `change_steer`, boost si énergie > 0,35 et écart < 1,2 m), attend `RESULTS` (garde 200 s), puis laisse 108 frames d'écran de résultats avant `quit()`. Destiné à Godot Movie Maker : `--write-movie <dir>/frame.png --fixed-fps 24 --disable-vsync --resolution 1280x720 --rendering-driver opengl3` sous Xvfb/llvmpipe (`xrun.sh`), `XDG_DATA_HOME` isolé.
- Sortie Movie Maker : séquence `frame%08d.png` **1280×720** + `frame.wav` **48 kHz stéréo PCM s32** (mix réel du jeu capté, pas de synthèse). Coût mesuré : ~0,52 s/frame en qualité Balanced (1), 1 582 frames en ~14 min ; probe 40 frames : 26 s.
- Course enregistrée réelle : countdown 3-2-1-GO, 30 billes, HUD vivant (timer/rang/TOP RACERS/cadran boost, prompts de secteur, PHOTO FINISH!), traverse complète des 18 sections (z −185 m atteint), ligne franchie **P17/30 en 56.36 s** (`finish_time`), écran de résultats nettoyé (P17/30 · 56.36 s · 4 temps de secteur étoilés · NEW BEST FINISH · boutons).
- Encodage ffmpeg : `-framerate 24 -i frame%08d.png -i frame.wav -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart -shortest` → **65,92 s, 46,2 Mo**, H.264 1280×720 24 i/s + AAC 48 kHz stéréo. Audio mesuré : moyenne −15,8 dB, max −1,2 dB ; **−13,2 LUFS intégré, true peak −0,9 dBTP**.
- QA : planche contact 6 frames (t=2/8/22/38/54/60) → toutes frames réelles propres, HUD constant, bille YOU visible et en mouvement, aucun noir/trou/overlay debug/caméra coupée ; frame t=63 → écran de résultats complet et lisible (P17/30, 56.36 s, 4 secteurs, PHOTO FINISH 0.287 s derrière Midnight, NEW BEST FINISH, boutons).
- Fichier livré hors dépôt : `/opt/data/exports/marble-race-woodworks-full-race.mp4`.

### 2026-12-18 — Musique orchestrale : GeneralUser GS, compositions originales 24 mesures (1.188.0-rc)

- Constat : les scores monde étaient des boucles synthétiques numpy mono 22,05 kHz de 12 mesures (25,7 s) — timbre « chiptune »/mat, fatigue de boucle.
- Nouvel outil `tools/render_orchestral_soundtracks.py` (venv `/opt/data/venvs/audio`, numpy + tinysoundfont 0.3.7, SF2 **GeneralUser GS v2.0.3** téléchargé depuis `mrbumpy409/GeneralUser-GS` commit `9704918`, SHA-256 `9575028c…688cfe` vérifié ; licence v2.0 dans `assets/licenses/GeneralUser-GS-LICENSE.txt`, SF2 non distribué). Rendu stéréo 44,1 kHz, 24 mesures à 112 BPM = **51,428571 s = 2 268 000 échantillons** (boucle échantillon-exacte, synchronisée au stem percussion adaptatif).
- Chaîne : rendu piste par piste (Synth tinysoundfont, ~12 pistes/piece), fold circulaire des queues, réverbe de salle par convolution FFT circulaire avec IR stéréo synthétique (RT60 2,2–2,8 s ; 0,9 s perc), EQ de présence/air circulaire (shelf 1,2–4,5 kHz + 4,2–10,7 kHz), mastering R128 itératif via FFmpeg ebur128 (cible −16 LUFS mondes/menu, −15,5 Forge, −18 perc) avec soft-limiter et garde true-peak ≤ −1 dBTP ; encodage libvorbis q5/q6.
- **Woodworks — « Woodland Overture »** (sol majeur) : piano (accords brisés), guitare nylon, flûte (mélodie, 3 sections A/B/A'), hautbois (contre-chant B), violon solo (A'), cordes + cors, contrebasse pizz, pizzicato, glockenspiel (arpèges + doublage flûte), harpe (glissandos), réverbe 2,2 s ; RMS 4 mesures −19,7/−21,1/−17,6/−17,4/−18,5/−18,8 dB ; 949 KiB, −16,0 LUFS, TP −2,9.
- **Glacier — « Glacier Prism »** (ré majeur) : celesta + boîte à musique + glockenspiel doublés à l'octave, vibraphone, cristal, flûte (B), violon solo (A' à l'octave inférieure), chœur + cordes, fretless + contrebasse, harpe ; 5,9 % 2–5 kHz / 3,2 % 5–12 kHz ; 977 KiB, −16,0 LUFS, TP −3,8.
- **Forge — « Forge Velocity »** (ut mineur) : thème trompette + section cuivres (B/A'), ostinato cordes + contrebasse en croches, basse électrique, cors, chœur, cuivres graves (stabs), timbales (roulements cadence), glockenspiel « étincelles » ; 11,4 % 2–5 kHz ; 1032 KiB, −15,5 LUFS, TP −2,8.
- **Menu — « Marble Workshop »** (ut majeur) : piano thème + accompagnement, cordes, cors, flûte (B), celesta, harpe, glockenspiel, violon solo (A'), basse acoustique ; 1075 KiB, −16,0 LUFS, TP −4,3.
- **Percussion adaptative** : hybride kit GM Electronic (grosse caisse/caisse claire/toms/crash/charlotte ouverte) + couche procédurale de charleys 16es, shaker, clap, rim (bruit filtré, placement circulaire) ; 20,6 % 5–12 kHz ; 893 KiB, −18,0 LUFS, TP −1,8.
- Intégration : `assets/audio/music/*.ogg` remplacent les 3 WAV/QOA (supprimés) ; `.import` `loop=true` + `audio.gd` (THEME_SCORES Ogg, boucle Ogg runtime, branche WAV conservée) ; `tools/generate_soundtracks.py` ne génère plus que loops/SFX/cues (avertit si `woodland/glacier/forge/menu/perc` demandé) ; `tests/biome_soundtracks.gd` réécrit (Ogg Vorbis, boucle, 24 mesures 51,43 s ±0,06, tailles, empreintes distinctes, total < 4 Mo) → **BIOME_SCORES_PASS**.
- Pondérations spectrales après EQ : Woodland centroïde 976 Hz (2–5 k 5,1 %), Glacier 855 Hz (3,7/2,2 %), Forge 1081 Hz (11,4/3,7 %), Menu 903 Hz (9,1 %), Perc 2490 Hz (6,1/20,6 % 5–12 k, 3,5 % 12–20 k) ; raccords de boucle (saut RMS au joint) ≤ 0,16× hors percussion (bruit : 1,73× ≙ écart aléatoire attendu).
- Suites : `biome_soundtracks`, `audio_mix`, `race_feedback`, `smoke`, `hud_legibility` PASS (5/5).

### 2026-12-19 — Refonte visuelle : signal propre, matière PBR, reflets studio et ambiance (1.189.0-rc)

- Passe écran unique : FXAA-lite + CAS sharp (0.30/0.45), dither Bayer 4×4 (0.002), bloom/halation 8 taps (seuil 0.72, 0.26/0.46) — aucun nouveau draw call ni passe supplémentaire ; Economy = 0.
- `project.godot` : anisotropie 8×, filtre d'ombre doux, shadow map 4096 ; Ultra MSAA 4× (`smoke.gd` mis à jour).
- `shaders/wood.gdshader` : ORM (AO/rugosité/métal), rupture macro 512, projection triplanar (désactivé en Economy) ; nouvelles textures `*_orm.png` + `macro_breakup.png` via `tools/build_pbr_orm.py` ; `tests/pbr_surfaces.gd` étendu.
- `shaders/marble.gdshader`, `shaders/premium_marble_glass.gdshader`, `shaders/lacquer.gdshader` : reflets équirect studio généré (`studio_env.png` via `tools/generate_studio_env.py`), Fresnel/rugosité par palier (0.0 / 0.50 / 0.80).
- `shaders/sky_gradient.gdshader` par biome + `shadow_blur` (0 / 1.1 / 1.7) ; Economy conserve BG_COLOR plat. Les cookies soleil initiaux ont été retirés après QA (GL Compatibility ignore `light_projector`) — voir l'entrée 1.190.0-rc.
- Docs : `docs/AUDIT_VISUEL_2026-12.md`, `docs/GLOSSAIRE_GRAPHISME.md` ; nouveaux tests `visual_foundations`, `pbr_triplanar`, `materials_gloss`, `sky_atmosphere` ajoutés à `verify.yml`.
- QA : 11 suites PASS (visual_foundations, pbr_triplanar, materials_gloss, sky_atmosphere, screen_post, pbr_surfaces, smoke, world_depth, performance_budget, adaptive_graphics, hud_legibility) ; capture llvmpipe 1280×720 des 3 biomes + menu + résultats sans erreur shader ; netteté mesurée +20–36 % sur les 3 courses, exposition légèrement relevée, bloom/reflets relus.

> **Correction (1.190.0-rc) :** la QA visuelle par relecture d'images a invalidé plusieurs réglages ci-dessus : bloom trop fort (halo laiteux, horizon brûlé), sharpen trop marqué, flancs écrasés en noir, route Forge lisant comme du bois brun, cookies solaires invisibles. Voir l'entrée suivante.

### 2026-12-19 — QA visuelle de la refonte : bloom/sharpen abaissés, alliage acier, AO renforcée, flancs relevés, cookies retirés (1.190.0-rc / versionCode 204)

- **QA (captures llvmpipe 1280×720, 3 biomes + gros plan marbre + menu, relecture image) :**
  - 1ʳᵉ passe : Woodworks *Fail* (flancs/poutres noirs écrasés, horizon doré brûlé + halo, cookie invisible), Glacier *Fail* (bloom cyan laiteux au centre, route nuageuse), Forge *Fail* (route brun bois, machines noires), marbre *Pass* (reflets contrôlés, léger éclat blanc), menu *Pass conditionnel* (fond très sombre).
  - Correctifs : `sharpen` 0.30/0.45→**0.24/0.34** ; `bloom` 0.26/0.46→**0.10/0.18**, seuil 0.72→**0.82** ; `ambient_light_energy` 0.41/0.43/0.42→**0.50/0.52/0.50**, `fill.light_energy` 0.30/0.36/0.33→**0.42/0.46/0.42** ; AO `tools/build_pbr_orm.py` facteur 2.8→**8.0**, plancher 0.55→**0.45** (moyennes wood 0.921, ice 0.976, alloy 0.962 ; rugosités inchangées 0.631/0.350/0.410, métal 0/0/0.85) ; `wood.gdshader` finition 2 : albédo désaturé vers acier brossé (`mix(…, vec3(luma)*vec3(0.78,0.86,1.02)*1.38, 0.92)`), `METALLIC = clamp(orm.b*0.72, 0, 0.62)`, relief atténué (`NORMAL_MAP_DEPTH × 0.55`), reflet studio froid ajouté sur l'alliage (`env_map` + `env_strength` 0.40/0.62, env teinté `(0.72,0.84,1.04)`, `EMISSION × 1.6 × (0.18 + 0.55·Fresnel)`).
  - **Cookies retirés** : les captures ne montrent aucun motif projeté (le rendu GL Compatibility ignore `light_projector`) → suppression de `tools/build_light_cookies.py`, `assets/textures/light/*`, `SUN_COOKIES`, de la liaison et des assertions cookie ; `tests/sky_atmosphere.gd` ne garde que ciel dégradé + `shadow_blur` (0/1.1/1.7) + repli Economy ; mentions retirées de README / ANDROID_CANDIDATE / audit / ASSET-SOURCES.
  - 2ᵉ passe : **Woodworks Pass** (horizon sans voile, flancs lisibles, bois riche, aucun halo), **Glacier Pass** (halo localisé au cœur cristal, premier plan lisible), **Forge** : flancs et horizon *Pass*, route encore *Fail* (brun bronze / grès foncé). 3ᵉ correctif : alliage entièrement neutre — `albedo = vec3(0.58,0.63,0.70) * (0.82 + 0.36·luma)`, `ROUGHNESS = clamp(rough*0.86, 0.22, 0.52)`, `SPECULAR 0.62`, `METALLIC ≤ 0.68`, env × 2.0 × (0.22 + 0.50·Fresnel) — puis 4ᵉ passage (teinte froide du relief ×0.55) → capture de contrôle **Forge Pass** (route lue comme acier brossé gris-bleu à reflets contrôlés, aucun blanc brûlé).
  - Kit store régénéré depuis les captures finales : `01_menu`, `02_woodworks` (Pass), `03_switchback` (image de course après 26 frames, Pass), `04_gauntlet` (capture Forge finale, Pass), `05_briefing`, `feature_graphic` ; `06_results` conservé (la capture accélérée simulait une fin de course avec un seul finisseur, TOP 5 incomplet).
- Tests : `sky_atmosphere`, `screen_post`, `visual_foundations`, `pbr_triplanar`, `pbr_surfaces`, `materials_gloss`, `lacquer_normal`, `smoke`, `performance_budget`, `world_depth`, `adaptive_graphics`, `hud_legibility` PASS.
- Outillage : `tools/build_pbr_orm.py` seul producteur des ORM + macro (AO renforcée) ; `assets/textures/{pbr/*.import, env/*.import}` suivis (mipmaps activés) ; `tests/_qa_caps_tmp.gd` / `_qa_fix_tmp.gd` / `_store_caps_tmp.gd` sont des sondes temporaires supprimées après capture.
- Note exploitation : `citests.json` local reconstruit depuis `verify.yml` (le fichier avait été remplacé par une version ancienne).

### 2026-12-19 — Matières 2.0 : cartes procédurales, shaders glace et acier dédiés, marbre réfractif (1.191.0-rc / versionCode 205)

- **Cartes de matière** (`tools/build_material_maps.py`, test `material_maps`) : `assets/textures/materials/ice_craze.png` (R fissures Voronoï, G givre, B cellules ; 512², `crack_mean=0.126`, `frost_mean=0.500`) et `alloy_brush.png` (R brossage, G oxydation, B piqûres ; `streak_std=0.160`, `oxide_mean=0.500`, `pits_mean=0.035`), tuilables, mipmaps forcées dans les `.import` suivis (négation `.gitignore`), 3 canaux linéaires sans `source_color`.
- **Glacier** : `shaders/ice.gdshader` dédié (albédo triplanar + ORM + normale axe dominant, masque fissures/givre `muv*0.9`, rugosité clair↔givré, rim rétro-diffus froid, reflets Fresnel) ; routé pour la finition 1 dans `_wood_mat`. Économie : albédo triplanar seul, pas de ORM/masque/normale/env.
- **Forge** : `shaders/alloy.gdshader` dédié (acier neutre `alloy_color*(0.82+0.36·luma)`, brossage `brush_map`, oxydation `oxide_color`, piqûres, reflet studio étiré par 2 taps de longitude en Balanced/Ultra, 1 seul tap albédo en Économie) ; routé pour la finition 2 dans `_wood_mat`. Coût réduit : ~5 échantillons axe dominant contre ~10 en triplanar bois.
- **Marbre** : `marble_bands()` partagé (layer, milk, swirl), 2ᵉ échantillonnage en direction réfractée (`inner_depth` 0.10/0.16) et iridescence couche mince sur le rim (`iridescence` 0.45/0.75), zéro en Économie ; paramètres pilotés dans `marble.gd` et `rival_render_batch.gd` (le matériau lointain reste à 0).
- **Tests** : nouveaux `material_maps`, `glacier_material`, `forge_material`, `marble_optics` (4 étapes ajoutées à `verify.yml` après sky) ; `pbr_surfaces`/`pbr_triplanar` attendent la liste de shaders wood/ice/alloy par biome ; `visual_foundations` inclut ice/alloy dans `ANISO_SHADERS`. Suites ciblées : 10/10 PASS (`material_maps`, `glacier_material`, `forge_material`, `marble_optics`, `pbr_surfaces`, `pbr_triplanar`, `visual_foundations`, `materials_gloss`, `screen_post`, `smoke`), plus `freemium_skins`, `adaptive_graphics`, `performance_budget` PASS au lot D.
- **QA visuelle (captures llvmpipe 1280×720, Balanced, 3 biomes)** :
  - Woodworks **Pass** (aucune régression bois/bloom/HUD ; marbres verre propre, pas de halo brûlé ni double image).
  - Glacier **Pass** avec note : glace fissurée/givrée riche et lisible ; halo cyan-blanc milieu/loin un peu fort → réglage `EMISSION` rim 0.16→**0.11** et env `(0.12+0.65·fres)`→**(0.10+0.55·fres)** ; 2ᵉ capture **Pass** (halo contenu, détail fissures/givre conservé, pas de nouvel artefact).
  - Forge **Pass** (route acier brossé gris-bleu, stries directionnelles, oxydation discrète, reflet étiré, aucun blanc brûlé ; note : légère matité au milieu de piste).
  - Kit store non régénéré (optionnel E4 non exécuté) ; captures temporaires supprimées (`tests/_qa_materials_tmp.gd`, `tests/_qa_ice_tmp.gd`).
- Commits code : `41abf11` (cartes), `dcd2484` (ice), `cc6db7e` (alloy), `ccf3f43` (marbre) ; réglage ice + docs/version dans le commit de clôture.

### 2026-12-19 — Détail de surface : micro-normales, éclairage studio et rails peints (1.192.0-rc / versionCode 206)

- **Cartes de détail** (`tools/build_detail_maps.py`, test `material_maps`) : `assets/textures/materials/micro_normal.png` (normale OpenGL 512² tuilable) et `wood_detail.png` (fibres R, pores G, usure B), mipmaps activées dans les `.import` suivis, échantillonnage sans `source_color`.
- **Matières** : `wood/ice/alloy.gdshader` échantillonnent `micro_normal` (relief composé sur la normale du scan en Balanced/Ultra, `micro_strength` 0.55/0.85) ; le bois ajoute `wood_detail` (`detail_strength` 0.55/0.85) ; zéro en Économie.
- **Éclairage studio** (`scripts/game.gd`, test `light_rig`) : clé/fill/ambiant rehaussés et ombres adoucies en Balanced/Ultra, valeurs Économie inchangées, aucune lumière ni shadow map ajoutée.
- **Bloom** (`shaders/screen_post.gdshader`, test `screen_post`) : halo double échelle à genou doux (`bloom_wide` 0.62/0.95, seuil 0.80, genou 0.16) sur la même passe unique.
- **Rails peints** (`shaders/painted_rail.gdshader`, test `rail_finish`) : peinture de sommets sRGB, cartes laque, clearcoat et reflets Fresnel studio (`env_strength` 0.45/0.70), zéro en Économie, aucun nœud supplémentaire.
- **Tests** : nouveaux `light_rig`, `texture_detail`, `rail_finish` câblés dans `verify.yml` ; `material_maps`, `screen_post`, `sky_atmosphere`, `world_depth` mis à jour. Suites ciblées : 16/16 PASS. QA visuelle 1280×720 Balanced 3 biomes : capture `fast` llvmpipe **Pass** pour Woodworks, Glacier et Forge ; aucune erreur shader après le correctif de décodage sRGB, aucun blanc brûlé, noir écrasé, voile laiteux ni couture. La première capture avait révélé le builtin non supporté `srgb_to_linear` ; il a été remplacé par une courbe sRGB par morceaux (commit `19f7201`).

### 2026-12-19 — Architecture : murs de salle codés par biome (1.193.0-rc / versionCode 207)

- **Diagnostic** : dernier bastion de blockout dans `cap_surface_detail_2` — 36 murs `MeshInstance3D` plats `#37353a`, sans texture ni relief, occupant une grande part du cadre ; route, rails, marbres, props laqués, lumières et bloom déjà traités.
- **Shader** (`shaders/showroom_wall.gdshader`, test `showroom_walls`) : projection unique en espace monde `(z, y)` (pas de triplanar), albédo/normale/ORM/macro PBR existants + `detail_mask` par biome (`wood_detail` / `ice_craze` / `alloy_brush`), joints procéduraux planches / blocs de glace / tôles, variation de ton par panneau, AO et reflet Fresnel studio léger.
- **Câblage** : `scripts/game.gd::_wall_mat()` construit un matériau partagé par biome pour les 36 murs (`_showroom()`), `_apply_graphics_quality()` pousse `visual_quality` et `env_strength` 0.16/0.28 ; Économie renvoie exactement le flat `#37353a` (rugosité 0.74, métallique 0) avant tout échantillonnage.
- **Tests** : nouveau `showroom_walls` câblé dans `verify.yml` et `citests.json` ; `visual_foundations` inclut le shader dans `ANISO_SHADERS`. Suites ciblées : 17/17 PASS. QA visuelle 1280×720 Balanced 3 biomes : première capture rejetée (murs Glacier trop clairs et chargés, Woodworks légèrement trop clairs), réglée dans le commit `4735ae8` (`wall_color` Woodworks `#5c3e2d`, Glacier `#2f5f80`, `panel_strength` Glacier 0.36) ; 2ᵉ capture (`/opt/data/cap_walls_2`) **Pass** pour Woodworks, Glacier et Forge — aucune erreur shader, aucun blanc brûlé, aucun mur écrasé, aucune couture ni artefact, HUD et piste restent lisibles.

### 2026-12-19 — Terrain : collines et reliefs codés par biome (1.194.0-rc / versionCode 208)

- **Diagnostic** : après le lot murs `1.193.0-rc`, les captures `cap_walls_2` montraient encore les collines latérales (`RollingSideTerrain`, 36 sphères écrasées) et les 12 silhouettes de profondeur (`BiomesDepthLandscape_12`) en aplats colorés.
- **Shader** (`shaders/world_terrain.gdshader`, test `world_terrain`) : albédo/ORM triplanaires sur les packs PBR existants, relief + macro sur axe dominant, `detail_mask` par biome (`wood_detail` / `ice_craze` / `alloy_brush`), `env_strength` 0.14/0.24 et `macro_strength` 0.26/0.36 en Balanced/Ultra.
- **Câblage** : `scripts/game.gd::_terrain_mat(far)` construit un matériau partagé par biome et rôle (collines proches / reliefs lointains) ; `scripts/track_universes.gd` l'assigne aux deux batches sans nœud, lumière ni passe supplémentaire. Économie renvoie exactement les anciens flat (couleurs, rugosités et métalliques d'origine) avant tout échantillonnage.
- **Tests** : nouveau `world_terrain` câblé dans `verify.yml` et `citests.json` ; `visual_foundations` inclut le shader dans `ANISO_SHADERS`. Suites ciblées : 18/18 PASS. QA visuelle 1280×720 Balanced 3 biomes : capture `fast` `cap_terrain_1` **Pass** pour Woodworks, Glacier et Forge — aucune erreur shader, aucun blanc brûlé, aucune couture ni artefact, collines et reliefs intégrés sans concurrencer la piste.

### 2026-12-19 — Props du monde : spires, formes proches et points de repère peints (1.195.0-rc / versionCode 209)

- **Diagnostic** : après le lot terrain `1.194.0-rc`, les silhouettes peintes restantes (spires/accentes authored, `BiomeSpecificForeground_36`, `OriginalBiomeLandmarks_12`) étaient encore en `StandardMaterial3D` à plat, sans micro-relief ni reflets.
- **Shader** (`shaders/painted_world.gdshader`, test `world_props`) : palette de sommets décodée sRGB + teinte par instance, cartes laque `lacquer_micro`/`lacquer_normal`, clearcoat et reflets Fresnel studio en Balanced/Ultra (`detail_strength` 0.45/0.70, `env_strength` 0.34/0.55), émission glacier/forge préservée ; Économie garde rugosité/métallique/émission d'origine sans échantillonnage.
- **Câblage** : `scripts/game.gd::_world_prop_mat(kind)` construit un matériau par biome et rôle (`near`, `spires`, `landmarks`), `scripts/track_universes.gd` l'assigne aux batches existants sans nœud, lumière ni passe supplémentaire.
- **Tests** : nouveau `world_props` câblé dans `verify.yml` et `citests.json` ; `world_depth`, `authored_world` et `visual_foundations` mis à jour. Suites ciblées : 20/20 PASS. QA visuelle 1280×720 Balanced 3 biomes : capture `fast` `cap_props_1` **Pass** pour Woodworks, Glacier et Forge — aucune erreur shader, aucun blanc brûlé ni artefact, reflets et relief intégrés sans concurrencer la piste.

### 2026-12-19 — Fin de course & résultats : flash doré et médaille de rang (1.196.0-rc / versionCode 210)

- **Diagnostic** : le game feel de course est dense (FOV dynamique, roulis, shake, étincelles, confettis, révélation de titre) mais `results.png` restait un panneau sombre sans médaille ni étoiles graphiques, et le franchissement de ligne n'avait pas d'accent visuel propre.
- **Flash de finish** (`shaders/screen_post.gdshader`, `scripts/game.gd`, test `finish_flash`) : uniform `finish_flash` sur la passe écran unique, pulse doré de bord déclenché uniquement quand le joueur finit (jamais en DNF), décroissance 2.4/s, reset dans `start_race()` et zéro forcé en Économie.
- **Héros de résultats** (`scripts/hud.gd`, test `results_hero`) : bandeau `ResultHero` avec médaillon de rang (`ResultMedalLabel`/`ResultMedalCaption`), rangée `ResultStars` et note `ResultHeroNote` ; révélation via le tween `result_reveal` existant en Balanced/Ultra, affichage immédiat en Économie ; `Summary`, `RaceResultsScroll` et boutons inchangés.
- **Tests** : nouveaux `finish_flash` et `results_hero` câblés dans `verify.yml` et `citests.json`. Suites ciblées : 22/22 PASS. QA visuelle 1280×720 Balanced 3 biomes : capture `fast` `cap_finish_1` **Pass** pour Woodworks, Glacier et Forge — aucune erreur shader, médaillon/étoiles lisibles, boutons et scroll accessibles, pas de régression HUD/piste ; note héros simplifiée après revue pour ne plus répéter la ligne « NEW GHOST RECORD! » du résumé (commit `eb69141`). Après échec CI `sector_timing`, le bandeau a été compacté (médaillon 60 px, colonne 3 px) pour garder le rapport scrollable avec secteurs + comparaisons de retry (commit `91bbb1e`) ; `sector_timing`, `ui_regression`, `daily_dash`, `league_progress`, `mastery_rewards`, `precision_medals`, `visual_polish` : 9/9 PASS.

### 2026-12-19 — Portiques héros : tours de départ et ligne d'arrivée (1.197.0-rc / versionCode 211)

- **Diagnostic** : après les lots murs/terrain/props, les deux objets les plus emblématiques du début et de la fin restaient en `StandardMaterial3D` plat (tours de départ et ligne d'arrivée), alors que le shader `painted_world` couvrait déjà les silhouettes.
- **Réutilisation** : `scripts/game.gd::_world_prop_mat("gate"/"finish")` ajoute deux rôles à roughness/métallic d'origine (0.46/0.22 et 0.48/0.19, émission 0) ; `scripts/start_gate.gd` et `scripts/finish_line.gd` acceptent un matériau optionnel, `_make_start_gate()`/`_make_finish_line()` passent les matériaux, le tiering `worldprop_` existant s'applique.
- **Tests** : nouveau `hero_gates` câblé dans `verify.yml` et `citests.json` ; `replay_variation` et `world_props` revérifiés. Suites ciblées : 23/23 PASS. QA visuelle : capture `fast` `cap_gates_1` + sonde start/finish (`gate_start.png`, `gate_finish.png`) **Pass** — aucune erreur shader, vernis/reflets contenus, lampes de countdown nettes, labels FINISH lisibles, pas de régression HUD/piste.

### 2026-12-19 — Architecture de passage : piliers, piles de pont et arches de bypass (1.198.0-rc / versionCode 212)

- **Diagnostic** : les portiques de départ et la ligne d'arrivée venaient de passer sur `painted_world`, mais les piliers de passage (`NineGatewayPillarPairs`) et les piles/trusses/arches des raccourcis restaient en `StandardMaterial3D` plat, alors qu'ils encadrent chaque section.
- **Matériau** : `scripts/game.gd::_world_prop_mat("arch")` reprend les courbes historiques roughness `[0.69,0.28,0.43]` / métallic `[0.10,0.12,0.52]` ; nouveau uniform `fallback_clearcoat` dans `shaders/painted_world.gdshader` (0.42 sur Glacier en Économie) pour conserver exactement l'ancien vernis de glace. `scripts/course_architecture.gd::material(biome, override_material)` accepte le matériau du stage, passé par `course_sculptures.gd` et `shortcut_route.gd` ; géométrie, collisions et batches inchangés.
- **Tests** : nouveau `architecture_materials` câblé dans `verify.yml` / `citests.json` ; `sculpted_passages`, `elevated_shortcuts`, `shortcut_routes`, `hero_gates`, `world_props` revérifiés. Suites ciblées : 24/24 PASS. QA visuelle : capture `fast` `cap_arch_1` **Pass** — aucune erreur shader, piliers/arches sans blanc brûlé ni artefact, pas de régression HUD/piste sur Woodworks, Glacier et Forge.

### 2026-12-19 — Surfaces sculptées : apex bankés, arêtes de portique et canopées (1.199.0-rc / versionCode 213)

- **Diagnostic** : après les piliers/arches, les plus grandes surfaces peintes des sections (apex bankés, arêtes de portique, canopées ouvertes et bandes lumineuses) restaient en `StandardMaterial3D` teinté ; elles couvrent une grande partie de l'écran en course.
- **Shader** : `shaders/painted_world.gdshader` ajoute `base_tint`/`base_tint_mode` (0 = palette de sommets historique, 1 = teinte plate pour maillages sans couleurs, 2 = teinte × couleur de sommet) ; `scripts/game.gd::_sculpt_mat()` met en cache les matériaux `sculpt_*` et les tier avec les mêmes valeurs que `worldprop_*`. `scripts/course_sculptures.gd::_material(tint, glow, use_vertex)` délègue au stage en conservant roughness/métallic par biome, le clearcoat Glacier 0.42 en Économie et les énergies d'émission exactes (0.54 / 1.15 / 0.42, atténuation Glacier 0.72).
- **Tests** : nouveau `sculpt_materials` câblé dans `verify.yml` / `citests.json` ; `sculpted_passages`, `architecture_materials`, `shortcut_routes` revérifiés. Suites ciblées : 25/25 PASS. QA visuelle : capture `fast` `cap_sculpt_1` **Pass** — aucune erreur shader, Woodworks/Glacier/Forge sans blanc brûlé ni artefact, clipping en baisse par rapport à `cap_arch_1`, pas de régression HUD/piste.

### 2026-12-19 — Obstacles d'ouverture et de fin : coques et marquages au sol (1.200.0-rc / versionCode 214)

- **Diagnostic** : les coques et marquages du premier et du dernier module d'obstacles (blocs, pegs, peinture au sol) restaient en `StandardMaterial3D` local avec émission sombre, alors que les surfaces de passage venaient d'être unifiées.
- **Matériau** : `scripts/game.gd::_world_prop_mat("opening")` reprend roughness 0.57, metallic 0 sur les trois biomes et l'émission historique `#232121` à 0.24 ; `scripts/opening_obstacles.gd::build()` assigne ce matériau partagé (économie : fallback exact, ombre toujours désactivée, un seul mesh).
- **Tests** : nouveau `opening_materials` câblé dans `verify.yml` / `citests.json` ; `smoke` et `replay_variation` revérifiés. Suites ciblées : 26/26 PASS. QA visuelle : capture `fast` `cap_open_2` **Pass** — aucune erreur shader, obstacles/marquages sans blanc brûlé ni artefact sur Woodworks, Glacier et Forge, pas de régression HUD/piste/résultats.

### 2026-12-19 — Monuments signatures et accents animés (1.201.0-rc / versionCode 215)

- **Diagnostic** : les trois monuments signatures (moulins, cristaux, cheminées) et leurs accents animés restaient en `StandardMaterial3D` plat, alors que les autres familles de props et surfaces étaient déjà passées sur `painted_world`.
- **Matériau** : `scripts/game.gd::_world_prop_mat("hero")` ajoute le rôle (roughness `[0.72,0.26,0.39]`, metallic `[0.06,0.10,0.62]`, émission 0) ; `_sculpt_mat()` accepte des overrides roughness/métallic/atténuation pour servir l'accent (roughness 0.40, metallic 0.19/0.42, énergies `[0.14,0.64,1.04]` exactes) ; `scripts/biome_signature.gd` met à jour l'émission via `set_shader_parameter("emission_energy")` pour conserver le pulse de respiration/chaleur.
- **Tests** : nouveau `hero_landmarks` câblé dans `verify.yml` / `citests.json` ; `world_props`, `authored_world`, `sculpt_materials`, `performance_budget` revérifiés. Suites ciblées : 27/27 PASS. QA visuelle : capture `fast` `cap_hero_1` **Pass** — aucune erreur shader, monuments/accents sans blanc brûlé ni artefact sur Woodworks, Glacier et Forge, pas de régression HUD/piste/résultats.

### 2026-12-19 — Décor de bord de piste : structures, drapeaux et panneaux de secteur (1.202.0-rc / versionCode 216)

- **Diagnostic** : les caissons structurels laiton/bois/sombre, mâts de drapeaux, plaques de logo et panneaux de secteur restaient en `StandardMaterial3D`, dernier grand ensemble de props peints hors obstacles dynamiques.
- **Matériau** : `scripts/course_dressing.gd::_material()` délègue à `stage._sculpt_mat(color, 0, false, roughness, metallic, false)` en conservant couleur/roughness/métallic exacts ; les panneaux signés utilisent le mode 2 (teinte blanche × palette de sommets) à 0.46/0.30. Les 44 pièces, le découpage en batches et la visibilité Économie restent inchangés.
- **Tests** : nouveau `dressing_materials` câblé dans `verify.yml` / `citests.json` ; `sector_signs`, `static_dressing_batches`, `smoke` revérifiés. Suite locale complète : 98/98 PASS. QA visuelle : capture `fast` `cap_dress_1` **Pass** — aucune erreur shader, décor/panneaux sans blanc brûlé ni artefact sur Woodworks, Glacier et Forge, pas de régression HUD/piste/résultats.

### 2026-12-19 — Finitions d'obstacles : bandes chromées, incrustations, plaques et pieds (1.203.0-rc / versionCode 217)

- **Diagnostic** : les quatre batches de finitions premium (bandes chromées de pegs, incrustations de couleur, plaques de blocs, pieds caoutchouc) restaient en `StandardMaterial3D` alors que les coques d'obstacles venaient de passer sur `painted_world`.
- **Matériau** : `scripts/obstacle_finish.gd::setup(stage)` reçoit le stage ; `_make_batch` mappe chaque batch sur un rôle `bump_band` / `bump_cap` / `bump_plate` / `bump_foot` de `_world_prop_mat()` avec les couples roughness/métallic d'origine (0.25/0.66, 0.30/0.23, 0.35/0.17, 0.77/0.01) ; le fallback `StandardMaterial3D` reste pour une instanciation directe ; MultiMesh, teintes par instance, budgets et ombres inchangés.
- **Tests** : nouveau `bumper_materials` câblé dans `verify.yml` / `citests.json` ; `obstacle_details` et `smoke` revérifiés. Suite locale complète : 99/99 PASS. QA visuelle : capture `fast` `cap_bump_1` **Pass** — aucune erreur shader, pegs/blocs colorés et brillants sans blanc brûlé ni artefact sur Woodworks, Glacier et Forge, pas de régression HUD/piste/résultats.

### 2026-12-19 — Obstacles événementiels : portes temporisées (1.204.0-rc / versionCode 218)

- **Diagnostic** : les trois obstacles événementiels (bras balayeur, volet de glace, piston Forge) restaient en `StandardMaterial3D` vertex-color, alors que toutes les autres familles de surfaces peintes étaient passées sur `painted_world`.
- **Matériau** : `scripts/game.gd::_world_prop_mat("event")` reprend les couples roughness/métallic historiques par biome (`[0.56,0.34,0.42]` / `[0.12,0.24,0.54]`, émission 0) ; `scripts/race_director.gd` l'assigne aux corps `TimedObstacleArt` et à leurs incrustations, et construit l'acier des pistons Forge via `_sculpt_mat("#535b60"/"#797d80", 0, false, 0.32, 0.68/0.54, false)`. Les halos d'avertissement restent en `StandardMaterial3D` unshaded, la peinture au sol et les panneaux sont inchangés.
- **Tests** : nouveau `event_materials` câblé dans `verify.yml` / `citests.json` ; `ai_hazard_prediction`, `course_briefing` revérifiés. Suite locale complète : 100/100 PASS. QA visuelle : capture `fast` `cap_event_1` **Pass** — aucune erreur shader, obstacles mobiles et halos lisibles sans blanc brûlé ni artefact sur Woodworks, Glacier et Forge, pas de régression HUD/piste/résultats.

### 2026-12-19 — Kickers pinball : colonnes de ressort et ceintures usinées (1.205.0-rc / versionCode 219)

- **Diagnostic** : les six colonnes de ressort et leurs ceintures métalliques restaient en `StandardMaterial3D` alors que les autres surfaces peintes de piste étaient passées sur `painted_world`.
- **Matériau** : `scripts/game.gd::_sculpt_mat()` accepte une couleur d'émission optionnelle (cache/tiering conservés) ; `scripts/arcade_bumpers.gd::setup()` construit les colonnes en mode 2 (teinte laque × palette de sommets, roughness 0.24, metallic 0.55, émission 0.27) et les ceintures en mode 1 (teinte plate par biome, 0.28/0.82, émission 0.08). Teintes par instance, batches et pulses inchangés.
- **Tests** : `bumper_art` vérifie désormais le contrat shader ; `pinball_bumpers` et `sculpt_materials` revérifiés. Suite locale complète : 100/100 PASS. QA visuelle : capture `fast` `cap_kick_1` **Pass** — aucune erreur shader, colonnes/ceintures sans blanc brûlé ni artefact sur Woodworks, Glacier et Forge, pas de régression HUD/piste/résultats.

### 2026-12-19 — Zones de mécanique : rubans vitesse/glace et empreintes de vent (1.206.0-rc / versionCode 220)

- **Diagnostic** : les rubans vitesse/glace et les empreintes de vent Forge restaient en `StandardMaterial3D`, derniers objets peints visibles de la piste hors halos/flammes volontairement émissifs.
- **Matériau** : `scripts/course_mechanics.gd::_ribbon_visual()` passe par `game._sculpt_mat(tint, 0.32, false, roughness, 0.25, false, emission)` en conservant palettes par station, roughness (0.16/0.195/0.23 Glacier, 0.45/0.505/0.56 Woodworks) et émissions (`#7ddaff` / `#e6b56e`, énergie 0.32) ; `_vent_visual()` utilise `_sculpt_mat("#4b4045", 0, false, 0.38, 0.72, false)`. Rims et flammes restent en `StandardMaterial3D`.
- **Tests** : nouveau `zone_materials` câblé dans `verify.yml` / `citests.json` ; `course_mechanics` et `pack_dynamics` revérifiés. Suite locale complète : 101/101 PASS (après reprise d'un crash moteur transitoire isolé sur `glacier_bridge_return`). QA visuelle : capture `fast` `cap_zone_1` **Pass** — aucune erreur shader, rubans/grilles et flammes lisibles sans blanc brûlé ni artefact, pas de régression HUD/piste/résultats.

### 2026-12-19 — Guide première course sur les trois circuits (1.207.0-rc / versionCode 221)

- **Diagnostic** : le guide non bloquant de première course (STEER → BOOST → choix de fourche) n'était activé que sur Woodworks ; un joueur qui découvrait Glacier ou Forge en solo ne recevait aucun tutoriel contextuel.
- **UX** : `scripts/hud.gd` retire la condition `selected_track == 0` de `woodworks_guide_active` ; la séquence d'invites, la sortie au franchissement de l'entrée de fourche ou au premier finish, et la clé persistée `controls/woodworks_guide_seen` restent inchangées. Aucun blocage tactile, aucune nouvelle UI.
- **Tests** : nouveau `all_track_guide` câblé dans `verify.yml` / `citests.json` ; `woodworks_opening` revérifié. Suite locale : 101/102 puis `glacier_bridge_return` re-testé seul PASS (crash moteur transitoire en parallèle, déjà observé). QA visuelle : sonde Glacier `guide_glacier.png` **Pass** — panneau « A / D OR DRAG TO STEER » lisible en bas de HUD, sans chevauchement.

### 2026-12-20 — Guide première course par biome (1.208.0-rc / versionCode 222)

- **Diagnostic** : le guide était global à `career.finishes == 0` ; un joueur ayant terminé Woodworks ne voyait jamais le guide sur Glacier ou Forge, même en découvrant ces circuits.
- **UX** : `scripts/hud.gd` stocke `guide_seen_tracks` (3 booléens) ; la propriété héritée `woodworks_guide_seen` reste une vue de l'entrée 0 (setter), les clés `controls/guide_seen_track_0..2` sont persistées avec migration de l'ancienne clé. Le guide s'active si le biome courant n'est pas vu et que `career.layouts_completed(biome) == 0` ; les prompts et la sortie au fork/premier layout restent inchangés.
- **Tests** : nouveau `biome_guide` câblé dans `verify.yml` / `citests.json` ; `all_track_guide` et `woodworks_opening` adaptés/revérifiés. Suite locale : 103/103 PASS. QA visuelle : sonde Glacier `biome_guide_glacier.png` **Pass** — guide lisible, aucun chevauchement.

### 2026-12-20 — Mode HUD FOCUS pour la lisibilité à 30 billes (1.209.0-rc / versionCode 223)

- **Diagnostic** : à 30 billes, les panneaux TOP RACERS et vitesse s'ajoutent au chrono, à la place, au radar et aux warnings ; aucun moyen de dégager la vue sans perdre les informations essentielles.
- **UX** : `scripts/hud.gd` ajoute `hud_focus` persisté en `controls/hud_focus`, un bouton menu `HUD: FULL / FOCUS` (`HudFocusPreference`) et `_apply_hud_focus()` ; FOCUS masque TOP RACERS, vitesse et ghost PB tout en conservant chrono, place, en-tête de piste, barre de progression, radar 30 billes, boost, avertissements, guide et contrôles tactiles. FULL reste le défaut.
- **Tests** : nouveau `hud_focus` câblé dans `verify.yml` / `citests.json` ; `hud_label_pills`, `hud_legibility`, `ui_regression`, `all_track_guide`, `biome_guide` revérifiés. Suite locale : 104/104 PASS. QA visuelle : sonde Woodworks `hud_focus_woodworks.png` **Pass** — panneaux secondaires masqués, HUD essentiel lisible.

### 2026-12-20 — Lumière & halo : flare anamorphique hot-only, lampes pendantes par biome, env 2K et patine de marbre (1.210.0-rc / versionCode 224)

- **Halo & étalonnage** (`shaders/screen_post.gdshader`, `scripts/game.gd`, `tests/screen_post.gd`) : le bloom double-échelle reçoit un streak anamorphique 6 taps **hot-only** (`bloom_hot`, seuil `bloom_threshold + 0.10`, genou × 0.6) à `bloom_streak` 0.30 Balanced / 0.55 Ultra, teinte froide `streak_tint (0.84,0.92,1.0)` ; `highlight_tone` par biome (Woodworks `(0.020,0.012,0.002)`, Glacier `(0.002,0.014,0.030)`, Forge `(0.034,0.016,0.002)`) s'ajoute au split-tone d'ombres. Toujours une seule passe, zéro en Économie.
- **Lumière** (`scripts/game.gd::_configure_workshop_lamps`, `tests/light_rig.gd`) : les lampes pendantes existantes (`workshop_lamps`) reçoivent une palette par biome (`#ffdca6` / `#cfe8ff` / `#ffbe86`), énergie 0.30 Balanced / 0.36 Ultra et portée 22 / 25 ; Économie conserve exactement `#ffe3b4` / 0.22 / 19. Aucune nouvelle lumière ni shadow map.
- **Textures** : `tools/generate_studio_env.py` passe `studio_env.png` à **2048×1024** (cœurs de softbox chauds/froids, bande cyan, strip plafond, fill) ; `tools/build_detail_maps.py` ajoute `marble_patina.png` 512² tuilable (rayures douces R, poussière G, piqûres B ; `scratches_std=0.096`, `dust_mean=0.500`, `pits_mean=0.0365`, seams < 0.04), `.import` suivi avec mipmaps ; tests `material_maps` et `materials_gloss` étendus.
- **Marbre** (`shaders/marble.gdshader`, `scripts/marble.gd`, `scripts/rival_render_batch.gd`, `tests/marble_optics.gd`) : échantillonnage triplanar de la patine en espace objet (`patina_strength` 0.55/0.85, zéro Économie), poussière/rugosité/clearcoat modulés, sparkles voxel cubiques remplacés par des points ronds doux (`smoothstep` par cellule), et reflets calmés (`chrome_luster` 0.25/0.16/0.19, `coat_strength` 0.80, `SPECULAR` 0.84, émission interne 0.015, env `(0.07+0.42·fres)`). Bug latent corrigé au passage : lignes dupliquées hors garde `glass_material` dans `set_render_quality`.
- **QA visuelle (captures llvmpipe 1280×720 Balanced, 3 biomes + gros plan marbre)** : 1ʳᵉ passe — Woodworks *Pass* (note : grappe de lampes lointaine trop chaude), gros plan marbre *Fail* (étincelles carrées/diamant du sparkle voxel + flou jaune-blanc brûlé), Forge timeout relancé ; réglages : patine élargie/lissée (échelle 1.6, rayures sigma 1.4/1.0), points ronds, lampes 0.34→0.30 / portée 23→22 (Ultra 0.42→0.36 / 26→25), streak 0.28. 2ᵉ passe — Woodworks **Pass**, Forge **Pass**, gros plan marbre *Fail* (hautes lumières jaune-blanc encore brûlées) ; réglages : streak hot-only 6 taps, chrome/coat/spec/env/émission calmés, patine rugosité/poussière renforcée. 3ᵉ passe — **Woodworks Pass**, **Forge Pass**, **gros plan marbre Pass** (restes : léger bloom local autour d'un reflet) ; **Glacier** signalé *Fail* par la relecture plein cadre pour une barre cyan horizontale — le recadrage zoomé montre qu'il s'agit du **ruban de vitesse/glace en monde** (élément de gameplay intentionnel), pas du streak écran ni d'un artefact. Aucune erreur shader, pas de banding ; HUD net.
- Suites : tests étendus (`screen_post`, `light_rig`, `material_maps`, `materials_gloss`, `marble_optics`) sans nouvelle entrée `verify.yml` ; suite locale complète **104/104 PASS** (`/opt/data/full_ci_lumen.txt`). Kit store non régénéré dans ce lot.

### 2026-12-20 — Bascule FOCUS HUD depuis le menu pause (1.211.0-rc / versionCode 225)

- **Constat** : le mode FOCUS créé en 1.209.0-rc ne se réglait que depuis le menu principal ; en course, il fallait quitter la partie pour changer de densité de HUD.
- **UX** : `scripts/hud.gd` ajoute `pause_hud_button` (`HudFocusPause`) au menu pause et `_refresh_hud_focus_labels()` pour synchroniser le bouton du menu principal, celui du menu pause et la clé persistée `controls/hud_focus`. Le basculement pendant la pause masque ou restaure immédiatement TOP RACERS, vitesse et ghost PB sans quitter la course ; reprise et redémarrage inchangés.
- **Tests** : `hud_focus` étendu (bascule pause, synchronisation des libellés, restauration immédiate, reprise) ; `pause_lifecycle`, `hud_legibility` et `ui_regression` revérifiés PASS. QA visuelle : sonde pause Woodworks `pause_focus_woodworks.png` **Pass** — bouton `HUD: FOCUS` lisible, les quatre boutons tiennent dans la carte.

### 2026-12-20 — Navigation par le bouton Retour Android (1.212.0-rc / versionCode 226)

- **Diagnostic** : le bouton Retour Android n'était traité nulle part ; dans les dialogues et menus, il pouvait quitter l'application ou rester sans effet, alors qu'un jeu mobile doit d'abord fermer l'écran courant.
- **UX** : `scripts/hud.gd` traite `NOTIFICATION_WM_GO_BACK_REQUEST` via `_on_back_request()` : ferme carte des secteurs, dialogue de sortie en ligne et rapport de performance ; reprend la course si la pause est ouverte ; sinon met en pause une course en cours ; sinon revient au menu principal depuis résultats, perks, boutique, sauvegarde ou lobby ; ne quitte l'application que depuis le menu principal sur mobile.
- **Tests** : nouveau `back_navigation` câblé dans `verify.yml` / `citests.json` ; `pause_lifecycle`, `ui_regression` et `hud_focus` revérifiés PASS. Aucun changement de rendu ou de sauvegarde.

### 2026-12-20 — Volume général LOW / NORMAL / HIGH (1.213.0-rc / versionCode 227)

- **Diagnostic** : le menu ne proposait que Sound ON/OFF et Vibration ON/OFF ; aucun réglage de volume, et la grille d'options à 7 boutons laissait `HUD: FULL` seul sur sa rangée.
- **Audio** : `scripts/audio.gd` ajoute `volume_index` (LOW / NORMAL / HIGH → bus Master -8 / 0 / +2 dB), chargé depuis `audio/volume_index` et appliqué dans `_ready()` ; `cycle_volume()` fait défiler et sauvegarde, `volume_label()` alimente le bouton. NORMAL par défaut laisse le mix historique à 0 dB ; le mute existant reste indépendant.
- **Menu** : `scripts/hud.gd` ajoute `volume_button` (`AudioVolumePreference`) comme 8ᵉ bouton de la grille d'options (2 colonnes × 4 rangées), libellé `VOLUME: LOW/NORMAL/HIGH` mis à jour au clic.
- **Tests** : nouveau `audio_volume` câblé dans `verify.yml` / `citests.json` ; `audio_mix`, `race_feedback`, `hud_focus`, `back_navigation` revérifiés PASS. QA visuelle : sonde menu `menu_audio_volume.png` **Pass** — 8 boutons équilibrés, `VOLUME: NORMAL` lisible.

### 2026-12-21 — Navigation Retour unifiée Échap + garde anti-double événement Android (1.214.0-rc / versionCode 228)

- **Diagnostic** : Échap (`ui_cancel`) ne fermait pas les dialogues/menus sur desktop alors que le bouton Retour Android le faisait depuis 1.212.0-rc ; et un même appui Retour Android pouvant émettre `ui_cancel` puis la notification système dans la même frame, la pause pouvait s'ouvrir puis se refermer aussitôt.
- **UX** : `scripts/hud.gd` ajoute `_dispatch_back()` avec garde par frame (`back_dispatch_frame`) autour de `_on_back_request()` ; `_unhandled_input()` route `ui_cancel` dans ce point d'entrée unique, tandis que `P` conserve le raccourci pause direct ; `_notification()` route `NOTIFICATION_WM_GO_BACK_REQUEST` dans le même point d'entrée. Aucun changement de rendu, de gameplay ou de sauvegarde.
- **Tests** : nouveau `escape_navigation` câblé dans `verify.yml` / `citests.json` ; `back_navigation`, `pause_lifecycle`, `sector_timing` et `ui_regression` revérifiés PASS.

### 2026-12-21 — Finalisation Play Store : assets et dossier de soumission (1.215.0-rc / versionCode 229)

- **Assets** : `docs/store/` régénéré depuis des rendus réels 1.215.0-rc — icône 512, bannière 1024×500, icône héros, splash et six captures 1920×1080 (menu 8 options, Woodworks, Switchback, Gauntlet, briefing, résultats) ; `assets/textures/boot_splash.png` synchronisé. QA visuelle : menu, course, bannière, icône et planche des 4 autres écrans **Pass**.
- **Release** : `ci/build_play_release.sh` lit dynamiquement le nom/code de version du préréglage `Android Play` (1.0.0 / code 229) pour `play-release-info.txt` ; `docs/PLAY_STORE_V1_FR.md` et `export_presets.cfg` alignés (debug 1.215.0-rc / 229, Play 1.0.0 / 229).
- **Dossier** : nouveau `docs/PLAY_STORE_FINAL_CHECKLIST_FR.md` (checklist Play Console, matrice Data Safety, preuves de validation, blocages externes : keystore, AdMob/UMP, produit `random_skin_6h`, backend de vérification, politique HTTPS, tests appareil). Tests billing `8/8` + configuration Play `3/3` PASS ; préflight local bloqué comme prévu sans SDK/secrets (plugins installés par le workflow CI).
- **Hors dépôt (éditeur)** : secrets de signature, IDs AdMob réels, backend HTTPS, fiche et déclarations Play Console, tests sur appareil réel. Aucune publication automatique.

### 2026-12-21 — Audit complet et conformité publicitaire UMP (1.216.0-rc / versionCode 230)

- **Audit** : inventaire complet du jeu (30 billes, 9 tracés, défi du jour, carrière, en ligne, audio/rendu, HUD FOCUS, volume, navigation Retour, tests/CI). Verdict pubs : architecture fail-closed saine mais non activée en QA, IDs/backend/tests réels à fournir ; manquait l'entrée UMP de modification du consentement et l'init des pubs en configuration interstitiel seul. Verdict optimisation : très bons fondamentaux (instancing, LOD, paliers, une passe) mais aucune mesure réelle Android ; instrumenter `_make_course` et les shaders avant d'optimiser.
- **P0** : `monetization_bridge.gd` initialise UMP/ads dès qu'un rôle rewarded ou interstitiel est configuré, expose `can_manage_privacy()` / `show_privacy_options()` (Poing UMP `show_privacy_options_form`), relit le consentement et détruit les pubs si révoqué ; `hud.gd` ajoute `PRIVACY OPTIONS` dans la boutique ; préflight refuse aussi l'ID application AdMob de test.
- **Tests** : nouveau `ads_privacy` câblé dans `verify.yml` / `citests.json` ; `freemium_skins`, `ad_pacing`, `ui_regression` revérifiés PASS.

### 2026-12-21 — HUD dans la safe area Android (1.217.0-rc / versionCode 231)

- **Diagnostic** : aucun traitement de `DisplayServer.get_display_safe_area()` ; sur téléphone à poinçon/encoche en paysage, les panneaux HUD des bords pouvaient passer sous le cutout.
- **UX** : `scripts/hud.gd` calcule des marges logiques à partir de la safe area physique, de la taille de fenêtre et du viewport (`safe_area_insets`, plafonnées à 8 % par côté), les applique aux offsets du `root` HUD (`_set_safe_area_insets` / `_apply_safe_area_insets`) et écoute `size_changed`. Desktop/headless restent à zéro ; contrôles tactiles et rendu 3D restent dans la zone sûre.
- **Tests** : nouveau `safe_area` câblé dans `verify.yml` / `citests.json` ; `ui_regression`, `hud_focus` et `back_navigation` revérifiés PASS. Validation sur téléphone à encoche encore requise.

### 2026-12-21 — Paliers de série Daily Dash et partage Play Store (1.218.0-rc / versionCode 232)

- **Constat** : le Daily Dash affichait la série localement mais sans objectif suivant ni célébration, et le texte partagé n'orientait pas vers la fiche Play.
- **UX** : `scripts/daily_dash.gd` ajoute les paliers 3/7/14/30/60/100 jours (`next_streak_milestone`, `is_streak_milestone`, `goal_text`, `milestone_note`) ; la carte Daily du menu affiche l'objectif courant, l'écran de résultats célèbre un palier atteint ou compte les jours restants, et le partage inclut le palier/objectif ainsi que l'URL Play Store statique (aucun appel réseau).
- **Tests** : nouveau `daily_milestones` câblé dans `verify.yml` / `citests.json` ; `daily_dash` et `ui_regression` revérifiés PASS.

### 2026-12-31 — Remix physique des secteurs intermédiaires

- **Base** : `c3c4ad673cb4572f7ef3c5d0ddde4fdcd5c2e8e7`. Les secteurs 6 et 8 deviennent distincts sur cinq variantes solo (Woodworks 2/3, Glacier 2/3, Forge 3). Les variantes d'introduction, Forge 2, le Daily Dash et les clients réseau ne reçoivent pas cette nouvelle géométrie.
- **Architecture** : `scripts/course_remix.gd` construit un prisme convexe et sa coque depuis les mêmes sommets, avec une incrustation métallique et un contour segmenté au sol. Les formes sont contenues dans l'ancienne empreinte ; le slalom conserve sa limite extérieure et libère 0,35 m à l'intérieur. Deux obstacles remplacés au maximum par course, aucun nouveau corps dynamique ni traitement par image. `race_feedback.gd` traite leurs impacts comme des rebonds.
- **Validation locale** : Godot 4.8 headless importe et lance le projet. Inspection des neuf tracés, avec vérification de l'absence de nouvelles formes en mode client et Daily pour chacun ; puis passage des 30 billes de z ≈ -55,5 m à z ≤ -96 m, à 60 Hz en physique réelle. Résultats : Woodworks 2 30/30 (15,88 s), Woodworks 3 30/30 (15,77 s), Glacier 2 30/30 (22,20 s), Glacier 3 30/30 (24,55 s), Forge 3 30/30 (31,05 s). Ce contrôle isolé ne constitue pas un chronométrage de course complète ni une mesure FPS Android.
- **Limites** : aucune compilation APK manuelle ni image rendue sur téléphone. Comparaison des trajectoires et de la lisibilité sur appareil requise ; les records personnels existants ne sont pas effacés par le remix.

### 2026-12-31 — Racecraft physique des concurrents au milieu de piste

- **Base** : `f43e1a923e0521a945ee7371d48e1433a4b3bb6e`. Six jardins de plots/slaloms statiques dans les cinq variantes solo remixées ; portiques animés, départ, jonction, arrivée, spécialistes du raccourci, Daily Dash et réseau conservent leurs décisions existantes.
- **Architecture** : `mid_racecraft.gd` indexe les AABB des colliders physiques (plot, bloc, chicane, prisme), dilatées du rayon de bille et de 0,10 m. Le bot compare les trajectoires latéralement atteignables avec le risque de collision statique et de croisement simultané avec les rivaux de même niveau. Décisions toutes les 0,30–0,42 s, uniquement à 2–14 m/s, force latérale plafonnée et aucune écriture directe de vitesse/position. La priorité existante des zones et mécanismes est conservée.
- **Validation** (Godot 4.8 headless à 60 Hz) : neuf parcours construits et six décisions d'évitement réelles vérifiées ; aucun index en mode Daily/client. Deux simulations comparables de 150 passages de z ≈ -55,5 m à -96 m, par lots de 30, donnent 150/150 avant et après. Médianes par variante (avant → après, s) : Woodworks 2 10,27 → 9,67 ; Woodworks 3 12,12 → 11,88 ; Glacier 2 14,30 → 15,22 ; Glacier 3 13,62 → 12,62 ; Forge 3 14,97 → 15,07. Moyenne des cinq médianes 13,06 → 12,89 s, moyenne du dernier passage 21,50 → 20,99 s ; fraction d'échantillons de bots à moins de 1 m/s 36,4 → 35,7 %. 377 échantillons de décision active à 10 Hz. Le résultat est mixte par variante, pas une preuve de performance générale ; les avertissements de libération des ressources à l'arrêt existaient déjà sur la base.
- **Limites** : simulation d'un tronçon, non d'une course complète ; aucun test sur Android, aucune compilation APK manuelle et aucune mesure de frametime sur téléphone.

### 2026-12-31 — Portiques oscillants et surfaces réactives

- **Base** : `13a3d843dfa9718e6f6f70b0db8eb361e439031a`. Les quatre portiques facettés des variantes solo remixées deviennent des corps animables synchronisés à la physique ; rotation locale sur la pente, trois cadences, bornes de ±0,52/0,27 rad, incrustation directionnelle et marquage conservateur autour de l'ancien volume. Le Daily Dash et le réseau conservent leurs portiques d'origine. Le son mécanique distingue le moteur oscillant.
- **Surfaces** : les dix bandes Woodworks/Glacier réagissent à la première interaction physique d'une bille (l'impulsion existante est inchangée), avec animation des couleurs dans les lots existants, coalescée par station. Cinq grilles métalliques Forge suivent la charge thermique du même cycle que l'impulsion ; une instanciation par évent, désactivée en Économie, sans nouveaux colliders ni lumières.
- **Validation** (Godot 4.8 headless à 60 Hz) : neuf parcours construits, 4 portiques contrôlés sur 81 poses chacun dans leur ancien volume local (324 poses), présence exclue sur les parcours Daily/client. Les cinq tronçons remixés font passer 30/30 billes chacun de z ≈ -55,5 à -96 m (150/150) ; le test a imposé des phases initiales différentes, donc les chronos ne sont pas un benchmark comparatif. Le contrôle intégration des mécaniques existant passe ; les deux contacts déclenchent/terminent correctement leur animation, les cinq grilles suivent le cycle chaud/froid et disparaissent en Économie.
- **Limites** : avertissements de libération des ressources à l'arrêt déjà présents sur la base ; rendu Android, courses complètes, FPS et sensibilité tactile non vérifiés, aucune compilation APK manuelle.

### 2026-12-31 — Lignes techniques et maîtrise du pilotage

- **Base** : `bcf6d126d46f5efe952bb19417302eca96801184`. Un défi optionnel à -61 m dans les cinq variantes solo remixées : Timber Precision (bande de vitesse), Ice Control (dérive limitée), Cool Crossing (franchissement complet de l'évent hors phase chaude). Aucune modification du Daily Dash, des modes réseau, des variantes protégées, des médailles ou de la monnaie de carrière.
- **Architecture** : un lot de repères vert menthe sans collision par tracé éligible. Le détecteur suit le déplacement physique échantillonné puis découpé aux plans d'entrée/sortie, vérifie la largeur, la hauteur, la vitesse minimale, le contact de surface ou la totalité de la phase froide. Un seul bonus longitudinal de 0,65 m/s au maximum par bille et par course, plafonné à 22 m/s sur cet axe. Bots et humain obéissent à la même règle. Indication anticipée uniquement si le canal HUD est libre, son et notification en cas de réussite, résultat local séparé de la progression.
- **Validation locale Godot 4.8 headless à 60 Hz** : 9 parcours chargés, 43 contrôles de traces contrôlées (trajectoires valides, sorties latérales, bonds, téléportation, inversion, glisse excessive, évent chaud et modes non éligibles). En physique réelle, 5/5 essais isolés valides sur les tracés concernés après ajustement du placement initial. Simulation de 5 pelotons de 30, de z ≈ -55,5 m à -96 m : 150/150 passages et 4 réussites spontanées de ligne technique, ce qui en fait un défi de précision rare dans le trafic. Les suites existantes `course_mechanics` et `ui_regression` passent.
- **Limites** : simulation d'un tronçon, pas un benchmark de course entière ; la sensibilité de pilotage et la lisibilité réelles sur téléphone restent à contrôler. Pas de compilation APK manuelle ; avertissements de libération des ressources à l'arrêt déjà présents sur la base.

### 2026-12-31 — Dépassements prédictifs et lecture des mécanismes

- **Base** : `aa88ce16eabcd4f00c45e8dc09756f3d0b58e22e`. La PR #140 prévoit le balayage latéral du leader sur 0,42 s, exclut les voies qui perdent leur marge au bord et limite le balayage des adversaires ordinaires à leur fenêtre de proximité longitudinale. Les arrivées rapides par l'arrière restent traitées de manière conservatrice.
- **Racecraft des remix solo** : les quatre jardins mécaniques rejoignent les six jardins statiques. Les 16 formes physiques mobiles (portique, deux bras indépendants et marteau par jardin) sont indexées une fois. Le planificateur projette leurs sommets dans le plan de piste sur huit intervalles de 0,10 s avec le même temps physique que les mécanismes. Les polygones projetés sont élargis selon le mouvement angulaire maximal et le rayon de bille ; le risque est évalué sur les segments de trajectoire, puis combiné avec les plots voisins et les passages proches des adversaires. Aucune modification des colliders, impulsions, contrôles humains ou mécanismes des parcours Daily/réseau. Les limites de force, les priorités de sécurité existantes et la cadence des scans restent en place.
- **Lignes techniques** : seuls les opportunistes déjà proches du passage peuvent viser le corridor, si leur trajet atteignable couvre toute la largeur utile et ne dégrade pas le risque de contact. L'évent Forge doit rester froid pour trois hypothèses de vitesse (85/100/115 %). La récompense existante reste exclusivement issue d'un franchissement physique.
- **Validation Godot 4.8 headless à 60 Hz** : 400 poses comparées aux corps animés (16 formes × 25 phases), les quatre portiques donnent une prédiction sensible à leur phase réelle, cinq passages techniques sont éligibles et Forge rejette une phase chaude. Comparaison isolée avec la tête précédente de la PR (`47112fd`), même placement de 30 billes et même graine sur cinq tracés : 150/150 passages dans chaque version. Moyennes des cinq médianes : 12,50 → 12,17 s ; des derniers passages : 26,27 → 21,89 s. Derniers passages (s), par tracé : Woodworks 2 15,83 → 15,83 ; Woodworks 3 20,88 → 22,57 ; Glacier 2 22,40 → 20,77 ; Glacier 3 30,77 → 19,55 ; Forge 3 41,48 → 30,75. Cinq lignes techniques réussies spontanément contre quatre auparavant ; 974 échantillons de décision active à 10 Hz contre 367. Ce résultat est mixte par tracé et n'est pas une mesure de FPS.
- **Régressions** : `ai_traffic`, `ai_hazard_prediction`, `biome_ai_choices`, `glacier_shutter_traffic`, `ai_navigation` et `final_pack` passent en headless ; 329/330 arrivées dans les onze pelotons finaux (seuil existant ≥95 % par tracé). Les essais ont été rejoués à cadence fixe après un échec d'assertion de démarrage du premier essai Glacier à cadence libre. Avertissements de libération des ressources à l'arrêt toujours présents.
- **Limites** : simulation d'un tronçon, pas un essai d'équilibrage complet sur toutes les variantes ; aucune compilation Android ni mesure sur téléphone. Le test d'IA des lignes techniques vérifie l'éligibilité et la trajectoire théorique, pas chaque récompense individuelle.

### 2027-01-01 — Fluidité du peloton et dégagements physiques

- **Base** : `a8d551f3fff9bbd9a624017d90a954368b86f2b4`. Le diagnostic de cinq pelotons initiés à z ≈ -112 m identifie un point dur dans les deux finales Glacier remixées : une crête physique chevauche la zone de chasse des pales/portiques. Le freinage longitudinal généralisé et l'évitement systématique à basse vitesse ont été essayés puis retirés : ils dégradaient les chronos médians et certains derniers passages.
- **Piste** : les crêtes finales de Glacier 2/3 (variantes solo remixées uniquement) sont déplacées après le dernier virage relevé avec leur marquage de saut existant. Le déclenchement de la ligne droite/du sprint final lit la sortie de cette crête et non plus seulement celle du virage. Les Daily et le réseau conservent la position originale ; les temps/ghosts déjà sauvegardés ne sont pas effacés.
- **Architecture IA** : calcul analytique du pic de proximité simultanée sur la fenêtre de dépassement existante (découpage aux changements de signe, sommet quadratique exact). L'ancienne approximation pouvait associer un écart latéral minimal au début à un écart longitudinal minimal plus tard. Le droit de passage des adversaires rapides venant de l'arrière reste conservateur. Le nouveau coût n'est activé que sur les remix solo.
- **Dégagement** : `pack_recovery.gd` interroge les vraies formes de collision avec une sphère de rayon 0,46 m, à trois distances sur huit directions possibles, uniquement lorsqu'une IA ordinaire bloque au-delà de la fusion des raccourcis. Le dégagement remplace l'impulsion déjà existante, sans téléportation ni puissance supplémentaire ; maintien de la direction pendant 0,52 s, retour à l'ancien secours si aucun passage n'est suffisamment dégagé. Pour le joueur bloqué et sans commande active, indication facultative « TRY LEFT/RIGHT » si la voie frontale est obstruée et une ouverture latérale existe ; aucun changement de contrôle, pas de nouveau composant HUD, priorité aux avertissements.
- **Validation Godot 4.8 headless à 60 Hz fixe** : 500 balayages comparés à 1 501 échantillons chacun (écart max 0,003951, 123 cas de surestimation indépendante >0,80) ; deux crêtes déplacées, vérification des positions originales Daily/client, conseil directionnel réel sur obstacle avec vitesse/position humaines inchangées. Sur cinq pelotons identiques de 30, 149/150 arrivées avant et après (une élimination déjà présente dans Woodworks 3), moyenne du dernier passage 40,20 → 29,89 s, part moyenne des relevés actifs <1 m/s 40,2 → 35,4 %, déclenchements du secours 194 → 123 dont 40 guidés. Chronos médians moyens 18,28 → 18,58 s ; le gain est concentré sur Glacier et la queue du peloton, pas sur tous les concurrents. Derniers passages (s), par tracé : Woodworks 2 31,98 → 32,05 ; Woodworks 3 37,28 → 26,17 ; Glacier 2 42,43 → 30,42 ; Glacier 3 53,62 → 21,40 ; Forge 3 35,67 → 39,42. Les pertes instantanées de vitesse >5 m/s restent comparables (777 → 789), ce signal ne représente pas uniquement des collisions.
- **Courses entières** : cinq pelotons identiques depuis la grille (120 s max, joueur sans commandes). 138/150 arrivées avant et après, mêmes 11 billes encore bloquées et même élimination. Médianes moyennes 54,91 → 54,01 s ; secours 1 138 → 1 094, dont 54 guidés. Les blocages persistants se trouvent surtout avant les raccourcis (z ≈ -6,7, -27, -35,2, -37,5, -47,2, -54,7 m), et deux dans le dernier tiers (-135,6, -160,6 m). Ce résultat identifie la prochaine priorité au lieu de présenter la fin de course isolée comme une amélioration universelle.
- **Régressions** : `ai_traffic`, `biome_ai_choices`, `glacier_shutter_traffic`, `race_moments`, `pack_dynamics`, `final_pack` (329/330), `daily_dash`, `replay_variation` et `online_rounds` passent. Aucun APK compilé manuellement ni performance mesurée sur téléphone ; les avertissements de libération des ressources à l'arrêt existent toujours.

## PROCHAIN LOT RECOMMANDÉ

Commencer par le scénario reproductible de mise à jour Android `APK A → APK B` avec deux versions signées par la même clé de test. Réutiliser les contrôles de signature et le transfert de carrière existants pour vérifier la conservation effective des données. La configuration d’une clé de diffusion durable dépend du détenteur de cette clé. Après la validation du scénario sur émulateur, enchaîner sur la lisibilité à 30 billes dans Woodworks, Glacier et Forge.
