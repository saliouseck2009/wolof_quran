# Prompt : réécrire les titres des cartes de rappel et revoir 5 cartes

Tu reprends `docs/quiz/rappels/rappels.json` (503 cartes). Les textes arabes et français sont justes : **ne les modifie pas**.

Tu as accès aux outils Quran.ai, dont le tafsir d'Ibn Kathir.

## 1. Réécrire les titres

Une vérification a trouvé que les titres sont trop génériques :
- 330 cartes partagent seulement 45 titres. Par exemple, « Allah seul est adoré », « Les signes de l'unicité », « Un rappel qui réconforte » et « Le sens de ce rappel » reviennent chacun 12 fois.
- Certains titres ne correspondent pas au verset :
  - 33:72 (le dépôt confié à l'homme) → « La justice et la droiture » ;
  - 17:39 (ne pas associer à Allah) → « Les signes de l'unicité » ;
  - 64:2 (Allah vous a créés, croyants et mécréants) → « Allah seul est adoré ».

**Réécris le `titre` de chacune des 503 cartes** en suivant ces règles :
1. **Propre à la carte** : il nomme ce que dit *ce* verset. Ex. 33:72 → « Le dépôt confié à l'homme » ; 30:21 → « L'affection entre les époux » ; 2:152 → « Souviens-toi de Moi ».
2. **Unique** : deux cartes ne peuvent pas avoir le même titre.
3. **Court** : 3 à 7 mots, en français simple, sans point final.
4. **Fidèle** : le titre reprend une idée du verset avec des mots simples. Il n'ajoute aucun sens, aucune promesse et aucun jugement absents du texte.
5. Pas de formules vides : « Un rappel… », « Le sens de… », « Une raison de… », « Apprendre à… », « Regarder… autrement ».
6. Garde un ancien titre seulement s'il respecte toutes ces règles et n'est utilisé qu'une fois.

## 2. Revoir 5 cartes qui dépendent de leur contexte

Pour chacune, décide : **garder** (avec un `contexte` d'une phrase, selon Ibn Kathir, si nécessaire) ou **retirer** (supprime-la du fichier). Justifie ta décision dans le rapport.

| Carte | Pourquoi la revoir |
| --- | --- |
| `r-005-069` | Le salut des juifs, sabéens et chrétiens : un verset dont l'interprétation demande le tafsir. Lu seul, il peut être mal compris. |
| `r-016-126` | Une règle sur la riposte (« si vous punissez… »), même si la fin invite à la patience. |
| `r-017-033` | Une règle sur le meurtre et le droit du proche de la victime. |
| `r-049-009` | Deux groupes de croyants qui se combattent : une règle de conciliation et de combat. |
| `r-064-014` | Épouses et enfants présentés comme « un ennemi » : le contexte actuel est-il suffisant ? |

La règle reste la même qu'à la sélection : si plus d'une phrase de contexte est nécessaire, retire la carte.

## Ce que tu rends

- `docs/quiz/rappels/rappels_v2.json` : les cartes avec leurs nouveaux titres, et les cartes retirées supprimées.
- `docs/quiz/rappels/rapport-titres.md`, en français :
  - le nombre de titres changés ;
  - la décision pour chacune des 5 cartes, avec sa raison ;
  - 30 lignes « référence · ancien titre → nouveau titre » prises au hasard.

## Contrôles

- Les titres sont tous différents.
- Aucun titre ne commence par « Un rappel », « Le sens », « Une raison » ou « Apprendre ».
- Les champs `ar`, `fr`, les références et les thèmes sont identiques à ceux de `rappels.json`.
