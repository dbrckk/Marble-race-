# Suivre sa bille dans un peloton

Deux informations doivent rester distinctes : le contour appartient à la
bille en 3D, tandis que le cartouche « TOI » est une annotation. Si un
obstacle ou une autre bille masque le joueur, le contour de la bille
disparaît derrière lui. Le cartouche peut encore indiquer où chercher.

## Le changement

- En poursuite pendant la course, les deux marques contrastées entourent
  le cartouche « TOI », et non plus la silhouette à l’écran. Ce même repère reste
  lisible en niveaux de gris et ne dessine pas de faux contour sur un obstacle.
- Huit skins équipés ont maintenant un fin liseré sombre et clair sur
  la surface 3D. Le motif central, la bille standard et l’aperçu en vitrine
  restent inchangés. Le liseré disparaît lorsque la bille est réellement
  masquée. Les deux finitions en verre sombre (Void Emperor et Obsidian
  Eclipse) restent intactes : ajouter le liseré réduisait le contraste
  mesuré pour Obsidian dans une vue du peloton.

## Ce qui ne change pas

- Les dangers, la trajectoire, les collisions et la caméra par défaut.
- Le nombre de billes, les skins disponibles et les règles qui les équipent.
- La position des avertissements et les boutons de course. Le mode Économie
  conserve son repère ; il n’ajoute pas de passage de rendu 3D pour la bille.

## Vérification en jeu

Comparer en caméra de poursuite, avec les mêmes positions de billes, le même
tracé et la même lumière. Vérifier en couleur et en niveaux de gris,
notamment sur le bois clair, la glace et la forge sombre. La comparaison
doit inclure au moins une bille masquée par un objet opaque. Le repère
doit aider à retrouver la bille sans suggérer qu’elle traverse l’obstacle.

Ces vues comparées dans Godot ne remplacent ni un essai à taille réelle sur
Android, ni une observation auprès de nouveaux joueurs.

### Résultat de la vérification native

Avec 30 billes en poursuite sur chacun des trois mondes, un écran opaque
témoin masque le joueur. Dans la zone de la bille masquée, l’ancien repère
colorait 140 à 141 pixels ; le nouveau n’en colore aucun. Le cartouche
reste visible au-dessus. Ces captures sont des recadrages Godot.

Liseré observé sur Solar Phoenix et Glacial Crown en Économie et Équilibré,
sans nouvelle géométrie ni passage de rendu. La bille standard, les deux
finitions sombres et le verre caché derrière un objet opaque ne deviennent
pas artificiellement visibles.
