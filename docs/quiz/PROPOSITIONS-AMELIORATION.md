# Propositions d'amélioration

À la demande de Saliou (23/12/2026), la sortie n'étant pas urgente. Statut : **rien de tranché ni de codé.** Classées par intérêt, chiffres relevés le 23/12.

## Recommandées avant la sortie

**I1. Faire relire le contenu, et un bouton « Signaler une erreur ».**
- 432 questions sur les sourates et 495 rappels sur 499 ne sont relus par personne (`verifie: false`), ainsi que 5 éléments des récits. Les 114 numéros et noms se contrôlent par un script ; les sens des noms et les rappels demandent une personne qui connaît le sujet.
- Aucun moyen aujourd'hui de signaler une erreur dans une question. Le bouton, dans le panneau de résultat, ouvre un message prérempli avec le numéro de la question. Rien ne part sans que l'utilisateur l'envoie. Une question fausse se retire déjà à distance.

**I2. Essai avec 10 à 20 vraies personnes**, une à deux semaines, par les canaux de test de Google Play et TestFlight. Presque pas de code. À faire une fois les parcours finis : seul un vrai joueur dira si 90 questions sur Al-Mulk donnent envie de continuer.

**I3. Entretenir les médailles.** Après la confirmation, plus rien ne fait revoir une sourate : on peut tout oublier et garder la médaille. Quelques versets reviennent après 1 mois, puis 3, puis 6. La médaille reste acquise ; la sourate passe « à rafraîchir » si on se trompe. À prévoir dans la table de P2 (date du prochain contrôle).

## Grandes idées, après la sortie

**I4. La maîtrise à l'oreille, en wolof.** Le parcours actuel demande de lire le français. Or le tafsir wolof existe pour les 114 sourates, un fichier par verset : on écoute l'explication et on retrouve le verset. Pas de traduction à écrire.
- **À vérifier d'abord** : si l'imam récite le verset en arabe dans son explication, la réponse s'entend. Il faudrait alors couper ce passage ou poser la question autrement.
- Poids : 0,6 Mo pour An-Nas, 6,4 pour Al-Mulk, 185 pour Al-Baqara. Les longues sourates se téléchargent par étape.

**I5. Les mots du Coran.** Les 300 formes écrites les plus fréquentes font 52 % des 77 429 mots du Coran (100 : 38 %, 1 000 : 66 %). Même principe : apprendre, s'exercer, confirmer un autre jour. Il faut le sens de chaque mot : contenu à écrire et à faire relire, ou source libre de droits à trouver.

**I6. Compter la lecture libre** dans « Mes performances ». Demandé par Saliou le 07/11, reporté après la 1.4.0. Aujourd'hui, lire sans objectif ne laisse aucune trace.

## Écartées pour l'instant

- **Classement en ligne, Duel à distance** : demandent un compte et un serveur, refusés le 23/12 pour la sauvegarde.
- **Assistant vocal** : projet à part (`docs/assistant-vocal-propositions.md`), à reprendre par ses essais de reconnaissance du wolof.
- **Plusieurs profils sur un téléphone** (famille) : utile, mais touche toutes les données du quiz. À revoir si l'essai I2 montre le besoin.
