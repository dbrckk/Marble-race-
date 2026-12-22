# Les dangers doivent rester lisibles avec ou sans son

Une alerte indique un risque lié à la trajectoire prévue, et non le simple
fait qu’un mécanisme bouge à l’écran. La physique, les déclencheurs, les
vibrations et les quatre sons d’alerte restent identiques.

## Son : laisser de la place à l’attaque

Le signal est bref. Avant, il pouvait commencer avant que la musique et
le vent n’aient baissé, surtout si le rendu tardait à envoyer l’image
suivante. Au moment où l’alerte est acceptée, le jeu réduit légèrement les
boucles actives : jusqu’à 2,8 dB pour la musique et sa percussion, 4 dB pour
le vent. Si ces sources sont déjà baissées ou silencieuses, il ne leur
impose pas une seconde baisse complète. La suite du fondu est inchangée.

Le signal garde son niveau. Une alerte en double n’empile pas une nouvelle
baisse du mix et le mode Son coupé n’envoie pas de son.

## Image : montrer un vrai danger à la sortie du piston

Sur Forge, le passage dangereux après un piston avait déjà une prévision
de contact réelle. Le cartouche pouvait indiquer une esquive sans prendre
le même niveau d’urgence que les autres obstacles. Il utilise désormais
le triangle et le contraste déjà présents lorsque le contact prévu
devient imminent (0,65 s ou moins) et que c’est bien l’alerte sélectionnée.
Un passage libre ou une alerte plus lointaine conserve sa présentation
normale. Le triangle reste lisible en niveaux de gris et au volume zéro.

## Valider

- Comparer à danger, position, vitesse et mix identiques, avant le prochain
  rafraîchissement du mix. Vérifier la priorité sur le turbo, l’absence
  d’empilement et le retour normal du fond.
- Ajouter une écoute sur vrai téléphone à volume ordinaire. Une simulation
  limitée en fréquences confirme une différence dans la bande testée,
  pas la clarté d’un modèle précis de haut-parleur.
- Son coupé, reconnaître une ligne libre et un obstacle imminent en
  caméra de poursuite, sans prendre l’effet de lumière pour un signal.

## Résultat de la vérification locale

Le rapport entre le signal et le fond gagne environ 2,8 dB sur les 35
premières millisecondes après filtrage de 550 à 3 000 Hz. Le test utilise
les trois musiques et 177 points de départ appariés par circuit, avec
musique, percussion, vent et une touche de turbo. Dans un second modèle
(350 à 3 500 Hz, roulement inclus), le même intervalle gagne environ
2,1 dB. Les quatre sources d’alerte restent identiques et aucun écrêtage
n’a été observé dans ces simulations. Elles ne mesurent ni tout le mix du
jeu, ni la restitution d’un haut-parleur de Redmi 13C.

À Forge, un bloc latéral réellement prévu après le piston (contact à
0,625 s) affiche le triangle au volume zéro. La ligne libre et le même
type de danger à 0,833 s n’affichent pas ce symbole d’urgence.

## Une direction seulement si le jeu a un passage à proposer

Un balayage peut condamner la ligne actuelle sans laisser de passage
latéral confirmé. L’alerte garde son triangle et son horaire, mais ne
déduit plus « gauche » ou « droite » du côté où le mécanisme est fixé.
Une flèche peut encore être donnée par le repère du même obstacle.
Le piston de Forge ne se déplace pas latéralement : s'il reste assez
de temps, la prévision vérifie le côté opposé avant de l'indiquer,
y compris sans repère de la caméra de poursuite. Sinon, l’avertissement
demande simplement de repérer une ouverture.

Sous 0,10 s, un contact imminent indique « MAINTENANT » au lieu de
« 0,0 s ». Les distances et durées des alertes principales utilisent
les unités françaises (« 12 m », « 0,7 s »). Aucun changement de
collision, de détection du danger ou du volume des alertes.
