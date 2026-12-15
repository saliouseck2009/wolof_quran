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
| P0-2 | Source de contenu (HTTP / fichiers), installation des packs | Fait (15/12) | 2ce15f1, 97ac039 | `QuizContentSource` (HTTP, fichiers), `QuizContentInstaller`, `QuizContentStore` (`<support>/quiz_content/<version>/<id>.json`, `current.json` en dernier), page prototype `/quiz-prototype`. 17 tests de contenu + 4 tests de la page |
| P0-3 | Poppins 500 et 600, couleurs du quiz | Fait (15/12) | 5b96837 | Poppins Medium, SemiBold et ExtraBold (google/fonts, OFL dans `fonts/Poppins-OFL.txt`). `QuizColors` (`lib/core/quiz/quiz_colors.dart`), 34 couleurs relevées dans les 13 écrans du prototype |
| P0-4 | Horloge injectable, tests de dates | Fait (15/12) | d49723b | `QuizClock` (`lib/core/quiz/quiz_clock.dart`) sur `package:clock` : `now()`, `nowUtc()`, `today()` en `LocalDate`, jours de debug. 9 tests, verts avec `TZ=` Kiritimati (+14), Pago Pago (−11), New York (heure d'été), Dakar, Lord Howe (décalage de 30 min) |
| P0-5 | Comparaison des textes du Coran | Fait (15/12) | | Arabe du package, français des packs |
| P0-6 | Vérifier `quran.dart` du cache pub | Fait (15/12) | (ce commit) | **Aucune différence.** Archive officielle `quran-1.3.3.tar.gz` (SHA-256 `17e250bf…cced77`, identique à `archive_sha256` de pub.dev et à `pubspec.lock`) : `diff -r` avec `~/.pub-cache/hosted/pub.dev/quran-1.3.3/` ne trouve rien. La date du 30/04 sur `lib/quran.dart` n'est qu'une date de fichier ; le contenu est celui publié. Cache non modifié |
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

- (15/12, P0-2) La page « Quiz (prototype) », la route `/quiz-prototype` et la tuile d'accueil (visible seulement avec `QUIZ_PROTOTYPE=true`) arrivent dès la phase 0 : la fin de phase 0 en a besoin. La tuile du brief (phase 1) est donc déjà là.
- (15/12, P0-2) Les libellés de la page prototype sont des textes de debug en anglais écrits en dur (ce n'est pas un écran de maquette, et elle doit pouvoir afficher une erreur quand le pack `textes` n'est pas encore installé). Les écrans du quiz liront le pack.
- (15/12, P0-2) Une version déjà installée n'est pas retéléchargée : seul `manifest.json` est relu. Après une installation réussie, les dossiers des autres versions sont supprimés (une partie en cours lit son instantané, pas les packs).
- (15/12, P0-2) Un `schema` de manifeste différent de 1 est refusé (l'installé reste). `app_version_min` est lu mais pas encore appliqué (V1).
- (15/12, P0-3) Ajout de Poppins **ExtraBold (800)** en plus de 500 et 600 : les maquettes l'utilisent (24 fois dans les 13 écrans du prototype, 212 fois en tout : « Bravo ! », « Presque ! », chiffres du bilan). Le brief ne citait que 400 à 700.
- (15/12, P0-3) Les nouveaux poids sont en version 4.004 (google/fonts actuel) ; Regular et Bold déjà embarqués sont en 3.010. Même dessin ; à surveiller si un écart de chasse se voit.
- (15/12, P0-3) `QuizColors` n'est pas enregistré dans les thèmes de l'app : `QuizColors.of(context)` renvoie la palette claire si l'extension manque. Aucun changement dans `theme.dart`, et le quiz garde ses couleurs claires en thème sombre (prototype en clair seulement).
- (15/12, P0-3) Bordure des réponses : `#DDE3E1` (35 usages dans les écrans du prototype). `#E3E7E6` cité par le brief n'apparaît que dans FunColl et FunCollVide ; `#E6E2D6` seulement dans FunRevVide (ombre des cartes crème, gardée sous le nom `warmShadow`).
- (15/12, P0-4) Le changement de fuseau ne peut pas se simuler dans un test Dart déjà lancé (le fuseau est lu au démarrage). Les tests de dates passent quel que soit le fuseau, et ont été lancés sous 6 valeurs de `TZ` : `TZ=Pacific/Kiritimati fvm flutter test test/core/quiz/quiz_clock_test.dart`. La règle qui protège d'un changement de fuseau : le jour d'une réponse est enregistré en `YYYY-MM-DD` au moment de la réponse, jamais recalculé depuis l'instant UTC.
- (15/12, P0-4) « Avancer d'un jour » décale de jours calendaires (même heure murale), pas de 24 h, pour ne jamais sauter ni répéter un jour au passage à l'heure d'été. Le décalage est ignoré en release et n'est pas sauvegardé (perdu au redémarrage) ; on pourra le garder dans les préférences en T8 si le test à la main le demande.
- (15/12, P0-4) `LocalDate.today()` (objectifs de lecture) reste sur `DateTime.now()` : hors périmètre. Le quiz n'utilise que `QuizClock.today()`.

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
