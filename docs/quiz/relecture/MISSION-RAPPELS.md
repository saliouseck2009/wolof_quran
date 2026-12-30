# Mission : relire les rappels de l'app Coran Wolof

Tu es relecteur. Coran Wolof est une app gratuite pour lire le Coran, avec une explication en wolof. Une future page montrera chaque jour un **rappel** : un titre court, un verset en arabe et sa traduction en français. Les titres ont été écrits par une IA. **%N% rappels n'ont encore été relus par personne.** Les utilisateurs sont des musulmans de tous âges, dont beaucoup lisent un français simple.

Tu prépares le travail d'une personne qui connaît le sens du Coran. Elle décidera à ta place des cas délicats : ton rôle est de tout lire, de corriger ce qui est clairement faux, et de lui signaler le reste.

## Les fichiers

Tout est dans ce dossier. Tu n'as pas besoin du code de l'app.

%FICHIERS%

Chaque rappel contient :

| Champ | Ce que c'est |
| --- | --- |
| `id` | identifiant, à recopier tel quel |
| `ref` | sourate et versets, par exemple `2:155-157` |
| `genre` | rappel, conseil, espérance, mise en garde ou invocation |
| `titre` | **le texte à relire** |
| `contexte` | une phrase affichée avec le verset pour éviter un malentendu. Elle est vide pour l'instant : **propose-en une** (avis `corriger`, champ `contexte`) quand une seule phrase suffit à bien comprendre le verset |
| `fr` | traduction affichée (Muhammad Hamidullah) |
| `ar` | verset affiché |
| `avant`, `apres` | versets voisins en français. **Ils ne sont pas affichés dans l'app** : ils servent à voir si le verset change de sens quand on le lit seul |

## Ce que tu vérifies, pour chaque rappel

1. **Le titre dit-il fidèlement ce que dit le verset ?** Il ne doit ajouter aucun sens, aucune promesse, aucun jugement.
2. **Lu seul, le verset peut-il être mal compris ?** Regarde surtout les règles de guerre ou de punition, les versets sur les autres religions, sur les femmes et sur le divorce, ceux qui s'adressent à une personne ou à un peuple précis, et les phrases coupées au milieu d'une idée.
3. **Qui parle ?** Une parole de Pharaon, d'Iblis ou de mécréants ne doit pas passer pour un enseignement.
4. **Le genre convient-il ?** Une mise en garde ne doit pas être présentée comme une espérance.
5. **Le titre est-il bien écrit ?** 3 à 7 mots, français simple, sans faute, sans point final, différent des autres titres.

## Les règles

- **Ne modifie jamais `ar` ni `fr`.** Si tu crois y voir une erreur, mets l'avis `doute` et explique.
- **Ne donne pas d'avis religieux de toi-même.** Pour le sens d'un verset, appuie-toi sur un tafsir reconnu, par exemple Ibn Kathir sur https://quran.com, et donne le lien de la page que tu as vraiment lue.
- **N'invente aucune source et ne cite aucun hadith de mémoire.** Si tu ne peux pas vérifier, mets `doute`.
- **Un doute est une bonne réponse.** Mieux vaut dix doutes de trop qu'une erreur sur le Coran.
- Ne corrige pas un titre juste seulement parce que tu en préfères un autre.
- Lis chaque rappel toi-même, un par un. Un script ou une recherche de mots ne remplace pas la lecture.
- Ne publie rien et n'envoie rien. Tu rends seulement les fichiers demandés.

## Les quatre avis possibles

| `avis` | Quand | `propose` |
| --- | --- | --- |
| `juste` | rien à changer | vide |
| `corriger` | l'erreur est claire et la correction aussi | le nouveau texte |
| `retirer` | le verset ne se comprend pas seul, même avec une phrase de contexte | vide |
| `doute` | une personne doit décider | ton idée, ou vide |

## Ce que tu rends

**1. Un fichier par partie**, `resultats-rappels-1.json` à `resultats-rappels-%PARTIES%.json` : une liste avec **une ligne pour chaque rappel**, dans le même ordre, y compris les justes.

```json
[
  {"id": "r-000-001", "avis": "juste", "champ": "", "propose": "", "raison": "", "source": ""},
  {"id": "r-000-002", "avis": "corriger", "champ": "titre", "propose": "Nouveau titre", "raison": "Le titre promet plus que le verset.", "source": ""},
  {"id": "r-000-003", "avis": "doute", "champ": "contexte", "propose": "", "raison": "Le verset parle d'un cas précis.", "source": "https://quran.com/…"}
]
```

`champ` vaut `titre`, `contexte`, `genre`, `fr` ou `ar`. Deux remarques sur le même rappel : deux lignes. Les identifiants de l'exemple sont inventés.

**2. Un fichier `A-VALIDER-RAPPELS.md`** pour la personne qui décidera, en français simple, sans mot technique :

- en haut, le nombre de rappels lus, justes, à corriger, à retirer et en doute ;
- ensuite, seulement les rappels qui ne sont pas `juste`, les plus graves d'abord. Pour chacun : la référence, le titre actuel, la traduction, ta proposition, ta raison, puis « Décision : ☐ d'accord ☐ garder ☐ autre : ».

## Comment avancer

Prends une partie à la fois et écris son fichier de résultats avant de passer à la suivante. Si tu dois t'arrêter, dis exactement à quel `id` tu es arrivé. N'écris jamais `juste` pour un rappel que tu n'as pas lu.

**C'est fini quand** les %N% identifiants sont dans les résultats, sans oubli, que chaque avis autre que `juste` a une raison, et que tu as dit clairement ce que tu n'as pas pu vérifier.
