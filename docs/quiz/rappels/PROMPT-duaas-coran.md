# Prompt : recueillir les invocations (du'as) du Coran

Tu travailles pour l'application « Coran Wolof ». Tu as accès aux outils **Quran.ai** : texte arabe Uthmani Hafs, traduction française de **Muhammad Hamidullah**, tafsir d'**Ibn Kathir**, recherche dans le texte.

Utilise uniquement les textes renvoyés par les outils. N'écris jamais un verset, une traduction ou une citation de mémoire.

## L'objectif

Constituer la liste complète des **invocations que le Coran rapporte** et que le croyant peut reprendre : celles qui commencent par « Rabbanâ » (Notre Seigneur), « Rabbi » (Mon Seigneur), « Allâhumma », ou qui s'adressent directement à Allah pour Lui demander quelque chose.

L'app les affichera comme des cartes (arabe, français, écoute, tafsir en wolof). L'utilisateur pourra les parcourir par thème, les garder en favori et les partager.

## Méthode

1. **Recherche large** : cherche dans le texte arabe « رَبَّنَا », « رَبِّ », « اللَّهُمَّ », et les impératifs adressés à Allah (اغْفِرْ, ارْحَمْ, اهْدِنَا, هَبْ لَنَا…). Complète avec le tafsir et la traduction pour ne rien manquer.
2. **Lis chaque passage** dans son contexte (les versets d'avant et d'après) avant de le garder.
3. **Une carte par invocation.** Si une invocation s'étend sur plusieurs versets (par exemple 3:191-194), garde le passage entier, dans la limite de 4 versets. Si une même invocation revient à l'identique dans plusieurs versets, une seule carte suffit : cite les autres références dans `autres_references`.

## Ce qu'on garde, ce qu'on écarte

**On garde** :
- les invocations des prophètes, des croyants, des anges ou de personnes vertueuses (la mère de Maryam, la femme de Pharaon…) ;
- les invocations que le Coran enseigne directement (« Dis : Seigneur… ») ;
- les invocations qu'un croyant peut faire siennes aujourd'hui.

**On écarte, et on liste dans le rapport** :
- les paroles des mécréants ou des gens du Feu, même tournées vers Allah (par exemple 8:32, ou les demandes faites une fois en Enfer) ;
- les invocations liées à une situation qui ne se reproduit pas et qu'un croyant ne reprendrait pas telles quelles, par exemple une invocation contre un peuple précis (71:26). Si tu as un doute, marque la carte `a_discuter` plutôt que de l'écarter.

## Découper l'invocation sans rien inventer

Souvent, le verset contient une introduction (« Et parmi les gens, il y en a qui disent : ») avant l'invocation elle-même. Fournis les deux :
- `ar_verset` et `fr_verset` : le texte **complet** du ou des versets, exact ;
- `ar_invocation` et `fr_invocation` : **la partie qui est l'invocation**, copiée telle quelle depuis le texte complet. C'est un extrait exact, caractère pour caractère, jamais une reformulation. Si l'invocation couvre tout le verset, ces champs reprennent le texte complet.

## Format de sortie

`docs/quiz/rappels/duaas.json` : une liste d'objets.

```json
{
  "id": "d-002-201",
  "sourate": 2,
  "verset_debut": 201,
  "verset_fin": 201,
  "autres_references": [],
  "qui": "les croyants",
  "theme": "bien_ici_bas_et_au_dela",
  "themes_secondaires": [],
  "titre": "Le bien ici-bas et dans l'au-delà",
  "ar_verset": "<texte exact>",
  "fr_verset": "<Hamidullah exact>",
  "ar_invocation": "<extrait exact : رَبَّنَآ ءَاتِنَا …>",
  "fr_invocation": "<extrait exact : Seigneur ! Accorde-nous …>",
  "contexte": "<une phrase, selon Ibn Kathir, seulement si utile>",
  "statut": "ok",
  "verifie": false
}
```

- `qui` : qui fait l'invocation, en quelques mots (« Ibrahim », « Musa », « les croyants », « la mère de Maryam », « enseignée au Prophète »…).
- `statut` : `ok` ou `a_discuter`.
- `titre` : 3 à 7 mots, unique, propre à l'invocation, sans rien ajouter au sens.

### Thèmes (liste fermée)

`pardon_et_misericorde` · `guidance_et_fermete` · `bien_ici_bas_et_au_dela` · `famille_et_descendance` · `parents` · `savoir_et_sagesse` · `patience_et_epreuve` · `protection` · `acceptation_des_oeuvres` · `gratitude` · `mort_et_au_dela` · `aide_et_victoire`

## Rapport

`docs/quiz/rappels/rapport-duaas.md`, en français :
- le nombre total d'invocations, par thème et par « qui » ;
- la liste des invocations écartées, avec leur raison ;
- la liste des cartes `a_discuter` ;
- les invocations déjà présentes dans `rappels_v2.json` (cartes de type `invocation`), pour éviter les doublons dans l'app ;
- 15 cartes tirées au hasard, pour relecture.

## Contrôles avant d'enregistrer

- Chaque référence existe, et un passage compte au plus 4 versets.
- `ar_invocation` est bien contenu, à l'identique, dans `ar_verset`. Même chose pour `fr_invocation` dans `fr_verset`.
- Les ids et les titres sont uniques.
- Aucun passage ne se chevauche avec un autre.
