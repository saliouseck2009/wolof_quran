# Comparaison des textes du package `quran` avec les textes validés (tâche P0-5, 15 décembre 2026)

> **Changé le 31/12/2026, à la demande de Saliou : le français du quiz, des rappels et des invocations vient aussi du package `quran`.** Un verset se lit donc pareil partout dans l'app. La copie de Quran.ai avait 279 fautes de frappe dans 258 versets (54:17 « médiation », 8:3 « le sentir d'Allah », 42:3 écrit deux fois…). Le texte ci-dessous décrit le premier choix, du 15/12. Voir « Passage à la traduction de l'app » à la fin.

**Décision : l'arabe vient du package `quran` de l'app, le français vient des packs du quiz.** La traduction Hamidullah du package est une autre édition que celle de Quran.ai, sur laquelle tout le contenu du quiz a été validé.

## Sources comparées

- Package `quran` 1.3.3 (version de `pubspec.lock`, sha256 17e250bf…), lu dans `~/.pub-cache/hosted/pub.dev/quran-1.3.3` : `quran_text.dart` (arabe, 6 236 versets) et `translations/fr_hamidullah.dart` (6 236 versets).
- Textes validés : les textes Quran.ai (arabe Uthmani et Hamidullah `fr-hamidullah`) présents dans les 114 fichiers de l'épreuve et dans les rappels, soit 5 811 versets (`verification/textes-valides-par-ref.json`).
- Versets utilisés par le quiz : 5 888 (épreuve 5 798, Devine 582, récits 194 + 141 versets de coup de pouce).

## Français : deux éditions différentes

| Écart sur 5 811 versets | Versets | Part |
| --- | ---: | ---: |
| Identique | 687 | 12 % |
| Typographie seulement (apostrophes, guillemets, espaces) | 2 000 | 34 % |
| Ponctuation ou majuscules | 1 634 | 28 % |
| Mots différents | 1 490 | 26 % |

Exemples de mots différents : 3:122 « alors qu'Allah était » → « Alors qu'Allah est » ; 9:116 « protecteur (et secoureur) » → « protecteur » ; 5:96 « de sacralisation (Ihrâm) » → « d'Ihram ». Sur les 260 versets affichés par les récits, 81 ont des mots différents.

Effet sur l'épreuve (format A, 5 642 questions, mêmes mesures appliquées aux deux textes) : questions où la majuscule du début trahit la bonne réponse 16 → 81 avec le package ; longueur de la bonne réponse à plus de 30 % de la moyenne des autres 401 → 442 ; ponctuation finale 653 → 598. Ces mesures sont faites ici et ne reprennent pas exactement celles de l'agent du 28/11 : elles servent à comparer les deux textes entre eux.

## Arabe : même texte, encodage différent

| Écart sur 5 811 versets | Versets |
| --- | ---: |
| Identique | 29 |
| Encodage du sukun (ۡ / ْ) ou tatweel | 905 |
| Voyelles et marques coraniques encodées autrement | 4 602 |
| Lettres : hamza écrite en un caractère ou en deux (250), yā' à hamza (13), « لو ما » en un mot (15:7) | 275 |

Aucune différence de mot. Par ailleurs, 13 textes arabes validés contiennent le numéro du verset (﴿٢٥٥﴾ …) : 2:255, 2:286, 6:141, 6:151, 6:152, 10:24, 13:17, 22:78, 24:35, 33:35, 57:20, 58:7, 74:7. Le package n'a pas ce défaut, qui aurait donné le numéro du verset dans l'épreuve.

## Ce qui a été fait

- `textes/hamidullah-fr-quranai.json` : les 6 236 versets de l'édition Quran.ai (5 811 repris des fichiers validés, 425 du fichier Hamidullah de référence, identique à Quran.ai sur 5 799 versets sur 5 811, les 12 autres à une espace près).
- `tools/build_content.py` ajoute `textes_fr` aux packs : récits (260 versets, pack 62 Ko compressé) et épreuve (5 798 versets, pack 423 Ko). Une référence sans traduction bloque la construction. Total des packs : 0,73 Mo compressé (0,42 Mo avant) ; la 1.5.0 n'a besoin que de règles, textes, récits et sourates (environ 80 Ko).
- Contenu reconstruit : version 20261215-dd4c54e6.

## Conséquences pour le code

- Service « texte d'un verset » (T2) : arabe par `quran.getVerse`, français par `textes_fr` du pack concerné.
- Le lecteur de l'app (fiche sourate) affiche toujours l'édition du package : « Ouvrir dans le Coran » peut montrer une formulation un peu différente de celle du quiz. Pour aligner les deux, il faudrait passer la traduction française du lecteur à l'édition Quran.ai (hors du périmètre du quiz).
- Le fichier `quran.dart` du cache pub porte une date de modification (30 avril 2026) plus récente que le reste du package (18 février) : à vérifier, au cas où il aurait été modifié à la main. `getVerse` et `getVerseTranslation` y sont standard.

## Passage à la traduction de l'app (31/12/2026)

- `tools/traduction_app.py` copie la traduction du package dans `textes/hamidullah-fr-app.json`, puis dans les rappels et les invocations. `test/data/quiz/sourced_texts_test.dart` vérifie qu'elle est égale, lettre pour lettre, à celle de la lecture.
- Épreuve et parcours de maîtrise, sur 11 284 questions : 4 ne sont plus posées en français, car deux réponses s'y lisent pareil (`s79-v15-A`, `s79-v15-B`, `s20-v9-A`, `s20-v9-B` ; l'app les écarte seule). Format A (5 642 questions) : la majuscule du début montre la bonne réponse dans 81 questions, contre 15 avec l'ancienne copie ; longueur de la bonne réponse à plus de 30 % de la moyenne des autres : 442, contre 401.
- Les phrases citées par les récits sont aussi dans cette édition.

### Fautes de frappe vues dans l'édition de l'app

Déjà visibles dans la lecture du Coran. **Rien n'est corrigé : ce sont des textes sourcés, Saliou décide.** Liste non complète, faite en comparant les deux éditions.

| Verset | Écrit | Attendu |
| --- | --- | --- |
| 2:270 | « vœus avez faites », « le vou » | vous, vœu |
| 3:7 | « prêter à d'interprétations » | à des |
| 5:48 | « les bonnes cœvres » | œuvres |
| 5:103 | « la Wasîlani le Hâm » | Wasîla ni |
| 5:106 | « la Sal?t » | Salât |
| 9:71 | « la ?alât » | Salât |
| 14:42 | « Ils leur accordera », « jusqu'au jour ou » | Il, où |
| 17:30 | « à qu'Il veut » | à qui |
| 20:40 | « vœilà », « son oil » | voilà, œil |
| 20:114 | « éxalté » | exalté |
| 21:8 | « Nous n'en n'avons pas » | n'en avons |
| 22:48 | « Je les ais saisies » | ai |
| 24:60 | « si elle cherchent » | elles |
| 26:137 | « des mours des anciens » | mœurs |
| 29:41 | « s'est donnée maison » | donné |
| 37:61 | « ouvrer ceux qui ouvrent » | œuvrer, œuvrent |
| 37:125 | « Ball (une idole) » | Baal |
| 38:48 | « Dal Kifl » | Dûl Kifl |
| 40:11 | « Tu nous as fais mourir » | fait |
| 43:56 | « un antécédant » | antécédent |
| 54:31, 54:34 | « Nous lachâmes » | lâchâmes |
| 58:7 | « sans qu'Il n'y ne soit » | qu'Il ne soit |
| 71:23 | « Yaghhû » | Yaghûth |
