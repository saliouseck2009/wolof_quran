# Prompt : corriger les mauvaises réponses de la banque de l'épreuve de sourate

Tu reprends la banque de questions de « l'épreuve de sourate » du quiz Coran Wolof. Tu l'as générée avec les outils Quran.ai : texte arabe Uthmani Hafs, traduction française de Muhammad Hamidullah.

Pour tout texte coranique, utilise uniquement les outils Quran.ai. N'écris jamais de verset, ni en arabe ni en français, de mémoire.

## Ce qu'il faut corriger

Une vérification a trouvé deux défauts dans certaines mauvaises réponses (« distracteurs »). La liste exacte est dans `questions-a-corriger.json` : 1 514 questions dans 106 fichiers.

Chaque entrée donne :
- `id` : l'identifiant de la question, par exemple `s67-v2-A` ;
- `fichier` : le fichier qui la contient, par exemple `juz-01-29/epreuve_s67.json` ;
- `bonne_reponse_commence_par_minuscule` : `true` si la traduction de la bonne réponse commence par une minuscule, c'est-à-dire un verset qui continue une phrase commencée au verset d'avant ;
- `mots_arabes_bonne_reponse` : le nombre de mots arabes de la bonne réponse ;
- `distracteurs_a_remplacer` : les mauvaises réponses à remplacer, chacune avec sa `ref` et sa `raison`.

### Raison `majuscule`
Dans une question au format A (verset arabe → choisir la traduction), la bonne réponse est la seule des trois à commencer par une minuscule, ou la seule à commencer par une majuscule. On peut donc la deviner sans connaître le verset.

**Correction** : remplace ce distracteur par un verset dont la traduction Hamidullah commence comme la bonne réponse :
- par une minuscule si `bonne_reponse_commence_par_minuscule` vaut `true` ;
- par une majuscule sinon.

Les guillemets ou parenthèses en tête ne comptent pas.

### Raison `longueur`
Le distracteur n'a pas une longueur proche de la bonne réponse. Sa longueur en mots arabes doit rester entre 70 % et 130 % de `mots_arabes_bonne_reponse`.

**Correction** : remplace-le par un verset qui respecte cette fourchette.

### Raison `majuscule+longueur`
Le nouveau distracteur doit respecter les deux règles à la fois.

## Règles pour choisir un nouveau distracteur (les mêmes qu'à la génération)

- Un vrai verset, tiré des outils, de n'importe quelle sourate.
- De préférence sur un thème proche : il partage des mots français importants avec la bonne réponse (« créé », « cieux », « terre », « jour », « père »…).
- Pas le verset juste avant ou juste après la bonne réponse.
- Pas le même texte arabe que la bonne réponse ou que l'autre distracteur, en comparant le texte sans voyelles.
- Pas déjà utilisé plus de 3 fois comme distracteur dans la même sourate.
- Remplis ses champs `ref`, `ar` et `fr` avec le texte exact renvoyé par les outils, et `"correct": false`.

S'il est impossible de respecter toutes les règles, par exemple pour un verset très court ou très long, assouplis d'abord la règle du thème, puis élargis la fourchette de longueur à ±40 %. Note le cas dans le rapport.

## Ce que tu ne changes pas

- La bonne réponse, l'énoncé, l'`id`, le `format`, la `partie`, la `question` et `verifie` (qui reste `false`).
- Les distracteurs qui ne sont pas dans la liste.
- L'ordre des choix : la bonne réponse reste en premier dans le fichier.
- Les questions qui ne sont pas dans `questions-a-corriger.json`.

## Ce que tu rends

1. Les fichiers corrigés, au même emplacement et sous le même nom. Ils remplacent les anciens.
2. Un rapport `rapport-corrections-epreuve.md`, en français, avec :
   - le nombre de distracteurs remplacés par raison (`majuscule`, `longueur`, `majuscule+longueur`) ;
   - les cas où une règle a dû être assouplie, avec l'id de la question et la règle concernée ;
   - les cas impossibles à corriger, avec l'id et la raison ;
   - 10 questions corrigées tirées au hasard, avec l'avant / après, pour une relecture rapide.

## Vérifications avant d'enregistrer chaque fichier

- Chaque question a toujours 3 choix, une seule bonne réponse, et trois références différentes.
- Pour chaque question corrigée au format A, les trois traductions commencent de la même façon (toutes par une minuscule ou toutes par une majuscule).
- Chaque nouveau distracteur est dans la fourchette de longueur, ou assoupli et signalé dans le rapport.
- Chaque texte est exactement celui renvoyé par les outils.

## Méthode

- Travaille fichier par fichier et enregistre après chaque fichier.
- Commence par `juz-amma/`, puis `juz-01-29/`, puis `sourates-longues/`.
