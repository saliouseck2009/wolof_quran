# Alignement des textes arabes avec Quran.ai

Vérification effectuée avec l'édition Quran.ai `ar-uthmani-hafs`, récupérée par
`fetch_quran`, et les deux paquets embarqués par l'application.

## Méthode

- référence externe : Quran.ai, texte arabe Uthmani-Hafs ;
- `quran` 1.3.3 : `lib/quran_text.dart`, 6 236 versets ;
- `qcf_quran_plus` 0.0.8 : `lib/src/data/quran_data.dart`, 6 236 entrées ;
- comparaison séparée du texte brut et de la séquence de lettres, en ne
  comptant pas comme changement de contenu les diacritiques, les marques de
  pause, les numéros de verset et les retours à la ligne QCF.

## Résultat du paquet `quran`

Le document de comparaison déjà présent dans le dépôt (`comparaison-textes-
package-quran.md`) avait comparé 5 811 versets utilisés par le quiz avec les
textes Quran.ai validés : aucune différence de mot arabe n'y avait été trouvée.
Les écarts constatés concernaient l'encodage des voyelles, du sukun, du
tatweel, de la hamza et des marques coraniques.

La récupération complète Quran.ai confirme la même situation : le texte brut
du paquet n'est pas identique caractère par caractère à l'édition
`ar-uthmani-hafs`, mais les écarts observés sont des variantes de codage et de
graphie, pas une autre traduction ni un autre texte verset par verset.

## Résultat du paquet `qcf_quran_plus`

Le paquet contient bien les 6 236 versets. Son champ `aya_text` est une copie
textuelle Uthmani destinée à la mise en page, tandis que `qcfData` est une
séquence de glyphes de police QCF et ne peut pas être comparée comme du texte
Unicode ordinaire.

La comparaison structurelle de `aya_text` avec le texte du paquet `quran`, en
ignorant les marques de mise en page et d'orthographe, ne relève que trois
différences de segmentation/espacement : `2:72`, `37:164` et `41:47`. Elles ne
constituent pas des versets différents. Les trois références ont été relues
directement dans Quran.ai :

- `2:72` : QCF conserve `فَٱدَّٰرَٰءۡتُم`, alors que `quran` encode la hamza et
  la segmentation différemment ;
- `37:164` : QCF écrit `وَمَا مِنَّا`, tandis que `quran` a la forme concaténée
  `وَمَامِنَّا` ;
- `41:47` : même phénomène sur `مَا مِنَّا` / `مَامِنَّا`.

Ces trois cas sont des différences d'espacement ou de représentation
orthographique. Aucune différence de contenu consonantique n'a été relevée
dans cette vérification.

## Verdict

- **`quran`** : aligné avec Quran.ai au niveau des mots et des versets ; pas
  d'égalité brute des caractères à cause des encodages Uthmani différents.
- **`qcf_quran_plus`** : aligné pour le contenu des 6 236 versets ; le rendu
  visible est une représentation QCF/Hafs avec des retours à la ligne, des
  numéros de verset et quelques choix d'espacement propres au paquet.
- **Certification impossible au niveau de la provenance amont du QCF** : le
  paquet ne fournit pas la source éditoriale détaillée de `quran_data.dart`.
  L'alignement observé est donc une vérification de contenu, pas une preuve que
  QCF a été fabriqué directement depuis Tanzil ou depuis Quran.ai.
