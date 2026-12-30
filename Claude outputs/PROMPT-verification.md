# Prompt : vérifier la banque de questions du quiz Coran Wolof et écrire les accroches de manche

Tu travailles sur le contenu du quiz de l'application « Coran Wolof » (lecture du Coran + tafsir audio en wolof). L'interface est en français, la traduction de référence est celle de **Muhammad Hamidullah**.

Tu as accès aux outils du serveur **Quran.ai** : texte arabe, traductions, et **tafsir d'Ibn Kathir**. Pour tout texte coranique ou tout contenu de tafsir, utilise uniquement ces outils. N'écris jamais de mémoire un verset, une traduction ou une citation de tafsir.

## Étape 0 — Vérifie tes sources (arrête-toi et fais un rapport si l'une manque)

1. Liste les outils Quran.ai dont tu disposes et dis lesquels tu vas utiliser.
2. Vérifie que tu peux obtenir, pour un verset : (a) le texte arabe, (b) la traduction française de Hamidullah, (c) le tafsir d'Ibn Kathir (précise en quelle langue).
3. Montre le résultat pour 12:4 (début du récit de Youssouf) avant de continuer.

## Les fichiers fournis

| Fichier | Contenu |
| --- | --- |
| `questions-personnages.json` | 140 questions sur 18 récits de prophètes, réparties en 33 manches (`personnage`, `manche`, `manche_titre`) |
| `questions-theme1-sourates.json` | 78 questions générales sur les sourates (2 variantes par fait) |
| `questions-sourates-sens-numeros.json` | 354 questions sur le sens et le numéro des 114 sourates (2 variantes par fait) |
| `sourates-reference.json` | les 114 sourates : numéro, nom, sens, statut (`F` sens clair, `D` sens discuté, `N` nom propre, `S` lettres isolées) |
| `manches.json` | les 33 manches des récits, avec le champ `accroche` à remplir (5 déjà proposées) |

Format d'une question (ne change pas cette structure) :

```json
{
  "id": "youssouf-Y01-v1", "fait_id": "youssouf-Y01", "variante": 1,
  "theme": "personnages", "personnage": "Youssouf", "manche": 1, "manche_titre": "Le rêve de Youssouf", "niveau": 1,
  "question": { "fr": "…" },
  "choix": [ { "fr": "…", "correct": true }, { "fr": "…", "correct": false }, { "fr": "…", "correct": false } ],
  "explication": { "fr": "…" },
  "lien": { "surah": 12, "ayah": 4, "ayah_fin": 4 },
  "sources": [ "…" ],
  "verifie": false
}
```

## Tâche 1 — Vérifier chaque question (fichier par fichier, récit par récit)

Pour chaque question, contrôle :

1. **La bonne réponse est juste**, d'après le verset (arabe + Hamidullah) et, si besoin, le tafsir d'Ibn Kathir.
2. **Une seule réponse est défendable.** Les deux autres choix sont clairement faux, tout en restant plausibles pour quelqu'un qui ne connaît pas le passage.
3. **La référence `lien` est exacte** : le passage indiqué contient bien l'information. Corrige `surah`, `ayah` et `ayah_fin` si besoin.
4. **Le fait vient du Coran ou d'une explication solide du tafsir.** Si Ibn Kathir rapporte un récit en le présentant comme douteux, ou comme venant des récits des Gens du Livre (isrâ'îliyyât), ne t'en sers pas comme réponse. Signale la question « à discuter ».
5. **La question se comprend seule**, en français simple, sans mot savant.
6. **Les règles de contenu sont respectées** :
   - une question ambiguë est corrigée ou proposée à la suppression ;
   - une réponse = une idée ;
   - pas de piège sur un détail inutile ;
   - le vocabulaire de Youssouf reste le même : « la femme du gouverneur », « le petit frère de Youssouf ».
7. **Questions sur le sens des sourates** : le sens donné correspond au nom de la sourate. Aucune mauvaise réponse ne doit être un autre sens possible du même nom. Garde la cohérence avec le `statut` de `sourates-reference.json`.

### Les explications de réponse

- 1 à 3 phrases, en français simple, fidèles au verset.
- Quand le verset seul ne suffit pas à comprendre la réponse, ajoute l'explication du tafsir avec son auteur. Formule-la par exemple : « Selon le tafsir d'Ibn Kathir, … ».
  - De préférence une reformulation fidèle.
  - Une citation exacte reste courte (25 mots au plus), entre guillemets.
  - N'attribue jamais à Ibn Kathir quelque chose que l'outil n'a pas renvoyé.
- Ajoute un champ `explication_sources` :

```json
"explication_sources": [
  { "type": "coran", "ref": "12:4" },
  { "type": "tafsir", "auteur": "Ibn Kathir", "ref": "12:4" }
]
```

- Remplace dans `sources` les liens vers `api.alquran.cloud` par la référence Quran.ai ou quran.com du passage.

### Ce que tu ne changes pas

- `id`, `fait_id`, `variante`, `theme`, `personnage`, `manche`, `niveau`, `verifie` : ne les modifie pas. `verifie` reste `false`, car une relecture humaine suivra.
- Si une question doit être supprimée, ne la retire pas : marque-la (voir ci-dessous).

### Marque chaque question

Ajoute à chaque question :

```json
"verif_ia": {
  "statut": "ok | corrigee | a_discuter | a_supprimer",
  "champs_modifies": ["question", "choix", "explication", "lien"],
  "notes": "ce qui a été vérifié ou corrigé, et pourquoi, en une ou deux phrases"
}
```

## Tâche 2 — Le verset indice (fichier `questions-personnages.json` seulement)

Dans le quiz, le coup de pouce « Voir le verset » montre un verset à l'utilisateur. La règle :

- Si le verset de la réponse **contient la réponse mot pour mot** (ou presque), montre le **verset voisin** qui met sur la piste sans répondre (souvent celui d'avant).
- Sinon, montre le verset de la réponse.

Ajoute à chaque question de récit :

```json
"verset_indice": { "surah": 28, "ayah": 9, "raison": "28:8 dit « les gens de Pharaon le recueillirent » : réponse donnée mot pour mot" }
```

## Tâche 3 — Écrire les accroches de manche (fichier `manches.json`)

Chaque manche d'un récit affiche, sous son titre, une phrase d'accroche. Exemples déjà proposés (Musa) :

- « Sa mère le confie au fleuve, Allah le lui rend. »
- « Le bâton, les magiciens, et parler avec douceur. »

Règles :

- Une phrase, 70 caractères au plus, au présent, en français simple.
- Elle donne envie de jouer **sans donner la réponse** aux questions de la manche. Lis les questions de la manche avant d'écrire.
- Elle est fidèle au Coran : aucun détail inventé, aucun détail qui ne viendrait que d'un récit douteux.
- Le ton est respectueux, adapté à des prophètes : pas de familiarité, pas de suspense racoleur.
- Pour les 5 accroches déjà proposées (`accroche_statut: "proposee_maquette"`) : garde-les si elles respectent les règles, sinon propose mieux. Pour Sulayman, les accroches ont été écrites pour des titres un peu différents : vérifie qu'elles collent aux titres actuels.

Remplis pour chaque manche :

```json
{
  "personnage": "Nuh", "manche": 2, "titre": "L’arche et la grande inondation", "nb_questions": 5,
  "accroche": "…",
  "accroche_statut": "proposee_ia",
  "versets": "11:36-48",
  "note": "facultatif"
}
```

Si un titre de manche te semble inexact ou trop long, ne le change pas : propose un nouveau titre dans `note`.

## Ce que tu rends

1. Les fichiers corrigés, avec le même nom suivi de `_v2` :
   - `questions-personnages_v2.json`
   - `questions-theme1-sourates_v2.json`
   - `questions-sourates-sens-numeros_v2.json`
   - `manches_v2.json`
2. Un rapport `rapport-verification.md`, en français, avec :
   - pour chaque fichier : nombre de questions `ok`, `corrigee`, `a_discuter`, `a_supprimer` ;
   - la liste des corrections sous la forme **id → avant / après → raison** ;
   - la liste des questions `a_discuter` et `a_supprimer`, chacune avec sa raison ;
   - les 33 accroches, récit par récit, pour une relecture rapide ;
   - les problèmes rencontrés : outil indisponible, verset introuvable, tafsir absent, etc.

## Méthode de travail

- Travaille fichier par fichier, et récit par récit pour les personnages.
- Sauvegarde après chaque récit, pour ne rien perdre en cas d'interruption.
- Ordre conseillé : `questions-personnages.json`, puis `manches.json`, puis `questions-theme1-sourates.json`, puis `questions-sourates-sens-numeros.json`.
- En cas de doute, ne tranche pas : marque `a_discuter` et explique.
