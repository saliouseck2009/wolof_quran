# Provenance des textes sacrés utilisés par l'application

État de l'audit du dépôt. La provenance est distinguée entre la source immédiate
(fichier ou paquet lu par l'application) et la source amont déclarée par ce
paquet ou par la documentation du projet.

## Résumé

L'application utilise deux copies arabes du Coran :

1. le Mushaf visuel est rendu à partir des données QCF embarquées dans
   `qcf_quran_plus` ;
2. les autres écrans utilisent le paquet `quran` (texte arabe Unicode et
   traductions intégrées).

Ces deux chemins ne doivent donc pas être décrits comme une source unique sans
une comparaison dédiée.

## Textes arabes du Coran

| Surface | Source immédiate | Provenance amont connue |
| --- | --- | --- |
| Mushaf (604 pages, tajwid, rendu page par page) | `qcf_quran_plus` 0.0.8, notamment `lib/src/data/quran_data.dart` (`qcfData`, `aya_text`, métadonnées) et ses polices QCF | Le paquet est publié par [Hussein12347/qcf_quran_plus](https://github.com/hussein12347/qcf_quran_plus) et se présente comme fondé sur la police QCF/Hafs « official ». Le paquet inspecté ne donne pas de fichier amont précis pour les chaînes `qcfData` ; Tanzil ne peut donc pas être affirmé comme source démontrée de cette copie. |
| Fiches de sourates, lecture verticale, recherche, favoris, partage, références | paquet Dart `quran` 1.3.3, `lib/quran_text.dart` et fonctions `getVerse`/`getSurahName` | Dépôt immédiat : [aqeelshamz/quran](https://github.com/aqeelshamz/quran). La documentation de l'application attribue le texte arabe au [projet Tanzil](https://tanzil.net/docs/tanzil_project). Tanzil décrit son texte comme un texte Unicode standard vérifié ; cette attribution est celle du projet, tandis que le fichier effectivement lu est celui du paquet `quran`. |
| Quiz (`recits`, `epreuve`, `devine`, mémorisation), rappels et invocations | référence `sourate:verset`, puis `quran.getVerse`; les packs distants ne republient pas l'arabe | Même chaîne que ci-dessus : app → `quran` 1.3.3 → dépôt GitHub `aqeelshamz/quran`; attribution Tanzil dans la documentation de l'app. |

Le code confirme cette séparation dans `lib/core/quiz/verse_text_service.dart` :
l'arabe du quiz vient de `quran.getVerse`. Le Mushaf, lui, exploite les
`QuranPage` et `qcfData` fournis par `qcf_quran_plus`.

## Traductions françaises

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
particulière de Hamidullah.

### Quiz

Les packs du quiz sont téléchargés depuis le dépôt public
[`saliouseck2009/wolof_quran_content`](https://github.com/saliouseck2009/wolof_quran_content),
à l'adresse `raw.githubusercontent.com/.../main/`. Le script
`docs/quiz/tools/build_content.py` construit `textes_fr` à partir de
`docs/quiz/textes/hamidullah-fr-quranai.json`.

Cette copie est explicitement la traduction Hamidullah de l'édition Quran.ai.
Elle est utilisée par les packs `recits` et `epreuve`, jamais la traduction
française embarquée dans `quran`. Le document de comparaison
[`comparaison-textes-package-quran.md`](verification/comparaison-textes-package-quran.md)
montre que les deux éditions ne sont pas interchangeables : sur 5 811 versets,
687 sont identiques, 2 000 ne diffèrent que typographiquement, 1 634 par
ponctuation/majuscules et 1 490 comportent des différences de mots.

Conséquence : un même verset peut avoir une formulation française différente
entre la fiche sourate et le quiz.

### Rappels et invocations

Les cartes sont publiées dans les packs `rappels` et `invocations`, issus de
`docs/quiz/rappels/rappels_v2.json` et `docs/quiz/rappels/duaas_v2.json`. Quand
une carte contient un verset, l'arabe est récupéré par référence dans `quran` ;
les champs français sont ceux écrits dans les fichiers de contenu et assemblés
par le script de publication. La documentation du projet indique Hamidullah /
Quran.ai comme référence de sens pour les textes coraniques du quiz.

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

- quiz : Mahmoud Khalil Al-Husary, 64 kbps, URL par verset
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
- `lib/core/mushaf/mushaf_page_renderer.dart` et
  `lib/core/mushaf/quran_page_data.dart` : rendu et repérage des pages QCF ;
- `docs/quiz/README.md` et `docs/quiz/tools/build_content.py` : chaîne de
  publication des packs ;
- `README.md` : crédits Tanzil, Hamidullah, Imam Sarr et ancien crédit Basfar.

## Bilan de fiabilité

- **Traçabilité forte** : fichiers locaux lus, versions de paquets, dépôt de
  contenu du quiz, URLs audio et distinction des deux éditions Hamidullah.
- **Traçabilité indirecte** : Tanzil est une attribution du projet pour le
  paquet `quran`, pas une preuve que le paquet QCF a repris exactement le même
  fichier.
- **Point à compléter si l'on veut une certification exhaustive** : obtenir du
  mainteneur de `qcf_quran_plus` la source exacte et la version des données
  `quran_data.dart`/QCF, puis comparer ses 6 236 versets à la copie `quran` et
  aux textes Quran.ai.
