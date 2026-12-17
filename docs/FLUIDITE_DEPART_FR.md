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
