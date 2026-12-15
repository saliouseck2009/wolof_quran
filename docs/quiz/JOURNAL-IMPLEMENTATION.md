# Journal d'implémentation du quiz

Tenu par Claude Code, relu par Saliou. Une mise à jour à chaque tâche terminée et à chaque point d'arrêt. Le brief de départ est `BRIEF-CLAUDE-CODE.md`.

## Hébergement du contenu

- Repo public : https://github.com/saliouseck2009/wolof_quran_content
- URL de base (dossier qui contient `manifest.json`) : `https://raw.githubusercontent.com/saliouseck2009/wolof_quran_content/main/`
- Version en ligne : `20261215-291898ac` (mise en ligne le 15/12, les 10 packs vérifiés par SHA-256 via les liens raw)
- Mise à jour : `build_content.py`, puis copier dans ce repo les nouveaux packs et `manifest.json` (un seul commit suffit : les nouveaux packs ont un nouveau nom) ; ne jamais supprimer les anciens packs. GitHub met les fichiers raw en cache 5 minutes.

## État des tâches

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| P0-1 | Branche `feat/quiz`, contenu suivi, dossiers, `CLAUDE.md` | Fait (15/12) | 76745c5 | Build : `OK version 20261215-291898ac`, identique au manifeste en ligne. Dossiers `quiz/` créés avec leur premier fichier (P0-2), pas de `.gitkeep` |
| P0-2 | Source de contenu (HTTP / fichiers), installation des packs | À faire | | |
| P0-3 | Poppins 500 et 600, couleurs du quiz | À faire | | |
| P0-4 | Horloge injectable, tests de dates | À faire | | |
| P0-5 | Comparaison des textes du Coran | Fait (15/12) | | Arabe du package, français des packs |
| P0-6 | Vérifier `quran.dart` du cache pub | À faire | | |
| T1 | Packs en mémoire | À faire | | |
| T2 | Texte d'un verset | À faire | | |
| T3 | Base v5 | À faire | | À valider avant de coder |
| T4 | Contrat de progression | À faire | | À valider avant de coder |
| T5 | Kit d'interface | À faire | | |
| T6 | Moteur de question | À faire | | |
| T7 | Récit de Musa | À faire | | |
| T8 | Révision | À faire | | |
| T9 | Bilan et réestimation | À faire | | |

## Décisions à valider

Décisions prises seul faute de règle, ou écarts avec les maquettes. Saliou répond ici ou dans la conversation.

- (15/12, brief) Nouvelle tentative après une erreur : en révision seulement ; en manche, la liste reste fixe et l'erreur part en révision le lendemain.
- (15/12, brief) FunRev : lignes neutres, sans texte de question ni nom du prophète (la maquette de la ligne 7 les montre et donne la réponse de FunRevQ). Maquette à mettre à jour.
- (15/12, brief) Ordre des récits et noms arabes ajoutés dans `config/recits.json` (pack `recits`, clé `recits`) : ordre proposé, à confirmer.

## Clés de textes ajoutées à `textes-quiz.json`

À relire par Saliou (style).

| Clé | Texte | Écran |
| --- | --- | --- |

## Manques de contenu constatés

| Date | Manque | Contournement |
| --- | --- | --- |
| 15/12 | Pas de phrase de bilan par manche (FunBilan montre une phrase propre à la manche) | Phrase générique du pack |
| 15/12 | Pas de liste de noms de sourates translittérés (« Al-Qasas » dans les maquettes, « Al Qasas » dans le package `quran`) | Noms du package, comme le reste de l'app |

## Points d'arrêt

(Résumé à chaque point d'arrêt : fait, reste, décisions, questions.)
