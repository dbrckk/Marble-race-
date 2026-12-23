# Application du plan — lot P0 : première course et Android

Point de départ : [audit](https://github.com/dbrckk/Marble-race-/blob/91fa07219472a2b6213bed1afbc97e7320d7e261/docs/AUDIT_MARBLE_RACE_FR.md) et [plan en six chantiers](https://github.com/dbrckk/Marble-race-/blob/91fa07219472a2b6213bed1afbc97e7320d7e261/docs/PLAN_AMELIORATION_MARBLE_RACE_FR.md). Les changements de ce lot ne constituent pas une validation complète du plan.

| Chantier | Application du lot | Preuve / état |
| --- | --- | --- |
| A — Contact | Donner un volume au disque métallique à l’avant du marteau, sans transformer le support ou la peinture en obstacle. Préserver le précédent correctif des pales. | Reproduction A/B en vraie simulation Godot, marteau animé, à 12 et 24 m/s sur les trois circuits. Contact sur l’entrée au lieu d’un passage sans contact ou du contact tardif avec la masse. Frappe basse, trajet latéral et survol contrôlés séparément. Les deux marqueurs de non-régression sont exigés par le workflow APK. |
| B — Android 16 | Préinstaller et vérifier les paquets nécessaires avec trois tentatives au maximum ; prouver que l’image API 36 Google x86_64 et les outils sont présents avant le démarrage de l’émulateur. | Test de shell injecté : archive corrompue, échec réseau, succès, faux succès sans image et échec final borné. Il reste à exécuter le workflow réel du build intégrant le lot. |
| B — Android 11 | Si la tentative n’atteint pas l’état Course, journaliser le temps réel, la progression du compte à rebours, le nombre d’images, la pause et le focus. | Le délai et le verdict restent inchangés. Un diagnostic de reproduction n’est pas une preuve de reprise ; il faut le vrai scénario de mise à jour signé de test. |
| C — Première course | Protéger les consignes immédiates contre la rivalité et les informations secondaires, sans masquer le danger ou l’ouverture réelle. | Vérifier départ, direction/turbo, approche d’un passage libre et obstacle imminent en français et anglais. |
| C — Langue et commandes | Localiser les réglages prioritaires, les actions de performance et les intitulés d’accessibilité. Agrandir les zones Caméra/Pause et conserver les gestes de joystick et de turbo en dehors de ces boutons. | Vérifier les deux langues, les deux dispositions de mains, la compatibilité avec un encart simulé, l’absence d’activation accidentelle et la reprise de la même course. Les tailles en pixels d’un rendu de bureau ne sont pas des dp Android. |

## Validation humaine restante

- **Redmi 13C :** appliquer le [protocole appareil](ANDROID_PERFORMANCE.md). Pour le départ et le retour du pont, préciser le trajet réellement suivi, répliquer trois passages à froid et trois à chaud, mêmes tracé, aptitude, caméra et profil. Aucun résultat desktop ou émulateur ne se substitue à cette preuve.
- **Cinq personnes qui découvrent le jeu :** utiliser le [protocole de première course](PLAYTEST_FIRST_RACE_FR.md). Observer d’abord, corriger la première incompréhension commune, puis comparer sur un nouveau groupe. Aucun recrutement ni connexion au téléphone du propriétaire dans ce lot.
- **Sortie :** le réseau public, l’invitation entre deux téléphones réels, la signature Play de production et le suivi de performance restent des critères distincts. Voir [mise à jour sans perte](ANDROID_UPDATES.md).

Le premier prochain choix de produit doit venir de la preuve : corriger l’étape qui bloque réellement des novices ou la fenêtre qui rame sur le Redmi avant de modifier la difficulté, les trajets ou d’ajouter du contenu.

Travail mené en parallèle, sans modifier la conduite : [aide au rejeu et contrôle des preuves](P1_REJEU_FR.md).

## Sortie de piste en solo

À l'élimination confirmée, le chrono personnel se fige. Le récap s'ouvre
environ une demi-seconde plus tard au lieu d'attendre une seconde et demie ;
le bouton de rejeu conserve le tracé et l'aptitude. Le dernier passage
affiché correspond à un temps validé avant la chute. Si aucun passage
n'a été validé, seul le compteur des passages est affiché.

La course n'attribue pas une chute à un obstacle qu'elle n'a pas identifié.
Le délai de présentation et le chrono en ligne ou en duel ne changent pas,
ni les collisions, les critères d'élimination et le chronomètre d'une
arrivée classée.

## Objectif de carrière après les premières arrivées

La carte du prochain circuit verrouillé montre le seuil et, s'il existe,
le meilleur classement du joueur sur le circuit requis. Après une arrivée
de carrière sur ce circuit, le récapitulatif nomme le prochain circuit ;
il indique les places qui séparent le meilleur classement du seuil.
Le conseil d'entraînement ciblant un secteur garde la priorité lorsqu'il
est étayé : le détail du récapitulatif conserve alors l'objectif de carrière.

Sans classement valide, aucun écart n'est inventé. Un exercice, un duel, un
abandon ou une sauvegarde en attente n'affiche pas de nouvelle qualification.
Woodworks exige toujours un top 10 pour ouvrir Glacier, et Glacier un top 8
pour ouvrir Forge. Les records, le format de sauvegarde et la physique ne
changent pas.

## Entrées au clavier et au tactile

Les flèches et A/D peuvent se chevaucher sans qu’un relâchement annule
une touche encore tenue. Deux directions opposées se neutralisent. Si
un doigt tient le joystick, sa direction prime, puis le clavier reprend
la main au lever du doigt. En utilisant Espace et le bouton tactile
ensemble, le turbo reste engagé jusqu’au dernier relâchement ; après
épuisement, il faut relâcher avant de réarmer. La pause, la perte de
focus, le changement de manche et une suspension réseau effacent les
commandes retenues. Courbes de direction, consommation et physique
inchangées.

### Chronos intermédiaires

Le bandeau compte les quatre secteurs, dernier tronçon compris. Sans
fantôme compatible ni cible de duel, il compare au dernier essai terminé
dans la session, uniquement sur le même tracé et avec le même équipement.
En entraînement, il n’utilise que la référence du secteur travaillé. En
l’absence d’une référence valable, seul le temps du secteur est affiché.

### Lire la jauge de turbo

La disponibilité suit la charge réelle, pas le pourcentage arrondi. Une
commande maintenue après épuisement affiche « RELÂCHE » dès que le turbo
peut repartir, sur écran tactile ou au clavier. En attendant les données
réseau, la jauge indique « SYNCHRO » plutôt qu’une ancienne réserve. La
commande, la dépense et la recharge du turbo restent inchangées.
