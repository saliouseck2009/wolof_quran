# Propositions d'amélioration

À la demande de Saliou (23/12/2026), la sortie n'étant pas urgente. Statut : **les six validées le même jour. I1 (le bouton), I3 et I6 codées le 24/12, I4 le 26/12.** I1 (la relecture) et I2 sont préparées ; I5 attend quatre réponses. Classées par intérêt, chiffres relevés le 23/12.

## Recommandées avant la sortie

**I1. Faire relire le contenu, et un bouton « Signaler une erreur ».**
- À relire par une personne : 495 rappels sur 499, les 63 sens de noms et les 12 questions générales posées du pack `sourates`, 5 éléments des récits. Les 114 numéros et noms sont déjà contrôlés par un script.
- Aucun moyen aujourd'hui de signaler une erreur dans une question. Le bouton, dans le panneau de résultat, ouvre un message prérempli avec le numéro de la question. Rien ne part sans que l'utilisateur l'envoie. Une question fausse se retire déjà à distance.
- **Pages de relecture prêtes** (26/12) : `python3 docs/quiz/tools/relecture.py`.

**I2. Essai avec 10 à 20 vraies personnes**, une à deux semaines, par les canaux de test de Google Play et TestFlight. Presque pas de code. À faire une fois les parcours finis : seul un vrai joueur dira si 90 questions sur Al-Mulk donnent envie de continuer. **Guide écrit le 26/12** : `ESSAI-PUBLIC.md`.

**I3. Entretenir les médailles.** Après la confirmation, plus rien ne fait revoir une sourate : on peut tout oublier et garder la médaille. Quelques versets reviennent après 1 mois, puis 3, puis 6. La médaille reste acquise ; la sourate passe « à rafraîchir » si on se trompe. À prévoir dans la table de P2 (date du prochain contrôle).

## Grandes idées, après la sortie

**I4. La maîtrise à l'oreille, en wolof.** **Codée le 26/12** : `PROPOSITION-MAITRISE-OREILLE.md`. Le parcours actuel demande de lire le français. Or l'audio wolof existe pour les 114 sourates, un fichier par verset : l'imam récite le verset, puis donne sa **traduction** en wolof (Saliou, 23/12). C'est donc l'équivalent exact du texte français, sans rien à écrire.
- **Découvrir** : le fichier entier, tel quel. Possible dès le premier parcours, l'écoute y est déjà proposée.
- **Interroger** : seulement la partie en wolof, sinon la récitation donne la réponse. Il faut l'instant où elle commence, pour chaque verset.
- **Premier essai sur Al-Fatiha** : 1 à 3 pauses de 0,25 à 0,7 s à l'intérieur de chaque verset. Coupé à la première pause, **on n'entend que le wolof dans les 7 versets** (écouté par Saliou, 23/12). Début du wolof, en secondes, versets 1 à 7 : 8,40 · 4,50 · 3,75 · 5,20 · 7,13 · 6,47 · 16,48 (`imamsarr`, `silencedetect` à -35 dB, 0,25 s, silence du début ignoré). Pas encore essayé ailleurs : dans un long verset, l'imam reprend sûrement son souffle en récitant, et la première pause ne suffira pas partout. Essai suivant : Juz Amma, puis quelques longs versets. Prévoir un calcul une fois pour toutes sur ordinateur, contrôlé à l'oreille en commençant par les petites sourates, puis publié comme une simple liste d'instants.
- Poids : 0,6 Mo pour An-Nas, 6,4 pour Al-Mulk, 185 pour Al-Baqara. Idée de départ : télécharger les longues sourates par étape. Pas retenu, l'audio d'une sourate est un seul fichier.

**I5. Les mots du Coran.** Les 300 formes écrites les plus fréquentes font 52 % des 77 429 mots du Coran (100 : 38 %, 1 000 : 66 %). Même principe : apprendre, s'exercer, confirmer un autre jour. Il faut le sens de chaque mot : contenu à écrire et à faire relire, ou source libre de droits à trouver. **Étudié le 24/12** : `PROPOSITION-MOTS-DU-CORAN.md`. Aucune source française n'est libre d'être corrigée ; une base en anglais l'est.

**I6. Compter la lecture libre** dans « Mes performances ». Demandé par Saliou le 07/11, reporté après la 1.4.0. **Codé le 24/12** dans « Ma lecture » (`68f3d09`) : une page compte une fois par jour, avec ou sans objectif.

## Écartées pour l'instant

- **Classement en ligne, Duel à distance** : demandent un compte et un serveur, refusés le 23/12 pour la sauvegarde.
- **Assistant vocal** : projet à part (`docs/assistant-vocal-propositions.md`), à reprendre par ses essais de reconnaissance du wolof.
- **Plusieurs profils sur un téléphone** (famille) : utile, mais touche toutes les données du quiz. À revoir si l'essai I2 montre le besoin.
