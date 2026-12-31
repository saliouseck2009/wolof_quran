# Provenance des textes sacrés utilisés par l'application

État de l'audit du dépôt au 31 décembre 2026, après le passage du quiz, des
rappels et des invocations à la traduction française de la lecture du Coran.
La provenance est distinguée entre la source immédiate (fichier ou paquet lu
par l'application) et la source amont déclarée par ce paquet ou par la
documentation du projet.

## Résumé

L'application utilise trois copies arabes du Coran :

1. le Mushaf visuel est rendu à partir des données QCF embarquées dans
   `qcf_quran_plus` ;
2. les autres écrans de lecture et le quiz utilisent le paquet `quran` (texte
   arabe Unicode et traductions intégrées) ;
3. les cartes de rappels et d'invocations contiennent leur propre texte arabe,
   repris de Quran.ai (édition Uthmani Hafs).

Ces chemins ne doivent donc pas être décrits comme une source unique. Les deux
paquets sont comparés à Quran.ai dans
[`alignement-quran-ai-paquets.md`](quiz/verification/alignement-quran-ai-paquets.md).

En français, il n'y a qu'une seule copie : la traduction de Muhammad Hamidullah
du paquet `quran`. Un verset se lit donc pareil partout dans l'application.

## Textes arabes du Coran

| Surface | Source immédiate | Provenance amont connue |
| --- | --- | --- |
| Mushaf (604 pages, tajwid, rendu page par page) | `qcf_quran_plus` 0.0.8, notamment `lib/src/data/quran_data.dart` (`qcfData`, `aya_text`, métadonnées) et ses polices QCF | Le paquet est publié par [Hussein12347/qcf_quran_plus](https://github.com/hussein12347/qcf_quran_plus) et se présente comme fondé sur la police QCF/Hafs « official ». Le paquet inspecté ne donne pas de fichier amont précis pour les chaînes `qcfData` ; Tanzil ne peut donc pas être affirmé comme source démontrée de cette copie. |
| Fiches de sourates, lecture verticale, recherche, favoris, partage, références | paquet Dart `quran` 1.3.3, `lib/quran_text.dart` et fonctions `getVerse`/`getSurahName` | Dépôt immédiat : [aqeelshamz/quran](https://github.com/aqeelshamz/quran). La documentation de l'application attribue le texte arabe au [projet Tanzil](https://tanzil.net/docs/tanzil_project). Tanzil décrit son texte comme un texte Unicode standard vérifié ; cette attribution est celle du projet, tandis que le fichier effectivement lu est celui du paquet `quran`. |
| Quiz (`recits`, `epreuve`, `devine`, mémorisation) | référence `sourate:verset`, puis `quran.getVerse` ; ces packs ne republient pas l'arabe des versets | Même chaîne que ci-dessus : app → `quran` 1.3.3 → dépôt GitHub `aqeelshamz/quran` ; attribution Tanzil dans la documentation de l'app. |
| Rappels et invocations | texte arabe écrit dans les packs `rappels` (champ `ar`) et `invocations` (champs `ar_verset` et `ar_invocation`) | Quran.ai, édition Uthmani Hafs, d'après les consignes et les rapports de `docs/quiz/rappels/`. |

Le code confirme cette séparation dans `lib/core/quiz/verse_text_service.dart` :
l'arabe du quiz vient de `quran.getVerse`. Le Mushaf, lui, exploite les
`QuranPage` et `qcfData` fournis par `qcf_quran_plus`.

L'arabe des cartes de rappels n'emploie pas les mêmes signes que le paquet
`quran` (soukoun, lettre muette, tanwin suivi d'un petit mîm). À l'affichage,
`lib/core/helpers/hafs_text.dart` les convertit vers ceux de la police `Hafs`.
Le texte enregistré et le texte publié ne sont pas modifiés.

## Traductions

### Lecteur, recherche et écrans généraux

Le paquet `quran` 1.3.3 embarque les traductions sélectionnables par
`lib/presentation/cubits/quran_settings_cubit.dart` : français Muhammad
Hamidullah (valeur par défaut), anglais Saheeh International, anglais Clear
Quran, turc Saheeh, malayalam Abdul Hameed, dari Hussein, portugais, italien
Piccardo, néerlandais Siregar, russe Kuliev, bengali, chinois, espagnol, ourdou
et indonésien. Elles sont toutes lues depuis les fichiers `lib/translations/*`
du paquet `quran`; leurs auteurs/éditions sont ceux indiqués par les noms de
fichiers et par le README du paquet. La recherche appelle également
`quran.searchWordsInTranslation`.

Pour le français, le fichier immédiat est `lib/translations/fr_hamidullah.dart`,
exposé comme `Translation.frHamidullah`.

La source immédiate est donc le paquet `quran`, dépôt
[aqeelshamz/quran](https://github.com/aqeelshamz/quran), avec Muhammad Hamidullah
indiqué comme traducteur par le paquet. Le fichier local est une édition
particulière de Hamidullah, différente de celle de Quran.ai.

### Quiz

Les packs du quiz sont téléchargés depuis le dépôt public
[`saliouseck2009/wolof_quran_content`](https://github.com/saliouseck2009/wolof_quran_content),
à l'adresse `raw.githubusercontent.com/.../main/`. Le script
`docs/quiz/tools/build_content.py` construit `textes_fr`, dans les packs
`recits` et `epreuve`, à partir de `docs/quiz/textes/hamidullah-fr-app.json`.

Ce fichier est la copie, lettre pour lettre, de la traduction Hamidullah du
paquet `quran`, faite par `docs/quiz/tools/traduction_app.py`. Le test
`test/data/quiz/sourced_texts_test.dart` vérifie que ses 6 236 versets sont
égaux à ceux du paquet.

En anglais, le quiz lit Saheeh International directement dans le paquet `quran`
(`lib/data/datasources/quiz/english_verses.dart`).

### Rappels et invocations

Les cartes sont publiées dans les packs `rappels` et `invocations`, issus de
`docs/quiz/rappels/rappels_v2.json` et `docs/quiz/rappels/duaas_v2.json`.

- Français : les champs `fr` et `fr_verset` sont copiés de la même traduction
  par `traduction_app.py`. `fr_invocation` est la partie du verset dite comme
  invocation : une personne choisit où elle commence et où elle finit, et le
  test vérifie que ses mots sont exactement dans le verset.
- Anglais : Saheeh International, lu dans le paquet `quran`. Quand une
  invocation n'est qu'une partie du verset, cette partie est écrite dans
  `docs/quiz/rappels/traductions/invocations_en.json` et le même test vérifie
  qu'elle est dans le verset.
- Titres et contextes : contenu éditorial du projet, pas des textes sacrés.

### Ancien choix, abandonné le 31 décembre 2026

Jusqu'à cette date, le français du quiz, des rappels et des invocations venait
de l'édition Quran.ai de Hamidullah (`hamidullah-fr-quranai.json`, fichier
supprimé). Cette copie avait 279 fautes de frappe dans 258 versets, et un même
verset pouvait se lire autrement dans la fiche de la sourate et dans le quiz.
Les deux éditions restent différentes : sur 5 811 versets comparés, 687 sont
identiques, 2 000 ne diffèrent que par la typographie, 1 634 par la ponctuation
ou les majuscules et 1 490 par des mots. Détails et fautes connues de l'édition
actuelle, signalées mais jamais corrigées :
[`comparaison-textes-package-quran.md`](quiz/verification/comparaison-textes-package-quran.md).

## Commentaires religieux et tafsir

- Le tafsir en wolof n'est pas un texte coranique : il s'agit de l'audio de
  l'Imam Assane Sarr, identifié dans `README.md` comme enregistré à la mosquée
  Saad Ibn Abī Waqqas, unité 21, Dakar. Les archives sont téléchargées depuis
  `https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/<archive>/`.
- Les explications des récits et des rappels sont du contenu éditorial des
  packs. La documentation de revue mentionne Quran.ai et les tafsirs d'Ibn
  Kathir, Al-Jalalayn et At-Tabari pour la vérification du sens. Ce sont des
  sources d'explication, pas la source du texte arabe affiché.
- Aucun texte de hadith autonome n'a été identifié dans les packs recensés.
  Les invocations listées sont présentées comme des invocations du Coran et sont
  reliées à des références de versets.

## Récitations arabes (audio)

La récitation n'est pas du texte écrit, mais elle fait partie du contenu sacré
joué par l'application :

- quiz : Mahmoud Khalil Al-Husary, 64 kbps, chez Quran Foundation, adresse par
  défaut de chaque verset
  `https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/SSSAAA.mp3` ;
  le code se trouve dans `lib/data/datasources/quiz/quiz_recitations.dart` ;
- lecteur général : les voix autres qu'Imam Sarr sont décrites par un catalogue
  reçu de Quran Foundation, avec les adresses et versions contrôlées par
  l'application ;
- ancien crédit encore présent dans `README.md` : Abdallah Basfar / EveryAyah
  / Islamic Network. Il est historique : `docs/quiz/README.md` précise que ce
  choix a été abandonné le 28 décembre et que le code actuel utilise Husary.

## Fichiers et points d'entrée vérifiés

- `pubspec.yaml` et `pubspec.lock` : versions des paquets `quran` et
  `qcf_quran_plus` ;
- `lib/presentation/cubits/search_cubit.dart` : recherche dans la traduction du
  paquet `quran`, puis affichage arabe via `quran.getVerse` ;
- `lib/core/quiz/verse_text_service.dart` : arabe du quiz via `quran`, français
  via `textes_fr` ;
- `lib/data/repositories/reminder_repository_impl.dart` : arabe et français des
  cartes, lus dans les packs `rappels` et `invocations` ;
- `lib/core/helpers/hafs_text.dart` : signes arabes des cartes à l'affichage ;
- `lib/core/mushaf/mushaf_page_renderer.dart` et
  `lib/core/mushaf/quran_page_data.dart` : rendu et repérage des pages QCF ;
- `docs/quiz/tools/build_content.py` et `docs/quiz/tools/traduction_app.py` :
  chaîne de publication des packs et copie de la traduction ;
- `test/data/quiz/sourced_texts_test.dart` : contrôle des textes copiés ;
- `README.md` : crédits Tanzil, Hamidullah, Imam Sarr et ancien crédit Basfar.

## Bilan de fiabilité

- **Traçabilité forte** : fichiers locaux lus, versions de paquets, dépôt de
  contenu du quiz, URLs audio et traduction française, contrôlée lettre pour
  lettre par un test.
- **Traçabilité indirecte** : Tanzil est une attribution du projet pour le
  paquet `quran`, pas une preuve que le paquet QCF a repris exactement le même
  fichier. L'arabe des cartes est attribué à Quran.ai par les documents de
  production. `test/core/hafs_text_test.dart` compare les signes de chaque carte
  à ceux du paquet `quran`, pas à Quran.ai directement.
- **Point à compléter si l'on veut une certification exhaustive** : obtenir du
  mainteneur de `qcf_quran_plus` la source exacte et la version des données
  `quran_data.dart`/QCF, puis comparer ses 6 236 versets à la copie `quran` et
  aux textes Quran.ai.
