# Une piste plus légère dès la grille

La caméra de poursuite ne peut pas voir la route au-delà de son plan
lointain. Les lots instanciés de planches, de rails et d’incrustations
cessent de soumettre les sections déjà entièrement derrière ce plan, avec
un mètre de marge. Le calcul prend en compte les boîtes des vrais maillages,
les joints, la pente et l’orientation de la caméra.

Le lot est déjà prêt pendant le compte à rebours. Lorsqu’une section
rejoint la zone visible, on réintègre les données d’origine, dans le même
ordre et sans créer de nouveau lot de dessin. Les maillages ombrants
restent entiers ; la caméra alternative, le menu et l’écran de résultat
rétablissent les lots complets. Aucun changement de collider, de
sauvegarde, de matériau ou de physique.

## Résultats

Godot 4.5.1 Compatibility, Mesa logiciel, 960 × 540 et 30 billes.
Comparatif dans les vues de jeu à caméra, positions et qualité identiques :

| Profil | Grille et premier obstacle | Retour du pont |
| --- | --- | --- |
| Économie, neuf tracés | 15 720 à 15 780 triangles soumis en moins, −8,48 à −10,99 % | −2 880 triangles par vue |
| Équilibré, trois circuits | −28 800 triangles, −9,88 à −12,78 % | Plan lointain déjà au-delà des sections ; aucun changement |

Les 33 vues où des triangles sont effectivement écartés sont identiques
pixel pour pixel. Sur les 15 autres, un seul pixel diffère dans une
comparaison sans changement de lot. Les appels de dessin, les ombres et
l’interface restent inchangés. Sur les neuf tracés, 270 instants de
simulation, positions et vitesses des 30 billes, concordent avant et
après. La restauration des lots en caméra alternative et les sauvegardes
ont également passé leurs contrôles locaux.

Le banc `tools/performance/viewport_bridge_benchmark.gd` se lance en
viewport Linux avec `MR_COMPARE_SURFACE=yes`, `MR_PAINT_LAYOUT=0/1/2`,
`MR_QUALITY=0/1`, un `MR_OUT` isolé (données et configuration XDG
sous `data` et `config`) et `--time-scale 0.000001`. Il vérifie aussi
que les octets de chaque instance conservée restent identiques.

Ces valeurs mesurent la géométrie soumise, pas les FPS du Redmi. Les
seuils de fluidité sur appareil physique restent à valider.
