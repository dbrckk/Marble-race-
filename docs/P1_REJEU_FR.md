# Application du plan — aider à comprendre et rejouer

Suite du [premier lot P0](P0_PREMIERE_COURSE_FR.md) et du [plan complet](https://github.com/dbrckk/Marble-race-/blob/91fa07219472a2b6213bed1afbc97e7320d7e261/docs/PLAN_AMELIORATION_MARBLE_RACE_FR.md). Ce lot ne change ni la physique, ni les anciens chronos, ni les règles de classement.

## Ce que montre le récapitulatif

- **Première course comparable :** proposer de rejouer le même tracé pour établir une référence. « Rejouer ce tracé » reste l’action principale.
- **Deux courses comparables :** le conseil compare les **durées de chaque secteur**, pas les écarts cumulés. Par exemple, si la course totale est 1 s plus rapide mais le secteur 2 a pris 2 s de plus, seul le secteur 2 est proposé. La carte permet de repérer ce secteur et les détails de course restent accessibles.
- **Rien de clairement perdu :** aucun secteur n’est signalé si le plus grand écart n’atteint pas 0,02 s. On ne déduit pas d’un chrono qu’il y a eu un choc, un mauvais choix de pont ou trop de turbo.
- **Comparaison minimale de confiance :** dernière course solo standard terminée et classée **dans la session en cours**, même circuit, même tracé et même aptitude. Les quatre passages doivent être strictement valides. Une course d’exercice, un abandon, un duel, une course en ligne ou des temps manquants ne constituent pas une référence. Au redémarrage, la première nouvelle course établit une nouvelle référence. Aucune écriture de sauvegarde pour ce comparatif.

Le détail « VS GHOST » existant reste un outil séparé. Les anciens chronos et fantômes sont conservés sans les étiqueter comme compatibles avec une physique plus récente. Leur format ne stocke pas une preuve suffisante de l’ancien tracé physique. La [règle de compatibilité des fantômes](P1_FANTOMES_FR.md) traite cette séparation sur disque. Elle ne modifie pas le conseil de rejeu, qui reste limité à la session.

## Contrôles et livraison

- Le scénario fonctionnel de récapitulatif couvre le premier chrono, le secteur réellement plus lent malgré un total plus rapide, les écarts négligeables, l’isolement entre tracé et aptitude ainsi que les temps incomplets et la pratique. Vérifier la lisibilité à taille réelle et l’action de rejeu.
- Pour API 36, le précontrôle reste strict. Le paquet audio hôte dont dépend l’exécutable de l’émulateur est présent avant de vérifier ce dernier. Si le binaire ne démarre pas, le diagnostic est distinct d’un échec de téléchargement SDK. La reprise sur Android est un scénario ultérieur, pas une conséquence d’un précontrôle vert.
- La [procédure Redmi](ANDROID_PERFORMANCE.md) permet de vérifier en option le **fichier APK extrait** contre son SHA-256 avant d’évaluer les six rapports ; l’archive GitHub ne remplace pas l’APK. Cela ne prouve pas quelle application est installée et ne change aucun seuil.
- Restent ouverts : essai avec cinq débutants, données physiques froides/chaudes sur Redmi, essai réseau de production, installation réellement signée Play. Un export debug et un rendu logiciel ne valident pas ces étapes.

## Accès direct et entraînement hors carrière

Une perte réellement mesurée entre deux courses comparables affiche maintenant
« Travailler secteur N » à côté de la carte. Le bouton « Rejouer ce tracé »
reste la course de carrière normale. Aucun raccourci d'entraînement n'est
proposé sur une première arrivée, si les temps ne sont pas comparables ou
si une sauvegarde de carrière attend toujours une confirmation.

L'exercice reprend la course depuis le départ, sur le même tracé et avec la
même aptitude. Les repères ciblent le secteur, sans prétendre y téléporter
la bille. Après un abandon, « Refaire l’exercice » conserve la référence
précédente. Après une arrivée valide, le nouvel essai peut servir de référence
pour travailler le même secteur. « Retour en carrière » relance une course
normale sur ce tracé.

Les tours guidés n'entrent pas dans la carrière, les records, les étoiles,
la ligue ni les duels partageables. Un fantôme compatible déjà enregistré
reste visible en lecture seule ; l'entraînement ne le remplace pas.
Aucune modification de la physique, des conditions de victoire ou des
anciens chronos.

## Classement autour du joueur

Le détail d’arrivée conserve les cinq premiers et repère la ligne du
joueur. S’il termine plus loin, le tableau montre aussi son rang et les
arrivées voisines. Un écart affiché compare des chronos d’arrivée valides
entre places adjacentes : la place précédente, ou la deuxième pour le
vainqueur. Une égalité exacte est distinguée d’un écart inférieur à 1 ms.
Pas d’écart si le joueur n’est pas classé ou si personne d’autre n’est
arrivé. En ligne, seuls les chronos déjà reçus du serveur sont utilisés.
Les duels gardent le comparatif de l’invitation, sans classement de bots.
