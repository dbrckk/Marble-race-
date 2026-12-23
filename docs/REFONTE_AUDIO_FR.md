# Refonte audio de Marble Race

## Ce qui change en jouant

- **Woodworks** s’appuie sur des maillets de bois et des cordes pincées ; **Glacier** sur des arpèges de verre et des harmonies aériennes ; **Forge** sur un motif métallique syncopé. Les trois bandes originales tournent hors ligne sur des boucles de 12 mesures à 112 BPM (567 000 échantillons par piste à 22 050 Hz). La percussion adaptative existante reste synchronisée.
- Les chocs de bois, de verre et de métal, le turbo et les butoirs n’emploient plus les anciens fichiers. Un saut, une réception normale sur chaque sol, une réception parfaite et un long saut ont chacun leur signature sonore. Le compte à rebours, le départ, l’arrivée et le podium partagent un motif, avec une résolution distincte pour une arrivée hors podium.
- Le roulement principal et les mécanismes emploient des couches différentes selon le circuit ; le vent réagit toujours à la vitesse. Les sons de pont existants restent en place. La musique s’efface brièvement à l’arrivée classée ; les alertes existantes gardent leur priorité et leur identité. Le mix réutilise les dix voix frontales et les sept voix spatiales, sans ajouter de voix continues ni d’effet DSP temps réel.
- **Audio**, depuis le menu principal ou la pause d’une course solo, permet de régler séparément musique et sons de jeu, ou de tout couper. Les valeurs sont conservées ; les anciennes configurations commencent à 100 % sur les deux nouveaux réglages. Le bouton général reste indépendant des deux curseurs et ne réinitialise pas leurs valeurs. Le curseur des sons de jeu inclut les alertes ; les signaux visuels continuent de fonctionner sans son. Avec les sons du jeu à 0 %, ni une alerte inaudible ni un impact ne fait baisser la musique. Restaurer les effets ne rejoue pas un son déjà passé.

## Reproduire et vérifier

Les nouvelles ressources sont originales et intégralement générées hors ligne. À la racine du dépôt, avec Python, NumPy, SciPy et FFmpeg (encodeur libvorbis) :

```sh
python tools/generate_circuit_scores.py assets/audio/music
python tools/generate_race_foley.py --output assets/audio/sfx
python tools/generate_race_signals.py
```

Le contrôle Godot `tests/biome_soundtracks.gd` ouvre le vrai menu audio, règle les deux bus, vérifie le silence général, ferme via Retour et relit les niveaux conservés. Le scénario de pause vérifie que Retour ou Terminé ferme d’abord le panneau Audio, puis laisse la même course en pause, sans rendre les commandes à un doigt relâché. Les contrôles existants couvrent les alertes, l’alternance des thèmes, le mix selon les états de course, les impacts et la reprise Android. Les mesures d’une bande mono simulent partiellement un petit haut-parleur : elles ne remplacent pas une écoute sur Redmi 13C.

## Écouter et conserver ses réglages

Depuis le menu ou la pause, « Écouter une alerte » joue le vrai signal du
biome sélectionné au niveau d’effets courant. Le test ne déclenche pas
de vibration, ne consomme aucun avertissement et ne modifie pas la
course. Il s’arrête quand on ferme les réglages ou coupe les effets.

Le bouton Terminé et le premier retour Android enregistrent ensemble
le son général, la musique et les effets. Si l’écriture échoue, l’ancien
fichier reste intact. Réessayer permet de retenter ; « Pour cette session »
ou un second retour ferme le panneau sans perdre le réglage temporaire
ni reprendre la course automatiquement.
