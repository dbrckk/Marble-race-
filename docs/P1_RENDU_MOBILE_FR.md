# Réduire le travail du rendu sans appauvrir la course

Deux postes sont mesurés séparément : les appels de rendu 3D des éléments
immobiles et les mises à jour de style inutiles de l’interface de course.
Ni l’adhérence, ni les silhouettes des dangers, ni leurs délais d’annonce
ne doivent changer. Les deux optimisations se jugent à caméra identique.

## Interface

Godot signale un changement de thème même si le jeu lui redonne exactement
la couleur ou la taille actuelle. Les libellés de course gardent maintenant
leur style tant que la valeur est identique. Un vrai changement, par exemple
quand une menace devient urgente, est toujours appliqué immédiatement.

Sur neuf poses stabilisées et 5 400 mises à jour au total dans Godot 4.5.1,
les notifications de thème passent de 24 000 à 1 200 (−95 %). Les neuf
captures de l’interface seule à 960×540 sont identiques octet pour octet.
Il s’agit de notifications de thème, pas d’un gain de 95 % sur les images
par seconde ou sur le temps CPU total.

## Rendu 3D

Les socles immobiles des pales et des marteaux partagent des lots par
tronçons de piste. Les pièces animées et leurs collisions restent séparées.
Les socles restent visibles en Économie, sans nouveaux éclairages ni ombres.

Trente paires de vues à 960×540, dans les trois mondes, avec 30 billes et la
même caméra sur Godot 4.5.1 Compatibility (Mesa logiciel) :

| Réglage | Appels 3D visibles économisés par vue | Hausse maximale des triangles soumis |
| --- | ---: | ---: |
| Économie | 0 à 6 | +0,58 % (départ de Glacier) |
| Équilibré | 0 à 7 | +0,26 % (fin de Forge) |

Sur Forge en course (Équilibré), la vue chargée passe de 420 à 413 appels
3D visibles. Les compteurs du HUD et des ombres restent identiques. Les
rendus sont identiques sur 29 des 30 paires ; la dernière diffère d’un pixel.
Les regroupements préservent les 106 socles d’origine sur les neuf tracés ;
les tailles et les positions sont inchangées à la précision du moteur.

## Validation Android

Une baisse des soumissions 3D réduit le travail à préparer avant le dessin ;
elle ne mesure ni la durée du dessin par le GPU, ni l’échauffement.
La fiche [Redmi à froid et à chaud](ANDROID_PERFORMANCE.md) reste le contrôle
de sortie : trois sessions par condition, même APK, Économie, même tracé et
même ligne au retour du pont. Ne pas convertir un résultat Mesa logiciel
en débit d’images sur téléphone.

## Reconnaître le départ sans se fier à la couleur

Les tours allument leur lentille centrale au départ, à la place du signal
de compte à rebours. La barre au sol affiche simultanément six chevrons
clairs, orientés vers la course, jusque dans le profil Économie. Le motif
utilise le matériau de la piste : pas de nouvelle géométrie, source de
lumière, texture ou passe de rendu. Le compte à rebours et le lâcher des
billes ne changent pas.

Le rendu isolé du motif sur Mesa GLES 3 compare les trois matériaux et
les trois profils : aucune différence avant le départ, chevrons distincts
en niveaux de gris au départ. Le scénario Godot contrôle séparément la
synchronisation du jeu sur les neuf tracés. Cela ne remplace pas un essai
visuel en jeu sur Android.

## Stabiliser la caméra de poursuite

Le réglage « Caméra : stable », accessible dans les menus principal et de
pause, garde une distance de référence à l’accélération et au freinage,
atténue le déplacement du regard lié aux corrections latérales et ne
recadre plus sur un duel. Le virage, l’obstacle imminent, la zone de réception
et la foule devant un danger restent pris en compte. Les autres vues,
la caméra dynamique et la physique ne changent pas.

## Lire un évitement urgent d’un coup d’œil

Le pictogramme d’alerte affiche une flèche blanche quand le message urgent
donne une direction explicite. Une mention comme « herse à gauche » ne
suffit pas : tant qu’aucun passage n’est indiqué, le triangle reste affiché.
Le symbole suit le bandeau prioritaire en français et en anglais, sans
ajouter de ligne ni modifier la prédiction, les sons ou la physique.

## Repérer la prochaine borne de chrono

En solo, le radar distingue par une encoche plus haute la prochaine borne,
puis l’arrivée après le troisième intermédiaire. Une borne sautée n’est
pas validée en se fiant à la position seule. En ligne, les deux indicateurs
de progression sont masqués quand les données sont suspendues. Le radar
est rafraîchi dès la reprise, puis retrouve sa cadence d’origine.
