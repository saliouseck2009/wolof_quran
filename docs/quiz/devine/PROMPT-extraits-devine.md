# Prompt : choisir les extraits de « Devine la sourate »

Tu travailles sur le quiz de l'application « Coran Wolof ». Tu as accès aux outils **Quran.ai** : texte arabe, traduction de Hamidullah, tafsir d'Ibn Kathir.

## Le jeu

« Devine la sourate » fait écouter un court extrait récité en arabe. Le joueur choisit de quelle sourate il vient, parmi 3 propositions : numéro, nom et nom arabe.

L'app joue l'audio elle-même, à partir de la **référence** (sourate et verset) :
- soit la récitation seule du verset ;
- (décision du 29/11 : récitation seule, jamais le tafsir wolof ; récitateur au choix, Abdallah Basfar par défaut)

Tu n'as donc **aucun fichier audio à fournir**, seulement des références.

## Ce que tu produis

Pour chacune des 114 sourates, **3 extraits** de difficulté croissante, pour que les séries ne se répètent pas.

| Niveau | Ce qu'on cherche |
| --- | --- |
| `facile` | Le verset le plus connu ou le plus reconnaissable de la sourate : son ouverture, un refrain, un verset célèbre, ou un verset qui contient le nom de la sourate. |
| `moyen` | Un verset caractéristique de la sourate (thème, récit, vocabulaire propre), moins célèbre. |
| `difficile` | Un verset du milieu de la sourate, juste et typique, mais qu'on ne reconnaît qu'en connaissant bien la sourate. |

### Règles

1. Un extrait fait **1 à 3 versets consécutifs** de la même sourate, et dure environ **5 à 20 secondes de récitation**. Repère-toi au nombre de mots arabes : environ 6 à 40 mots au total.
2. **Évite les versets qu'on trouve presque à l'identique dans une autre sourate** (comparaison du texte arabe sans voyelles). Sinon, deux réponses seraient justes. Exception : un refrain propre à la sourate, comme 55:13 dans Ar-Rahman, peut servir en `facile`.
3. **Pas de lettres isolées seules** (« الم », « يس », « حم ») comme extrait : elles ouvrent plusieurs sourates. Elles peuvent faire partie d'un extrait de 2 versets si la suite est propre à la sourate.
4. Les 3 extraits d'une même sourate ne se chevauchent pas.
5. Pour les sourates de moins de 6 versets, 2 extraits suffisent si un 3e se chevaucherait. Note-le.
6. Pour chaque extrait, donne la traduction Hamidullah du premier verset. L'app l'affiche après la réponse, comme dans la maquette (« L'extrait · verset 13 »).
7. Ajoute une **note d'une phrase** qui dit ce qui rend l'extrait reconnaissable, par exemple « refrain répété 31 fois dans la sourate ». L'app peut l'afficher sous la bonne réponse.

## Format de sortie

Un fichier `docs/quiz/devine/devine-extraits.json` : une liste d'objets.

```json
{
  "sourate": 55,
  "niveau": "facile",
  "verset_debut": 13,
  "verset_fin": 13,
  "nb_mots_arabes": 4,
  "ar": "<texte arabe exact du ou des versets>",
  "fr_premier_verset": "<Hamidullah exact>",
  "note": "Ce refrain revient 31 fois dans la sourate.",
  "verifie": false
}
```

Utilise uniquement des textes renvoyés par les outils. N'écris rien de mémoire.

## Rapport

`docs/quiz/devine/rapport-devine.md`, en français :
- le nombre d'extraits par niveau ;
- les sourates qui n'ont que 2 extraits, avec la raison ;
- les cas difficiles, par exemple une sourate courte dont tous les versets ressemblent à ceux d'autres sourates ;
- 10 exemples, à raison d'un par tranche de sourates (1–10, 11–20…).

## Vérifications avant d'enregistrer

- 114 sourates couvertes ; 3 extraits par sourate, sauf les exceptions notées.
- Chaque référence existe, et `verset_fin` est supérieur ou égal à `verset_debut`.
- Aucun chevauchement entre les extraits d'une même sourate.
- Aucun extrait dont le texte arabe sans voyelles est identique à un verset d'une autre sourate (sauf refrain propre, noté).
