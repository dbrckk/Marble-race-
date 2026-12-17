# Marble Race: Lost Tracks — audit du jeu

**Référence auditée :** [5c226a4](https://github.com/dbrckk/Marble-race-/commit/5c226a4b76ce791c37af4a01cb4ddc2ed025575e), PR de travail [#114](https://github.com/dbrckk/Marble-race-/pull/114), 17 décembre 2026. **Statut :** candidat Android de test, pas une version Play Store. Voir le [plan d’amélioration](PLAN_AMELIORATION_MARBLE_RACE_FR.md).

## Conclusion

Marble Race a déjà une identité exploitable : une course de billes physiques dans des circuits miniatures, avec des trajectoires différentes à apprendre. Le pari produit est de faire progresser le joueur de **« je comprends où rouler »** à **« je sais pourquoi j’ai gagné du temps et je peux le refaire »**. La force du jeu n’est pas le nombre de textures ni le chaos seul, mais la combinaison de la conduite, de la lecture du peloton et d’un raccourci réellement praticable.

Le frein principal n’est pas un manque de contenu. C’est la confiance : une bille doit rester identifiable, un objet solide doit réagir au contact, un bon choix doit être compréhensible et le jeu doit repartir sans perdre la progression. Plusieurs améliorations visuelles sont déjà solides en caméra de course. En revanche, la fluidité sur Redmi 13C et la compréhension par de nouveaux joueurs ne sont pas démontrées. Il manque aussi une validation Android reproductible sur le build exact.

## 1. Ce que le joueur peut réellement faire

| Étape | Le jeu aujourd’hui | Enjeu |
| --- | --- | --- |
| 1. Choisir | L’entrée **Première course** lance directement Woodworks avec une recommandation. La préparation, le code duel, le multijoueur, les options et les cartes de circuits sont aussi sur l’accueil. Les deux autres circuits s’ouvrent avec de vrais résultats. | L’action principale existe, mais les services annexes attirent l’œil dès la première visite. |
| 2. Prendre la main | Avance physique et force longitudinale, direction latérale analogique, turbo rechargeable et contrôle tactile à deux doigts. La consigne Woodworks bascule selon les gestes réellement détectés. Gaucher/droitier, sensibilité, vibration et caméra stable sont disponibles. | Comprendre le joystick et le turbo n’est pas la même chose que découvrir le premier passage sûr. |
| 3. Faire des choix | Les 30 billes sont physiques, dont le joueur et 29 adversaires en solo. Les bots évitent, doublent et prennent des routes. Six aptitudes changent le comportement ; les ramassages instantanés ont des positions définies et sont réservés aux humains. | Une partie peut être variée sans être parfaitement reproductible. Éviter de confondre progrès de conduite, qualité du départ et contacts du peloton. |
| 4. Lire le terrain | Un parcours principal et un pont élevé optionnel, avec embranchement et retour. Dangers mobiles, guidage de route, conseils de conduite et indications de turbo cohabitent. | La fenêtre pertinente est courte : un message de trop peut masquer la décision du moment. |
| 5. S’améliorer | Résultat et quatre secteurs, meilleur temps, ghost de comparaison lorsqu’éligible et bouton de rejeu sur le même tracé. Récompenses de maîtrise et progression de carrière. | Expliquer d’abord une perte concrète et une action pour la prochaine tentative ; garder le détail à la demande. |
| 6. Rejouer avec d’autres | Défi chrono hors ligne via MR1, code texte et carte QR exportable ; multijoueur optionnel à serveur d’autorité, jusqu’à quatre humains sur une grille de 30. | Ne pas mettre le serveur, un compte ou un QR sur le chemin de la première course. |

Les **neuf tracés** sont **trois variantes par circuit**, pas neuf cartes indépendantes. Les ponts et la trame des sections sont partagés ; les courbes, dispositions et dangers changent réellement :

- **Woodworks** met l’accent sur les passages entre taquets, les bras mobiles, la gestion du turbo et le choix piste/pont. Le moulin et la charpente identifient le lieu sans ajouter d’obstacle.
- **Switchback / Glacier** met l’accent sur l’adhérence, la sortie des plaques de glace et le positionnement avant le volet, surtout au retour du pont. Le sol, la toiture et les pylônes sont visuellement distincts.
- **Gauntlet / Forge** met l’accent sur les pistons et évents à phase, puis la précision sur le pont et ses trois portiques. La fonderie et le métal en fusion donnent une lecture du décor différente de la chaussée.

Le premier déblocage demande un **top 10 Woodworks**, le second un **top 8 Glacier**. C’est une incitation à maîtriser chaque piste, mais aussi un risque de ne jamais voir les deux autres univers. Le verrou existe ; son effet sur les joueurs reste à mesurer. La direction est manuelle au sens où le jeu ne change pas de voie à la place du joueur. Il existe néanmoins un rappel latéral près du rail et des impulsions de dégagement, à distinguer d’un joystick ignoré ou d’une téléportation. Aucun rattrapage des bots selon le classement n’a été identifié dans les fonctions de pilotage examinées ; ce n’est pas, à lui seul, un verdict d’équité.

Sources : [tracé](../scripts/track_path.gd), [mécaniques](../scripts/course_mechanics.gd), [pont](../scripts/shortcut_route.gd), [bille et forces](../scripts/marble.gd), [navigation des adversaires](../scripts/ai_race_strategy.gd), [commandes tactiles](../scripts/touch_controls.gd), [ramassages](../scripts/race_items.gd), [carrière](../scripts/career.gd) et [HUD](../scripts/hud.gd).

## 2. Lisibilité et confiance en course

| Observation | Preuve / limite | Décision |
| --- | --- | --- |
| Une bille en saut pouvait traverser la partie haute d’un moyeu visible. | Reproduit avant le correctif à 12 et 24 m/s. Le build audité ajoute au moyeu le volume supérieur manquant. Les essais A/B ont constaté le contact sur les trois circuits ; pale habituelle, passage latéral et survol libre préservés dans les cas de contrôle. [Scénario de régression](../tests/woodworks_opening.gd). | Conserver ce cas bloquant. Pour tout autre signalement, identifier l’objet et séparer collision réelle, passage autorisé et occultation. |
| La bille standard cuivrée se fondait sur bois, forge ou dans le trafic. | Signalement joueur et comparatifs natifs. Le build audité applique un contour clair/sombre directement sur la sphère et éclaircit le repère **TOI**. Une occultation opaque masque bien le contour ; le motif premium n’a pas été modifié. | Conserver la silhouette, pas de halo à travers les murs. Vérifier les palettes premium et les trois fonds sur petit écran avant tout renforcement. |
| Les trois mondes ont une identité mais partagent une composition de couloir à longue perspective. | Passage en caméra normale et comparatifs de la branche. Les textures et éléments animés sont réels ; le ressenti « fini » est un jugement, pas un score public. | Fixer quelques moments de lecture forte par circuit, plutôt qu’augmenter partout le nombre d’effets. |
| Le danger, le turbo et le peloton demandent l’attention au même instant. | HUD et aides existent, mais le jeu n’a pas encore prouvé que le joueur comprend en première rencontre la différence entre passage libre, fenêtre mobile et embouteillage. | Une instruction immédiate + une seule indication secondaire ; forme et contraste avant la couleur. |
| Le français ne couvre pas tout le parcours. | La première course, le guidage et plusieurs actions sont traduits. Réglages, libellés de carrière et parties du multijoueur utilisent encore des chaînes anglaises. | Terminer le trajet utile FR : accueil, options de confort, jeu, résultat, rejeu, invitation et erreurs récupérables. |

Légende des preuves : **reproduit** = scène ou trajectoire effectivement exécutée ; **observé dans le code** = comportement établi par la lecture du chemin concerné ; **hypothèse** = jugement de produit sans observation de joueurs ; **non mesuré** = aucune donnée exploitable pour ce contexte. Une capture grossie peut expliquer un détail, mais doit être accompagnée d’une image à taille normale pour juger la course.

### Parcours visuel de référence

[Planche : accueil → grille → course → pause → reprise, avec exemple Glacier](screenshots/audit-5c226a4-parcours.jpg). Rendu Godot 4.5.1, interface française, fenêtre 960×540, Équilibré, environnement de bureau. Parcours exécuté depuis un profil vierge de test ; attente du compte à rebours abrégée dans le harnais. Ni chronométrage utilisateur, ni test RC Android, ni test à 30/60 i/s sur téléphone.

### Ce que montrent les captures larges

En 1000×450, le rendu de bureau réellement observé garde **800×450 utiles** et deux bandes latérales de 100 px. Dans la caméra de course à 64 km/h, la bille mesure environ **15 pixels de diamètre**, d’où l’intérêt du contour contrasté et de ne pas surcharger son voisinage. La cible **Première course** fait 40 px de haut dans cette configuration, **Caméra** environ 26 px, et plusieurs réglages environ 33 px : ce sont des **pixels de capture**, pas des dp Android ni une mesure de confort sur Redmi. Le test doit reprendre ces éléments avec les vrais insets et les deux dispositions de mains.

La vue Glacier montre en même temps bord, embranchement et glace ; la Forge peut afficher bord, évent et ramassage. Dans le début de course Woodworks, un appel de rivalité peut apparaître pendant le guidage du joystick. Ces éléments existent à l’écran ; leur taux de lecture reste inconnu. Ne pas supprimer les informations physiques, mais différer celles qui ne changent pas la décision immédiate.


## 3. Technique, performance et livraison

### Simulation, rendu et audio

- **Simulation :** 30 corps physiques à 60 Hz. Le budget des graphismes ne doit pas réduire les corps ou modifier la physique. Deux groupes d’instances de billes adverses, éléments routiers et murs regroupés, couches distinctes par qualité. Voir [architecture de performance](ANDROID_PERFORMANCE.md) et [comparaisons de rendu](VIEWPORT_BENCHMARK.md). Les appels de rendu et les triangles ne mesurent ni le coût réel des shaders, ni la chauffe du Redmi.
- **Architecture :** la logique est déjà répartie en modules de piste, d’IA, de carrière et de réseau. Le gros risque d’entretien est la coordination entre [game.gd](../scripts/game.gd) et [hud.gd](../scripts/hud.gd) : ordre de priorité affichage, états pause/menu/course, cycle réseau et apparence de capteurs. Vérifier un état complet plutôt que réécrire en bloc. Garder collision, signaux et peinture synchronisés par une seule source de données par obstacle.
- **Audio et confort :** les cue de danger et impacts peuvent passer devant le vent/turbo. Caméra stable, son et vibration sont séparés. Audibilité sur petit haut-parleur, lisibilité sans son, lecture à lumière forte et préférences au redémarrage restent des cas à vérifier. Les signaux essentiels ne doivent dépendre ni du vert/rouge seuls ni de l’audio.
- **Réseau :** positions serveur et interpolation du client. L’interpolation rectiligne est un **risque de présentation** autour d’un obstacle entre deux positions autorisées ; aucun passage en ligne correspondant au signalement n’a été reproduit ici. Mesurer l’écart client/serveur en boucle locale avant toute correction, et conserver l’autorité du serveur. L’adresse de production et le niveau de service réel ne font pas partie de cette preuve.
- **Duel et données :** MR1 vérifie le format et les erreurs de saisie, pas l’authenticité d’un score. Il ne contient pas une révision physique de tracé. Défi entre mêmes versions, hors ligne ; ne pas le présenter comme classement authentifié. La sauvegarde locale est exportable. Vérifier restauration, copie du code et mise à jour sans désinstallation. Les identifiants publicitaires/billing de production sont laissés vides dans [la configuration](../monetization_config.cfg) : ne pas confondre présence du code et service actif.

### État Android du commit de référence

| Contrôle | Constat vérifié au démarrage de l’audit |
| --- | --- |
| Régressions et export de test | [50082766973](https://github.com/dbrckk/Marble-race-/actions/runs/50082766973) vert ; les 60 scénarios Godot ont aussi passé localement sur la référence, avec régression de contact. L’export debug n’est pas un AAB signé Play. |
| Émulateur Android 11 (API 30) | [50082767126](https://github.com/dbrckk/Marble-race-/actions/runs/50082767126), première tentative : paquet/certificat/version cohérents, tap lancé avec 30 billes, mais attente expirée avant passage de l’état compte à rebours à course active ; pas de preuve de reprise ou de sauvegarde sur cette tentative. L’origine exacte n’est pas démontrée. Une relance unique est en cours à la rédaction. |
| Émulateur Android 16 (API 36) | [50082766972](https://github.com/dbrckk/Marble-race-/actions/runs/50082766972), première tentative : problème de téléchargement/archive SDK suivi d’un émulateur inaccessible avant le test applicatif. Ce résultat n’est pas une preuve de crash du jeu. Le succès antérieur en paysage stabilisé portait sur a0c2f71, pas sur le nouveau commit ; une relance unique est en cours à la rédaction. |
| Redmi 13C et appareils réels | **Non mesuré.** Ni le logiciel Mesa, ni un émulateur, ni une moyenne d’i/s ne prouvent les délais tactiles, les larges pauses, la stabilité à chaud ou les performances d’un téléphone. |
| Orientation, signature, publication | Retour en paysage stabilisé, rotation à froid et détection du geste sont trois épreuves distinctes. APK debug, mise à niveau de test signée avec la même clé au sein d’un job, AAB de démonstration et signature de production sont quatre choses différentes. Ne pas faire désinstaller pour contourner une incompatibilité. |

Les liens de workflows permettent de consulter les nouvelles tentatives sans rétroactivement transformer les résultats de la première. Voir aussi [preuves Android datées](ANDROID_CANDIDATE.md), [procédure de mise à jour](ANDROID_UPDATES.md) et [protocole de test débutant](PLAYTEST_FIRST_RACE_FR.md). Le README mélange une longue chronologie et les instructions de prise en main : isoler le statut de la version actuelle et éviter de relire « 40 billes » comme une propriété du présent.

## 4. Décisions recommandées

1. **Verrouiller la confiance et le diagnostic** : obstacles au comportement concordant, passage explicite, reprise vérifiée, sauvegardes préservées, build identifié.
2. **Faire réussir une première course et donner envie d’une seconde** : le premier échec de compréhension récurrent vaut plus qu’un nouvel effet visuel.
3. **Rendre chaque circuit mémorable par une décision de pilotage**, avec une direction artistique qui explique ce choix plutôt que de le masquer.
4. **Rendre un défi abordable et comparable** avant de l’élargir : même parcours, mêmes règles, écart intelligible, invitation facile à reprendre.
5. **N’annoncer ni performance, ni succès en boutique, ni viralité sans preuves.** Préparer des cartes ou clips partageables est utile ; juger leur succès est une expérience à part.

Les lots, critères chiffrés et conditions de sortie sont détaillés dans le [plan](PLAN_AMELIORATION_MARBLE_RACE_FR.md).
