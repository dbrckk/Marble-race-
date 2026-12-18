# Vérifier l’APK de la branche candidate sans fusionner main

La PR #114 et `main` évoluent en parallèle. Le commit des marquages
`9be4210` n’a déclenché ni contrôle de PR, ni compilation sur la branche.
Un essai de fusion locale avec `main` (`24ad21c`) a confirmé des conflits dans
le HUD, les shaders et l’audio. Le candidat ne doit pas intégrer ces conflits
juste pour obtenir un APK.

Les trois workflows existants se déclenchent désormais sur les pushes sur
`improve/pro-race-pass` : export debug, mise à niveau sur Android 11 et
interface / bouton Retour sur Android 16. Les déclencheurs de PR restent
inchangés. Le chemin de signature stable est exclu explicitement sur la
branche candidate. Aucun workflow Play n’a été modifié.

Avant livraison, vérifier les trois résultats pour le même SHA, l’identité et
l’intégrité du ZIP debug. Ce sont des contrôles de build et d’émulation,
pas une validation des temps d’image sur Redmi 13C.
