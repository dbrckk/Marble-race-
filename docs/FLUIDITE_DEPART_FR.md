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
