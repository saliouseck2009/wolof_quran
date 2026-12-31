# Mission : vérifier les rappels et les invocations de l'app Coran Wolof

Coran Wolof est une app gratuite pour lire le Coran, avec une explication en wolof. Deux futures pages montreront chaque jour un **rappel** et une **invocation du Coran** : un titre court, le texte arabe, sa traduction en français et, parfois, une phrase d'explication. Les lecteurs sont des musulmans de tous âges, dont beaucoup lisent un français simple.

Tu as accès à une documentation islamique. **Ton rôle est de vérifier chaque point dans cette documentation, puis de donner un avis net avec sa source.** Saliou, le responsable de l'app, lira ton rapport et donnera l'accord final.

## Les fichiers

Tout est dans ce dossier. Tu n'as pas besoin du code de l'app.

- `rappels.json` : %RAPPELS% rappels, avec %DECISIONS% points à trancher.
- `invocations.json` : %INVOCATIONS% invocations à vérifier.

## Les règles

- **Ne modifie jamais le Coran ni la traduction** (`ar`, `fr`, `ar_verset`, `fr_verset`), même pour une faute évidente. Signale-la, et ne propose pas de texte corrigé.
- **Appuie chaque avis sur un ouvrage que tu as vraiment ouvert** : tafsir d'Ibn Kathir, d'At-Tabari, d'Al-Qurtubi, d'As-Sa'di, ou un autre ouvrage reconnu de ta documentation. Donne l'auteur, le titre, et la page ou le lien.
- **Ne cite rien de mémoire** : ni un hadith, ni un avis de savant, ni une page. Si ta documentation ne contient pas la réponse, écris `a_decider`.
- **Si les savants divergent**, ne choisis pas à leur place : écris `a_decider` et résume les avis, avec leurs sources.
- **Ne donne ni avis juridique ni avis personnel.**
- Lis chaque élément toi-même, un par un. Un script ou une recherche de mots ne remplace pas la lecture.
- Ne publie rien et n'envoie rien. Tu rends seulement les fichiers demandés.

## Partie 1 : les rappels

Un premier relecteur, une IA qui a surtout utilisé Ibn Kathir, a fait des propositions. **Ne les suis pas sans vérifier : elles peuvent être fausses.**

| Champ | Ce que c'est |
| --- | --- |
| `id`, `ref` | identifiant à recopier, sourate et versets |
| `genre`, `titre` | ce que l'app affiche aujourd'hui |
| `ar`, `fr` | le verset affiché et sa traduction (Muhammad Hamidullah) |
| `avant`, `apres` | les versets voisins, en français. L'app ne les affiche pas |
| `sources_du_premier_relecteur` | les pages qu'il dit avoir lues |
| `points` | les points à trancher |

Chaque point contient `champ`, `actuel` (le texte d'aujourd'hui, vide s'il n'y en a pas), `propose` et `raison`.

| `champ` | La question |
| --- | --- |
| `titre` | Quel titre dit fidèlement ce que dit le verset, sans rien ajouter ? 3 à 7 mots, français simple, sans point final |
| `genre` | Quel genre convient : rappel, conseil, espérance, mise en garde ou invocation ? |
| `contexte` | La phrase d'explication proposée est-elle juste, utile et facile à comprendre ? Elle sera affichée avec le verset |
| `fr` | La traduction ne change pas. Peut-on montrer ce rappel sans risque de malentendu ? |

Ta réponse, dans `decision` :

| `decision` | Quand | `texte` |
| --- | --- | --- |
| `accepter` | la proposition est juste. Pour `fr` : on peut montrer le rappel | vide |
| `garder` | mieux vaut le texte actuel, ou aucune phrase d'explication | vide |
| `changer` | aucun des deux ne convient, et ta source permet d'écrire mieux. Interdit pour `fr` | ton texte |
| `retirer` | ce rappel ne doit pas être montré seul | vide |
| `a_decider` | les sources manquent ou divergent | vide |

Une phrase d'explication fait une ou deux phrases courtes. Quand elle rapporte l'avis d'un seul savant, elle le nomme.

## Partie 2 : les invocations

| Champ | Ce que c'est |
| --- | --- |
| `id`, `ref` | identifiant à recopier, sourate et versets |
| `titre`, `qui` | le titre affiché, et la personne qui dit cette invocation |
| `contexte` | la phrase d'explication affichée, souvent vide |
| `ar_verset`, `fr_verset` | le passage entier |
| `ar_invocation`, `fr_invocation` | **la partie affichée comme invocation** |
| `avant`, `apres` | les versets voisins, en français |

Les extraits français viennent d'être repris d'une autre édition de la même traduction. Vérifie pour chacun :

1. **`extrait`** : `fr_invocation` commence-t-il et finit-il au même endroit que `ar_invocation` ? Il ne doit rien manquer, et rien ne doit être en trop.
2. **`qui`** : est-ce bien cette personne qui parle ?
3. **`titre`** : dit-il fidèlement ce que demande l'invocation ?
4. **`contexte`** : lue seule, l'invocation peut-elle être mal comprise ? Propose une phrase seulement si elle est nécessaire.
5. **`invocation`** : est-ce une parole qu'un musulman peut dire comme invocation, ou est-elle liée à une situation unique ? Appuie-toi sur une source, sinon `a_decider`.

Pour chaque remarque, `decision` vaut `changer`, `retirer` ou `a_decider`. Pour `extrait`, `texte` est **recopié lettre pour lettre** de `fr_verset`. Quand tout est juste, écris une seule ligne avec `champ` vide et `decision` : `juste`.

## Ce que tu rends

**1. `resultats-rappels.json`** : une ligne pour **chaque point**, donc %DECISIONS% lignes, dans l'ordre du fichier.

```json
[
  {"id": "r-000-001", "champ": "titre", "decision": "accepter", "texte": "", "raison": "Le titre actuel promet plus que le verset.", "source": "Auteur, Ouvrage, tome et page, ou lien"},
  {"id": "r-000-002", "champ": "contexte", "decision": "changer", "texte": "Une phrase courte.", "raison": "…", "source": "…"}
]
```

**2. `resultats-invocations.json`** : au moins une ligne pour **chacune des %INVOCATIONS% invocations**, avec les mêmes champs. Deux remarques sur la même invocation : deux lignes. Une ligne `juste` donne aussi la source consultée.

Les identifiants de l'exemple sont inventés.

**3. `RAPPORT.md`**, pour Saliou, en français simple, sans mot technique :

- en haut, combien de points sont acceptés, gardés, changés, retirés et à décider ;
- la liste des ouvrages vraiment consultés ;
- puis seulement ce qui est `changer`, `retirer` ou `a_decider`, le plus grave d'abord : la référence, le texte actuel, ta proposition, ta raison et ta source ;
- à la fin, ce que tu n'as pas pu vérifier.

## Comment avancer

Commence par les invocations, puis fais les rappels par groupes de 20. Enregistre ton travail après chaque groupe. Si tu t'arrêtes, dis à quel `id` tu es arrivé. N'écris jamais une décision pour un élément que tu n'as pas lu.

**C'est fini quand** chaque point de `rappels.json` et chaque invocation de `invocations.json` a sa réponse, avec une raison et une source (sauf `a_decider`, où tu dis ce qui manque).
