# P0 : sauvegarde de carrière et contrôle Android

## Carrière

Le temps et le classement restent un résultat réel même si la progression ne peut pas être écrite. Une fin de course solo enregistre ses records, étoiles, passages, maîtrise et points de ligue dans un seul instantané atomique. Si l'écriture échoue, l'ancien fichier n'est pas remplacé. Le récapitulatif signale « Carrière non enregistrée », garde le chrono et propose « Réessayer la sauvegarde » sans recalculer la course ni attribuer ses gains deux fois. Les gains sont en mémoire tant que ce nouvel enregistrement n'a pas réussi ; il faut réessayer avant de fermer le jeu. Aucun changement de format, de physique ou d'identité Android.

## Émulateurs (distincts de la sauvegarde du jeu)

- [API 36](https://github.com/dbrckk/Marble-race-/actions/runs/50409206824/job/155531081534) : l'ancien export échouait au téléchargement de Gradle 8.11.1. Le wrapper du paquet temporaire x86_64 dispose maintenant de 60 s au lieu de 10 s et conserve sa trace d'export. Le vrai test d'encoche et de Retour doit toujours passer.
- [API 30](https://github.com/dbrckk/Marble-race-/actions/runs/50409206904/job/155531082216) : A s'installait et la première course démarrait. Après HOME le retour d'activité était acquitté, mais la preuve de reprise n'arrivait jamais. B n'a pas été installé lors de cet essai. Ajouter le PID avant HOME et une capture à l'échec pour séparer la surface d'émulation, le focus et une reprise bloquée. Ne pas supprimer la vérification HOME ni inférer que la mise à jour est validée.

Aucun changement des clés, de l'export Play, ni de publication.
