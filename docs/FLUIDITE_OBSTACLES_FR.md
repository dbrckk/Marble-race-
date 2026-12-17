# Fluidité en course : prévision des obstacles et diagnostic

Le prévisionnel du retour en piste peut évaluer des bras tournants de Forge. Pour chaque tronçon du balayage, il relisait les nœuds de collision, leur taille et leur rotation. Désormais, une prévision relève ces données une fois, puis les réutilise pour ses tronçons. Les données restent propres à l'appel courant : elles ne survivent ni au changement de phase ni au changement de tracé. Les collisions, le mouvement des obstacles et le classement ne changent pas.

## Vérification ciblée

Godot 4.5.1, Linux : 1 764 comparaisons exactes sur les trois vrais obstacles enregistrés des trois tracés Forge, dont 1 714 contacts prévus et 50 absences de contact. Quatorze séries alternées de 18 816 appels chacune : environ 25,07 à 21,69 µs par appel, médiane des gains appariés de 14,01 %. C'est une mesure du calcul seul sur la machine de développement, pas du temps d'image ni des FPS sur Android.

## Affichage du diagnostic

Les chiffres de temps d'image et le compteur FPS occupent la même rangée, au-dessus des commandes Caméra et Pause. Ces deux commandes ne recouvrent plus le diagnostic. Le texte d'attente et le secours de copie du rapport sont traduits en français. L'export technique et ses critères ne changent pas.
