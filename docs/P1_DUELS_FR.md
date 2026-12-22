# Duels hors ligne : comparer des chronos joués avec les mêmes règles

Le code d’un nouveau défi commence par **MR2**. Il associe le circuit, le
tracé, l’aptitude, les trois passages et l’arrivée à la révision physique
utilisée pour enregistrer ce temps. Le jeu vérifie cette révision avant de
lancer le duel. Une différence purement visuelle ne change pas les règles.

| Code reçu | Ce que le joueur peut faire |
| --- | --- |
| **MR2, mêmes règles** | Courir contre l’objectif, conserver un meilleur temps et partager le résultat si tous les passages sont valides. Une égalité ne vaut pas une victoire. |
| **MR2, règles différentes** | Demander un nouveau code à l’ami. Le jeu n’ouvre pas le duel et ne modifie pas les sauvegardes. |
| **MR1, ancien format** | Ouvrir le circuit, le tracé et l’aptitude pour s’entraîner. Aucun objectif affiché en course, aucun verdict comparé, aucun nouveau record ou code partagé. Les records historiques restent conservés. |
| **Code altéré, incomplet ou plusieurs codes collés** | Corriger le contenu. Aucun défi n’est choisi en silence. |

## Partager

Après une vraie arrivée, ouvrir **Défier un ami** ou **Partager ton temps**.
Le destinataire ouvre **Code duel**, colle le texte de l’invitation ou le
code lu par son appareil photo, et voit s’il peut le jouer. Le QR contient
le même texte que le code, pas un site web. Aucun compte n’est nécessaire.

La somme de contrôle repère les erreurs de saisie ; elle ne signe pas le
résultat et ne prouve pas qu’une personne a réellement réalisé le temps.
Ces défis restent privés et hors ligne. Il n’y a pas de classement public.

## Maintenir la compatibilité

La révision est commune au duel et aux [fantômes](P1_FANTOMES_FR.md).
La changer en modifiant la piste, les collisions ou les règles qui changent
les chronos réalisables. Ne pas la changer pour une texture ou un menu.
L’ancien APK n’acceptera pas un code MR2 ; les deux joueurs doivent utiliser
un jeu qui accepte ce format et partage la même révision de course.

## Préserver la partie quand le stockage est indisponible

Un MR2 compatible reste jouable si le jeu ne peut pas mémoriser le code
au départ. À l’arrivée classée, le jeu peut réessayer : invitation et
meilleur temps sont enregistrés ensemble pour **ce code exact**. Si
l’écriture échoue toujours, le récapitulatif le dit sans prétendre qu’un
record est enregistré et sans toucher au défi précédemment mémorisé.
Un abandon ne crée aucun chrono.

Après avoir strictement battu le temps de l’ami, **Proposer une revanche**
ouvre l’aperçu avec le nouveau chrono réellement réalisé. En cas d’égalité
ou de temps plus lent, seul le libellé habituel **Partager ton temps**
est proposé si l’arrivée est valide. Rien n’est envoyé automatiquement.
Le format MR2 et la révision physique sont inchangés.
