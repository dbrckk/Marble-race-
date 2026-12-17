# Fantômes solo : conserver les anciens temps, comparer les bonnes courses

Un fantôme enregistre la trajectoire de la bille. Il ne faut pas le comparer
à une course dont les obstacles ou les règles physiques ont changé, même si
le nom du circuit est identique. Par exemple, un ancien passage à travers
le moyeu d’une pale ne doit pas rendre le meilleur fantôme imbattable.

## Ce qui change

- La référence active est propre au circuit, au tracé, à l’aptitude et à la
  révision physique. La première course valide crée cette référence même
  si elle est plus lente qu’un ancien record.
- Les fantômes historiques ne roulent plus sur la piste et n’alimentent
  ni les écarts aux secteurs, ni les conseils de conduite. Le fichier
  d’origine n’est pas modifié. Tant qu’un ancien fantôme est la seule
  référence disponible au départ, les détails d’une arrivée solo indiquent
  son chrono hors comparaison. Le résultat suivant privilégie le nouveau
  fantôme compatible ; aucun bouton ne supprime l’ancien.
- Le conseil « où récupérer du temps » reste indépendant : il compare deux
  courses solo valides de la session sur la même configuration.
- Les chronos de carrière, les réglages et les courses en ligne gardent
  leurs propres règles. Les [nouveaux duels MR2](P1_DUELS_FR.md) partagent cette
  révision physique. Les anciens codes MR1 restent jouables en entraînement,
  mais ne donnent ni comparaison ni nouveau record de duel.

## Maintenir la compatibilité

Changer la révision des fantômes si l’on modifie les collisions, le tracé,
les commandes ou un autre paramètre qui change les temps réalisables.
Ne pas la changer pour une texture, un menu ou un réglage purement visuel.
Ne jamais reclasser automatiquement un enregistrement sans preuve de sa
révision. Le code de sauvegarde portable de carrière n’inclut pas les
trajectoires des fantômes.
