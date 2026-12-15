# Index des versets pour le mode mémorisation

**6 236 versets dans l’ordre du Mushaf, répartis en 114 sourates.**

## Découpage et calcul

- Les positions viennent de Quran.ai, outil fetch_quran_metadata, pour le Mushaf de Médine en lecture Hafs. Les plages officielles donnent les 30 juz, 60 hizb et 604 pages. Pour les 240 rub‘, le numéro rub_el_hizb est lu aux bornes des pages, puis vérifié verset par verset aux frontières intérieures.
- Le corpus arabe intégral provient de fetch_quran, édition ar-uthmani-hafs. Le nombre de mots suit les espaces du texte, en ignorant les marques isolées de pause et le signe ۞. Les lettres isolées sont signalées quand elles occupent tout le verset, comme en 36:1. Les ouvertures mixtes comme 50:1 ne sont pas signalées.
- Deux textes sont identiques si leurs mots arabes sont les mêmes dans le même ordre après retrait des voyelles et signes de récitation. Pour identifier les passages similaires, les répétitions d’un mot sont comptées et le nombre de mots communs est divisé par la longueur du plus long des deux versets. Le seuil de 80 % s’applique ainsi dans les deux sens.
- Les liens similaires concernent deux sourates distinctes et deux versets d’au moins quatre mots. Les versets identiques de moins de quatre mots peuvent donc être signalés comme identiques sans entrer dans les listes de rapprochement.
- Le plafond de cinq liens est appliqué aux deux extrémités à la fois. Les textes identiques ont priorité, puis la meilleure proportion de mots communs, le plus grand nombre de mots communs, et enfin l’ordre du Mushaf en cas d’égalité.

## Résultats

- **170** versets identiques à un verset d’une autre sourate.
- **234** versets avec au moins un similaire, pour **151** liens réciproques.
- **20** versets composés uniquement de lettres isolées.
- **6** rapprochements écartés par le plafond de cinq, concernant **7** versets.

## Les 20 plus grands groupes

Les groupes sont les composantes reliées par les rapprochements admissibles, avant application du plafond. Deux versets d’un même groupe peuvent être reliés par un intermédiaire. Le refrain d’Ar-Rahman se répète au sein de la sourate et ne forme donc pas un groupe de rapprochements entre sourates à lui seul.

| Rang | Taille | Versets |
|---:|---:|---|
| 1 | 7 | 10:48, 21:38, 27:71, 32:28, 34:29, 36:48, 67:25 |
| 2 | 5 | 10:1, 12:1, 26:2, 28:2, 31:2 |
| 3 | 5 | 15:45, 51:15, 52:17, 54:54, 77:41 |
| 4 | 4 | 37:27, 37:50, 52:25, 68:30 |
| 5 | 4 | 37:80, 37:121, 37:131, 77:44 |
| 6 | 4 | 39:1, 40:2, 45:2, 46:2 |
| 7 | 3 | 3:51, 19:36, 43:64 |
| 8 | 3 | 3:182, 8:51, 22:10 |
| 9 | 3 | 7:78, 7:91, 29:37 |
| 10 | 3 | 10:63, 27:53, 41:18 |
| 11 | 3 | 16:34, 39:48, 45:33 |
| 12 | 3 | 20:24, 20:43, 79:17 |
| 13 | 3 | 38:87, 68:52, 81:27 |
| 14 | 3 | 41:8, 84:25, 95:6 |
| 15 | 3 | 56:74, 56:96, 69:52 |
| 16 | 3 | 69:34, 89:18, 107:3 |
| 17 | 2 | 2:5, 31:5 |
| 18 | 2 | 2:49, 7:141 |
| 19 | 2 | 2:107, 9:116 |
| 20 | 2 | 2:147, 3:60 |

## Contrôles

| Contrôle | Résultat |
|---|---|
| Nombre de versets et de sourates | 6 236 références uniques et 114 décomptes conformes à Quran.ai |
| Bornes et ordre | Juz 1–30, hizb 1–60, rub‘ 1–240 et pages 1–604, sans recul ni saut |
| Début de chaque juz | 30 débuts conformes aux métadonnées, dont 78:1 pour le juz 30 |
| Couverture par les plages | Chaque position est vérifiée aux bornes des pages, des juz et des hizb |
| Correspondance des divisions | Chaque hizb contient quatre rub‘ et chaque juz contient deux hizb |
| Liens similaires | Références existantes, symétrie vérifiée, cinq liens au plus, chaque paire franchit le seuil |
