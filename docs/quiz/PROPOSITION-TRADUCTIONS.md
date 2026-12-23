# Le quiz dans les autres langues de l'app

Demande de Saliou du 23/12/2026 : « ajouter les traductions sur le plan ». Compris comme : le quiz en anglais et en arabe, les deux autres langues de l'app. Statut : rien de codé.

## 1. Aujourd'hui

- L'app existe en français, anglais et arabe. **Le quiz n'existe qu'en français**, et il s'affiche quand même en français si l'app est en anglais ou en arabe (`isQuizEntryVisible` ne regarde pas la langue).
- Seuls les rappels et invocations sont traduits dans les deux langues (19/12), encore à relire. Leur langue s'ouvre à distance (`jeux.rappels.langues`).

**À traduire, par langue** (mesuré sur le contenu du 23/12)

| Contenu | Textes | Mots |
| --- | --- | --- |
| Boutons, titres, messages (pack `textes`) | 805 | 3 700 |
| Récits des prophètes, 280 questions | 1 241 | 11 400 |
| Questions sur les sourates, 432 | 922 | 5 200 |
| **Total** | **2 968** | **20 300** |

Les nouveaux textes des parcours, de la sauvegarde et des animations s'y ajouteront.

**Rien à traduire pour les versets** : en anglais, la traduction Saheeh International est déjà dans l'app (package `quran`), comme pour les rappels.

## 2. L'arabe est un cas à part

- « Retrouver la traduction d'un verset » n'a pas de sens pour qui a choisi l'arabe : il n'y a pas de traduction. Cela touche le parcours de maîtrise des versets et une partie de la mémorisation.
- « Que signifie Al-Mulk ? » donne presque sa réponse en arabe (63 savoirs).
- Tous les écrans du quiz passent de droite à gauche : à revoir un par un. 38 endroits fixent déjà une position à gauche ou à droite.

## 3. Proposition

1. **Pendant les parcours (P2, P3)** : écrire le nouveau code pour plusieurs langues dès le départ. Le catalogue reçoit la traduction de la langue choisie au lieu de `french`, les dates suivent la langue. L'état d'un verset ne dépend pas de la langue : changer de langue ne fait rien perdre.
2. **Une fois les textes stables** (après les parcours et la sauvegarde) : traduire. Même méthode que les rappels : traductions écrites par Claude dans `docs/quiz/<contenu>/traductions/`, fusionnées par `build_content.py`, avec un contrôle qu'aucun texte ne manque.
3. **Relecture humaine** avant d'ouvrir une langue. Le texte touche au Coran et aux prophètes : rien ne s'ouvre sans elle.
4. **Ouverture à distance, langue par langue**, comme pour les rappels (`jeux.<jeu>.langues`), sans nouvelle version.
5. Tant qu'une langue n'est pas ouverte, le quiz reste en français et le dit à l'entrée.

## 4. À trancher

| # | Question | Recommandation |
| --- | --- | --- |
| L1 | La sortie attend-elle les traductions ? | Non : sortir en français, avec le code prêt pour les autres langues, puis les ouvrir à distance une fois relues. |
| L2 | Quelle langue d'abord ? | L'anglais, puis l'arabe, qui demande la revue de tous les écrans. |
| L3 | Que devient le parcours de maîtrise en arabe ? | Le joueur choisit la langue de la traduction à apprendre, français ou anglais. Une explication courte en arabe à la place demanderait un nouveau contenu et ses droits. |
| L4 | Qui relit ? | Une personne à l'aise dans chaque langue, à trouver par Saliou. Les rappels attendent déjà la même relecture. |
| L5 | Le wolof écrit ? | Pas maintenant : aucune traduction écrite du Coran en wolof dans l'app, seulement l'audio. |
