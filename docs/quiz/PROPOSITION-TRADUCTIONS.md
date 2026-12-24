# Le quiz dans les autres langues de l'app

Demande de Saliou du 23/12/2026 : « ajouter les traductions sur le plan ». **Décision du même jour : français d'abord, puis l'anglais. L'arabe n'est pas prévu** ; à revoir plus tard, si le besoin est réel. Statut : **anglais codé et traduit le 24/12, fermé** jusqu'à sa relecture par une personne (`textes/traductions/A-RELIRE-EN.md`).

## 1. Au 23/12, avant ce travail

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

## 2. Pourquoi l'arabe demanderait un travail à part (non prévu)

- « Retrouver la traduction d'un verset » n'a pas de sens pour qui a choisi l'arabe : il n'y a pas de traduction. Cela touche le parcours de maîtrise des versets et une partie de la mémorisation.
- « Que signifie Al-Mulk ? » donne presque sa réponse en arabe (63 savoirs).
- Tous les écrans du quiz passent de droite à gauche : à revoir un par un. 38 endroits fixent déjà une position à gauche ou à droite.

## 3. Proposition

1. **Pendant les parcours (P2, P3)** : écrire le nouveau code pour le français et l'anglais dès le départ. Le catalogue reçoit la traduction de la langue choisie au lieu de `french`, les dates suivent la langue. L'état d'un verset ne dépend pas de la langue : changer de langue ne fait rien perdre.
2. **Une fois les textes stables** (après les parcours et la sauvegarde) : traduire. Même méthode que les rappels : traductions écrites par Claude dans `docs/quiz/<contenu>/traductions/`, fusionnées par `build_content.py`, avec un contrôle qu'aucun texte ne manque.
3. **Relecture humaine** avant d'ouvrir une langue. Le texte touche au Coran et aux prophètes : rien ne s'ouvre sans elle.
4. **Ouverture à distance de l'anglais**, sans nouvelle version : `"langues": ["fr", "en"]` dans `regles.json`. Un seul réglage pour tout le quiz, et non un par jeu comme prévu d'abord : les jeux partagent les mêmes textes.
5. Tant que l'anglais n'est pas ouvert, le quiz reste en français et le dit à l'entrée. De même quand l'app est en arabe.

## 4. Décisions (Saliou, 23/12)

| # | Question | Réponse |
| --- | --- | --- |
| L1 | La sortie attend-elle les traductions ? | **Non** : sortie en français, l'anglais s'ouvre ensuite à distance. |
| L2 | Quelles langues ? | **L'anglais.** L'arabe n'est pas prévu : pas de traduction, pas de revue des écrans de droite à gauche. |
| L3 | Qui relit l'anglais ? | À trouver par Saliou. Les rappels en anglais attendent la même relecture. |
| L4 | Le wolof écrit ? | Pas prévu : aucune traduction écrite du Coran en wolof dans l'app, seulement l'audio. |
