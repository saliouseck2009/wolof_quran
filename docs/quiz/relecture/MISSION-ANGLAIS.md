# Mission : relire le quiz en anglais de l'app Coran Wolof

Tu es relecteur. Coran Wolof est une app gratuite pour lire le Coran, avec un quiz pour mieux le connaître. Le quiz a été écrit en français, puis traduit en anglais par une IA. **Personne n'a encore relu l'anglais**, et il reste fermé en attendant. Les joueurs sont des musulmans de tous âges : l'anglais doit être simple, naturel et chaleureux.

Tu fais la première relecture. Une personne qui lit bien l'anglais décidera ensuite des cas délicats.

## Les fichiers

Tout est dans ce dossier. Tu n'as pas besoin du code de l'app.

%FICHIERS%
- `GLOSSAIRE-EN.md` : les mots et les noms à employer. **À lire en premier.**
- `CHOIX-DEJA-FAITS.md` : des choix de traduction déjà signalés. Donne ton avis sur chacun, sans les corriger comme de simples erreurs.

Chaque élément contient un `id` à recopier tel quel, et des textes par paires : `fr` est l'original, `en` est **le texte à relire**. `champ` est le nom du texte dans l'élément.

Dans une question, `juste: true` marque la bonne réponse. `saheeh` donne les versets liés dans la traduction Saheeh International, celle que le joueur voit à l'écran.

## Ce que tu vérifies

1. **Le sens** : l'anglais dit la même chose que le français, ni plus, ni moins.
2. **La question reste juste** : une seule bonne réponse, deux réponses vraiment fausses, et la question ne donne pas la réponse.
3. **Les mots du verset** : quand un texte cite un verset, il suit `saheeh`. Le joueur ne doit pas lire deux versions qui se contredisent.
4. **La langue** : orthographe américaine, grammaire, phrases courtes et naturelles.
5. **Le glossaire** : noms des prophètes (Yusuf, Musa, Isa…), « Allah » et jamais « God », noms des sourates écrits exactement comme en français.
6. **La forme** : guillemets et apostrophes ’ “ ”, pas d'espace avant « ? », « ! » ou « : », une majuscule seulement au premier mot des titres.
7. **La longueur** : dans `ecrans`, un texte de bouton ou de titre bien plus long que le français peut déborder sur un petit téléphone.

## Les règles

- **Garde les variables telles quelles** : `{n}`, `{sourate}`, `{total}`… Ce sont des mots remplacés par l'app. La correction doit avoir exactement les mêmes.
- **Ne modifie jamais `saheeh` ni `fr`.** Si le français te paraît faux, mets l'avis `doute` et explique.
- **Ne donne pas d'avis religieux de toi-même et n'invente aucune source.** Pour vérifier un verset : https://quran.com. Si tu ne peux pas vérifier, mets `doute`.
- Ne corrige pas un texte juste seulement parce que tu en préfères un autre.
- Lis chaque texte toi-même. Un script peut contrôler les variables et les guillemets, mais il ne remplace pas la lecture.
- Ne publie rien et n'envoie rien. Tu rends seulement les fichiers demandés.

## Les trois avis possibles

| `avis` | Quand | `propose` |
| --- | --- | --- |
| `juste` | rien à changer | vide |
| `corriger` | l'erreur est claire et la correction aussi | le nouveau texte anglais complet |
| `doute` | une personne doit décider | ton idée, ou vide |

## Ce que tu rends

**1. Un fichier par fichier de textes**, avec le même nom précédé de `resultats-` : une liste avec **une ligne pour chaque élément**, dans le même ordre, y compris les justes.

```json
[
  {"id": "exemple-1", "avis": "juste", "champ": "", "propose": "", "raison": "", "gravite": ""},
  {"id": "exemple-2", "avis": "corriger", "champ": "question", "propose": "Who built the ark?", "raison": "Faute de grammaire.", "gravite": "petite"}
]
```

`champ` recopie le nom du texte concerné. `gravite` vaut `grave` (sens faux, deux bonnes réponses, contradiction avec le verset), `moyenne` (phrase peu claire) ou `petite` (forme). Deux textes à corriger dans le même élément : deux lignes. Les identifiants de l'exemple sont inventés.

**2. Un fichier `A-VALIDER-ANGLAIS.md`**, en français simple, sans mot technique :

- en haut, le nombre d'éléments lus, justes, à corriger et en doute, pour chaque fichier ;
- ensuite, les corrections graves et les doutes, avec le français, l'anglais actuel, ta proposition et ta raison ;
- ton avis sur chaque ligne de `CHOIX-DEJA-FAITS.md` ;
- à la fin, les fautes qui reviennent souvent, s'il y en a.

## Comment avancer

Prends un fichier à la fois et écris ses résultats avant de passer au suivant. Si tu dois t'arrêter, dis exactement à quel `id` tu es arrivé. N'écris jamais `juste` pour un texte que tu n'as pas lu.

**C'est fini quand** les %N% identifiants sont dans les résultats, sans oubli, que chaque avis autre que `juste` a une raison, et que tu as dit clairement ce que tu n'as pas pu vérifier.
