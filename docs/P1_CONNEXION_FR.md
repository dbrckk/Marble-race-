# Courses en ligne : ne pas piloter sur une image périmée

Ce lot concerne le client d’une course en ligne. En solo, la direction,
le turbo, les sauvegardes et le compte à rebours ne changent pas.

Les commandes et l’image du serveur peuvent cesser de circuler à des
moments différents. Avant ce correctif, une bille pouvait donc continuer
à recevoir la dernière direction ou le turbo alors que l’image était
arrêtée. L’interruption doit neutraliser ces commandes, pas inventer une
arrivée, un classement ou un temps.

- **Image du serveur attendue :** le client attend des données récentes
  avant de transmettre des commandes de course.
- **Image périmée :** après la fenêtre existante de 350 ms sans image valide,
  le client abandonne la direction et le turbo en cours. Les contrôles
  reprennent à la prochaine image valide ; un ancien geste ne repart pas.
- **Coupure durable :** le délai existant de sortie de course reste distinct.
  Il n’y a pas de reconnexion automatique à la même course dans ce lot.
- **Autorité :** le serveur garde les positions, le chronomètre et les
  arrivées. Cette correction ne téléporte aucune bille, ne remplace pas
  le classement du serveur et n’écrit pas de progression de carrière.

## Vérifier avant une mise en ligne

1. Sur un serveur de test local, interrompre les images vers un seul
   client pendant une course en gardant son canal montant actif.
2. Confirmer la neutralisation du turbo et de la direction pour ce client
   et vérifier que les autres joueurs continuent normalement.
3. Rétablir les images et vérifier qu’une nouvelle commande explicite
   repart, puis couper plus longtemps et vérifier la sortie de l’écran.
4. Distinguer une répétition locale (2 ou 4 clients, retard/jitter simulés)
   d’un test de production sur plusieurs téléphones. Ne jamais présenter
   une mesure sur boucle locale comme preuve de la qualité du réseau public.

## Résultat de la vérification locale

- Deux clients sur un vrai serveur Godot en boucle locale : arrêter l’envoi
  des images à un seul client reproduit l’ancien défaut (direction et turbo
  maintenus). Avec le correctif, ce client redevient neutre, même si le serveur
  reçoit encore ses commandes ; l’autre client reste actif. La reprise
  n’envoie pas l’ancienne commande et une nouvelle action est acceptée.
- Deux puis quatre clients avec environ 160 ms de latence mesurée. Le proxy
  ajoute un retard à environ 2 % des transferts : il ne jette pas les paquets.
  Les 30 répliques et les signaux de course restent présents.
- Une fermeture de la connexion avant l’arrivée restaure le menu solo et
  le tracé précédent, sans progression de carrière.
- Vérification visuelle de l’attente, de la réception normale, du gel et
  du retour au menu à 1000 × 450 en français et à 960 × 540 en anglais.

## Sortie du salon avant la première course

Pendant une connexion, l’adresse, le code saisi et les boutons de
recherche sont en lecture seule : une deuxième pression ne remplace
plus visuellement la demande en cours. **Annuler** ferme le salon et
revient au menu. **Courir en solo** ferme la connexion et lance
directement le tracé et l’aptitude choisis en solo. Aucune relance réseau
n’est automatique.

Si la demande échoue avant le premier départ, le message revient dans
le salon avec la même adresse et le même code saisi, pour réessayer sans
tout retaper. Si une course a déjà commencé, ou lorsque l’application
passe en arrière-plan, le retour au menu solo reste le comportement de
récupération. Aucun changement de délai ni de classement.

Dans un salon privé, le code confirmé par le serveur remplace visuellement
la zone de saisie sans écraser sa valeur. Il est sélectionnable et peut
être copié lorsque le système confirme l’écriture dans le presse-papiers.
Aucune invitation n’est envoyée par le jeu.
