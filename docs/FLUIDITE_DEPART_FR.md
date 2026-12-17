# Fluidité au départ à 30 billes

Cible : réduire les soumissions au moteur sur la grille et dans le peloton, sans réduire la qualité des matériaux, le nombre de concurrents, la fréquence de la physique ou la cadence des alertes.

- Le peloton ne réécrit plus une transformation exactement identique pour une même bille, un même emplacement et le même niveau de détail. Les positions effectivement nouvelles passent toujours au rendu ; les tests de visibilité et les limites des instances restent mis à jour.
- Woodworks et Glacier réutilisent les positions du pas physique pour leurs portes multiples. Les impulsions lisent toujours la vitesse au moment de la décision, dans le même ordre de porte et de concurrent. Forge conserve la lecture directe quand les pistons se relaient.
- Le HUD évite des écritures de couleur et de matériau identiques. La phase animée des effets de vitesse et les alertes urgentes continuent à la cadence d’origine.
- Les socles et rebords répétés du showroom sont instanciés par petits groupes opaques, chacun sur son côté. Les formes, inclinaisons, matières et profils d’ombres sont conservés.

## Vérification

Les chiffres de rendu proviennent de Godot 4.5.1 en Compatibility. Les vues avant/après emploient la même caméra de poursuite et le même état des 30 billes. En Économie, sur Woodworks, le regroupement seul fait passer la grille de 168 à 161 appels 3D visibles et le peloton à −5 m de 169 à 164. À −15 m (mise en place fixe), on passe de 175 à 170. Le nombre de soumissions d’ombres et d’interface est inchangé ; les groupes peuvent soumettre quelques triangles de marge (+648 maximum, environ 0,38 % sur ces vues). Le contrôle des 108 transformations sur les trois mondes retrouve à l’identique les positions et inclinaisons d’origine. Les chiffres de soumissions et les mesures de routines GDScript sur cet environnement Linux ne se convertissent pas en FPS Android.

Sur Woodworks, neuf paires alternées de mesures (3 000 appels par paire et version) donnent pour la seule routine des portes une médiane d’environ 35→19 µs avant la première porte, 44→31 µs dans le peloton à la porte. L’animation de l’interface est comparée séparément sur 720 images, avec les mêmes paramètres finaux et la même phase. Les événements et collisions réels restent couverts par les contrôles d’intégration de mise en course, de traversée et de précision.

Sur téléphone, activer **AFFICHER FPS**, choisir un profil fixe et consigner les fenêtres GRID, FIRST 5s et FIRST OBSTACLE au premier départ et après échauffement. Garder la même version, le même tracé et le même profil. Comparer les temps d’image et les saccades, et non le seul FPS moyen. Le comportement thermique et les FPS du Redmi 13C ne sont pas mesurés ici.

## Premier obstacle et retour du pont

Le premier plan conserve ses mêmes modèles et ne soumet plus les blocs dont la boîte entière se trouve devant le plan lointain ou derrière la caméra. Le retour aux emplacements d’origine est vérifié lorsqu’on change de caméra, de qualité, ou qu’on relance une course. Les couches d’ombre, d’interface et le nombre d’appels n’augmentent pas.

Mesures natives à décors identiques, caméra de poursuite et 30 billes : en Économie, **−3,06 à −4,85 %** de triangles visibles soumis sur les six vues des trois circuits, avec les six images avant/après identiques pixel par pixel. En Équilibré, **−1,94 à −3,27 %** ; les shaders animés empêchent de promettre une parfaite égalité d’image sans neutraliser l’horloge de rendu.

La détection du pont écarte désormais les billes latéralement hors du tablier avant de calculer sa hauteur. Le même rayon physique est réutilisé à chaque échantillon de contact, sans changer la cadence ni les exclusions. Les cristaux de bonus prennent à chaque image la dernière pose physique, sans recaler la sphère de collecte. Un premier filtre écarte les trajectoires entièrement en dehors de leur portée avant le calcul géométrique complet. Les commandes, délais et effets conservent leurs conditions.

Le test de mise à jour Android accorde une courte marge supplémentaire si l’émulateur logiciel progresse encore, est au premier plan et a presque terminé le décompte. Il n’évite aucune étape, et n’est pas un seuil de fluidité sur Redmi.

Pour reproduire les compteurs d’image sous Linux, choisir un dossier temporaire vide, puis :

```sh
out="$(mktemp -d)"
mkdir -p "$out"/data "$out"/config
MR_OUT="$out" MR_QUALITY=0 MR_COMPARE_CULL=yes \
XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" \
godot --rendering-method gl_compatibility --audio-driver Dummy --path . \
  --script res://tools/performance/viewport_bridge_benchmark.gd
```

`MR_QUALITY=1` utilise le profil Équilibré ; les captures gardent une fenêtre 960×540 et isolent les sauvegardes. Une image figée ne mesure ni les images par seconde ni la température du téléphone.

## Stabilité du profil automatique

Le profil Auto peut encore alléger une course qui accumule les images trop lentes. En revanche, atteindre 60 FPS en Économie ne signifie pas que le même appareil tiendra ce rythme en Équilibré. Auto attend donc le **prochain départ sur le même circuit** pour réessayer Équilibré, une seule fois par session Auto. Un passage rapide suivi d’une période instable ou d’une pause n’arme pas cet essai. Si la tentative ne tient pas, Auto reste en Économie ; les trois profils fixes restent disponibles, et sélectionner de nouveau Auto repart d’un historique vide.

Le scénario Godot démarre une vraie course et injecte le même calendrier de mesures aux deux versions : douze secondes faibles, vingt-huit bonnes, puis la même alternance. L’ancienne logique réactivait les ombres et le profil Équilibré au milieu de la course, puis les retirait à nouveau. La logique corrigée conserve une seule adaptation descendante dans la course, attend le prochain départ pour faire son essai et n’effectue pas de second essai automatique. Les choix enregistrés et limites d’images par seconde ne changent pas. Le calendrier de mesures est contrôlé, pas relevé sur un Redmi.

## Rivets hors champ et préparation d’un nouveau tracé

Les 324 rivets conservent leurs couleurs et transformations d’origine dans leur lot unique. Les sections entièrement devant le plan lointain ou derrière la caméra sont écartées en poursuite ; les autres caméras conservent le lot complet. Une seule mise à jour est envoyée au rendu lorsque la plage de sections change. Vérifié sur 1 296 positions caméra, les neuf tracés et les trois niveaux graphiques.

Comparaison native supplémentaire, avant/après cette amélioration seule : **−6,0 à −8,3 % de triangles soumis en Économie**, sur six vues du premier obstacle et du retour de pont, toutes identiques pixel par pixel. En Équilibré, **−3,2 à −4,0 %** ; les appels de rendu, ombres et éléments d’interface mesurés restent les mêmes dans les deux profils.

Lors de la construction d’un tracé, les planches partagent le résultat des calculs de hauteur et de pente d’une même section. Les huit matériaux gardent leur ordre d’origine, y compris les graines de veinage. Leurs colliders individuels et les rainures sont conservés.

Le scénario Android 16 sait désormais relancer une fois son APK de test si le journal de **son propre processus** montre que l’encoche simulée a recréé l’activité avant le démarrage de Godot. Il ne relance pas une erreur de script, une erreur du scénario ou un arrêt après le premier repère de jeu. L’encoche, la navigation Retour et la reprise de la même course restent vérifiées.

## Passer d’une course à l’autre

Les actions qui reconstruisent le décor affichent **Préparation du circuit** avant de commencer, avec le nom du circuit et le numéro du tracé. Le jeu démarre ensuite le même tracé et le même compte à rebours. La préparation ne lance jamais une seconde course si l’on tape deux fois. Retour ou l’interruption par une autre application annule une préparation qui n’a pas encore commencé sa construction. Rejouer le même tracé réutilise le plateau et garde le chemin immédiat.

Les routes emploient désormais une forme pour toutes les planches identiques d’un plateau, et une autre pour les barrières droites. Chaque corps, position, inclinaison, couche, matière physique et possibilité de désactivation reste indépendant. Les formes sont recréées pour chaque plateau, pas modifiées ou partagées entre courses. Cela évite 283 à 284 allocations de formes par reconstruction. Les 5 540 descriptions physiques des neuf tracés et les trajectoires des 30 billes au début de chaque circuit sont identiques dans les comparaisons. Le gain de temps d’exécution varie selon le circuit et le poste : pas de chiffre promis sur téléphone.
