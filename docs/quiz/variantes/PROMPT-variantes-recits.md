# Prompt : écrire la 2e formulation (variante) des 140 questions de récits

Tu travailles sur le quiz de l'application « Coran Wolof ». La traduction française de référence est celle de **Muhammad Hamidullah**. Tu as accès aux outils **Quran.ai** : texte arabe, traductions, tafsir d'Ibn Kathir.

N'écris jamais de mémoire un verset, une traduction ou une citation de tafsir : vérifie tout avec les outils.

## À quoi servent les variantes

Dans le quiz, une question ratée revient plus tard en **révision** : après 1 jour, puis 3, 7 et 21 jours. Si elle revient mot pour mot, l'utilisateur apprend la position ou la forme de la réponse, pas le fait.

On écrit donc, pour chaque question, une **2e formulation du même fait**. La révision montre alors une version différente : l'écran affiche « Formulée autrement ».

Exemple déjà en place pour les sourates :
- variante 1 : « Que signifie Al-Isra ? » → **Le voyage nocturne** / Les poètes / La plume
- variante 2 : « Quelle sourate porte le nom du voyage nocturne ? » → **Al-Isra** / Ash-Shu'ara / Al-Qalam

## Fichier d'entrée

`docs/quiz/verification/questions-personnages_v3.json` : 140 questions sur 18 récits, toutes en `"variante": 1`.

Chaque question a :
- un `id` (ex. `youssouf-Y01-v1`) et un `fait_id` (ex. `youssouf-Y01`) ;
- les champs `personnage`, `manche`, `manche_titre` ;
- les champs `question`, `choix`, `explication`, `lien`, `verset_indice`, `explication_sources`, `verif_ia`.

## Ce que tu produis pour chaque question

Une nouvelle question qui reprend :
- le **même** `fait_id`, `theme`, `personnage`, `manche`, `manche_titre` et `niveau` ;
- `"variante": 2` ;
- `"id"` : l'id de la variante 1 avec `-v2` à la place de `-v1` (ex. `youssouf-Y01-v2`).

### Règles pour la variante

1. **Même fait, même passage.** La variante teste exactement la même connaissance que la variante 1. Le `lien` reste le même, ou un passage plus précis du même récit.
2. **Vraiment autre chose qu'une reformulation de surface.** Choisis l'une de ces manières, de préférence dans cet ordre :
   - **inverser** : la réponse devient l'énoncé et l'énoncé devient la réponse. Ex. v1 « Combien d'étoiles Youssouf voit-il ? → Onze » ; v2 « Dans son rêve, Youssouf voit onze étoiles, et quoi d'autre ? → Le soleil et la lune » ;
   - **changer d'angle** : partir d'un autre détail du même verset pour arriver à la même réponse ;
   - **mettre en situation** : « Qui… ? » devient « Que fait… quand… ? », ou l'inverse.
3. **La bonne réponse ne doit pas se déduire de la variante 1**, ni l'inverse. Par exemple, la v2 ne doit pas contenir mot pour mot la bonne réponse de la v1 si celle-ci est encore la réponse.
4. **Des mauvaises réponses nouvelles** : les 2 mauvaises réponses de la v2 sont différentes de celles de la v1. Elles doivent être plausibles et clairement fausses d'après le Coran.
5. **3 choix, une seule bonne réponse.** Mets la bonne réponse en premier dans le fichier : l'app mélange l'ordre à l'écran.
6. **Les mêmes règles de contenu que la v1** :
   - français simple, question compréhensible seule ;
   - une réponse = une idée ;
   - pas de piège sur un détail inutile ;
   - le vocabulaire de Youssouf reste le même : « la femme du gouverneur », « le petit frère de Youssouf ».
7. **Rien d'inventé.** Aucun détail qui ne viendrait que d'un récit douteux ou des isrâ'îliyyât. En cas de doute, appuie-toi sur le texte du verset.
8. **L'explication** fait 1 à 3 phrases, fidèles au verset. Tu peux reprendre celle de la v1 en l'adaptant. Si le verset seul ne suffit pas : « Selon le tafsir d'Ibn Kathir, … ». Remplis `explication_sources` comme pour la v1.
9. **Le verset indice** suit la même règle que la v1 : le verset voisin si le verset de la réponse contient la réponse mot pour mot, sinon le verset de la réponse. Recalcule-le pour la v2, car la réponse peut avoir changé.
10. **Les autres champs** :
    - `"verifie": false` ;
    - `verif_ia` avec `"statut": "nouvelle"` et une note d'une phrase sur la manière choisie (inversion, autre angle, mise en situation).

Si un fait ne permet aucune vraie variante, par exemple une question déjà très simple, écris quand même la meilleure reformulation possible. Mets alors `verif_ia.statut` à `"variante_faible"` et explique pourquoi.

## Ce que tu rends

1. `docs/quiz/variantes/questions-personnages_v4.json` : les 140 questions v1, **inchangées**, suivies des 140 questions v2. Total : 280 questions.
2. `docs/quiz/variantes/rapport-variantes.md`, en français, avec :
   - le nombre de variantes par manière (inversion, autre angle, mise en situation) ;
   - la liste des `variante_faible`, avec leur raison ;
   - pour chaque récit, 2 paires v1 / v2 côte à côte, pour une relecture rapide.

## Vérifications avant d'enregistrer

- 280 questions, ids uniques, chaque `fait_id` présent exactement 2 fois (v1 et v2).
- Chaque v2 a 3 choix, une seule bonne réponse, et 2 mauvaises réponses différentes de celles de la v1.
- Aucune question v1 modifiée.
- Toutes les références `lien` et `verset_indice` existent.

## Méthode

Travaille récit par récit, dans l'ordre du fichier. Enregistre après chaque récit.
