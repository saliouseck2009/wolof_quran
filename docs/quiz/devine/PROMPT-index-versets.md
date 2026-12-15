# Prompt : construire l'index des 6 236 versets pour le mode mémorisation

Tu travailles sur le quiz de l'application « Coran Wolof ». Tu as accès aux outils **Quran.ai** (`fetch_quran_metadata`, `fetch_quran`, `fetch_translation`, `search_quran`…).

Utilise uniquement les données renvoyées par les outils. N'écris rien de mémoire.

## Pourquoi cet index

« Devine la sourate » devient aussi un **mode mémorisation**, pour ceux qui connaissent le Coran. Le joueur choisit où il veut être évalué :
- une ou plusieurs **sourates** ;
- un **juz** (1 à 30) ;
- un **hizb** (1 à 60) ;
- un **quart de hizb** (rub', 1 à 240) ;
- tout le Coran.

L'app fabrique ensuite les questions elle-même, verset par verset, dans la zone choisie : « De quelle sourate vient ce verset ? », « Quel verset vient après ? », etc.

Pour ça, elle a besoin d'un **index de tous les versets**, avec leur position et les versets qui leur ressemblent. Tu ne génères pas de questions ici.

## Ce que tu produis

### 1. `docs/quiz/devine/index-versets.json`

Une entrée par verset, dans l'ordre du Mushaf, soit 6 236 entrées :

```json
{
  "ref": "2:255",
  "sourate": 2,
  "verset": 255,
  "juz": 3,
  "hizb": 5,
  "rub": 17,
  "page": 42,
  "nb_mots_arabes": 50,
  "lettres_isolees": false,
  "similaires": ["3:2"],
  "identique_ailleurs": false
}
```

- `juz`, `hizb`, `rub` et `page` viennent des métadonnées Quran.ai (Mushaf de Médine, lecture Hafs). Indique dans le rapport quel découpage tu as utilisé.
- `nb_mots_arabes` : le nombre de mots du texte arabe, séparés par des espaces. Les signes de pause et le signe ۞ ne comptent pas.
- `lettres_isolees` : `true` si le verset n'est fait que de lettres isolées (« الم », « يس », « حم », « ق »…).
- `identique_ailleurs` : `true` si le texte arabe sans voyelles est **identique** à celui d'un verset d'une autre sourate.
- `similaires` : les versets d'**autres** sourates **très proches** (mutashâbihât), au plus 5 références. Ce sont les versets que les mémorisateurs confondent. Compare le texte arabe sans voyelles. Garde un verset si au moins 80 % de ses mots sont en commun avec celui-ci et s'il a au moins 4 mots. Les versets identiques en font partie.

### 2. `docs/quiz/devine/rapport-index.md`, en français

- le découpage utilisé pour `juz`, `hizb`, `rub` et `page` ;
- le nombre de versets `identique_ailleurs` et le nombre de versets qui ont des `similaires` ;
- les 20 groupes de versets similaires les plus grands (par exemple le refrain de la sourate Ar-Rahman) ;
- les contrôles ci-dessous, avec leur résultat.

## Contrôles avant d'enregistrer

- 6 236 entrées, et 114 sourates avec leur nombre de versets correct.
- `juz` va de 1 à 30, `hizb` de 1 à 60, `rub` de 1 à 240, et les valeurs ne décroissent jamais en suivant l'ordre du Mushaf.
- Le premier verset de chaque juz correspond aux métadonnées (par exemple, le juz 30 commence en 78:1).
- Chaque référence citée dans `similaires` existe. La relation est symétrique : si A cite B, alors B cite A.

## Méthode

Récupère d'abord les métadonnées et le texte arabe de tout le Coran. Calcule ensuite les champs avec un script, plutôt que verset par verset à la main. Enregistre le fichier en une seule fois, à la fin, quand les contrôles sont bons.
