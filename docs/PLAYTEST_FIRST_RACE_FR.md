# Marble Race — playtest Android de la première course

Objectif : vérifier que des personnes qui découvrent le jeu savent partir,
diriger la bille, utiliser le turbo et trouver seules comment rejouer.
Ce protocole n’est pas un résultat de test.

## Préparer cinq profils neufs

- Utiliser cinq personnes qui n’ont jamais joué à Marble Race, sur Android,
  avec une interface système française. Faire uniquement un essai à froid par
  personne. Ne pas leur montrer le jeu au préalable.
- Pour chaque session, relever le commit, le build et son SHA-256, le modèle
  Android, la version du système, le mode graphique affiché et la main
  dominante. Utiliser une installation de test isolée : ne jamais effacer les
  données, désinstaller le jeu habituel ou remplacer une sauvegarde existante.
- Garder le réglage de départ par défaut pour mesurer l’expérience réelle.
  Garder les autres variantes (gauchers, sans son, caméra stable, Économie)
  pour des essais séparés, sans mélanger leurs temps avec ceux du premier essai.
- Chronométrer à la main. Aucun compte, identifiant personnel, enregistrement
  ou envoi de données n’est requis. Identifier les sessions par P1 à P5.

## Lire seulement cette consigne

> Lance ta première course. Joue comme tu le ferais chez toi. À la fin,
> montre-moi comment tu ferais pour essayer de nouveau.

Ne pas nommer de bouton, expliquer les commandes ou indiquer un passage.
Si la personne demande de l’aide, noter l’instant et ce qu’elle cherchait
avant de répondre. À partir de cette aide, les étapes concernées ne comptent
plus comme réussies sans aide. Arrêter si elle ne veut plus continuer.

## Ce qu’on mesure

| Mesure | Départ du chrono | Réussite sans aide |
| --- | --- | --- |
| Départ | Menu visible et utilisable | La personne lance la course en 15 s ou moins. |
| Commandes | Fin du compte à rebours | Elle dirige puis utilise volontairement le turbo à l’approche du premier obstacle ou dans les 30 premières secondes. Distinguer une tentative de turbo d’un ramassage de diamant. |
| Arrivée | Fin du compte à rebours | Elle franchit les passages et obtient un temps classé en 75 s ou moins sur le premier essai. Un abandon suivi d’une arrivée au deuxième essai ne valide pas cette mesure. |
| Rejouer | Récapitulatif utilisable | Elle retrouve **Rejouer ce tracé** en 5 s ou moins, sans confusion avec changer de tracé ou retourner au menu. Ce critère reste mesurable après un abandon. |
| Comprendre | Après le clic Rejouer | À la question « Qu’est-ce que tu changerais au prochain essai ? », elle donne spontanément une cause concrète observée pendant sa course, pas juste « aller plus vite ». |

Ne pas déduire une utilisation volontaire du seul mouvement de la bille.
Noter une observation incertaine comme « non observé », pas comme réussite.
Si un blocage de l’application empêche une étape, le signaler séparément
avec l’écran et les actions précédentes ; ne pas retirer la session du bilan.

## Points de friction à noter

- Au lancement, noter si le joueur comprend que le signal distinct
  « PARTEZ ! » (avec vibration si elle est activée) marque la mise en
  mouvement, et s’il tente de diriger dès ce moment.
- Au premier obstacle du Moulin, noter le repère réellement suivi :
  indication gauche/droite, chevrons, ou autre. Si le joueur semble suivre
  un conseil de turbo pendant la traversée, relever le texte affiché et
  sa position avant, dans ou après le passage.
- Après les premiers essais, vérifier séparément que le même départ
  reste compréhensible sans son ni vibrations. Ne pas compter cet essai
  comme une deuxième première course.

## Feuille de relevé

| Profil | Départ (s) | Diriger / turbo (s) | Arrivée (s) ou motif | Rejouer (s) | Cause citée / aide reçue |
| --- | --- | --- | --- | --- | --- |
| P1 |  |  |  |  |  |
| P2 |  |  |  |  |  |
| P3 |  |  |  |  |  |
| P4 |  |  |  |  |  |
| P5 |  |  |  |  |  |

Cible de validation : au moins 4 réussites sur 5 **pour chaque mesure**.
Rapporter aussi combien de personnes ont réussi les cinq étapes, et le
premier obstacle commun à plusieurs personnes. Corriger d’abord ce qui
empêche de jouer ou de rejouer. Un test Godot ou un émulateur peuvent vérifier
les écrans et le scénario, mais pas remplacer ces cinq premières sessions.
