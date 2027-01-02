# Journal d'implémentation du quiz

Tenu par Claude Code, relu par Saliou. Une mise à jour à chaque tâche terminée et à chaque point d'arrêt. Le brief de départ (phases 0 et 1) est `BRIEF-CLAUDE-CODE.md` ; la phase 2 suit `BRIEF-PHASE-2.md`, la phase 3 `BRIEF-PHASE-3.md`. Ce que Saliou doit faire lui-même est listé dans `A-FAIRE-SALIOU.md`.

## Hébergement du contenu

- Repo public : https://github.com/saliouseck2009/wolof_quran_content
- URL de base (dossier qui contient `manifest.json`) : `https://raw.githubusercontent.com/saliouseck2009/wolof_quran_content/main/`
- Version en ligne : `20270102-3bc1246c` (mise en ligne le 02/01/2027 à la demande de Saliou : seul `regles` change, **quiz ouvert en anglais** ; commit du pack `0d1f33c` puis du manifeste `1b894fc` ; les 10 packs vérifiés par SHA-256 via les liens raw). Avant elle : `20270102-def46f66` (mise en ligne le 02/01/2027 à la demande de Saliou : `regles`, `rappels` et `invocations` changés, **rappels ouverts en anglais et en arabe**, textes relus, `verification/relecture-rappels-en-ar.md` ; commit des packs `bc2837a` puis du manifeste `0f21b5e` ; les 10 packs vérifiés par SHA-256 via les liens raw). Avant elle : `20270102-e4d9574e` (mise en ligne le 02/01/2027 à la demande de Saliou : seul `regles` change, **`rappels` et `invocations` ouverts en français** ; commit du pack `e516dcc` puis du manifeste `13c4b76` ; les 10 packs vérifiés par SHA-256 via les liens raw, et la vraie version 22 essayée sur émulateur avec ce contenu : rappel du jour, fil, liste et écoute d'une invocation). Pour refermer : remettre `active` à `false`, reconstruire, publier. Avant elle : `20270102-ba8df82d` (mise en ligne le 02/01/2027 à la demande de Saliou : `textes`, `recits`, `sourates` et `devine` changés, seconde relecture de l'anglais et 8 textes français ; commit des packs `bebd383` puis du manifeste `7bce85d` ; les 10 packs vérifiés par SHA-256 via les liens raw). Avant elle : `20261231-08296fcb` (31/12 au soir, `rappels` et `invocations` relus). Plus tôt : `20261231-9f90e910` (mise en ligne le 31/12 à la demande de Saliou : seul `sourates` change, 4 sens de noms corrigés et 3 noms retirés, voir `verification/relecture-noms-sourates.md` ; commit du pack `0c4b68f` puis du manifeste `4a8f52b` ; les 10 packs vérifiés par SHA-256 via les liens raw). Version précédente : `20261231-100f3898` (mise en ligne le 31/12 à la demande de Saliou : `recits`, `epreuve`, `rappels` et `invocations` changés, français = traduction de la lecture du Coran (package `quran`), et les 27 décisions sur les rappels ; commit des packs `6b48258` puis du manifeste `cf19cc1` ; les 10 packs vérifiés par SHA-256 via les liens raw, `textes_fr` égal à la source ; `rappels` et `invocations` restent fermés dans l'app). Version précédente : `20261230-2a0aad49` (mise en ligne le 30/12 à la demande de Saliou : `recits` et `invocations` changés, texte exact de la source remis dans 22 extraits d'invocations en anglais (Saheeh) et dans la citation de 7:12 de `adam-AD04-v2` (question retirée) ; commit des packs `5ace9d8` puis du manifeste `b584a8f` ; les 10 packs vérifiés par SHA-256 via les liens raw ; contrôle : `test/data/quiz/sourced_texts_test.dart`). Version précédente : `20261230-738b3bd9` (mise en ligne le 30/12, seul `regles` change : vagues 1 à 3 et tous les jeux ouverts, à la demande de Saliou ; `rappels`, `invocations` et l'ancienne `epreuve` restent fermés). Version précédente : `20261230-086ab6f5` (mise en ligne le 30/12 par Claude Code à la demande de Saliou : huit packs changés, tous sauf `memorisation` et `rappels`, commit des packs `9b30ecb` puis du manifeste `05d3f5c` ; vague 3 active avec `maitrise` et `ma_priere`, les autres jeux des vagues 2 et 3 restent fermés). Version précédente : `20261222-1de59332` (mise en ligne le 22/12 par Claude Code à la demande de Saliou : packs `textes`, `regles`, `rappels` et `invocations` changés, commit des packs `fe38003` puis du manifeste `a1bb60d` ; les 10 packs vérifiés par SHA-256 via les liens raw). Versions précédentes : `20261217-e99c68fa` (17/12), `20261215-b5f96e4e` (16/12), `20261215-291898ac` (15/12), leurs packs restent en ligne
- Mise à jour : `build_content.py`, puis copier dans ce repo les nouveaux packs et `manifest.json` (un seul commit suffit : les nouveaux packs ont un nouveau nom) ; ne jamais supprimer les anciens packs. GitHub met les fichiers raw en cache 5 minutes.

## État des tâches

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| P0-1 | Branche `feat/quiz`, contenu suivi, dossiers, `CLAUDE.md` | Fait (15/12) | 76745c5 | Build : `OK version 20261215-291898ac`, identique au manifeste en ligne. Dossiers `quiz/` créés avec leur premier fichier (P0-2), pas de `.gitkeep` |
| P0-2 | Source de contenu (HTTP / fichiers), installation des packs | Fait (15/12) | 2ce15f1, 97ac039 | `QuizContentSource` (HTTP, fichiers), `QuizContentInstaller`, `QuizContentStore` (`<support>/quiz_content/<version>/<id>.json`, `current.json` en dernier), page prototype `/quiz-prototype`. 17 tests de contenu + 4 tests de la page |
| P0-3 | Poppins 500 et 600, couleurs du quiz | Fait (15/12) | 5b96837 | Poppins Medium, SemiBold et ExtraBold (google/fonts, OFL dans `fonts/Poppins-OFL.txt`). `QuizColors` (`lib/core/quiz/quiz_colors.dart`), 34 couleurs relevées dans les 13 écrans du prototype |
| P0-4 | Horloge injectable, tests de dates | Fait (15/12) | d49723b | `QuizClock` (`lib/core/quiz/quiz_clock.dart`) sur `package:clock` : `now()`, `nowUtc()`, `today()` en `LocalDate`, jours de debug. 9 tests, verts avec `TZ=` Kiritimati (+14), Pago Pago (−11), New York (heure d'été), Dakar, Lord Howe (décalage de 30 min) |
| P0-5 | Comparaison des textes du Coran | Fait (15/12) | | Arabe du package, français des packs |
| P0-6 | Vérifier `quran.dart` du cache pub | Fait (15/12) | fb06fc7 | **Aucune différence.** Archive officielle `quran-1.3.3.tar.gz` (SHA-256 `17e250bf…cced77`, identique à `archive_sha256` de pub.dev et à `pubspec.lock`) : `diff -r` avec `~/.pub-cache/hosted/pub.dev/quran-1.3.3/` ne trouve rien. La date du 30/04 sur `lib/quran.dart` n'est qu'une date de fichier ; le contenu est celui publié. Cache non modifié |
| T1 | Packs en mémoire | Fait (15/12) | 760b5a2 | `RecitsRepository` (`RecitsCatalog` : récits, manches, questions utilisables, `roundQuestions`, `variantsOf`, `frenchVerse`), `QuizRulesRepository` (valeurs par défaut identiques au pack), `QuizTextsRepository` + `formatQuizText`. Lecture paresseuse, gardée en mémoire jusqu'à une nouvelle version. 16 tests sur le vrai `dist/` (18 / 33 / 280 → 275, retraits, 184 bonnes réponses en premier) |
| T2 | Texte d'un verset | Fait (15/12) | 672d4f6 | `VerseTextService` (`lib/core/quiz/`) : `arabic` (package `quran`), `french` (`textes_fr` du pack, `null` et journalisé s'il manque), `reference` (« Al Qasas · 28:9 », « Al Qasas · 28:7-9 »), `verses` pour une plage. 3 tests |
| T3 | Base v5 | Fait (16/12), validé | 5fd50ed | Schéma de `docs/quiz/PROPOSITION-T3-T4.md`, tables dans `lib/data/datasources/quiz/quiz_schema.dart`, `DatabaseHelper` v5 (`if (oldVersion < 5)`) + `openForTesting`. Schéma v4 figé dans `test/support/quiz/schema_v4.sql`. 5 tests sqflite_common_ffi (création v5, migration v4 avec objectifs conservés, unicités) |
| T4 | Contrat de progression | Fait (16/12), validé | ce50d66 | `lib/domain/entities/quiz/progress/` : `KnowledgeKey`, `AnswerOutcome` + `HelpUsage`, `ProgressRules` (figées en JSON), `ReviewCard`, `ReviewScheduler`, `RoundRules` (étoiles, meilleure note, déblocage, série, place de la nouvelle tentative, mélange), `RevisionVariant`. 30 tests, dont l'acceptation lundi → mardi → vendredi et les 140 faits du contenu (135 en v2, 5 en v1) |
| T5 | Kit d'interface | Fait (16/12) | 79d88a8 | `lib/presentation/widgets/quiz/` : `QuizAnswerButton` (5 états), `QuizResultPanel`, `QuizProgressSegments`, `QuizPill` / `QuizStreakPill`, `QuizStoryCard` (vert ou révision brun), `showQuizSheet`, `QuizPrimaryButton` / `QuizHintButton` / `QuizTextButton`, `Hudhud` en `CustomPainter` (pas de `flutter_svg`). 9 tests de widgets (états, 44 pt, 320 de large × police 200 %) |
| T6 | Moteur de question | Fait (16/12) | 975540b | Partie sauvegardée (`QuizSession` : instantané, `queue_json`, règles figées), `QuizProgressLocalDataSource.recordAnswer` (une transaction : réponse, carte, activité du jour, position, série, nouvelle tentative, fin de partie et étoiles), use cases `StartManche`, `StartRevision`, `RecordAnswer`, `SaveHelp`, `QuizGameCubit` (ne connaît pas les récits) et `QuizQuestionView` (FunQuestion, FunQVerset, FunBravo, FunOups). 16 tests sur vraie base + vrai contenu, 11 tests de widgets (double appui, aide reprise, « Voir le verset » caché) |
| T7 | Récit de Musa | Fait (16/12) | d6b4398 | `RecitPage` (FunRecitNew / FunRecit, frise, verrous, puces vers le Mushaf), `MancheGamePage` (boucle, FunQuitManche, retour système = pause), `MancheBilanPage` (FunBilan / FunBilanFin sans « Recevoir ma médaille »), `LoadRecitOverviewUseCase`, `QuizServices`, routes `/quiz-recit`, `/quiz-manche`, `/quiz-manche-bilan`, boutons de la page prototype (« Récit de Musa », debug « Avancer d'un jour », « Effacer la progression du quiz »). 5 tests du récit + 2 tests du parcours complet en widgets (vraie base, vrai contenu) |
| T8 | Révision | Fait (16/12) | df3be0f | `RevisionPage` (FunRev, lignes neutres, frise des paliers, état vide simple), `RevisionGamePage` (FunRevQ, bandeau « مراجعة » / « RÉVISION », compteur 1 / N), `RevisionEndPage` (FunRevFin : nom arabe, question, bonne réponse, palier, prochaine révision). Routes `/quiz-revision`, `/quiz-revision-game`, `/quiz-revision-end`, bouton « Révision (N à revoir) » de la page prototype. 4 tests de bout en bout avec horloge simulée + 2 tests de dates |
| T9 | Bilan et réestimation | Fait (16/12) | 7943054 | Section « Bilan du prototype (T9) » ci-dessous |

## Bilan du prototype (T9)

Écrit le 16/12 après T1 à T8. Les phases 0 et 1 ont été faites d'une traite les 15 et 16/12 (Saliou a demandé d'enchaîner sans s'arrêter aux points d'arrêt 2 et 3). Les durées ci-dessous comparent l'effort relatif des tâches, pas des jours calendaires.

### Ce qui a pris plus ou moins que prévu

| Tâche | Prévu | Constat |
| --- | --- | --- |
| T1, T2 | 1,5 j | Moins : le format des packs est propre et stable, les tests sur le vrai `dist/` suffisent. |
| T3 | 1,5 j | Moins : le schéma tient dans un fichier, la migration est un `if (oldVersion < 5)`. Le seul vrai travail est la testabilité de `DatabaseHelper` (singleton) et le schéma v4 figé pour le test. |
| T4 | 1,5 j | Moins : tout est pur, les cas du brief se testent en une seule passe. |
| T5 | 3 j | Moins que prévu : Hudhud en `CustomPainter` a pris une demi-heure, pas besoin de `flutter_svg`. |
| T6 | 3 j | **Plus** : la transaction unique, la file de jeu avec la nouvelle tentative, la reprise des coups de pouce et le double appui demandent beaucoup de tests (27 rien que pour T6). C'est le cœur du quiz et il est réutilisable tel quel par les autres jeux. |
| T7 | 2 j | Comme prévu. Les tests de parcours en widgets avec vraie base demandent `runAsync` et une attente active (voir les risques). |
| T8 | 1 j | Comme prévu, grâce au moteur et au contrat déjà faits. |

### Risques découverts

1. **Textes publiés en retard sur le code** : 38 clés ajoutées le 16/12 ne sont pas en ligne. Tant que `dist/` n'est pas publié dans `wolof_quran_content`, l'app affiche `section.clé`. Prévoir un contrôle (V4) : le code liste les clés qu'il utilise et un test vérifie qu'elles sont toutes dans `textes-quiz.json`.
2. **SQLite d'Android 7** (minSdk 24, SQLite 3.9) : pas d'`UPSERT`. Contourné (`INSERT OR IGNORE` puis `UPDATE`), mais à garder en tête pour toutes les écritures futures.
3. **Tests de parcours** en widgets avec vraie base : sensibles au temps sous charge. Corrigé par une attente plus longue (jusqu'à environ 20 s) ; trois passes complètes vertes. À surveiller si la suite grossit.
4. **Simulateur iOS** : le build doit toujours se faire depuis une copie du dépôt (il modifie `ios/Podfile.lock` et `project.pbxproj`). Le simulateur n'a pas de mode avion : on simule l'absence de réseau avec une URL injoignable.
5. **Lisibilité** : sur la barre de segments, « avec aide » (or foncé) et « question en cours » (or clair) se distinguent mal à l'écran. À trancher avec la maquette (par exemple, la question en cours en contour seul).
6. **Textes au pluriel** : le pack utilise « (s) » (« 1 bonne(s) réponse(s) gardée(s) », « 3 manche(s) »). C'est lisible, mais pas joli. Il faudra des clés singulier et pluriel, ou un format ICU, avant la 1.5.0. Même remarque pour `bilans.revision_fin_texte` (« Elles reviendront… » même avec une seule carte).
7. **Mini-lecteur audio** : les routes du quiz passent par `GlobalMiniPlayerShell` comme les autres. Si une récitation joue, le mini-lecteur peut recouvrir le bas de l'écran (boutons « Continuer »). Non vérifié.
8. **Fuseau horaire** : impossible à changer pendant un test Dart. La règle (jour enregistré, jamais recalculé) est testée, et les tests de l'horloge passent sous 6 fuseaux, mais un vrai changement de fuseau pendant une partie n'a pas été essayé sur un appareil.

### Réestimation des phases 2 à 6

Mêmes unités que le plan (jours effectifs pour une personne, tests compris). Les briques du prototype (contenu, base, contrat de progression, moteur, kit d'interface) se réutilisent telles quelles.

| Phase | Plan | Réestimé | Pourquoi |
| --- | --- | --- | --- |
| 2 · 1.5.0 | 23 j | **19 j** | V1 et V2 sont déjà à moitié faits (installation vérifiée, version de contenu figée dans la partie, retraits). V9 et V10 réutilisent les pages du prototype. V14 est fait pour les routes du prototype. Restent sans changement : V5 (notifications communes), V6 (activité et jour de grâce), V7, V8, V11, V13 (image de partage). |
| 3 · 1.6.0 | 17,5 j | **17 j** | Le moteur sert à Après l'écoute et à Devine, mais l'audio (coordinateur, cache, CDN de secours) reste le gros risque, non touché par le prototype. |
| 4 · rappels | 8,5 j | **7,5 j** | Kit d'interface et lecture des packs déjà là. |
| 5 · 1.7.0 | 13 j | **12 j** | Pack `epreuve` de 1,8 Mo : il faudra mesurer le temps de chargement en mémoire (T1 lit tout le pack d'un coup). Le contrat accepte déjà `epreuve:` et `sourate:`. |
| 6 · 1.8.0 | 8,5 j | **8 j** | Le Duel n'envoie pas en révision : déjà prévu par `QuizGameParams.sendsToRevision`. |
| **Total** | 70,5 j | **63,5 j** | Sorties et recettes non comprises, comme dans le plan. |

## Phase 2 · 1.5.0

Brief : `BRIEF-PHASE-2.md` (16/12). Ordre des tâches du brief, total estimé 19,5 j (0,5 j de plus que la réestimation de T9, pour FunMedailles si Q4 suit la recommandation).

### Questions Q1 à Q9 du brief

Réponses de Saliou du 16/12 : Q1 à Q8 suivent la recommandation du brief, Q9 est modifiée.

| # | Sujet | Réponse |
| --- | --- | --- |
| Q1 | Question du jour : récits seuls (sourates non vérifiées) | Validé (16/12) |
| Q2 | Entrée du quiz en release : clé `quiz_enabled` du Gist | Validé (16/12) |
| Q3 | Pastille « N jours » non cliquable | Validé (16/12) |
| Q4 | FunMedailles simple (récits) | Validé (16/12) |
| Q5 | Partage seul, pas d'enregistrement dans la galerie | Validé (16/12) |
| Q6 | Vibrations seules, sons en phase 3 | Validé (16/12) |
| Q7 | Pluriels : paires de clés | Validé (16/12) |
| Q8 | Avant-goût des notifications : texte de la question si court | Validé (16/12) |
| Q9 | `app_version_min` | **Modifié (16/12)** : ne pas le relever tout de suite, plusieurs lots pourront partir ensemble en production. On le relèvera plus tard, quand un contenu publié demandera une version récente de l'app. |

### État des tâches

| ID | Tâche | Jours | Statut | Commit | Notes |
| --- | --- | --- | --- | --- | --- |
| V4 | Règles et textes partout, fonctionnalités disponibles | 0,5 | Fait (16/12) | c917f9e | `QuizFeatures` + `QuizFeature` (`lib/domain/entities/quiz/quiz_features.dart`) : capacités de l'app ∩ `regles` ; packs à installer tirés des capacités. Clés de textes déclarées dans `QuizTextKeys` (`quiz_text_keys.dart`), lues par `QuizTexts.of` ; les 68 appels du prototype migrés. `QuizRules` lit `manche_rapide.questions` et connaît `question_du_jour` et `manche_rapide` par défaut. 6 tests de fonctionnalités, 69 tests de clés (existence et variables) |
| V1 | Mise à jour du contenu (ETag, une fois par jour, `app_version_min`) | 1,5 | Fait (16/12) | dce8d22 | `QuizContentSource.readIfChanged` (`If-None-Match`, 304), `QuizContentInstaller.installIfChanged` (pack à empreinte inchangée copié depuis la version installée, contrôlé à nouveau ; `QuizAppUpdateRequired`), `QuizContentRepositoryImpl.update({force})` (une vérification par jour, état dans `update_state.json` : ETag, jour, version d'app demandée ; deux appels simultanés partagent la même vérification), `refreshIfInstalled()` appelé au lancement de l'app (`main.dart`), `compareAppVersions`. 10 tests de l'installateur, 8 du dépôt, 1 de versions |
| V2 | Retraits pendant une partie et en révision | 1 | Fait (16/12) | cc72e57 | À la reprise (`StartManche`, `StartRevision`), `dropWithdrawnItems` sort de la file les questions retirées, jouées ou non (`QuizProgressRepository.removeItems`, une transaction) ; la partie se termine si rien ne reste. Résultat et étoiles sur les questions encore dans la file (`QuizSession.activeItemIndices`, aussi utilisé par la barre, le compteur et FunRevFin). `playableDueCards` supprime les cartes sans variante valide (`deleteCards`), à l'ouverture de FunRev et au lancement d'une révision. 8 tests sur vraie base, retraits publiés par un vrai manifeste installé |
| V3 | FunContenuPrep et FunContenuHorsLigne | 0,5 | Fait (16/12) | 3728041 | `QuizEntryPage` (route `/quiz`, porte du quiz) : contenu installé → ouvre la destination tout de suite (page prototype en attendant l'accueil de V7) et vérifie la mise à jour en arrière-plan ; sinon FunContenuPrep avec la progression réelle (octets compressés, `onProgress` de l'installateur), FunContenuHorsLigne (« Réessayer », « Retour à la lecture ») ou écran « mise à jour de l'app » (`app_version_min`, ouvre la page du store). Textes : section `contenu` du pack, copiés dans `quiz_bootstrap_texts.dart` (test d'égalité). 5 couleurs ajoutées à `QuizColors`. La tuile « Quiz (prototype) » passe par `/quiz`. 6 tests de widgets, 1 test des textes copiés |
| V6 | Activité quotidienne, série, jour de grâce | 1,5 | Fait (16/12) | c945b8b | `PracticePageTimer` (`lib/core/reading/`) : page affichée 5 s, lecteur visible, avec ou sans objectif ; branché par 3 appels dans `mushaf_page.dart` (page affichée, visibilité, `dispose`). `RecordReadingPageUseCase` → `daily_activity.reading_pages` au jour de `QuizClock`. `PracticeSummary.compute` (pur) : série, record, jours, ligne de la semaine (fait, grâce, manqué, aujourd'hui, à venir) ; la grâce garde la série sans l'allonger (B1). `LoadPracticeSummaryUseCase`, `QuizRules.gracePerWeek`. 11 tests de la série, 5 du minuteur, 4 sur vraie base ; tests du lecteur inchangés et verts |
| V5 | Planificateur de notifications commun | 1 | Fait (16/12) | 4d9a9dd | `AppNotifications` (`lib/core/services/app_notifications.dart`) : seul propriétaire du plugin (`NotificationPlatform`), une initialisation, `cancelFeature`, touchers répartis par préfixe et toucher de lancement gardé pour le premier abonné de sa fonctionnalité. `NotificationFeature` : lecture 0 à 19 999 (canal `reading_reminders`), quiz 20 000 à 20 999, préfixe `quiz:`, canal « Quiz ». `FeatureReminderScheduler` ; `LocalNotificationsReminderScheduler` en devient l'adaptateur pour la lecture (`cancelAll()` n'annule plus que la lecture, B4). `ReadingReminderService` et ses tests inchangés. 7 tests |
| V9 | Tous les récits et manche rapide | 2 | Fait (16/12) | 52ff788 | `RecitsPage` (FunRecits, `/quiz-recits`) : étoiles gagnées sur 99, carte « En cours », tuiles par rangées de deux (4 couleurs en alternance, une pastille par manche terminée). `LoadRecitsListUseCase` (2 requêtes : résultats de manches et parties en cours). `StartQuickRoundUseCase` (sorte `rapide`, v1, jamais répondues d'abord, tous les récits ou un seul, question exclue), `QuickRoundPage` (`/quiz-rapide`) et bilan court `QuickRoundEndPage`. Pluriels : `recitSummaryText` (« 1 manche » / « 3 manches », Q7). Boutons « Récits du Coran » et « Manche rapide » sur la page prototype. 7 tests sur vraie base, 3 tests de parcours en widgets (dont 320 de large, police ×2) |
| V8 | Question du jour | 2 | Fait (16/12) | f5c0e02 | Base **version 6** : table `quiz_daily_picks` (`QuizSchema.createVersion6`, `if (oldVersion < 6)`), migrations v4 → v6 et v5 → v6 testées. `PickDailyQuestionUseCase` (règle de l'écart 3, récits seuls, choix figé par `INSERT OR IGNORE`, reprise d'un choix retiré non joué), `StartDailyQuestionUseCase` (sorte `qdj`, `ref` = la date ; partie déjà jouée relue). `DailyQuestionPage` (`/quiz-qdj`) : FunQdj (en-tête or, date, série), FunQdjFin, FunQdjOups, relecture seule. Suites : manche rapide du même récit sans la question du jour. FunRecitNew : « Tu l’as déjà croisé dans ta question du jour ». Élision « de » → « d’ » devant un nom à voyelle (« Récit d’Adam »). Panneau de résultat défilant (¾ de l'écran au plus). 7 tests sur vraie base, 3 parcours en widgets, 2 tests d'élision, 1 de migration |
| V10 | Révision complète (FunRevVide, compteur partagé) | 0,5 | Fait (16/12) | 5375e6d | `RevisionEmptyView` (FunRevVide) : bandeau « Rien à revoir aujourd’hui », prochaine révision (mini-calendrier, jour, nombre), « En attendant, tu peux… » (continuer le récit en cours, manche rapide), « Retour au quiz ». `CountDueReviewsUseCase` : le « N à revoir » unique (tours restants de la révision en cours, sinon cartes dues jouables, 20 au plus), utilisé par la page prototype et bientôt l'accueil et les notifications. 2 tests de parcours mis à jour ou ajoutés |
| V7 | Accueil du quiz et entrée dans l'app | 2 | Fait (16/12) | 7da85fd | `QuizHomePage` (`/quiz-accueil`) : FunHubNew (bulle de bienvenue, « Jour 1 »), FunHub (carte or avec le texte de la question du jour, semaine, « N à revoir »), FunHubFait (carte « faite », relecture). État recalculé au retour d'un écran, au retour de l'app et à minuit local (minuterie). Tuiles : Récits du Coran (récit en cours ou Adam, barre), Manche rapide ; les autres masquées par `QuizFeatures`. `LoadQuizHomeUseCase`. Entrée de l'app (Q2) : tuile « Quiz » (`quizTile` dans les ARB) visible si `quiz_enabled` vaut `true` dans le Gist, toujours en debug ou avec `QUIZ_PROTOTYPE` ; `/quiz` mène maintenant à l'accueil du quiz ; la page prototype reste accessible par un lien de debug en bas de l'accueil. 3 tests |
| V14 | Navigation et liens profonds | 0,5 | Fait (16/12) | 584c306 | Routes des écrans du quiz dans `AppRoutes` (`/quiz`, `/quiz-accueil`, `/quiz-qdj`, `/quiz-recits`, `/quiz-rapide`, `/quiz-rapide-fin` en plus du prototype). `QuizNotificationTaps` (autour de l'app dans `main.dart`) : un toucher `quiz:qdj`, à froid ou app ouverte, ouvre `/quiz` avec `QuizEntryArguments(openAfter: /quiz-qdj)` : l'accueil du quiz, puis la question du jour par-dessus ; « retour » ramène à l'accueil du quiz puis à l'app. Il initialise `AppNotifications` pour lire le toucher de lancement. 2 tests des touchers, 1 test de `openAfter` |
| V11 | Rappel quotidien | 1,5 | Fait (16/12) | ec806df | Réglages du quiz dans les préférences (`QuizSettingsRepository`, clés `quiz_…`). `QuizReminderPlan` (pur) : une notification par jour sur 7 jours, à l'heure du moment choisi (`regles.rappel_heures`), aucune aujourd'hui si la question du jour est jouée ou l'heure passée ; texte de révision les jours où des cartes sont dues, sinon texte du moment avec l'avant-goût (question de 70 caractères au plus, sinon texte sans avant-goût, Q8). `SyncQuizReminderUseCase` (annule puis planifie dans la plage du quiz via `NotificationQuizReminderSink`), lancé au démarrage de l'app, à l'ouverture de l'accueil du quiz, après la question du jour et à chaque réglage. `ReminderSheet` (FunRappel) : proposé une fois sur le bilan de la première manche terminée, aperçu de la notification, permission ; refus : le rappel reste éteint et la feuille le dit. 4 tests du plan, 3 de synchronisation, 2 de l'écran |
| V12 | Réglages du quiz et remise à zéro | 1 | Fait (16/12) | 6bdd9be | `QuizSettingsPage` (FunReglages, `/quiz-reglages`, icône de l'accueil du quiz) : Rappel (interrupteur avec demande de permission, moment → FunRappel), Pendant le jeu (Vibrations, Coups de pouce), Ma progression (Recommencer à zéro). `ResetSheet` (FunReset) avec ce qui sera effacé (médailles, étoiles, questions à revoir) ; `ResetQuizUseCase` : parties, réponses, cartes, étoiles, choix du jour, indicateurs « rappel proposé » et « médailles vues » effacés ; gardés : jours de pratique (`daily_activity` n'est plus touché), réglages, données de l'app. Coups de pouce éteints : la barre d'aide disparaît de tous les jeux (`QuizQuestionChrome.helpsEnabled`). 3 tests |
| V13 | Médaille de récit et partage | 2 (+0,5) | Fait (16/12) | 5fbb847 | `LoadMedalsUseCase` : médaille gagnée quand toutes les manches du récit sont finies, datée de la plus récente première fin de manche (`MancheResult.firstCompletedAt`), « nouvelle » tant qu'elle n'est pas vue (préférences). `MedalCoin` (pièce, ruban, rayons, confettis en `CustomPainter`). Écrans : FunBilanFin avec « Recevoir ma médaille », `MedalUnlockPage` (FunMedUnlock, marque la médaille vue), `MedalsPage` (FunMedailles limitée aux 18 récits, Q4), `MedalPage` (FunMedaille : date, étoiles, trouvées seul, sourates ; « Rejouer le récit »), `MedalSharePage` (FunMedShare : image 9:16 `MedalShareImage` rendue par `RepaintBoundary` en 1080 × 1920, partagée avec `share_plus` et `partage.message_recit` ; pas de bouton galerie, Q5). 2 tests de domaine, 1 parcours en widgets, 1 test du message |
| V15 | Vibrations (sons selon Q6) | 0,5 | Fait (16/12) | 071cccb | `quizAnswerHaptic` : tap léger (`lightImpact`) pour une bonne réponse, plus marqué (`heavyImpact`) pour une erreur, à l'affichage du résultat, dans tous les jeux ; éteint par le réglage « Vibrations » (`QuizQuestionChrome.vibrations`). Pas de sons (Q6). 2 tests |
| V16 | Recette de la version | 1,5 | Fait (17/12), sauf appareils réels | 46c91c7, 01c183e et suivants | Voir « Recette de la 1.5.0 (V16) » ci-dessous |

## Phase 3 · 1.6.0

Brief : `BRIEF-PHASE-3.md` (17/12). Total estimé 17,5 j (17 j à la réestimation de T9, +0,5 j pour la révision des cartes Devine et épreuve). M4 (maquettes des lignes 4 et 14) revient à Saliou.

### Questions Q1 à Q10 du brief

Réponses de Saliou à écrire ici. Sans réponse quand une tâche en dépend : la recommandation du brief s'applique et se note dans « Décisions à valider ».

| # | Sujet (recommandation) | Réponse |
| --- | --- | --- |
| Q1 | Sources : téléchargement direct depuis les CDN, rien de republié ; mail L3 avant la sortie | Validée (17/12). Téléchargements : fichiers par verset regroupés par extrait et par lot, une connexion, 4 à la fois, jamais redemandés (les CDN ne servent pas Basfar 32 kbit/s par sourate ; choix laissé à Claude, voir brief section 6) |
| Q2 | Débit 32 kbit/s | Validée (17/12) |
| Q3 | Niveau suivant de Devine : 2 séries à 8/10 avec au moins 7 extraits nouveaux ; redescente sous 5/10 | Validée (17/12) |
| Q4 | Exclus en lecture calculés dans le code (lettres isolées, nom de la sourate) | Validée (17/12) |
| Q5 | Pas de détection du son coupé | Validée (17/12) |
| Q6 | Après l'écoute : verset joué jusqu'au bout, 5 versets ou fin de sourate, 30 min entre deux cartes | Validée (17/12) |
| Q7 | Juz en phase 5 | Validée (17/12) |
| Q8 | Révision des cartes Devine et épreuve | Validée (17/12) |
| Q9 | Base v7 pour cache, file, passages, records | Validée (17/12) |
| Q10 | « Écouter le tafsir » si la sourate est téléchargée | Validée (17/12) |

### État des tâches

| ID | Tâche | Jours | Statut | Commit | Notes |
| --- | --- | --- | --- | --- | --- |
| A0 | Coordinateur audio commun (proposition à valider) | 1,5 | Fait (17/12), validé | 4b9d3f3 | `AudioCoordinator` avec baux sérialisés, instantané du tafsir, pause et restitution ; `QuizRecitationPlayer` séparé ; commandes du casque routées pendant le bail. 4 tests du coordinateur, analyse verte. Suite complète : seul échec connu `AyahPlayButton opens modal…`. Aucun texte ajouté. |
| A1 | Client de téléchargement | 1 | Fait (17/12) | a24f722 | Dio dédié (10 s connexion, 30 s réception), instance réutilisée, parallélisme borné, 3 essais à délai croissant pour erreurs transitoires, annulation des demandes en attente. 3 tests avec faux adaptateur ; analyse verte ; suite complète avec le seul échec connu `AyahPlayButton opens modal…`. Aucun texte ajouté. |
| A2 | Validation et cache | 1 | Fait (17/12) | a1aa0ad | Base v7 additive : cinq tables approuvées (cache, file, passages, stats et confusions), migrations v4/v5/v6 vérifiées. Cache : type audio, taille, en-tête MP3, fichier temporaire puis renommage, index, place utilisée et vidage ; fichier invalide supprimé. 4 tests de cache + schéma ; analyse verte ; suite complète avec seul échec connu `AyahPlayButton opens modal…`. Aucun texte ajouté. |
| A3 | Source de secours et enchaînement des versets | 1,5 | Fait (17/12), écoute réelle à faire au point A | 6c9119d | `QuizAudioVerseSource` : cache, EveryAyah `SSSAAA`, secours Islamic Network `N` ; double échec = indisponible. 6 236 indices testés ; extrait limité aux versets demandés, ordonnés, sans basmala ajoutée ; `QuizRecitationPlayer` enchaîne via `setAudioSources`. 4 tests ; analyse verte ; suite complète avec seul échec connu `AyahPlayButton opens modal…`. Aucun texte ajouté. |
| A4 | File de téléchargement et réseau | 1,5 | Fait (17/12), écoute au point A en attente | 465a2bd | `QuizAudioDownloadQueue` persistée : reprise de `running` au démarrage, 4 tâches à la fois, priorité, Wi-Fi pour les lots, réseau mobile permis pour la série, 3 tentatives avec délai croissant. Initialisation au démarrage si pack audio installé. 3 tests avec faux réseau ; analyse verte ; suite complète avec seul échec connu `AyahPlayButton opens modal…`. Aucun texte ajouté. |
| D1 | Devine : tirage, niveaux, mauvaises réponses | 2 | Fait (17/12), branchement aux écrans en D2 | 45459b9 | Pack de 335 extraits, série de 10 (nouveaux d'abord, sourates uniques), mauvaises réponses de longueur proche / même juz sans répétition consécutive ; 52 extraits exclus en lecture (`verification/devine-exclus-lecture.md`). Deux séries ≥ 8/10 avec ≥ 7 nouveaux pour monter, < 5/10 pour descendre ; records/confusions par mode en base v7. Partie `devine` figée et erreur → carte de révision. Tests ciblés verts, analyse verte ; suite complète avec seul échec connu. Clé `question.devine_question`. |
| A5 | Écrans audio (préparation, continuer en lecture, erreur) | 2 | Fait (17/12), branchement en D2 | 2908c61 | `QuizAudioPrepPage` affiche le volume téléchargé, le réseau et le choix explicite de jouer en lecture ; feuilles « Continuer en lecture » et erreur audio, sans compter la question. Correctif A0 : `play()` ne bloque plus la question jusqu'à la fin de l'extrait ; le bail se libère même si `stop()` échoue. Deux tests de widgets verts, analyse verte ; suite complète avec le seul échec connu. 20 clés `audio.*` ajoutées, contenu local `20261217-3b4d8521`. |
| D2 | Écrans de Devine et mode lecture | 1,5 | Code fait (18/12), recette audio au point B | ef8562f | Tuile sous la vague 2, choix écoute/lecture, série audio préparée par la file persistée et le cache, lecteur avec onde et temps, réponses, panneaux juste/erreur, grille et record final. Une série de 10 en lecture passe en test de widget (dont enregistrement du record). Analyse verte ; suite complète : seul l'échec AyahPlayButton connu après mise à jour des attentes de packs. Build iOS et hot restart réussis depuis une copie temporaire ; interface du simulateur indisponible pour jouer une série en écoute. 21 clés `devine.*`, contenu local `20261217-7c5948a0`. |
| R3 | Révision des cartes Devine et épreuve | 0,5 | Fait (18/12), écoute humaine au point B | 9591440 | `StartRevisionUseCase` reprend les cartes `devine:<s>:<mode>` et `epreuve:<s>:<v>:<A|B>` ; autre extrait préféré pour Devine, choix remélangés pour Épreuve. `FunRevQ` rejoue l'extrait Devine déjà en cache ou affiche le verset arabe sur choix explicite si le son manque ; réponse bloquée jusqu'au son ou au choix de lecture. Épreuve A montre l'arabe et des traductions, B la traduction et des versets arabes. Les cartes survivent à la reprise d'une révision. Test sur vrais packs et SQLite vert, analyse verte ; suite complète avec le seul échec connu. Deux clés `epreuve.*`, contenu local `20261218-02565136`. |
| E1 | Après l'écoute (proposition validée le 18/12) | 3 | Fait (18/12), point C recetté sur simulateur | 4d155cc | Flux `verseCompleted` du lecteur (avance automatique et fin de piste, rien sur recherche/saut/pause) ; `AfterListeningTracker` : passage dès 5 versets consécutifs ou fin de sourate, 30 min entre deux cartes, 2 questions A puis B sur deux versets, versets interrogés depuis 7 jours exclus, carte agrandie tant qu'elle n'est pas ouverte ; table v7 `quiz_listening_passages`. Carte dans le lecteur plein écran, FunEcoute (« Réécouter le verset N en wolof » compté comme coup de pouce), FunEcouteFin (reprise au verset suivant, récit lié), tuile de l'accueil, puce « Écouter l'explication en wolof » (Q10). Pack `epreuve` : 16 à 36 ms au chargement sur Mac, pas d'index par sourate. 14 tests nouveaux ; analyse verte ; suite complète 982 réussites, seul échec connu `AyahPlayButton`. 18 clés `ecoute.*`, contenu local `20261218-87436cec`. |
| A6 | Réglages audio et stockage | 0,5 | Fait (18/12) | c716f75 | FunReglages : groupe « Récitation » (Basfar, sans « Changer », « Hors connexion » → FunAudioStockage), affiché quand Devine est proposé ; « Sons » toujours masqué. FunAudioStockage sans juz : place utilisée, trois lots de Devine (fait, en cours, attend le Wi-Fi, à venir), « Seulement en Wi-Fi » (défaut `regles.audio.wifi_seulement_par_defaut`, appliqué aux lots déjà en file), « Garder les versets écoutés », « Vider le cache audio » avec confirmation. 8 tests nouveaux ; analyse verte ; suite complète 1021 réussites, seul échec connu `AyahPlayButton`. 27 clés, contenu local `20261218-1f468c6d`. |
| D3 | Écoute de contrôle, tests réseau, recette | 1 | Fait (18/12), écoute humaine à faire | c431127 | Contrôle de 1:1, 2:1, 9:1, 18:10, 36:1, 67:1, 112:1, 114:1 sur les deux CDN : mêmes tailles que `tailles_basfar_32`, mêmes durées à la milliseconde. 2:1 (8,5 s) sans pause interne, donc pas de basmala détectée ; reste à l'écouter. Tests réseau : EveryAyah coupé (3 essais puis Islamic Network), fichier tronqué refusé des deux côtés et jamais en cache, fichier en cache tronqué retéléchargé, mode avion (rien de tenté, reprise au retour du réseau), réseau lent et mode avion dans Devine (lecture proposée). Petits écrans étendus à Devine, Après l'écoute, FunReglages et FunAudioStockage : trois débordements trouvés et corrigés. Recette sur simulateur avec la vague 2 activée dans une copie du contenu : série prête en moins de 10 s, extrait joué, lot Facile téléchargé en arrière-plan, « Vider le cache » vérifié sur disque. Suite complète 1030 réussites, seul échec connu `AyahPlayButton`. Aucune clé ajoutée. |

### Point d'arrêt A (17/12/2026)

- A0 à A4 codés et committés. `fvm flutter analyze` sans avertissement ; tests ciblés verts. Chaque passe complète de `fvm flutter test` a le seul échec déjà connu sur `main` : `AyahPlayButton opens modal and downloads surah when confirmed`.
- Simulateur iOS **créé pour cette recette** (`codex-quiz-a`), build lancé depuis `/private/tmp/wolof_quiz_a`, jamais depuis le dépôt. Quatre fichiers Basfar 32 kbit/s obtenus par le service depuis le CDN et lus par `just_audio` sur simulateur : 1:1 (24 320 octets, 6,080 s), 2:1 (33 968, 8,492 s), 9:1 et 18:10 (64 640 chacun, 16,160 s). `ffprobe` décode les quatre MP3, tailles conformes au catalogue. Le journal du lecteur montre `ProcessingState.completed` pour 1:1 et le chargement/lecture des trois autres.
- **Écoute humaine non confirmée** : l'outil d'enregistrement du son système ne fonctionne pas dans cette session (« model that supports audio input »). L'absence de basmala avant 2:1 et 9:1 reste à écouter lors de D3 ou par Saliou. Les durées, l'ordre et l'absence de basmala ajoutée dans le code sont vérifiés ; ne pas présenter cela comme une confirmation auditive.
- Suite : D1, puisque Saliou a dit « continue ». Aucun changement de contenu ni clé de texte dans le bloc A. La proposition du lecteur pour E1 reste à valider avant E1.

### Point d'arrêt B (18/12/2026)

- D1, A5, D2 et R3 codés et committés sur `feat/quiz`, sans push ni PR. `fvm flutter analyze` sans avertissement ; tests ciblés verts. Suite complète : 947 réussites et le seul échec déjà connu sur `main` (`AyahPlayButton opens modal and downloads surah when confirmed`).
- **Série en lecture vérifiée** : test de widget sur le vrai pack, dix questions et dix réponses, bilan puis record enregistrés en SQLite. Le test a trouvé que le défilement restait en bas à la question suivante ; corrigé avec une clé de liste par question.
- **iOS** : build et hot restart depuis `/private/tmp/wolof_quiz_d2`, jamais depuis le dépôt. La copie active la vague 2 dans son contenu temporaire ; le contenu du dépôt garde la vague 2 fermée. Aucun erreur d'exécution détectée au redémarrage. L'interface du simulateur n'est pas disponible dans cette session (CoreSimulator démarre l'app, mais `Simulator.app` n'est pas présent pour la piloter) ; une série en écoute, le son et le repli vers la lecture n'ont donc pas été vérifiés en interaction. À reprendre au point D3 ou par Saliou sur appareil.
- **Suite** : proposition E1 (`PROPOSITION-E1-PHASE-3.md`) rédigée avant tout changement du lecteur existant. Son approbation reste bloquante pour E1 malgré la demande de poursuivre les points d'arrêt.

### Point d'arrêt D et fin de la phase 3 (18/12/2026)

- **Fait.** Toute la phase 3 est codée : A0 à A6, D1 à D3, R3 et E1, un commit par tâche, rien de poussé. `fvm flutter analyze` sans avertissement ; 1030 tests réussis, seul échec connu `AyahPlayButton` (aussi sur `main`). Contenu local `20261218-1f468c6d`, pas publié.
- **Recette sur simulateur** (copie du dépôt, vague 2 activée dans une copie du contenu, jamais dans le dépôt) : groupe « Récitation » et FunAudioStockage avec de vraies données (lot Facile de 216 versets, 9,4 Mo, téléchargé en arrière-plan en une minute environ), « Vider le cache audio » vérifié sur disque et en base, série Devine en écoute prête en moins de 10 s puis jouée, série en cache ouverte directement. Le point B laissait la série en écoute non vérifiée : c'est fait.
- **Écoute de contrôle** par mesure : 8 versets identiques en taille et en durée sur les deux CDN, aucune pause interne dans 2:1. L'oreille reste nécessaire pour la basmala et les blancs entre versets (A-FAIRE).
- **Non vérifié** : Android, appareil réel, casque, vrai mode avion et vrai réseau lent (couverts par des tests avec faux réseau), interruption par un appel.
- **Bilan.** La phase était estimée à 17 jours-personne ; le code est fait en deux jours d'agents. Ce qui a coûté : les cas réels de l'audio (fichier d'introduction `SSS-000` du tafsir, mini-lecteur au-dessus du quiz, lecteur plein écran qui fermait le quiz), que seuls le simulateur et le test à 320 de large ont trouvés. Ce qui a peu coûté : le moteur de partie, le kit d'interface et le contenu en packs, réutilisés tels quels.
- **Risques pour la sortie 1.6.0** : conditions d'utilisation d'EveryAyah et d'Islamic Network (mail L3 pas encore envoyé) ; téléchargement des lots verset par verset (216 requêtes pour un niveau, 4 à la fois) à surveiller sur un vrai réseau mobile ; Android jamais lancé avec le quiz.

#### Réestimation des phases 4 à 6

| Phase | Plan | Réestimé au T9 | Réestimé au point D | Pourquoi |
| --- | --- | --- | --- | --- |
| 4 · rappels | 8,5 j | 7,5 j | **6,5 j** | R4 (écouter la récitation et le tafsir d'un verset) réutilise `QuizAudioVerseSource` (cache et CDN de secours) et `TafsirVersePlayer` ; restent le fil, les favoris et le partage. |
| 5 · 1.7.0 | 13 j | 12 j | **11 j** | Pack `epreuve` chargé en 16 à 36 ms, `epreuveItem` et cartes `epreuve:` déjà jouées en révision. À ajouter au plan : téléchargement par juz reporté de la phase 3 (Q7) : section juz de FunAudioStockage et FunAudioJuz sur la file existante, environ 1 j compris dans l'estimation. |
| 6 · 1.8.0 | 8,5 j | 8 j | **8 j** | Rien de nouveau ne l'accélère. |
| **Total** | 30 j | 27,5 j | **25,5 j** | Sorties et recettes non comprises, comme dans le plan. |

- **Questions à Saliou.** Les décisions A6 et D3 de « Décisions à valider » (en particulier l'effet de « Garder les versets écoutés » en phase 3, le nom du groupe « RÉCITATION (DEVINE LA SOURATE) », la proposition de lecture immédiate en mode avion) ; la suite : `BRIEF-PHASE-4.md` à rédiger quand tu le demandes.

## Phase 4 · Rappels et invocations (évolution à part)

Brief : `BRIEF-PHASE-4.md` (18/12). Total estimé 7,5 j de code (dont 1 j pour l'anglais et l'arabe, R9) (réestimation du point D), plus R0 pour Saliou. Pas de R2 dans le plan (ouverture automatique retirée le 15/12).

### Questions Q1 à Q10 du brief

Réponses de Saliou à écrire ici. Sans réponse quand une tâche en dépend : la recommandation du brief s'applique et se note dans « Décisions à valider ».

| # | Sujet (recommandation) | Réponse |
| --- | --- | --- |
| Q1 | R0 : pas de nouvelle maquette, FunAppHome sans sa note, FunRappelModal abandonnée | Changée (18/12) : maquettes laissées de côté ; l'entrée part de la carte actuelle de l'app, dessin proposé dans `PROPOSITION-BLOC-R.md` |
| Q2 | On code avec les 499 rappels, sans filtre sur `verifie` ; relecture par Saliou avant la sortie | Validée (18/12) |
| Q3 | Carte du rappel en français seulement ; ancienne carte en anglais et en arabe | Changée (18/12) : prévoir l'anglais et l'arabe. Nouvelle recommandation dans le brief (Q3 révisée, Q3 bis en attente) |
| Q4 | Ramadan daté : carte du Ramadan en haut, entrée du rappel juste en dessous | Validée (18/12) |
| Q5 | Rappel du jour : jamais vu, autre thème que les 3 jours précédents, sans mise en garde, fixé pour la journée | Validée (18/12) |
| Q6 | Fil : rappel du jour, jamais vues en variant les thèmes, puis les plus anciennes ; vue après 2 s | Appliquée (recommandation), vérifiée par les tests d'acceptation |
| Q7 | Base v8, table `reminder_cards`, épargnée par la remise à zéro du quiz | Appliquée : `reminder_cards` et `reminder_daily` en v8 |
| Q8 | Écouter : service audio du quiz ; Tafsir : fenêtre de téléchargement habituelle si la sourate manque | Appliquée, vérifiée sur simulateur |
| Q9 | Pas d'enregistrement dans la galerie (pas de nouvelle dépendance) | Validée (18/12) : seulement « Partager l'image » |
| Q10 | `QuizFeature.reminders` et `QuizFeature.invocations`, activés à distance après acceptation | Appliquée |

### État des tâches

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| R0 | Maquette de l'accueil | Abandonnée (Q1, 18/12) | | Entrée tirée de la carte actuelle |
| R1 | Entrée du rappel du jour | Fait (19/12) | 5fc92c5 … 9f58bcb, 8b0fab7, 590239d, 22a990a, c56db21 | Base v8 (`reminder_cards`, `reminder_daily` recréée à l'ouverture), Q5 vérifiée par les tests d'acceptation, langues de `jeux.rappels.langues`, Ramadan à deux cartes, pas de carte « Verset du jour » qui clignote au chargement. Plantage de l'accueil corrigé (langue lue dans `create`). |
| R3 | Fil plein écran | Fait (19/12) | db38923 … d7d12cb, 67666f2, 61398ab | Refait sur FunRappelFeed : actions latérales, Écouter / Tafsir wolof, aperçu de la carte suivante, thèmes en clair, référence avec le nom de la sourate, mises en garde gardées, alternance des thèmes (Q6). |
| R4 | Écouter et tafsir | Fait (19/12) | 22a990a, 61398ab | `ReminderAudio` (coordinateur audio, cache du quiz) ; message si la récitation manque ; arrêt en quittant le fil ; feuille FunRappelTafsir avec durées ; fenêtre de téléchargement de l'app si la sourate manque (Q8). Recette : 42:11 récité et mis en cache, tafsir de 1:5 joué. |
| R6 | Invocations | Fait (19/12) | 61398ab | FunDuaList (filtres « Toutes · 71 » et thèmes, liste groupée) et FunDuaCard (qui, compteur « 4 / 7 · thème », autres références, « Voir le verset complet » pour les 59 invocations partielles). |
| R5 | Favoris et Mes rappels | Fait (19/12) | 8b0fab7, bde8bbc, 41ed69f, 61398ab | Upsert avec la sorte (rappel ou invocation), cœur relu à l'ouverture, Mes rappels avec compteur, ouverture sur la carte, retrait. Bug corrigé : la liste ne se rechargeait pas après un retrait (`setState` qui rendait un Future). |
| R7 | Image de partage | Fait (19/12) | 61398ab | FunRappelShare 9:16 capturée en 1080 × 1920 (vérifié sur simulateur), seulement « Partager l'image » (Q9), liens des stores dans le message, passage le plus long réduit pour tenir. |
| R9 | Contenu en anglais et en arabe | Fait (19/12), à relire | bde5955, 22a990a | Traductions dans `rappels/traductions/` (écrites par Claude), fusionnées par `build_content.py` en `<champ>_<langue>` ; versets anglais du package `quran` (Saheeh) ; arabe sans traduction. `jeux.rappels.langues` = `["fr"]` tant que rien n'est relu. |
| R8 | Recette | Fait (19/12) | 61398ab, c56db21 | 33 tests d'écrans (dont 320 de large, police ×2, en fr, en et ar, avec le passage le plus long) et 9 + 4 tests du dépôt ; recette sur simulateur en français, anglais et arabe (captures dans le point d'arrêt C). |

### Point d'arrêt C et fin de la phase 4 (19/12/2026)

Après quatre passages de revue (`REVUE-PHASE-4-R1-R6.md`), Claude Code a repris le travail à la demande de Saliou et fini la phase.

- **Fait** : R1, R3 à R9 ; les points 1 à 14 de la revue sont corrigés. `fvm flutter analyze` vert ; suite complète : seul l'échec connu `AyahPlayButton`.
- **Recette sur simulateur** (copie du contenu `20261219-r4test` avec rappels, invocations et les trois langues activés) :
  - le rappel du jour est stable après relance ;
  - le fil, l'écoute (42:11 récité, mis en cache depuis EveryAyah), le tafsir de 1:5 (durées réelles, retour à « lecture » à la fin) ;
  - la fenêtre de téléchargement pour une sourate absente ;
  - les invocations (filtre, compteur, verset complet) ;
  - Mes rappels (une invocation et un rappel) ;
  - l'image partagée en 1080 × 1920 ;
  - l'anglais et l'arabe (droite à gauche).
- **Trouvé et corrigé pendant la recette** :
  - l'accueil plantait au lancement : la langue était lue dans le `create` du fournisseur (code de R1, non couvert par les tests) ;
  - la carte « Verset du jour » s'affichait un instant avant le rappel ;
  - barre d'état sombre sur le vert ;
  - couleurs du thème (cyan) sur les écrans clairs ;
  - « 32:16-17 » affiché « 17-32:16 » en arabe ;
  - libellé arabe du tafsir coupé.
- **Non vérifié** : Android, appareil réel, écoute humaine, mode avion réel.
- **Réestimation** : phase 5 inchangée (11 j), phase 6 inchangée (8 j).

### Point d'arrêt B · phase 4 (18/12/2026)

### Revue R1-R6 · corrections en cours (18/12/2026)

- Points 1 et 2 corrigés : `ec5973b`. La table v8 `reminder_daily` conserve l'historique des choix par date ; les états sont enregistrés par upsert pour les deux types de cartes.
- Point 3 (packs) reste rouge dans la suite complète et doit être corrigé avant validation.
- La suite complète a été lancée : deux échecs observés (`quiz_content_installer_test.dart` et l'échec connu `AyahPlayButton`), sans conclusion de tests verts.

- R3, R4, R5 et R6 sont faits. Le fil, l'écoute récitation, le tafsir verset par verset, les invocations filtrées et les favoris persistants sont couverts par les tests ciblés.
- `fvm flutter analyze` est vert. Les tests dépôt/accueil sont verts ; la recette interactive et les captures ne sont pas disponibles dans cette session.
- Suite complète à lancer à la prochaine reprise ; l'échec connu `AyahPlayButton opens modal…` reste accepté.

### Point d'arrêt A · phase 4 (18/12/2026)

- R1 est terminé et la proposition validée est implémentée. La recette interactive sur simulateur n'a pas pu être menée : l'interface du simulateur reste inaccessible dans cette session. Elle est remplacée par les tests widget français, règle coupée, langue non activée, contenu absent, Ramadan à deux cartes, ouverture du fil, largeur 320 et police ×2.
- `fvm flutter analyze` est vert. `fvm flutter test` est vert à l'exception du test connu `AyahPlayButton opens modal and downloads surah when confirmed`, présent avant R1.
- Suite : attendre la demande de Saliou avant R3, conformément au point d'arrêt A.

## Phase 5 · 1.7.0 : collection, épreuve, mémorisation

Brief : `BRIEF-PHASE-5.md` (21/12). Total estimé 11 j.

### Questions Q1 à Q13 du brief

Réponses de Saliou à écrire ici. Sans réponse quand une tâche en dépend : la recommandation du brief s'applique et se note dans « Décisions à valider ».

| # | Sujet (recommandation) | Réponse |
| --- | --- | --- |
| Q1 | M5 : pas de nouvelles maquettes, le brief l'emporte | Validée (21/12) |
| Q2 | On code avec les 432 questions de savoirs ; relecture avant la sortie | Validée (21/12) |
| Q3 | Épreuve sur les versets jouables seulement (594 n'ont pas de question) : Al-Ikhlas 3, Al-Asr 2 | Validée (21/12) |
| Q4 | Dernière partie de moins de 12 versets jointe à la précédente (7 sourates) | Validée (21/12) |
| Q5 | Seuil de 80 % gardé pour les très petites épreuves (aucune erreur permise) | Validée (21/12) |
| Q6 | Épreuve ratée : « Revoir mes erreurs », puis repasser | Validée (21/12) |
| Q7 | Récitation du format B après la réponse seulement | Validée (21/12) |
| Q8 | Savoirs et médailles acquis pour toujours | Validée (21/12) |
| Q9 | Noms des sourates du pack (« Al-Mulk ») dans les trois jeux | Validée (21/12) |
| Q10 | Tous les savoirs avant l'épreuve | Validée (21/12) |
| Q11 | Mémorisation : série réduite ; moins de 5 questions, proposer d'élargir | Validée (21/12) |
| Q12 | Mémorisation jouable sans attendre le son | Validée (21/12) |
| Q13 | Base v9 : `quiz_surah_tests`, `quiz_discovered_verses` | Validée (21/12) |

### État des tâches

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| C1 | Collection | Fait, point A à valider | 6c53844 | Base v9 (`createVersion9`, migration v8 testée avec une partie en cours, un rappel gardé et un record). `SurahFactsRepository`, `LoadCollectionUseCase`, `StartCollectionUseCase`. FunColl, FunCollVide, FunCollFiche, FunCollQ, FunCollFin, tuile de l'accueil, cartes `sourate:` en révision. 10 tests d'acceptation sur le vrai contenu, 8 tests d'écrans dont 320 de large et police ×2. |
| C2 | Épreuve | Fait, point B à valider | 088cdf2 | `SurahTestPlan` (parties, tirage), `SurahTestRepository`, `LoadSurahTestUseCase`, `StartSurahTestUseCase`, `LoadSurahTestMistakesUseCase`. FunEpreuve, FunEpreuveParts, FunEpreuveQ1/Q2 et leurs résultats, FunEpreuveFin, FunEpreuveRate, « Mes erreurs ». 19 tests de règles et d'enregistrement sur le vrai contenu, 8 tests d'écrans dont 320 de large et police ×2. |
| C3 | Médaille de sourate | Fait, point B à valider | 088cdf2 | Même commit que C2 (fichiers communs). Pages de médaille et de partage communes aux récits et aux sourates, groupe « Sourates du Coran » de FunMedailles, carte de la fiche, cadre doré dans la grille, bilan de « Recommencer à zéro ». |
| M1 | Zones de mémorisation | Fait, point C à valider | a0881c7 | Pack `memorisation` installé par l'app. `MemoCatalog`, `MemoZone`, `MemorisationRepository`, `LoadMemorisationUseCase`. FunMemoZone : 5 onglets, plusieurs cases, petites zones avec élargissement, partie en cours. |
| M2 | Générateur de questions | Fait, point C à valider | a0881c7 | `MemoGenerator`, testé sur les 6 236 versets : bon verset toujours présent, trois textes différents, zones d'une seule sourate, refrains, versets identiques ailleurs. 13 tests d'acceptation, 11 tests d'enregistrement et de révision. |
| M3 | Écrans et bilan de mémorisation | Fait, point C à valider | a0881c7 | Même commit que M1 et M2 (fichiers communs). FunMemoSourate, FunMemoSuite, FunMemoBilan, cartes `memo:` en révision, tuile de l'accueil, ligne de « Tout recommencer ». 8 tests d'écrans, dont 320 de large et texte ×2 autour de 2:282. |
| A7 | Téléchargement par juz | Fait, point C à valider | 2cb2615 | File existante, `purpose: juz`, un groupe `juz-NN`. `QuizAudioStorageRepository.downloadJuz`, section « MÉMORISATION · PAR JUZ » de FunAudioStockage, FunAudioJuz, ligne de récitation de FunMemoZone. 8 tests de stockage, 1 de file, 2 d'écrans. Essai réel sur simulateur : juz 28, 128 versets et 14,2 Mo en 21 s environ, tous d'EveryAyah, aucun échec. |
| Q5 | Recette | Fait sur simulateur iOS et en tests, point D à valider | f0c879a | Voir « Points d'arrêt C et D ». Android et appareil réel restent à Saliou. |

### Points d'arrêt C et D · fin de la phase 5 (22/12/2026)

- **Fait** : mémorisation (M1 à M3), téléchargement par juz (A7), recette (Q5). `fvm flutter analyze` vert ; suite complète : 1 411 tests réussis, seul l'échec connu `AyahPlayButton`. Contenu local `20261222-aeb12e3d`, non publié ; `collection`, `epreuve` et `memorisation` restent coupés dans `regles.json`.
- **Vu sur simulateur** : série « Juz 30 · Pièges » avec les deux formats, une erreur entre 82:6 et 84:6 et le bilan qui les met côte à côte ; partie quittée, app relancée, partie reprise ; récitation d'un verset ; juz 28 téléchargé depuis FunMemoZone, puis affiché dans « Hors connexion ». La partie a été raccourcie à 3 questions dans la base du simulateur pour arriver au bilan.
- **Vérifié par des tests, pas à l'écran** : série sur Al-Ikhlas (3 questions, élargissement), série sur un seul quart (autour de 2:282), révision d'une erreur le lendemain, versets d'un juz trouvés dans le cache sans réseau, juz repris après redémarrage, « Tout recommencer », passage d'une base v8 à v9, 320 de large avec texte ×2.
- **Corrigé pendant la recette** : légende « Déjà travaillé » affichée sans rien de travaillé ; « téléchargé en partie » pour un juz jamais demandé ; texte de « Hors connexion » qui ne parlait que de Devine.
- **Non vérifié** : Android, appareil réel, son à l'oreille, vrai mode avion, tafsir après une réponse (aucune sourate téléchargée sur ce simulateur), lecteur d'écran réel.

#### Réestimation de la phase 6

| Tâche | Plan | Réestimé | Pourquoi |
| --- | --- | --- | --- |
| F1 · Défi | 2 j | 2 j | Le chrono et les vies sont nouveaux. |
| U1 · Duel | 2,5 j | 2,5 j | Écran partagé et moitié retournée : rien d'existant à reprendre. |
| P1 · Mes performances | 1,5 j | 1,5 j | Les chiffres existent, le calendrier est à faire. |
| P2 · Badges | 1 j | 0,5 j | Sourates complétées, réussites en mémorisation et jours de pratique se lisent déjà ; écrans de médaille réutilisables. |
| P3 · Entretien (facultatif) | 0,5 j | 0,5 j | |
| Q6 · Recette | 1 j | 1 j | |
| **Total** | 8,5 j | **8 j** | Même total qu'au point D de la phase 3. |

### Point d'arrêt B · phase 5 (21/12/2026)

- **Fait** : épreuve (C2) et médaille de sourate (C3). `fvm flutter analyze` vert ; suite complète : seul l'échec connu `AyahPlayButton`.
- **Recette sur simulateur, Ya-Sin de bout en bout** (ses 2 savoirs mis en base à la main, tout le reste joué à l'écran) :
  - partie 1 : 6 sur 8, ratée ; app fermée puis relancée à la question 7, reprise au bon endroit ;
  - « Mes erreurs » : 36:12 et 36:21, en révision pour le lendemain ;
  - repassée avec 8 autres versets : 8 sur 8, « Partie 1 réussie » ;
  - partie 2 : 7 sur 8, médaille, 1 verset à revoir demain, image de partage, cadre doré, « Mes médailles ».
- **Corrigé pendant la recette** :
  - la liste des parties gardait « Revoir » après une réussite. Cause : une page se rechargeait quand le jeu ouvert était *remplacé* par l'écran suivant, pas au retour. Même défaut sur la page d'un récit (« Manche suivante ») et l'accueil du quiz ; corrigé pour les trois (`ReloadOnReturn`) ;
  - longues traductions trop grosses, guillemet fermant seul sur sa ligne, heure sombre sur l'accueil du quiz, « Écouter » non annoncé à part au lecteur d'écran, phrase de l'image de partage non centrée.
- **Non vérifié** : Android, appareil réel, son de la récitation à l'oreille, tafsir dans l'épreuve (aucune sourate téléchargée sur ce simulateur), envoi réel de l'image, lecteur d'écran réel.

### Point d'arrêt A · phase 5 (21/12/2026)

- **Fait** : base v9, collection (C1). `fvm flutter analyze` vert ; suite complète : seul l'échec connu `AyahPlayButton`.
- **Recette sur simulateur** (copie du contenu avec les vagues 1 à 3 ouvertes) :
  - migration réelle d'une base v8 qui avait servi : 10 réponses et 2 rappels gardés conservés ;
  - tuile de l'accueil, collection vide, grille, fiche d'Al-Fatiha ;
  - les trois savoirs d'Al-Fatiha trouvés l'un après l'autre, « Al-Fatiha est à toi ! », 1 sur 114.
- **Corrigé pendant la recette** : heure et batterie sombres sur le vert ; « 0 savoirs » ; panneau de sortie qui promettait une reprise inexistante.
- **Non vérifié** : Android, appareil réel, lecteur d'écran réel.
- **À savoir** : `flutter test` ne se lance pas plusieurs fois en parallèle dans le dépôt (dossier `build/` partagé). Un seul lancement, environ 80 s.

## Phase 6 · 1.8.0 : Défi, Duel, performances et badges

Brief : `BRIEF-PHASE-6.md` (22/12). Total estimé 7,5 j sans P3.

### Questions Q1 à Q13 du brief

Réponses de Saliou à écrire ici. Sans réponse quand une tâche en dépend : la recommandation du brief s'applique et se note dans « Décisions à valider ».

| # | Sujet (recommandation) | Réponse |
| --- | --- | --- |
| Q1 | Une bonne réponse du Défi fait gagner le savoir dans la collection | Validée (22/12), puis changée le 23/12 : elle marquera seulement la sourate comme vue (`PROPOSITION-MAITRISE-SOURATE.md`, N2, pas encore codé) |
| Q2 | Moitié récits, moitié sourates ; 10 premières questions de niveau 1 | Validée (22/12) |
| Q3 | Quitter garde le score ; 5 minutes d'absence ou app fermée terminent la partie | Validée (22/12) |
| Q4 | Duel : 20 secondes par question (`duel.chrono_s`) | Validée (22/12) |
| Q5 | +5 à la bonne réponse la plus rapide, même seul à avoir juste | Validée (22/12) |
| Q6 | Duel sans les 8 questions trop longues, agrandissement du texte limité à ×1,3 | Validée (22/12) |
| Q7 | Un Duel fait compter la journée, sans toucher aux chiffres ni à la révision | Validée (22/12) |
| Q8 | « Mes performances » pour le quiz ; la page des objectifs devient « Ma lecture » | Validée (22/12) |
| Q9 | Chiffres de lecture limités aux objectifs ; journal de lecture libre plus tard | Validée (22/12) |
| Q10 | Badges acquis ; la remise à zéro garde « Une semaine » et « Un mois » | Validée (22/12) |
| Q11 | Nouveau badge : une feuille simple, au retour sur l'accueil du quiz | Validée (22/12) |
| Q12 | P3 (entretien) reportée | Validée (22/12) |
| Q13 | Pas d'étiquettes NOUVEAU ni SIGNATURE sur les tuiles | Validée (22/12) |

### État des tâches

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| F1 | Défi 3 vies | Fait, point A validé le 22/12 | e84ae03 | Base v10. `QuestionPool` (443 savoirs, commun avec le Duel), `StartChallengeUseCase` (lots de 30), `RecordChallengeAnswerUseCase`, `FinishChallengeUseCase`, `ChallengeGame`. FunDefi, FunDefiQ, FunDefiVie, FunQuitDefi, FunDefiFin, tuile, chrono dans FunReglages, révision des 12 faits généraux. 17 tests d'acceptation sur le vrai contenu, 4 de règles et réglages, 10 d'écrans dont 320 de large et police ×2, migration v9 → v10. |
| U1 | Duel face à face | Fait, point B validé le 22/12 | 0914683 | `DuelMatch` (machine à états, Dart pur), `DrawDuelUseCase`, `SaveDuelUseCase`, `DuelRepository`. `DuelPage` et `DuelGamePage` : FunDuel, FunDuelPret, FunDuelVis, FunDuelVisRes, FunDuelPause, FunDuelFin, revanche, tuile. `duel.chrono_s: 20` dans `regles.json`. 13 tests d'acceptation sur le vrai contenu, 3 de règles et réglages, 9 d'écrans. |
| P1 | Mes performances | Fait, point C validé le 22/12 | 1c404c2 | `PracticeCalendar` (jours de grâce, mois), `Performance`, `PerformanceRepository` et quatre cas d'usage. Cinq pages : FunPerf, FunPerfVide, FunPerfCal, FunPerfReussites, FunPerfChiffres ; pastille et ligne de la semaine sur l'accueil. La page des objectifs devient « Ma lecture ». |
| P2 | Badges | Fait, point C validé le 22/12 | 1c404c2 | `QuizBadge`, `BadgeRules` (seuils lus dans `regles.json`), `CheckBadgesUseCase`, `BadgeRepository` (table `quiz_badges`). Feuille « Nouveau badge » sur l'accueil du quiz. Même commit que P1 : pages, textes et accueil sont communs. |
| Q6 | Recette | Fait, point D validé le 22/12 | ecf6098 | Recette sur émulateur Android et simulateur iOS, cinq corrections (voir « Point d'arrêt D · fin de la phase 6 »). |
| U2 | Duel : versets et familles (demande du 22/12) | Fait | 942ea8f | « De quelle sourate vient cet extrait ? » : 139 extraits courts de Devine (facile et moyen), 97 sourates. `DrawDuelUseCase` fait tourner les familles. Thème « Tout mélanger ». Aucun contenu ni schéma modifié. |

### Point d'arrêt A · phase 6 (22/12/2026)

- **Fait** : Défi 3 vies (F1), base version 10. `fvm flutter analyze` vert ; suite complète : 1 507 tests réussis, seul l'échec connu `AyahPlayButton`. Contenu local `20261222-a2a3c309`, non publié ; `defi` reste coupé dans `regles.json`.
- **Vu sur simulateur** (copie du contenu avec `defi` ouvert) : base v9 qui avait servi passée en v10, avec sa progression ; partie perdue en trois erreurs, premier record à 1 ; partie avec chrono, temps écoulé, record battu à 2 en arrêtant la partie ; tuile « Ton record ».
- **Corrigé pendant la recette** : « 0 bonnes réponses », « RÉCIT DE IBRAHIM » sans élision, phrase d'accueil qui commençait par un chiffre. Ces trois textes sont revérifiés par les tests, pas à l'écran.
- **Vérifié par des tests, pas à l'écran** : mode Sans faute, partie de plus de 30 questions, 140 récits joués jusqu'au bout, app en arrière-plan (chrono qui continue, plus de 5 minutes), app fermée en pleine partie, erreur en révision le lendemain, 12 faits généraux en révision, sourate complétée par le Défi, 320 de large avec texte ×2.
- **Non vérifié** : Android, appareil réel, vibrations, lecteur d'écran réel.

### Point d'arrêt B · phase 6 (22/12/2026)

- **Fait** : Duel face à face (U1). `fvm flutter analyze` vert ; suite complète : 1 573 tests réussis, seul l'échec connu `AyahPlayButton`. Contenu local `20261222-ece2fa80` (avec `duel.chrono_s: 20`), non publié ; `duel` reste coupé dans `regles.json`.
- **Vu sur simulateur** (copie du contenu avec `duel` ouvert) : tuile, prénoms saisis puis proposés à nouveau, « Je suis prêt » des deux côtés, pause au bouton et par l'app en arrière-plan, un seul juste (+15), temps écoulé, fin 0 – 15, retour à « Je suis prêt » avec Revanche. En base : un Duel, `daily_activity.duels` à 1, aucune réponse ajoutée à la journée.
- **Corrigé pendant la recette** : libellé « Prénom » à cheval sur le champ ; référence du verset qui se lisait comme un temps.
- **Vérifié par des tests, pas à l'écran** : deux touchers dans la même image, même instant, égalité, revanche jouée jusqu'au bout, thème Sourates, bouton retour, portrait verrouillé puis rendu, écran allumé, les 435 questions à 320 × 640 avec texte ×2.
- **Non vérifié** : deux vrais joueurs, Android, appareil réel, iPad en écran partagé, lecteur d'écran réel.

### Point d'arrêt C · phase 6 (22/12/2026)

- **Fait** : Mes performances (P1) et badges (P2). `fvm flutter analyze` vert ; suite complète : 1 714 tests réussis, seul l'échec connu `AyahPlayButton`. Contenu local `20261222-1de59332`, non publié. Aucun changement de base.
- **Vu sur simulateur, base remplie** : feuille « 3 nouveaux badges » à l'ouverture du quiz, pastille et ligne de la semaine sur l'accueil, vue d'ensemble, calendrier de décembre et de novembre, questions par jour (14 et 30 jours), réussites, chiffres, lien vers « Ma lecture ».
- **Vu sur simulateur, base vide** : accueil « Jour 1 » et page « Ton premier jour t'attend ».
- **Corrigé pendant la recette** : le contenu passait sous l'heure en défilant ; « Commencer » n'était pas aligné à droite ; signes illisibles sur deux pièces de la page vide ; le lecteur d'écran lisait la semaine et le bouton de la page vide d'un seul bloc.
- **Vérifié par des tests, pas à l'écran** : jours de grâce, seuils des six badges, badge annoncé une seule fois, badge d'un jeu coupé, 320 de large avec texte ×2.
- **Test fragile corrigé** (`quiz_audio_download_queue_test`, phase 5) : il attendait une durée fixe et a échoué une fois pendant que le simulateur tournait. Il attend maintenant le résultat, avec les mêmes vérifications.
- **Non vérifié** : Android, appareil réel, lecteur d'écran réel, chiffres de lecture d'un vrai objectif (la base remplie n'en a pas : ils sont à 0).

### Point d'arrêt D · fin de la phase 6 et du plan du quiz (22/12/2026)

- **Fait** : recette (Q6). `fvm flutter analyze` vert ; suite complète : 1 719 tests réussis, seul l'échec connu `AyahPlayButton`. Contenu `20261222-1de59332`, publié le 22/12 après l'accord sur le point D ; base version 10.
- **Première recette sur Android** (émulateur, API 36, contenu servi en local avec tous les jeux ouverts) : premier chargement ; Défi avec chrono, temps écoulé et app fermée en pleine partie (record gardé) ; Duel entier avec deux doigts posés dans la même trame (réponses prises toutes les deux, +15 chacun, fin 45 – 15), égalité et revanche ; Mes performances ; récitation de Devine téléchargée et lue ; première question d'un récit en mode avion ; grille des 114 ; choix de la zone en mémorisation ; permission et rappel programmé pour 6 h 30 ; feuille « Tout recommencer ».
- **Corrigé pendant la recette** :
  - Les pages de progression restaient au jour de la veille quand l'app revenait au premier plan. Elles se rechargent maintenant (test du 31 décembre au 1er janvier).
  - Les réponses, les cases des 114 sourates et les boutons ronds des rappels n'annonçaient aucune action à TalkBack. Corrigé et testé ; à écouter sur un appareil.
  - Le contenu passait sous l'heure en défilant, sur l'accueil du quiz, le récit, la collection, la fiche d'une sourate, le Défi et l'épreuve. Un bandeau de la couleur de l'en-tête apparaît au défilement (`QuizStatusBar`).
  - Toucher le texte d'un réglage ne faisait rien, seul l'interrupteur réagissait. Toute la ligne répond.
  - `pumpUntilFound` (tests) attendait 300 tours et l'annonce des badges en demande 285 : un échec quand l'ordinateur était chargé. Limite portée à 1 000.
- **Vérifié par des tests, pas à l'écran** : écrans nouveaux à 320 de large et texte ×2, Duel à 320 × 640 avec toutes les questions gardées, changement de jour et de mois, contenu effacé par la remise à zéro, passage de la base v9 à v10 (vu aussi sur iOS au point A).
- **Non vérifié** : appareil réel, TalkBack et VoiceOver à l'oreille, son à l'oreille, vibrations, arrivée du rappel à l'heure, partage vers WhatsApp, épreuve et partie de mémorisation jouées sur Android, versions d'Android plus anciennes, iPad.

#### Bilan du quiz

| Phase | Contenu | État |
| --- | --- | --- |
| 1 et 2 (1.5.0) | Récits, question du jour, manche rapide, révision, médailles, rappel | Codé, ouvert dans `regles.json` |
| 3 (1.6.0) | Récitation, Après l'écoute, Devine la sourate | Codé ; Après l'écoute ouvert, Devine coupé |
| 4 (à part) | Rappels et invocations | Codé, coupé |
| 5 (1.7.0) | Collection des 114, épreuve et médailles, mémorisation, juz hors connexion | Codé, coupé |
| 6 (1.8.0) | Défi, Duel, Mes performances, badges | Codé ; Défi et Duel coupés, performances et badges toujours visibles |

Tout est sur `feat/quiz`, jamais poussé. La tuile « Quiz » elle-même reste cachée tant que `quiz_enabled` n'est pas dans le Gist.

#### Bordures des cartes (22/12/2026, retour de Saliou sur téléphone)

Les cartes du quiz n'ont plus de bordure, comme celles du reste de l'app (écart voulu avec les maquettes). Style unique dans `lib/presentation/widgets/quiz/quiz_card.dart` : `QuizGameCard`, `quizCardDecoration`, `quizChoiceDecoration`.

- **Bordure gardée quand elle dit quelque chose** : le choix fait, les réponses d'une question ou d'un duel (juste, fausse), l'anneau d'or d'une sourate avec médaille, les jours du calendrier, les boutons secondaires (« Plus tard »).
- Boutons « Un coup de pouce ? » : fond jaune plus soutenu à la place de la bordure.
- Choix posés sur du blanc (moment du rappel, période du graphique) : fond crème, sinon ils disparaissent.

#### Devine la sourate : écran commun (22/12/2026, retour de Saliou)

- Devine utilise `QuizQuestionView` comme les autres jeux : réponses A/B/C en relief avec le nom arabe, barre de progression, série, panneau de résultat. L'explication de l'extrait (`note` du pack) et la référence s'affichent enfin après la réponse. Écart voulu avec FunDevine.
- Le verset est dans `QuizVerseBox` : fond crème, police du mushaf, signe de fin de verset, sans numéro (il aiderait à deviner) ; sans traits en haut et en bas (demande de Saliou). La révision d'un extrait de Devine l'utilise aussi.
- Mode écoute : « Rejouer » reste possible après la réponse.
- Clés `devine.bonne_reponse`, `mauvaise_reponse`, `a_revoir`, `continuer` et `quitter` : plus utilisées par cet écran, gardées dans le pack.

#### Ce qui reste avant chaque sortie

La liste à cocher est dans `A-FAIRE-SALIOU.md`. En résumé :

| Avant d'ouvrir | Bloquant |
| --- | --- |
| La première version avec le quiz | Contenu publié le 22/12 ; recette sur un iPhone et un Android réels, numéro de version, stores |
| Devine | Conditions d'Islamic Network et d'EveryAyah, écoute sur appareil |
| Rappels et invocations | Relire les 495 rappels non vérifiés ; anglais et arabe à faire relire avant d'ouvrir ces langues |
| Collection, Défi, Duel | Relire les 63 sens de noms du pack `sourates` (numéros et noms déjà contrôlés par script) |
| Épreuve, mémorisation | Recette sur appareil |

**Proposition** : le code est complet et chaque jeu s'ouvre à distance. Une seule version sur les stores peut donc tout contenir, au lieu de quatre (1.5.0 à 1.8.0) ; les jeux s'ouvrent ensuite un par un en publiant le contenu. **Validée par Saliou le 22/12 : une seule version.** Liste à suivre : `A-FAIRE-SALIOU.md`, réécrit pour cette version unique.

## Parcours de maîtrise d'une sourate (23/12, demande de Saliou)

Proposition : `PROPOSITION-MAITRISE-SOURATE.md`. La médaille d'une sourate doit prouver que le joueur connaît la traduction de tous ses versets. Le parcours remplace l'épreuve, jamais ouverte sur les stores.

### Règles M1 à M8

| # | Règle | Réponse |
| --- | --- | --- |
| M1 | La médaille demande une confirmation un autre jour, même pour 3 versets | Validée (23/12) |
| M2 | Écoute proposée à chaque verset, jamais obligatoire | Validée (23/12) |
| M3 | Ordre conseillé à partir d'An-Nas, toutes les sourates ouvertes | Validée (23/12) |
| M4 | Numéro, nom et sens de la sourate plus exigés avant de commencer | Sans réponse : recommandation appliquée, à valider |
| M5 | Une médaille gagnée ne se perd pas | Déjà décidé en phase 5 (Q8) |
| M6 | Les erreurs du parcours ne vont pas dans la révision générale | Sans réponse : recommandation appliquée, à valider |
| M7 | L'épreuve est remplacée ; nouvel identifiant distant `maitrise`, `epreuve` reste fermée | Sans réponse : recommandation appliquée, à valider |
| M8 | Avant ou après la sortie | **Changée (23/12) : la sortie du quiz attend le parcours** |

### État des tâches

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| P1 | Étapes, questions et règles, sans écran | Fait, point A à valider | ffabcda | `MasteryCatalog`, `MasteryPlan`, `MasteryGenerator`, `VerseMastery`, `MasterySeries` (`mastery.dart`, Dart pur), `MasteryRules` lues dans `regles.maitrise`. Pack `epreuve` : les 6 236 traductions et `lettres_isolees`. 18 tests d'acceptation sur le vrai contenu, 1 de réglages. |
| P2 | Base version 11 et enregistrement | Fait (24/12) | d2c2dad | Table `quiz_mastery`, une ligne par savoir (`verset:67:3`, plus tard `numero:67`). `recordAnswer` y écrit l'état et la médaille dans la transaction de la réponse ; ce qui n'est pas su revient en fin de partie, ajouté dans la même transaction. Entretien (I3) : `check_step`, `check_on`, 30, 90 puis 180 jours (`regles.maitrise.entretien_jours`), dix versets au plus par contrôle ; une erreur redemande le verset le lendemain, sans toucher à la médaille. Confirmation par vingt versets au plus. Une partie finie perd ses textes quand la suivante commence. Migrations testées depuis v4, v5, v6, v8, v9 et v10 |
| P3 | Écrans | Fait (24/12) | ef31319 | Quatre pages : la sourate et ses étapes, la découverte verset par verset (arabe, traduction, écoute, explication en wolof), la partie, la fin (étape apprise, versets confirmés, médaille, versets à reprendre). Un verset est découvert dès qu'il est affiché. La partie montre « 3 versets sus sur 7 » au lieu des points, et les quatre choix en arabe dans le sens français → arabe. Le dernier résultat reste affiché pendant l'ouverture de la page de fin (tous les jeux). Parcours testé de bout en bout sur deux jours |
| P4 | Accueil du quiz, collection, sourate suivante, retrait de l'ancienne épreuve | Fait (24/12) | `d0dc1cb` | Carte « Apprendre une sourate » en tête des jeux ; fiche de la sourate : la médaille et « Apprendre ses versets », sans exiger les autres savoirs (M4) ; « Mes médailles » et image partagée tirées du parcours (versets, étapes, jours). Fonction distante `maitrise` à la place d'`epreuve`, qui reste fermée. L'ancienne épreuve est retirée : écrans, cas d'usage, 61 textes et ses réglages ; ses tables restent, vides, et « Tout recommencer » les vide toujours. « Tout recommencer » annonce les versets appris, et ne dépend plus du contenu installé. Trois pages du parcours ajoutées aux tests de tailles et de thème sombre |
| P5 | Maîtrise des numéros (N1 à N4) | Fait (24/12) | `edb4be8` | Les 114 sourates par groupes de six (`regles.maitrise.sourates_par_groupe`) : lire, s'exercer dans les deux sens parmi des voisines (à quatre numéros au plus), puis un autre jour taper le numéro sur un clavier de l'app. Une sourate rejoint la collection avec son numéro confirmé et n'en sort jamais (N1, N4) ; une bonne réponse du Défi la marque seulement « en cours » (N2) ; le sens des noms garde son entraînement, sans être exigé (N3). Contrôles après 1, 3 puis 6 mois, comme les versets. Même table, mêmes règles et mêmes pages de résultat que les versets : `MasterySessions`, `RecordMasteryAnswerUseCase` et `mastery_widgets.dart` sont partagés. La page de la collection mène au prochain travail du jour. « Demi-collection » ne compte plus que les numéros sus ; nouveau badge « Collection complète » (114). Les tests d'acceptation de la règle des trois savoirs (phase 5) et des sourates gagnées au Défi (phase 6) sont remplacés par ceux de N1 à N4. Pas de fonction distante de plus : le jeu suit `collection` |

### Point d'arrêt A · parcours de maîtrise (23/12/2026)

- **Fait** : P1. `fvm flutter analyze` vert ; suite complète : 1 854 tests réussis, aucun échec. Contenu local `20261223-2f0ccd36`, non publié (packs `epreuve` et `regles` changés).
- **Vérifié sur les 114 sourates** : 6 122 versets à savoir, chacun dans une étape et une seule ; dans les deux sens, une seule bonne réponse et jamais deux propositions semblables ; mauvaises réponses de la même sourate, sauf une dans 103, 108 et 110 ; médaille en deux jours, avec le nombre de questions annoncé, pour qui sait tout.
- **Vérifié par simulation** : 1 000 joueurs qui répondent au hasard à Al-Mulk pendant cinq jours, aucune médaille.
- **À savoir** : quatre refrains ont deux formulations françaises selon l'endroit (5:10 et 5:86, 26:153 et 26:185, 37:40 avec 37:128 et 37:160), pour un arabe identique à la voyelle près. Le verset n'est demandé qu'une fois, avec la formulation de sa première place ; « Découvrir » montre les deux.
- **Limite vue sur An-Nas** : dans une très courte sourate, un mot reconnu suffit parfois (« djinn » en 114:6). C'est le prix de propositions prises dans la même sourate ; la confirmation du lendemain reste demandée.

## Garder la progression (24/12, demande de Saliou)

Proposition : `PROPOSITION-SAUVEGARDE-PROGRESSION.md`.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| S1 | Sauvegarde automatique du téléphone | Fait | f5c45b3 | Android : `res/xml/data_extraction_rules.xml` et `backup_rules.xml` ne prennent que la base et les réglages. iPhone : `BackupExclusions` exclut à chaque lancement ce que l'app sait retélécharger. `DownloadedFilesCheck` oublie les sourates dont les fichiers ne sont pas revenus. Essayé sur émulateur et simulateur |
| S2 | Fichier de sauvegarde | Fait (24/12) | `2120400` | Paramètres, « Sauvegarde de ma progression ». Le fichier (`coran-wolof-<date>.backup`) est une base de l'app compressée : tables de `BackupContents.tables`, réglages choisis un par un, jamais l'audio ni l'accord sur les statistiques. Version, intégrité et tables vérifiées avant de toucher au téléphone ; tout est remplacé en une seule transaction, ou rien. L'app se rouvre d'elle-même à l'accueil (`AppRestart`). Un ancien fichier est mis à jour par les migrations de l'app, un fichier plus récent est refusé. Rappel discret sur la page d'une médaille et à la fin d'un khatm, si aucun fichier depuis 30 jours. Nouvelle table : la ranger dans `BackupContents`, un test l'exige |

**Vérifié pour S2 (24/12)**
- Du simulateur iPhone à l'émulateur Android, puis d'Android à l'iPhone : les tables comparées sont identiques, ligne pour ligne. Fichier de 38 Ko. Fichier coupé : refusé, rien n'a changé.
- Trouvé par les tests, corrigé : un fichier coupé près de sa fin était accepté (le décodeur gzip ne dit rien) ; la table `reminder_daily` manquait à la liste.
- `file_picker` 11.0.3 ne compile pas avec les réglages Android du projet (Kotlin intégré coupé) : règle ajoutée dans `android/build.gradle.kts`. Les versions 12 et suivantes demanderaient de changer `share_plus` et d'autres.
- `file_picker` contient des fonctions photo et musique que l'app n'utilise pas : Apple demande de les déclarer (`Info.plist`). `file_selector` (équipe Flutter) éviterait la règle Android et ces déclarations ; à décider par Saliou, seul `BackupFiles` changerait.
- Pas essayé : version publiée (release) sur un vrai téléphone.

## Améliorations validées (24/12)

Proposition : `PROPOSITIONS-AMELIORATION.md`.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| I1 | « Signaler une erreur » | Fait (24/12) | `2c65df8` | Bouton discret (`QuizReportButton`) à la fin du résultat de chaque jeu, sauf le Duel (deux joueurs s'enchaînent) et les bonnes réponses du Défi (une seconde à l'écran). Il ouvre un e-mail prérempli vers l'adresse publique de l'app : identifiant de la question, énoncé, réponse attendue, verset, version du contenu et de l'app. Rien ne part sans la personne. Sans messagerie, le texte est copié et l'adresse affichée. L'adresse, écrite dans trois pages, n'est plus qu'à un endroit (`core/config/contact.dart`) |

## Recette de la nuit du 24/12

- Suite complète : 1 969 tests réussis, aucun échec ; `fvm flutter analyze` vert. Après ce passage, une seule retouche (l'anneau de la collection, muet pour les lecteurs d'écran), vérifiée par 54 tests de pages.
- Simulateur iPhone, thème sombre, contenu local avec tous les jeux ouverts : Al-Falaq (découvrir, mauvaise réponse, signaler), numéros 1 à 6 (mauvaise réponse, page de fin, retour à la collection), Al-Baqara (liste des étapes et première découverte, sans attente visible), sauvegarde et restauration.
- Émulateur Android : installation, restauration du fichier de l'iPhone, création d'un fichier. Les parcours n'y ont pas été joués.
- App « Quiz TEST » reconstruite le 24/12 au matin (version release, `maitrise` ouverte, `epreuve` fermée) : sur l'émulateur Android, parcours, signalement, création et restauration d'un fichier marchent.
- Pas fait : vrais téléphones, sauvegarde Google de la nuit, VoiceOver et TalkBack à l'oreille.

## Noms arabes longs des récits (24/12)

- Vu sur le Galaxy A16 : « أصحاب الكهف » coupé dans la carte des récits de l'accueil du quiz. Même cause ailleurs : coupé aussi dans la grille des récits, et trop large dans la carte du récit en cours, Mes performances et la fin de révision (débordement avec un très grand texte).
- Corrigé par `ArabicName` (`lib/presentation/widgets/quiz/arabic_name.dart`) : le nom rétrécit au lieu d'être coupé, un mot par ligne dans une vignette. **L'utiliser pour tout nom arabe de récit.** Test : `recit_names_test.dart`, avec les deux noms les plus longs.
- Fin de révision, écran de 320 × 568 et texte doublé : l'en-tête prenait toute la page et poussait « Terminer » dehors. Il défile maintenant avec les réponses, comme à la fin du Défi. Test dans `quiz_screen_sizes_test.dart`.

## Quiz en anglais (24/12, demande de Saliou)

Proposition : `PROPOSITION-TRADUCTIONS.md`. **Codé et traduit, fermé** : `langues` vaut `["fr"]` dans `regles.json`. À n'ouvrir qu'après une relecture humaine (décision L3).

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| T1 | Le quiz dans la langue de l'app | Fait (24/12) | `5097f02` | `QuizLanguageUseCase` : la langue de l'app si `langues` la contient, sinon le français. Les dépôts de contenu lisent les packs dans cette langue ; un texte qui manque reste en français. Verset en anglais : Saheeh International, du package `quran`. Dates, tailles et accords suivent la langue (`quiz_day_format.dart`, `agreeWithName`). La progression ne dépend pas de la langue, et une partie commencée garde la sienne. App en anglais ou en arabe, quiz en français : l'accueil du quiz le dit. Ses pages restent de gauche à droite quand l'app est en arabe |
| T2 | Textes anglais | Fait (24/12), **à relire** | `da8c4f5` | 806 textes d'écran, 33 manches et 280 questions des récits, 432 questions sur les sourates. `GLOSSAIRE-EN.md` (noms et mots choisis), `A-RELIRE-EN.md` (choix à confirmer, et 10 points faibles du français trouvés en traduisant) |
| T4 | Notes de « Devine la sourate » | Fait (24/12), **à relire** | `8f65c68` | 335 notes (`devine/traductions/devine_en.json`), lues sous le résultat, en révision et au Duel. Oubliées par T2, vues sur l'émulateur ; un essai cherchait bien des mots français, mais avant la réponse seulement |
| T3 | Contrôles | Fait (24/12) | `da8c4f5` | `build_content.py` signale un texte non traduit ou dont le français a changé depuis : avertissement tant que la langue est fermée, erreur une fois ouverte |

- **Écart avec la proposition** : un seul réglage, `langues` à la racine de `regles.json`, au lieu de `jeux.<jeu>.langues`. Tous les jeux partagent les mêmes textes et le même accueil : ouvrir un jeu à la fois mélangerait deux langues sur un écran. Les rappels gardent leur propre réglage.
- 21 questions « Quelle est sa traduction ? » sont écartées en anglais seulement : leurs versets se lisent pareil dans Saheeh (52:25 et 37:50), il y aurait deux bonnes réponses.
- Corrigé au passage, en français : « Récit de Gens de la caverne » devient « Récit des Gens de la caverne » (de même « avec les », « sur les »).
- Vérifié : chaque écran du quiz ouvert en anglais, petit téléphone et grand texte, sans mot français ni débordement ; la médaille d'une sourate obtenue dans les deux langues.
- Pas vérifié : la lecture par une personne, et l'anglais sur un vrai téléphone.
- **Français corrigé** (`9d2b284`, accord de Saliou le 24/12) : les 10 points faibles trouvés en traduisant, soit 14 questions des récits et une note de « Devine ». Motif et ancien texte dans `revue_finale`. Dans 20 autres questions des récits, la bonne réponse est nettement la plus longue ; laissées telles quelles : sur les 280, elle est la plus longue 29 % du temps, moins qu'au hasard.
- **Plus d'oubli silencieux** (T4) : `build_content.py` parcourt chaque pack et signale tout texte français sans anglais à côté, sauf les champs nommés dans `SANS_ANGLAIS` (codes, textes jamais affichés, versets). Ces notes étaient le seul oubli. Et le test des écrans en anglais répond maintenant à la question, puis relit l'écran.

## Animations du quiz (24/12, demande de Saliou)

Proposition : `PROPOSITION-ANIMATIONS.md`. Le point d'arrêt prévu après N1 est levé : Saliou n'avait pas encore le temps d'essayer et a demandé de continuer (24/12). Le style reste à juger sur ses téléphones ; toutes les durées sont dans `QuizMotion`, il se règle à un seul endroit.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| N1 | Écran de question, partagé par dix jeux | Fait (24/12), style à valider | `04cec89` | Le bouton s'enfonce et reste enfoncé 0,3 s, puis la couleur le remplit depuis sa lettre, remplacée par une coche ou une croix qui se dessine. Faux : le cadre tremble, puis la bonne réponse s'allume. La carte se replie, le panneau monte, son titre rebondit, le « x2 » saute. Question suivante : l'ancienne glisse dehors, la carte puis les réponses arrivent l'une après l'autre, l'anneau doré glisse d'un point à l'autre |
| N2 | Pages, accueil, fins de partie, médailles et badges | Fait (24/12), style à valider | `092a553` | Une page s'ouvre depuis la tuile, la médaille ou la case touchée, et s'y referme au retour (`QuizPageRoute`) ; un résultat arrive en fondu. L'accueil et les fins de partie arrivent bloc par bloc (`QuizStage`), les scores montent, les barres se remplissent. Nouvelle médaille : la pièce fait deux tours, les rayons s'ouvrent, les confettis tombent, 2 s en tout |
| N3 | Parcours, numéros, Défi, Duel | Fait (24/12), style à valider | `df83fbc` | Parcours : l'anneau de l'étape en cours se remplit, sa pastille saute quand elle change d'état, la barre dorée avance. Numéros : le chiffre tapé saute, la case d'une sourate gagnée se retourne. Défi : le cœur perdu se brise en deux, le cadre du score s'allume une fois au record. Duel : une pièce part du milieu et rejoint le score du joueur |
| N4 | Sons : bonne réponse, erreur, médaille | Fait (24/12), à écouter sur téléphone | `14dfaa6` | La goutte d'eau, choisie par Saliou parmi huit versions par moment (`sons/make_sounds.py`). Réglage « Sons » dans les réglages du quiz, **éteint par défaut** (Saliou, 24/12) ; l'allumer fait entendre la bonne réponse. Les onze jeux de l'écran de question, le Duel (un seul son pour les deux joueurs) et les deux pages de nouvelle médaille |

- **Versets** : dans une question sur un verset, tout passe en fondu. Le verset et sa traduction ne bougent jamais, même quand le cadre de la réponse tremble ; l'ancien a disparu avant que le nouveau arrive. Un test suit leur position image par image.
- **Jamais d'attente** : la réponse est enregistrée au toucher, avant l'animation. Le résultat est en place après un peu plus d'une demi-seconde, et un toucher passe la suite.
- Parcours et mémorisation, où le résultat remplace les réponses : suspense de 0,2 s, puis les couleurs 0,3 s, puis le résultat. Avant, on ne voyait jamais sa réponse devenir verte ou rouge.
- « Réduire les animations » : plus de suspense, plus de mouvement, seulement un fondu. Android et iPhone ont chacun leur réglage ; Flutter n'annonce que celui d'Android dans `MediaQuery`, `QuizMotion.reduced` lit les deux.
- Défi et Duel : le temps part quand la question est en place. Dans le Duel, une réponse donnée pendant l'arrivée compte quand même.
- L'ancienne question qui s'en va est une image (`QuizSwap`), pas un second exemplaire des widgets : rien n'est lu deux fois par un lecteur d'écran, et une récitation s'arrête avec sa question.
- **Pages** : la page est découverte par un cadre qui s'agrandit, elle n'est ni agrandie ni déplacée, car elle peut montrer un verset. Une page ouverte par un bouton garde la transition du téléphone, et le geste retour de l'iPhone aussi. Au retour, l'accueil ne rejoue pas son arrivée.
- **Bilans** : la page du jeu a disparu avant que son bilan arrive, deux textes ne se lisent jamais l'un à travers l'autre (vu et corrigé sur l'émulateur).
- **Fins de partie** : un toucher met tout en place. Avec un lecteur d'écran, le score s'affiche tout de suite à sa valeur : il lirait sinon un nombre intermédiaire.
- **Médaille** : le dos de la pièce n'a pas de nom, un nom arabe n'est donc jamais vu à l'envers. Un test le vérifie image par image. L'image à partager reste fixe.
- **Confettis** : nouvelle médaille, badge, record, sourates gagnées. Ceux de la victoire au Duel, prévus par la maquette, restent fixes. Rayons : médailles seulement.
- Vérifié sur l'émulateur Android, filmé image par image : accueil, ouverture depuis une tuile, cœur perdu et fin du Défi, six sourates gagnées, un point au Duel. La pièce de la médaille n'a été filmée que dans un test. **Pas vérifié** : iPhone, badges, victoire au Duel, vrais téléphones.
- Trouvé en passant : en anglais, les lettres des jours restaient « L M M J » sur l'accueil et dans les performances. Elles suivent maintenant la langue du quiz.
- Pas mesuré : la fluidité en mode profil sur le Galaxy A16.
- **Sons, sans toucher au lecteur** (crainte Q6 de la phase 2 : un son qui coupe le tafsir) : `QuizSounds` passe par un canal natif à part. Android : `SoundPool`, qui ne demande jamais le focus audio, au volume des médias, muet en mode silencieux ou vibreur. iPhone : sons système, qui suivent le bouton silencieux et le volume de la sonnerie, et ne changent pas la session audio. Aucune dépendance ajoutée.
- **Jamais pendant une récitation** : `QuizSounds.isReciting` regarde le lecteur du quiz et celui du tafsir avant chaque son.
- Le réglage est gardé par « Recommencer à zéro », comme les vibrations, et suit la sauvegarde de la progression. Textes `reglages.sons` et `reglages.sons_texte` : prévus depuis la phase 2, déjà dans le contenu et traduits, rien à republier pour eux.
- Un test des réglages attendait l'absence de « Sons » (décision pas encore prise) : il vérifie maintenant qu'il est là, éteint.
- Sons, vérifié : 2 109 tests ; sur l'émulateur Android, dans le journal audio du système : aucun lecteur créé tant que le réglage est éteint, un départ par réponse une fois allumé, aucun en vibreur, en silencieux ou pendant la récitation d'un verset, aucune demande de focus. Sur simulateur iPhone : les trois sons sont acceptés et lancés, l'arrêt aussi. **Pas vérifié** : l'écoute (un agent n'entend pas), la médaille dans l'app complète, le bouton silencieux de l'iPhone, les vrais téléphones.

## « Comprendre ma prière » (24/12, choix de Saliou pour le Ramadan)

Proposition : `PROPOSITION-RAMADAN.md`, B.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| PR1 | Objectif, page, tuile, carte d'accueil, médaille | Fait (24/12), à essayer sur téléphone | `1fec615` | `PrayerGoal` rassemble les parcours de 11 sourates, sans rien enregistrer. Page `PrayerGoalPage`, tuile `home-prayer` de l'accueil du quiz, carte `HomePrayerGoalCard` de l'accueil de l'app (Ramadan seulement). Contenu `20261224-a371bc00`, pas publié. |

- **Ouverture** : `jeux.ma_priere` (vague 3), et `maitrise` ouverte aussi. Fermé, l'objectif disparaît partout ; les médailles déjà gagnées restent.
- **Le rythme** : ce qui reste, divisé par les jours du mois moins deux (un verset se confirme un autre jour, et le mois peut avoir 29 jours). Il suit la date de début réglée par la personne. Un test joue le mois entier à ce rythme : les onze sourates sont gagnées à temps.
- **Sourate suivante** : après une sourate de l'objectif, la suivante est la prochaine de l'objectif sans médaille, puis la règle habituelle.
- **Deux tuiles, deux sujets** : tant que l'objectif est ouvert, « Apprendre une sourate » ne parle que des autres sourates, à partir d'Al-Humaza. Les deux affichaient sinon la même ligne.
- `LoadMasteryUseCase.several` lit les noms des sourates une seule fois : l'accueil du quiz y gagne aussi.
- L'image partagée montre « الصلاة » sur la pièce, écrit par Claude, comme les textes arabes `prayerGoal*` de l'accueil : à relire.
- Vérifié sur l'émulateur Android avec « Quiz TEST », hors saison puis avec un Ramadan simulé dans une copie à part : carte de l'accueil, rythme, place de la tuile, retour au quiz, médaille d'An-Nas déjà gagnée comptée.
- **Pas vérifié** : iPhone et vrais téléphones.

## Lecture libre dans « Ma lecture » (24/12, I6)

Demandé par Saliou le 07/11, reporté après la 1.4.0. Jusqu'ici, lire le Mushaf sans objectif ne laissait aucune trace.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| I6 | Lecture libre comptée | Fait (24/12), à essayer sur téléphone | `68f3d09` | `FreeReadingRepository` et `FreeReadingCubit` ; le Mushaf compte aussi les pages lues sans objectif. « Ma lecture » : carte « Aujourd'hui », barres en deux couleurs. « Tous mes chiffres » du quiz suit. Contenu `20261224-0de92dfe`, pas publié (deux textes). |

- **La base ne change pas** (version 11) : une ligne par jour dans la table existante `reading_sessions`, identifiant `free-AAAA-MM-JJ`, `goal_id` vide. Elle suit donc déjà la sauvegarde. `getAllSessions()` laisse ces lignes de côté : aucun écran des objectifs ne les voit.
- **Une page compte une fois par jour**, et une page déjà comptée ce jour-là dans un objectif ne l'est pas deux fois. Mêmes règles que dans un objectif : même durée minimale, même réglage pour l'arrêter, marquage à la main et retrait depuis la feuille « Lecture ».
- **Rien de gênant à l'écran** : pas de message « page pas comptée » en lecture libre. En bas du Mushaf, « 3 pages aujourd'hui » apparaît après la première page.
- Un temps passé sans aucune page lue ce jour-là n'est pas gardé.
- Série, moyenne, meilleur jour, total et temps comprennent la lecture libre. « Par objectif » disparaît quand il n'y a pas d'objectif.
- Le test « nothing is tracked in free reading » décrivait l'ancienne règle : il vérifie maintenant la nouvelle.
- **Pas compté** : relire, dans un objectif suivi, une page déjà validée dans cet objectif (règle d'avant, inchangée).
- La sauvegarde en tient compte : sans cela, restaurer un fichier affichait « Ce téléphone n'a pas encore de progression » à une personne qui ne lit que librement.
- Corrigé au passage : en arabe, les barres allaient de gauche à droite alors que leurs dates vont de droite à gauche.
- Textes arabes écrits par Claude (`statsSubtitle`, `freePagesToday`, `statTodayPages`, `statIn*`, et trois phrases changées) : à relire.
- Vérifié : 2 180 (quatre, trop longs sur un ordinateur très chargé, relancés seuls) tests, et l'app « Quiz TEST » sur l'émulateur Android, en anglais et en arabe : page lue comptée, page tournée vite ignorée sans message, feuille « Lecture », « Ma lecture », app fermée puis rouverte. Pages vues aussi en images : clair, sombre, Ramadan, petit écran avec grand texte.
- **Pas vérifié** : iPhone et vrais téléphones ; le passage de minuit et la lecture sur deux pages, par des tests seulement.

## La maîtrise à l'oreille, en wolof (26/12, I4)

Demandée par Saliou une fois la découpe des 6 236 versets finie. Ce que la personne voit et les choix faits : `PROPOSITION-MAITRISE-OREILLE.md`.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| I4 | Apprendre une sourate en écoutant sa traduction en wolof | Fait (26/12), à essayer sur téléphone | `62d4fc6` | `MasteryWay` (en lisant, à l'oreille), clés `oreille:67:3` dans `quiz_mastery`. Page `SurahSoundGate` (audio à télécharger), `VerseClipCue` et `VerseClipChoices` (questions), `QuizClipPlayer` (lecture). Contenu `20261226-d3d1d019`, pas publié. |

- **Dépend du mode « Wolof seul »** (`PROPOSITION-WOLOF-SEUL.md`, étape W2) : `WolofOnlyAudioDataSource` prépare les petits fichiers. Ce code n'est pas compilable sans lui.
- **La base ne change pas** (version 11), et l'audio existant non plus.
- **Médaille** : une sourate se gagne d'un côté ou de l'autre. « Comprendre ma prière » et les réglages comptent un verset une seule fois, su d'un côté ou des deux.
- **Le parcours s'ouvre** du côté où quelque chose attend aujourd'hui, sinon du côté utilisé la dernière fois. `LoadMasteryUseCase.several` suit la même règle pour l'accueil.
- **Trois traductions à écouter**, toutes de la sourate : vérifié pour les 6 122 versets à savoir.
- Corrigé au passage : un titre arabe (« الإخلاص ») se coupait en deux lignes sur un petit téléphone avec un grand texte ; il rétrécit.
- `quizScreens` accepte deux états d'une même page : ce qui suit une espace dans la clé ne sert qu'aux tests.
- Vérifié : 2 337 tests, et l'app d'essai sur l'émulateur Android avec le vrai audio d'Al-Humaza.
- **Pas vérifié** : personne n'a écouté dans l'app ; iPhone, vrais téléphones, longue sourate, appel pendant une question, lecteurs d'écran.

## Préparer la relecture et l'essai (26/12, I1, I2 et I5)

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| I1b | Pages de relecture du contenu | Fait (26/12) | `2f8c9f4` | `python3 docs/quiz/tools/relecture.py` crée 7 pages dans `build/relecture/` : 63 sens de noms et 12 questions générales, 495 rappels en 5 parties, et les 23 mots d'Al-Fatiha. La personne marque « Juste », « À corriger » ou « Pas sûr », puis envoie ses remarques en texte. Rien ne change dans le contenu : les corrections se font à la main. |
| I2 | Guide de l'essai avec 10 à 20 personnes | Écrit (26/12), l'essai attend Saliou | `2f8c9f4` | `ESSAI-PUBLIC.md` : qui inviter, étapes, message, questionnaire, ce qui décide. |

- Les 23 mots (`relecture/mots-al-fatiha.json`) sont un **brouillon** : mots et nombre de fois pris de quran.ai, sens français écrits par Claude. Rien n'entre dans l'app.

## Plusieurs récitateurs (27/12)

Demandé par Saliou : dans l'audio d'Imam Sarr, le ton de l'arabe change, le wolof est clair. Neuf récitateurs à terme, chacun en « Coran et wolof » ou « Coran seul ». Plan validé (version 3) : `PROPOSITION-RECITATEURS.md`.

| ID | Tâche | Statut | Commit | Notes |
| --- | --- | --- | --- | --- |
| RC1 | Pilote Basfar, sur l'ordinateur et l'émulateur | Fait (27/12). **Arrêt A passé le 27/12** : réglage 1, partage vidéo permis | `6142c8a` | `recitateurs/preparer.py`, `verifier.py`, `ecouter.py`. Rien dans l'app, rien en ligne. |
| RC2 | Le code complet, avec Basfar entier | Codé (27/12), **arrêt B** : l'essai sur les deux téléphones | `3866a2d` | Essayé sur l'émulateur seulement. Basfar en ligne, réponse d'EveryAyah attendue : voir « La licence ». |
| RC3 | Deuxième voix, Al-Husary | Attend l'essai sur les deux téléphones | | |
| RC4 | Les sept autres voix | Attend l'arrêt C | | |

**Le collage marche** : les octets de l'arabe, puis ceux du wolof, font un seul mp3 correct. Mesuré sur 127 versets (sourates 1, 36, 67, 112, et 2:1, 2:282, 9:1) :
- durée lue par l'app : juste à 1 ms près sur les fichiers collés ; 2:282 fait 5 min 45 s ;
- Android (émulateur, son réellement envoyé au haut-parleur, 9 versets) : durée juste, on avance droit dans le wolof, le dernier mot est joué ;
- moteur d'Apple (sur le Mac, 8 versets) : durée juste, avance sans décalage, pas de clic au collage ;
- début du wolof : au même endroit que la coupe d'origine pour les 127 versets ;
- vidéo (`VerseVideoBuilder` sur l'émulateur) : 2:282, 112:1 et trois versets à la suite vont jusqu'au dernier mot.

**Contrôle des voix** : 9 copies coupées exprès, 9 signalées. Sur les 127 versets de Basfar, un seul doute, 2:1, dont la durée est normale (« Alif Lam Mim »).

**Volume** : Basfar est 3 à 5 dB sous le wolof, et change de 12 dB d'un verset à l'autre dans Ya-Sin. Deux réglages à comparer : un volume par sourate (`basfar`), ou les écarts réduits de moitié (`basfar-egal`, conseillé). La page d'écoute fait entendre les deux.

**Pas vérifié** : l'écoute par une personne ; l'iPhone et le Galaxy A16 ; les 6 109 autres versets de Basfar.

### RC2 : le code et Basfar entier (27/12)

**Choix de Saliou à l'arrêt A** : réglage 1, le volume d'origine d'un verset à l'autre. Rien à corriger dans les dix autres versets. Partage vidéo permis avec cette voix.

**La licence, à trancher avant de publier Basfar.** La proposition disait qu'EveryAyah n'écrit rien sur le droit de republier. C'est faux : l'archive de Basfar contient une page `000_license.html`. Elle dit que l'usage de ces mp3 n'est permis qu'en respectant une licence, à l'adresse `versebyversequran.com/site/license`. Cette page n'existe plus et son texte n'a pas été retrouvé. Le premier accord de Saliou a été donné avant de le savoir. Le wolof d'Imam Sarr n'est pas concerné.

Vérifié à sa demande le 27/12 : la même note est dans l'archive des neuf voix. Aucune page d'EveryAyah n'interdit ni n'autorise la republication ; versebyversequran.com est aujourd'hui le même site, sans page de licence. À côté : quranicaudio.com permet l'usage personnel, pas commercial ; alquran.cloud écrit que les récitations restent la propriété des récitateurs.

**Message envoyé à EveryAyah par Saliou le 27/12**, pour les neuf voix. Relance prévue le 10 janvier.

**Basfar publié le 27/12**, sur décision de Saliou, sans attendre la réponse : aucune app sortie ne lit encore cette voix. `recitation-basfar-v1` dans `wolof_quran_content`, 114 archives comparées une à une. Les huit autres voix ne sont pas publiées.

**Basfar retiré le 28/12**, sur l'accord de Saliou : EveryAyah appartient à Quran Foundation, dont les règles interdisent de recopier les fichiers. Retiré du catalogue (`algo-practice`, PR 15), puis la release et son tag supprimés, puis les copies du Mac (sources, versets préparés, archives, listes, page d'écoute). Le wolof n'a pas bougé (114 archives). La suite : `PROPOSITION-QURAN-FOUNDATION.md`.

**Ce qui était prévu si EveryAyah refusait**, fait le 28/12 :
1. enlever `basfar` de `availability.json` (dépôt `algo-practice`), l'app revient alors à Imam Sarr ;
2. `gh release delete recitation-basfar-v1 --cleanup-tag -R saliouseck2009/wolof_quran_content` ;
3. chercher une autre source.

Le wolof (`wolof-imamsarr-v1`) reste. Les copies déjà téléchargées ne se reprennent pas : une raison de ne pas sortir l'app avec Basfar avant la réponse.

**Le corpus de Basfar** (6 236 versets et 112 basmalas) :
- chaque verset écouté par le modèle au début et à la fin : aucun ne manque ; 73 doutes, tous expliqués (façons d'écrire, lettres isolées, réverbération) ;
- le milieu des 1 013 versets longs aussi ;
- l'archive d'EveryAyah est plus ancienne que ses fichiers en ligne : 61:11 à 61:14 y sont abîmés et le dernier mot de 11:82 manque. Remplacés, avec 1:0 et 1:1, par les fichiers en ligne ;
- 2:115 finit par un bruit : coupé (`STRAY` dans `preparer.py`) ;
- **à écouter par une personne** : `pages/ecoute-basfar.html`, dix versets. 61:11 à 61:14 viennent d'une autre prise, plus calme.

**Tailles** : Basfar 851 Mo, le wolof 725 Mo. Al-Baqara : 67 Mo et 58 Mo.

**En ligne** (27/12, avec l'accord de Saliou) : `wolof-imamsarr-v1` dans `wolof_quran_content`, 114 archives comparées une à une après l'envoi. `audio-wolof-seul-v1` reste « Latest » et n'a pas changé. Le catalogue (`availability.json`, dépôt `algo-practice`) contient `basfar` et `wolof-imamsarr` depuis le 27/12 (PR 14 de ce dépôt, avec l'accord de Saliou). L'entrée `imamsarr` n'a pas changé, et le code de la 1.4.1 la lit comme avant.

**Essayé sur l'émulateur Android**, avec un serveur local :
- app tuée entre les deux archives d'Al-Baqara : seul le wolof est redemandé ;
- lecture en mode avion et écran éteint ; durée juste, 4 h 21 min ;
- premier verset d'Al-Baqara : 1,4 s la première fois, 1,1 s ensuite ;
- place prise après la lecture d'Al-Baqara : 126 Mo de fichiers et 124 Mo de collages temporaires ;
- changement de mode en pleine lecture : même verset ;
- wolof manquant : « Télécharger le wolof · 1 Mo », et seule cette archive est demandée ;
- vidéo de 1:2 : 13,1 s, comme le son ;
- voix retirée du catalogue : retour à Imam Sarr, message, et ses fichiers restent visibles.

**Défauts trouvés et corrigés pendant l'essai et les tests** :
- le message « n'est plus proposé » ne s'affichait jamais ;
- une adresse avec `/../` passait le contrôle des adresses permises ;
- un fichier collé ne se refaisait pas quand le wolof corrigé avait la même taille ;
- après une mise à jour depuis la 1.4.1, les nouvelles voix pouvaient rester cachées 6 heures : la liste est maintenant demandée tout de suite si le téléphone ne l'a jamais reçue.

**Tests** : `mastery_listening_flow_test.dart` échouait parfois quand l'ordinateur est chargé ; il attend maintenant la fin de l'écriture en base.

**Pas vérifié** : l'iPhone 13 et le Galaxy A16 ; l'arabe des nouveaux textes de l'app ; dans l'app, le téléchargement depuis GitHub (essayé seulement avec un serveur local).

## Écouter sans télécharger (27/12)

`PROPOSITION-ECOUTE-SANS-TELECHARGER.md`, version 3 validée par Saliou le 27/12. Étapes E1 à E6 ; arrêts après E1 et à E6.

### E1 : le lecteur attend les versets (27/12)

`AudioPlayerService.playArrivingSurah` commence avec les versets déjà là, et `verseArrived` donne les suivants. **Aucun écran ne s'en sert encore** : c'est E2. L'état est dans `arriving_surah.dart`.

**Prouvé sur l'émulateur Android et le simulateur iOS**, avec Al-Baqara (versets coupés à 2,5 s) :
- le verset 3 finit, le 4 manque : le 3 compte une fois, la sourate attend, le 4 part à son arrivée ;
- « Pause » pendant l'attente : le 4 se range et ne démarre pas ;
- saut au verset 200 pendant l'attente : l'arrivée du 4 ne ramène pas la lecture ;
- deux lectures demandées ensemble : la dernière gagne ;
- écran éteint et connexion coupée : silence au premier verset absent, puis reprise seule au bon verset. Sur Android, téléphone en veille profonde.

**Blancs entre les versets** : aucun sur Android (2,53 s par verset, comme avec tous les fichiers). Sur l'iPhone, 0,1 à 0,35 s après un ajout, entre deux versets et jamais au milieu (mesuré avec le moteur d'Apple, sur l'ordinateur). Les versets s'ajoutent donc par groupes.

**Deux défauts que l'app avait déjà**, trouvés et corrigés :
- lancer une sourate pendant le verset 6 d'une autre comptait le verset 6 de la nouvelle comme entendu ;
- sur l'iPhone, ajouter des fichiers juste au passage d'un verset au suivant faisait revenir au verset d'avant et le recompter. L'enchaînement de deux sourates avait le même risque.

**Pas vérifié** : les vrais téléphones, dont l'iPhone 13 verrouillé, plus strict que le simulateur ; le délai du premier son, que E1 ne mesure pas ; le vrai réseau.

### E2 : toucher « Écouter » suffit (27/12)

Contrats 1, 2 et 4 codés. Clé du Gist `auto_download` : ouverte sauf si elle vaut `false`, l'app revient alors à « Télécharger d'abord ».

**Où est quoi** : `ListeningService` relie le lecteur et le téléchargement ; `VerseFetcher` télécharge les versets, un groupe de voisins par requête ; `VerseArchiveDataSource` lit dans les archives ; `SurahFilesStore` tient les manifestes. Les écrans passent par `presentation/utils/listening.dart`.

**Délai du premier son**, cache vide, émulateur Android sur le réseau de l'ordinateur (limite fixée : 3 s) :

| Cas | Délai |
|---|---|
| Al-Baqara, Imam Sarr | 1,1 s |
| Al-Baqara, Basfar et le wolof | 1,5 s |
| Sourates 12 et 56, Imam Sarr | 1,1 s et 1,5 s |
| Sourate 6, 17, 18 ou 79, page ouverte depuis 2 s | 0,2 à 1,0 s |

Les premières mesures montaient à 3,2 s et 4,3 s (7,6 s une fois), avec l'ordinateur chargé. En Wi-Fi, l'app lit maintenant le sommaire de l'archive (64 Ko) à l'ouverture de la page.

**Vérifié avec les vraies archives** :
- le sommaire des 342 archives en ligne se lit, tous les versets y sont ;
- sourates 2 et 112 : les fichiers du téléphone sont identiques aux originaux ;
- Al-Baqara coupée par le mode avion après 20 versets : ce qui est là se joue, l'app tuée puis rouverte aussi, et le téléchargement reprend seul au retour du réseau ;
- pause pendant l'attente : le verset arrive et ne démarre pas ;
- données mobiles : question avec le poids, réponse retenue, réglage dans « Paramètres du Coran » ;
- « Télécharger » pendant l'écoute ; un verset seul ne prend que ce verset.

**Trouvé et corrigé pendant l'essai** :
- le téléphone presque plein vide lui-même le dossier temporaire où l'app colle le Coran et le wolof : le son s'arrêtait. L'app refait les fichiers, sans connexion, et le verset recommence ;
- la barre du petit lecteur paraissait pleine, et le temps écoulé était faux après un saut, tant que des versets manquaient ;
- la page audio téléchargeait la Fatiha d'elle-même et la marquait « choisie ». Elle ne le fait plus quand l'écoute est directe.

**Pas vérifié** : l'iPhone, même simulé, pour E2 ; les vrais téléphones ; la vraie 4G. C'est l'essai de E6.

### E3 : le cache de 300 Mo (27/12)

Contrat 5 codé dans `AudioCacheKeeper`. Réglage « Audio gardé par l'application » dans « Paramètres du Coran » : place prise, 100 Mo, 300 Mo ou 1 Go, et « Vider ».

- Il compte ce que l'app a pris d'elle-même, le Coran et le wolof collés, et le wolof découpé (« Wolof seul »). Un téléchargement choisi ou d'une ancienne version n'est ni compté ni effacé : le manifeste est relu juste avant chaque effacement.
- Une sourate jamais écoutée jusqu'au bout d'un verset (un rappel, une vidéo) prend la date de son dernier verset reçu. Sinon elle partirait la première.
- La place se fait avant le téléchargement, et de nouveau à la fin du premier verset entendu.

**Ajout au contrat** : passer vite d'une sourate à l'autre laissait chacune se télécharger, et le cache dépassait sa taille (145 Mo pour 100, vu sur l'émulateur). Quand la place manque, les téléchargements que plus personne n'écoute s'arrêtent, et ces sourates peuvent partir. Avec assez de place, rien ne change : arrêter le son n'arrête pas le téléchargement.

**Vérifié sur l'émulateur**, limite à 100 Mo, vraies archives : ordre d'effacement ; Al-Baqara (plus grande que la limite) seule dans le cache ; « Vider » pendant l'écoute, qui continue. Mesurer le cache prend 1 à 12 ms.

### E4 : la bascule `audio_separate` (27/12)

Contrat 6 codé. `AudioSeparateSwitch` applique la clé du Gist, `ReciterLocalDataSource` décide qui garde quel audio. Seul `true` ouvre ; rien n'est ouvert aujourd'hui.

- **Qui garde les anciens enregistrements** : toute personne dont le réglage est Imam Sarr (la 1.4.1 l'écrit à son premier lancement), ou qui a ses fichiers. Une marque (`audio_first_recordings`) le retient si elle change ensuite de récitateur. Elle est dans la sauvegarde.
- **Les autres** ont Imam Sarr en wolof seul (`wolof-imamsarr`), partout : lecteur, rappels, « Réécouter en wolof », maîtrise à l'oreille.
- **Bascule ouverte sans `default_reciter` valable** : la première voix du catalogue. `default_reciter` à `imamsarr` : son wolof seul.
- **Écouter compte comme un choix seulement si l'audio est venu.** Avant, une écoute ratée hors ligne enregistrait Imam Sarr, et la personne n'aurait jamais eu les récitateurs.
- **Voix fermée** : ce qui est là se joue ; une sourate absente propose Imam Sarr pour cette fois. Son wolof et les corrections d'Imam Sarr viennent toujours, celles de la voix fermée non.
- Le wolof demandé pour lui-même reste quand on supprime le récitateur qui le partageait.

**Vérifié sur l'émulateur**, app neuve, vraies archives : la liste des voix arrive 3,7 s après l'ouverture ; premier son de Basfar et du wolof en 2,9 s à froid, puis 0,7 s ; bascule fermée pendant l'écoute, appliquée à l'arrêt ; refermée, la sourate présente se joue en 0,1 s et l'absente propose Imam Sarr.

**Limite connue** : une personne qui touche « Écouter » dans les toutes premières secondes, avant l'arrivée de la config, entend et garde les anciens enregistrements. La règle 7 passe avant.

### E5 : une voix sur une autre plateforme (27/12)

Préparé, rien d'ouvert. Le catalogue peut dire comment une voix est rangée :

| `layout` | `baseUrl` | En plus |
| --- | --- | --- |
| absent ou `zip` | le dossier des archives `NNN.zip` | |
| `files` | le dossier des listes de contrôle `NNN.json`, sur notre GitHub | `verseUrl`, l'adresse d'un verset avec `{surah}` et `{ayah}` sur trois chiffres (`000` pour l'introduction) |

- **Liste de contrôle obligatoire** : taille, CRC et durée de chaque verset. `preparer.py listes basfar` la fait à partir des fichiers contrôlés. Une liste où il manque un verset est refusée, et un fichier changé par la plateforme aussi.
- Lecteur, cache et écrans ne voient pas la différence. Une sourate corrigée se télécharge aussi verset par verset.
- **Les sites permis restent fixés dans l'app** : aujourd'hui, notre GitHub seul. Une autre plateforme demande une nouvelle version de l'app, après la mesure de son format sur le Galaxy A16 : l'app colle les deux voix sans les convertir, ce qui ne marche qu'avec notre format.
- Un `layout` inconnu écarte la voix.

### E6 : « Quiz TEST » (27/12), arrêt pour l'essai de Saliou

Installée sur l'iPhone 13 et le Galaxy A16, par-dessus la précédente. La bascule y est ouverte par une retouche de la copie d'essai ; le vrai Gist n'est pas modifié. Essayée avant sur l'émulateur, comme un nouvel utilisateur : verset du jour avec Basfar au premier toucher, liste des récitateurs, « À l'oreille » avec le wolof seul (0,4 Mo pour Al-Humaza).

- `oreille.audio_texte` disait « L'imam récite chaque verset », faux pour le wolof seul : corrigé, contenu reconstruit (à publier avec l'app).
- **Reste à mesurer sur les téléphones** : le premier son en Wi-Fi et en 4G (3 s au plus), l'écran éteint, la batterie sur 30 minutes.

### Le cahier de test réécrit et la fiche du Gist

- Saliou ne comprenait pas les cas de test. Chaque test dit maintenant à quoi il sert, quoi préparer, où toucher, « Ça marche si » et « Problème si », avec quatre images des écrans. Mêmes identifiants, résultats gardés. Règle : écrire les noms vus à l’écran (« 2 La Vache », pas « Al-Baqara ») et essayer les étapes avant de les écrire.
- Trois tests étaient faux : le ▶ d’un verset lit ce verset seulement ; pour partir de là, il faut l’icône de liste. L’app s’arrête à la fin d’une sourate, sauf en « répéter la file ». Le bouton de mode bascule directement.
- Défaut trouvé et corrigé le même jour, déjà là avant : sur Android, quitter le plein écran avec le retour du téléphone laissait l’état « plein écran », et le petit lecteur ne revenait pas. La page elle-même (`PopScope`, `surah_fullscreen_player.dart`) prévient maintenant, quelle que soit la façon de la quitter. « Quiz TEST » reconstruite à 22 h 38 et installée par-dessus l’ancienne sur l’iPhone 13 et le Galaxy A16 ; elle s’ouvre sur les deux.
- `docs/CONFIG-GIST.md` : tous les champs du Gist, leurs valeurs et les erreurs courantes. `enabled` (soutien) est lu mais ne sert à rien. Les champs inconnus sont ignorés, d’où les `_aide…` proposés à la place des commentaires.

## Al-Husary depuis Quran Foundation (28/12)

Plan validé : `PROPOSITION-QURAN-FOUNDATION.md`. Q2, Q3, Q4 et Q6 faites, **rien n'est publié**. Reste Q5, l'essai sur les téléphones.

### Q2 : le wolof au format d'Al-Husary

- `recitateurs/preparer.py` : une deuxième série, `wolof-imamsarr-22k`, 114 archives, 22 kHz stéréo, au volume d'Al-Husary, avec 0,3 s de silence au début. Elle reste sur le Mac (dossier ignoré par Git).
- Quatre versets d'Al-Husary ont un autre format (6:134, 6:158, 26:227, 52:49) : leur wolof aussi.
- **Règles à tenir** : les copies d'Al-Husary sur le Mac (`sources/husary`, `fichiers/husary+wolof`, `pages/ecoute-husary.html`) s'effacent avant le 4 janvier. Ne jamais passer `verifier.py` dessus : leurs règles interdisent d'utiliser les récitations avec un modèle.
- **À écouter par Saliou avant de publier** : `pages/ecoute-husary.html`, dix versets.

### Q3 : les règles dans l'app

- `RecitationKeeper` (`data/datasources/recitation_keeper.dart`) les applique toutes : sept jours, versets et voix retirés, adresses changées, fichiers collés. Il passe à l'ouverture, au retour dans l'app, et avant chaque lecture (`beforePlaying`). Ce qui est en train de jouer attend la fin.
- `RecitationServiceDataSource` demande à notre serveur une fois par jour, une heure après un échec. Adresse : `--dart-define=RECITATION_SERVICE_URL`, sinon `recitation_service_url` du Gist, sinon le vrai serveur.
- **Rien n'est effacé pour un simple retard sans redemander juste avant** : le serveur, puis le site audio. Seul un téléphone qui a internet peut être en retard ; hors ligne, tout reste.
- La question « Garder les sourates que vous écoutez ? » vient une fois, à la première écoute. La fermer vaut non. La réponse se change dans les réglages du Coran.
- Une voix retirée par le serveur se comporte comme une voix retirée du catalogue : retour à Imam Sarr. Le wolof, qui est à nous, reste.
- Vidéos : récitateur et crédit sur l'image, et le fichier est effacé après le partage, au plus tard au lancement suivant (`SharedVideos`).
- **Une nouvelle voix de Quran Foundation** : l'ajouter dans `_foundationVoices` (`audio_mode.dart`), et dans `_wolofSeries` seulement si elle n'est pas en 44 kHz stéréo.
- Tests : `recitation_keeper_test.dart`, un par règle.

### Q4 : le quiz

- Al-Husary partout, plus aucun autre site. Mêmes règles et même réglage que le reste : « Garder les versets écoutés » est la réponse donnée pour toute l'app, et vaut non au départ. Les extraits de Devine suivent aussi les sept jours ; seuls les juz téléchargés exprès restent.
- `QuizRecitations` relie le cache du quiz au `RecitationKeeper`. La base ne change pas : `source` contient maintenant l'adresse du fichier. Les anciens fichiers de Basfar s'effacent au premier lancement.
- **Essayé sur un émulateur Android**, avec un serveur local et l'horloge avancée : huit jours, verset retiré, voix retirée, pour l'app et pour le quiz. Deux défauts trouvés et corrigés, avec leur test pour le second : le ménage du quiz attendait la fin des téléchargements, et des versets en route au moment du retrait restaient. Pas essayé : iPhone, vrai serveur, vrais téléphones.
- **Un juz pèse environ 40 Mo au lieu de 15**, une partie de Devine 2,3 Mo au lieu de 1. Avec le contenu encore en ligne, l'app affiche une taille estimée.
- Contenu `20261228-3cbea9f7` construit, **pas publié**. Il n'a plus les données de Basfar : le publier seulement quand les « Quiz TEST » d'avant le 28/12 sont remplacées, elles n'auraient plus de son.

### Q6 : les cinq autres voix

- Al-Minshawi, Abdul Basit, Alafasy, As-Sudais et Ash-Shuraym, chez `verses.quran.foundation`, avec les mêmes règles qu'Al-Husary. Le vrai serveur suit déjà les six. Le quiz reste avec Al-Husary.
- **Pas de nouvelle série de wolof.** `Mp3Joint` (`core/utils/mp3_joint.dart`) met la nôtre, en mono, dans des trames stéréo dont le deuxième canal est vide, après 0,3 s de silence. Rien n'est décodé : le son est le même, à l'échantillon près. Le débit change en route, donc le fichier commence par un en-tête « Xing » qui donne la durée. Lu à l'identique par ffmpeg et par le lecteur d'Apple.
- **Les 31 180 fichiers ont été regardés**, début et fin ; environ 1 700 en entier. Trouvé, et accepté par `Mp3Sound` :
  - trois versets d'Ash-Shuraym en 22 kHz (78:40, 91:14, 91:15) : leur wolof est dans l'app (`assets/audio/wolof-22k-…`, 260 Ko) ;
  - 26 versets d'Abdul Basit et d'Ash-Shuraym coupés au milieu d'une trame, et le verset suivant qui commence par la fin de celle-ci ;
  - trois versets dont le débit change en route (Alafasy 37:152 et 78:40, Ash-Shuraym 40:64) ;
  - la trame « Info » deux octets avant sa place, dans les fichiers à somme de contrôle.
- Un fichier arrivé entier mais abîmé au milieu n'est plus refusé : la sourate ne serait jamais complète. Il se joue seul, sans le wolof.
- **Volume** : le catalogue porte `wolofGain`, par sourate, en pas de 1,5 dB. Fait par `preparer.py catalogue` d'après `minshawi.json`, `abdulbasit.json`… (trois versets mesurés par sourate). Mesuré sur 52 versets assemblés : écart médian de 0,5 dB au plus pour chaque voix.
- Durée : pour 23 versets, le lecteur de durée prenait la fin du verset d'avant pour un début de son (217 s au lieu de 36). `Mp3DurationParser` demande maintenant deux trames qui se suivent. Aucun changement sur nos 18 822 fichiers.
- **Essayé sur un émulateur Android**, avec les vrais fichiers de Quran Foundation, le wolof en ligne et un serveur local : Al-Fatiha avec quatre voix, la sourate 91 d'Ash-Shuraym jusqu'au bout après un saut, téléchargement, voix retirée, verset retiré. Pas essayé : iPhone, vrais téléphones, une longue sourate, une vidéo.
- `recitateurs/coller.dart` fait les pages d'écoute avec le code de l'app. Mêmes règles que pour Al-Husary : les copies du Mac s'effacent avant le 4 janvier, jamais de `verifier.py`.
- **Al-Husary écouté par Saliou le 28/12**, dix versets : huit sans remarque, 17:32 pas encore écouté, **103:3 « pause trop longue »**. Mesuré : le silence vient de la récitation, 2,7 s en fin de fichier, alors que l'assemblage n'ajoute que 0,3 s. 17:32 finit aussi par 2,1 s ; les huit autres, 1,5 s au plus. Rien n'est changé pour l'instant : à décider avec lui.
- Tout le Coran pèse 1,1 Go (Ash-Shuraym) à 2,7 Go (Abdul Basit) ; Al-Husary, 1,2 Go.

## Tour complet de l'app avant l'essai (28/12, demande de Saliou)

Toutes les pages de l'app et du quiz, sur un émulateur Android, en clair et en sombre ; puis petit écran (360 × 640), textes à 1,3, 1,6 et 2, anglais, arabe et tenue de Ramadan. Sur un iPhone 13 simulé, les pages principales : accueil, sourates, Mushaf, lecteur, réglages, entrée dans le quiz, question du jour. Pas essayé : les vrais téléphones.

**Couleurs**
- Les chargements viennent du thème (`progressIndicatorTheme`, `primaryInk`) ; dans le quiz, `QuizLoader`. Ne plus écrire de `CircularProgressIndicator` nu dans une page du quiz.
- `outlineVariant` n'était défini nulle part : Flutter prenait la couleur des textes, d'où des bordures trop fortes. Il l'est maintenant dans les quatre thèmes.
- Le thème ne force plus les icônes de la barre d'état : chaque en-tête choisit. Les pages sombres du quiz demandent des icônes claires.
- Texte blanc sur turquoise clair, vert foncé sur noir : ces fonds et ces encres passent par `primary`/`onPrimary` et `primaryInk`.

**Défauts corrigés**
- Le grand lecteur plantait quand le thème changeait pendant qu'il était ouvert, débordait en s'ouvrant, et débordait avec la carte « Après l'écoute » et un grand texte. `_PlayerLayout` place l'en-tête et les boutons d'abord, l'image prend le reste.
- En arabe, les boutons « précédent » et « suivant », la barre de lecture et les durées restent de gauche à droite, et les marges suivent le sens de lecture (`EdgeInsetsDirectional`).
- Mots coupés : « Mecqu… », noms de sourates, médailles (deux par ligne quand le texte est grand), jours de la semaine, boutons des rappels, choix du Défi.
- Choix d'une sourate dans le Mushaf : une sourate est rangée sous le juz où elle commence.
- Pluriels : « 1 signets », « 286 آيات ».
- Une page du quiz qui ne s'ouvre pas affichait le texte technique de l'erreur (« QuizContentUnavailable… »). `QuizProblem` dit une phrase simple avec « Réessayer », et renvoie au téléchargement si le contenu manque.

**Laissé** : avec un très grand texte, la traduction justifiée a de grands espaces et l'aide des champs de recherche est coupée ; le quiz reste en français quand l'app est en arabe.

**Connu, sans effet visible** : changer de thème juste après la toute première ouverture du quiz donne une erreur interne de Flutter (`_updateSemanticsNodeGeometry`, l'arbre du lecteur d'écran), seulement quand un service d'accessibilité est actif.

**Nom sur l'image partagée (28/12, demandé par Saliou)** : l'image et la vidéo d'un verset portent le nom de l'app dans la langue choisie : « Coran Wolof » en français, « Wolof Quran » en anglais, « القرآن الولوف » en arabe.

**Nom sur l'écran verrouillé et dans les notifications d'Android (28/12, accord de Saliou)** : le son en cours et la ligne de l'écoute dans les réglages d'Android portent le nom de l'app dans la langue choisie (« Coran Wolof Audio » en français, « القرآن الولوف » en arabe).
- `audio_service` crée cette ligne à la première écoute et ne la renomme jamais. `AudioNotificationChannel.rename` le fait à l'ouverture de l'app et à chaque changement de langue. **L'identifiant `com.saliouseck.wolofquran.audio` ne doit jamais changer** : les réglages de chacun y sont attachés.
- Essayé sur un Android 16 simulé, en mettant à jour l'ancienne version : seul le nom change. Une ligne réduite ou coupée par la personne le reste. Changer de langue pendant l'écoute ne l'arrête pas. Installation neuve : le bon nom dès la première écoute.
- `listening_service_test.dart` échouait parfois sur un ordinateur chargé : la dernière écriture d'un test tombait dans le dossier du suivant. Le test attend maintenant la fin des écritures (24 passages sur 24).
- 2 625 tests passent. Pas essayé sur de vrais téléphones, ni sur un iPhone.

**Le wolof avec chaque récitation (28/12, demande de Saliou)** : « Télécharger » prend l'arabe et le wolof d'une sourate, même quand le récitateur est écouté en « Coran seul ». Passer ensuite en « Coran et wolof » marche donc sans connexion.
- La règle est dans `AudioCatalog.archivesToDownload`. Un wolof déjà là n'est pas repris ; un wolof absent du catalogue n'est pas demandé.
- Les deux fichiers font un seul téléchargement à l'écran, dans tous les modes (`downloadsWolofOf`). Ce qu'il faut pour **écouter** dépend toujours du mode (`needsWolofOf`) : en « Coran seul », un wolof qui échoue ne montre pas d'erreur, et la sourate compte comme téléchargée.
- L'écoute sans téléchargement ne change pas : en « Coran seul », elle ne prend que l'arabe.
- Essayé sur un Android simulé : sourate 110 d'As-Sudais téléchargée en « Coran seul », mode avion, « Coran et wolof » : elle se lit. 2 630 tests passent.
- Premier son : environ deux secondes avec une connexion normale, même pour une longue sourate ; jusqu'à vingt secondes juste après la fin du mode avion sur l'émulateur (à revoir sur les téléphones, test `n4`).

## Reprendre sa lecture et suivre le verset écouté (29/12, demandes de Saliou)

Deux demandes du même jour, codées ensemble parce qu'elles touchent la même page : le détail d'une sourate. Le Mushaf ne change pas. Ni la base, ni l'audio, ni les notifications ne changent, et il n'y a pas de nouvelle dépendance.

**Le menu « Sourates » reprend où la lecture s'est arrêtée**
- `openSurahs` (`lib/presentation/utils/open_surahs.dart`) lit la place gardée. Sans place : la liste. Avec une place : la liste est posée dessous, cachée (`CoveredPageRoute`), et la sourate s'ouvre au verset, avec « Reprise au verset 27 ». La flèche de retour mène donc à la liste, puis à l'accueil. L'icône de liste de la barre y mène aussi.
- La place est la clé `surah_last_place` des préférences (`15:27`, `SurahPlaceRepository`), reprise par la sauvegarde de la progression.
- Seule une sourate ouverte depuis ce menu compte (`fromSurahList`) : verset du jour, signet, recherche, rappel et collection du quiz ne la remplacent jamais.
- Il faut 10 secondes sur la page, sans autre page dessus et l'app au premier plan. Une sourate ouverte par erreur ne remplace rien.
- Fin de la sourate à l'écran, ou dernier verset suivi jusqu'au bout du son : la place est effacée, et le menu montre la liste. **À trancher par Saliou** : la place laissée dans une autre sourate est alors perdue aussi.
- Si la sourate gardée est en train d'être lue à voix haute, elle s'ouvre au verset entendu, sans message.

**Le verset écouté**
- `VerseFollow` écoute le lecteur : le verset entendu, si la page le suit. La carte du verset prend un fond et un bord légers. La page va au verset suivant toute seule et l'écran reste allumé pendant ce temps.
- Un bouton au-dessus du lecteur (`VerseFollowButton`) : rond avec une cible dorée quand le suivi est actif, « Suivre la lecture » quand il est arrêté. Il s'arrête avec ce bouton, avec un défilement à la main qui quitte le verset, ou avec « Aller à un verset ». Un long verset peut être défilé à la main sans l'arrêter.
- Le suivi repart avec ce bouton, avec ▶ en haut, ou en choisissant « à partir de ce verset ». Quand le lecteur arrive seul sur la sourate affichée (répétition), la page ne bouge pas.
- Le ▶ d'un seul verset ne passe pas par ce lecteur : ni couleur, ni suivi. La page ne passe pas à la sourate suivante.

**La barre du haut** : liste, aller à un verset (une fois l'en-tête passé), ▶, et un seul menu « Affichage et réglages » qui réunit les trois affichages et « Paramètres du Coran ».

**Défauts trouvés par la relecture, corrigés avant l'essai**
- Après une reprise, revenir de la liste à l'accueil avec le doigt bloquait l'app (iPhone, et geste de retour d'Android 16).
- Un long verset suivi d'un verset hors écran pouvait bloquer l'app si le téléphone sautait des images à ce moment.
- Ouvrir un menu faisait remonter la page au début du verset.
- « Aller à un verset » pouvait tourner autour du but sans l'atteindre : 78 départs sur 385 528 simulés dans Al-Baqara, tous vers les versets 255 et 266. La recherche se resserre maintenant à chaque essai : 5 essais au plus.
- En passant : l'en-tête de la page débordait avec un grand texte.

### Remarques de Saliou après ses essais sur l'Android (29/12)

- Le bouton du suivi est un rond de 40 points sur la ligne du lecteur (`beside` dans `SurahMiniPlayerOverlay`), au lieu d'une pastille avec son nom au-dessus.
- « Découvrir l'étape » : `CardTurn` fait partir et revenir toute la carte. C'est la seule exception à la règle « un texte du Coran ne bouge pas », à sa demande.
- Partage : les versets d'abord, sans bouton pour y aller. Plus de limite « statut WhatsApp ».
- Wolof après une récitation en stéréo : le second canal vide a maintenant les fenêtres du premier (`Mp3Joint`, `revision` 2). Voir `REPRISE.md`.

### Remarques de Saliou après ses essais sur l'iPhone (30/12)

- L'explication d'un verset en wolof ne contient plus l'arabe, partout où elle est proposée.
- Rappel du quiz : une quatrième possibilité, une heure choisie librement. Entre 4 h et 8 h, la notification a le texte de Fajr ; à partir de 20 h, celui du soir ; sinon celui de midi, qui ne parle pas d'un moment.
- Mushaf : le numéro de page se touche, avec la même petite flèche que l'objectif.
- Première ouverture du quiz : l'écran restait figé 3,7 s (Galaxy) avant le rond de chargement. Les packs se lisent maintenant dans un isolate (`QuizContentStore.parsePack`), et la comparaison des traductions du pack `epreuve` ne passe plus par une expression régulière sur chaque texte. **Une fonction de lecture d'un pack ne doit garder que des données simples** : elle est envoyée à l'isolate.

## L'arabe des rappels, dessiné comme le Coran de l'app (31/12)

Le texte des rappels et des invocations (quran.com) n'écrit pas trois signes avec les mêmes caractères que le package `quran`, pour lequel la police Hafs est faite :

- **lettre muette** (U+06DF) : la police dessinait un gros rond (202 rappels, 15 invocations) ;
- **soukoun** (U+0652) : la police dessinait le petit cercle de la lettre muette, sur presque toutes les cartes ;
- **double voyelle suivie du petit mîm** (57 mots) : les deux signes se superposaient.

`hafsText` (`lib/core/helpers/hafs_text.dart`) les convertit **à l'affichage seulement** ; le texte enregistré ne change pas. **Tout nouvel écran qui montre l'arabe d'un `ReminderCard` passe par `ReminderArabic` ou `hafsText`.** `hafs_text_test.dart` compare les 564 cartes au Coran du package, signe par signe : aucune différence. Reste une différence admise : le package distingue deux formes de double voyelle (selon la lettre qui suit), le texte des rappels n'en a qu'une.

Même défaut de soukoun pour la basmala en haut des sourates (`quran.basmala`) et pour l'exemple du réglage de la taille du texte (écrit à la main) : les deux montrent maintenant le verset 1:1 du package. **Ne pas afficher `quran.basmala` avec la police Hafs.**

## Seconde relecture de l'anglais (02/01/2027)

Un second agent a relu tout le quiz en anglais et jugé les 364 remarques du premier (30/12), jamais appliquées jusque-là. Résultats dans `build/relecture-anglais-2/` (hors Git). Chaque correction a été comparée aux textes du projet, puis appliquée avec l'accord de Saliou.

- **145 textes anglais changés** : 129 des 130 corrections de l'agent (trois un peu reformulées, pour que les questions « Which surah title means … here? » se ressemblent), et 16 des 17 textes à décider. Gardés : « Al-Ankabut », écrit comme ailleurs dans le quiz, et la note de 52:29.
- **8 textes français changés**, tous écrits pour le quiz : quatre questions qui donnaient leur réponse (`youssouf-Y37-v1`, `sourates-nuh-v1`, `sourates-yusuf-v1`, `sourates-quraysh-v2`), un mauvais choix qui convenait aussi à Haroun (`musa-MS06-v1`), trois notes de Devine (25:48, 46:13, 76:1). L'état d'avant des cinq questions est dans leur `revue_finale`.
- **Règle suivie** : chaque langue suit la traduction affichée à côté d'elle. Hamidullah et Saheeh diffèrent parfois (12:42, 12:92, 19:19, 52:29, 81:2) : le texte anglais suit Saheeh, le français ne bouge pas. Aucun texte sourcé n'est changé.
- **Contenu reconstruit** : `20270102-ba8df82d` (packs `textes`, `recits`, `sourates`, `devine`), **publié le 02/01** avec l'accord de Saliou. L'anglais a été ouvert le soir même, à sa demande.
- **Essayé en anglais** sur un petit écran (360 × 640, émulateur Android) : accueil du quiz, manche rapide, pause, défi jusqu'au bout, performances, les 114 sourates, mémorisation, « Understanding my prayer ». Aucun texte coupé.
- **Défaut trouvé et corrigé dans l'app** : « 0 duel won », « 0 story medal ». Zéro prend le singulier en français, mais le pluriel en anglais. Tout texte qui change avec un nombre passe par `QuizTexts.isSingular`. Une phrase anglaise écrite dans le code (`quizBootstrapTexts`) suit aussi la correction. **Ces deux changements ne sont pas dans les fichiers 22 du 2 janvier au matin.**

## Quatre défauts trouvés en essayant la version 22 (01 et 02/01/2027)

Essai complet avant la fabrication des fichiers des stores (Android : installation neuve et mise à jour depuis la 1.4.1 ; simulateur iPhone : installation neuve).

- **Tuile « Quiz » absente au premier lancement** d'une app neuve : l'accueil ne se redessinait pas quand le réglage en ligne arrivait. `RemoteConfigService.quizEnabledChanges` prévient, `QuizEntryVisibilityBuilder` redessine la tuile et « Aujourd'hui ». Tout nouveau point d'entrée du quiz passe par ce widget.
- **Questions à deux bonnes réponses** dans « Après l'écoute » et la révision : deux versets qui ne diffèrent que par « et » ou و (1:2 et 37:182). Ces questions sont écartées à la lecture du pack `epreuve` (`EpreuveRepositoryImpl`) : 35 en français, 65 en anglais, sur 11 284. Aucun texte sourcé n'est changé.
- **« 0,1 Mo » annoncé** à la première visite sans connexion, pour 0,9 Mo : le texte dit maintenant « moins de 1 Mo » (`quizBootstrapTexts`, textes source français et anglais). Le pack `textes` en ligne garde l'ancien texte, qui n'y est jamais affiché.
- **« Après l'écoute » muet après une réécoute** : une sourate entendue avant la première ouverture du quiz, puis réécoutée sans relancer l'app, ne donnait pas de carte. `AfterListeningTracker` ne saute plus un verset réentendu tant que la suite écoutée n'a pas donné de carte.

Vu, pas changé (textes du contenu en ligne, à décider par Saliou) : trois bilans félicitent même avec zéro bonne réponse (« Tu connais tout le récit d'Adam », « Tu as bien suivi les versets 1 à 7 », et « 0 sur 2 ! » avec son point d'exclamation) ; « 1 manche(s) sur 1 · 1 étoile(s) sur 3 ».

## Cinq défauts trouvés par une revue du code (31/12)

Revue faite par un autre agent, vérifiée puis corrigée à la demande de Saliou. Chaque défaut de l'app a son test, qui échoue sans la correction.

- **Un retrait publié seul était ignoré** quand une autre version avait été publiée le même jour : `version_contenu` ne dépendait que des packs. `build_content.py` y ajoute maintenant les retraits et la version minimale de l'app. Rien à changer dans l'app. Le `dist/` actuel n'est pas reconstruit : sa version changera à la prochaine construction, même sans autre changement.
- **Page ouverte pendant qu'un nouveau contenu s'installe** : son pack était effacé avant d'être lu. La version remplacée reste maintenant sur le téléphone jusqu'à la vérification suivante qui ne trouve rien de nouveau (en général le lendemain).
- **Son wolof lancé après l'arrêt** (`TafsirVersePlayer`) : un arrêt, ou un autre verset demandé, annule aussi celui qui se prépare. Même garde pour la récitation dans `ReminderAudio`.
- **Question du jour retirée après son ouverture** : sans réponse, la partie laisse la place à une nouvelle question ; avec une réponse, elle reste.
- **« Vider » le cache audio** : `QuizAudioCache.clearCount` fait refuser les versets demandés avant. **Un nouveau téléchargement vers ce cache doit le passer à `store`.**

## Aucun être vivant dessiné (22/12, demande de Saliou)

- **Hudhud est retiré de tout le quiz** : le dessin d'un être vivant peut faire polémique. `hudhud.dart` est supprimé ; `quiz_emblem.dart` le remplace (`QuizEmblem` : une icône d'objet dans un rond ; `QuizMessageCard` : une phrase sur une carte).
- Écrans changés : préparation du contenu et hors connexion, accueil (question du jour, bienvenue), panneau de la question du jour, bilans de manche et de manche rapide, choix du mode et préparation audio de Devine, révision vide, proposition de rappel, feuille des badges (sans illustration, les badges suffisent).
- Textes : la section `hudhud` s'appelle `messages`. `qdj_bonne_sulayman` est supprimé ; `bienvenue` et `rappel_proposition` ne font plus parler l'oiseau. **Contenu à publier avec l'app** : l'ancien pack en ligne n'a pas la section `messages`.
- La huppe reste dans les questions, explications et traductions du récit de Sulayman (27:20-28) : c'est du texte du Coran, pas un dessin.
- Maquettes : les 11 écrans qui montraient l'oiseau et leurs captures sont refaits dans le dépôt. Le canvas claude.ai d'origine n'est pas modifié.
- Les lignes plus anciennes de ce journal qui citent Hudhud racontent l'historique et ne s'appliquent plus.

## Décisions à valider

Décisions prises seul faute de règle, ou écarts avec les maquettes. Saliou répond ici ou dans la conversation.

- (22/12, F1) Sans maquette pour ce cas : une bonne réponse affiche « Bravo ! » une seconde en bas de l'écran, puis la question suivante arrive seule.
- (22/12, F1) Le chrono n'est dessiné nulle part dans les maquettes du Défi : une barre sous les cœurs avec les secondes restantes, rouge pour les 5 dernières. À zéro, le titre est « Temps écoulé ! » au lieu de « Une vie en moins ».
- (22/12, F1) Le chrono continue quand « Arrêter le défi ? » est ouvert, comme le dit son texte (« ne se met pas en pause »).
- (22/12, F1) Les noms arabes à côté des réponses n'apparaissent que pour les questions générales (« la seule sourate sans Basmala »). Avec « Quelle sourate veut dire la vache ? », ils donneraient la réponse. Les lettres A, B, C restent à la place des numéros de la maquette : 1 et 114 répondraient à « première » et « dernière sourate ».
- (22/12, F1) Le mode Sans faute n'a pas de maquette : un seul cœur, « Presque ! » et « Sans faute : la partie s'arrête ici. ».
- (22/12, F1) Fin sans record : fond plus pâle, sans confettis, « DÉFI TERMINÉ » et rappel du record.
- (22/12, F1) Arrêter avant la première réponse ramène à l'accueil du Défi : rien n'est compté.
- (22/12, F1) La tuile et le badge à venir suivent le record du mode 3 vies. Celui de Sans faute se voit en choisissant ce mode.
- (22/12, F1) « Tout recommencer » efface aussi les records du Défi, et le dit.
- (22/12, U1) **La réponse choisie n'est pas montrée avant le résultat**, contrairement à FunDuelVis qui l'encadre : l'autre joueur voit aussi cette moitié. Les trois réponses pâlissent, avec « Réponse envoyée ».
- (22/12, U1) Le temps est écrit dans les deux sens au milieu : à l'envers, 0:06 et 0:09 se confondent. Le numéro de question passe à côté du score de chaque joueur.
- (22/12, U1) « C'est bon ! » au lieu de « Prête ! », qui suppose que le joueur est une femme.
- (22/12, U1) Fin : une seule touche sur « Revanche », d'un côté ou de l'autre, ramène à « Je suis prêt » ; les deux doivent confirmer. « Terminer » est ajouté en bas, car la maquette n'a aucune sortie.
- (22/12, U1) Égalité (absente des maquettes) : « Égalité ! » des deux côtés, sans confettis.
- (22/12, U1) Le bouton retour met le Duel en pause ; on quitte par « Arrêter le duel ».
- (22/12, U1) Résultat : « Verset 11:37 » au milieu pour les récits (la référence seule se lit comme un temps), le numéro de question pour les sourates.
- (22/12, U1) Prénoms limités à 14 caractères ; « Tout recommencer » les efface aussi.
- (22/12, P1) Le grand chiffre est la **série en cours** (« jours d'affilée ») : la maquette écrit « jours de pratique », qui se lirait comme un total, plus petit que le record. L'anneau se remplit avec la semaine (7 / 7 : plein).
- (22/12, P1) Le calendrier lit tous les jours en une fois, et non mois par mois comme dans la proposition : un jour de grâce dépend des jours voisins, y compris du mois d'avant. Une année fait 365 lignes au plus.
- (22/12, P1) Un seul jour de grâce par semaine dans le calendrier, au plus récent des jours manqués qu'il peut combler. Même règle que la série.
- (22/12, P1) Aujourd'hui est entouré d'orange au lieu d'être peint en orange : sa couleur dit s'il y a eu lecture, quiz ou les deux.
- (22/12, P1) Numéros foncés sur le vert clair et l'or, illisibles en blanc dans la maquette. Le jour de grâce a sa propre case, absente de la maquette, et sa ligne de légende.
- (22/12, P1) « Ton récit de la semaine » : celui dont le plus de manches ont été terminées depuis lundi ; il mène au récit. Sans manche terminée, la carte n'apparaît pas.
- (22/12, P1) Sans réponse, le pourcentage et le record du Défi montrent « — », pas 0.
- (22/12, P1) La moyenne de lecture porte sur 30 jours, comme sur la page des objectifs, et le dit.
- (22/12, P1) La page des objectifs s'appelle « Ma lecture », « My reading », « قراءتي ». Seul le titre change.
- (22/12, U2, validé par Saliou) Les récits restent dans le Duel, à parts égales avec les numéros, les traductions et les versets. Les 12 questions générales sont dans la famille des traductions. Le Défi ne change pas.
- (22/12, U2) Le Duel n'offrait que « Récits » et « Sourates » : « Tout mélanger » (texte du Défi) est ajouté et choisi par défaut.
- (22/12, U2) Une sourate n'est demandée qu'une fois par duel, et les choix d'un verset n'ont pas de numéro : sinon une question donnait la réponse d'une autre.
- (22/12, U2) Au résultat, la bonne réponse défile à l'écran si le bandeau la cachait, et la référence du verset s'affiche au milieu.
- (22/12, Q6) Un bandeau de la couleur de l'en-tête apparaît sous l'heure dès que la page défile ; au repos, l'en-tête reste celui des maquettes.
- (22/12, P1) Page vide : seule la médaille des récits est une vraie médaille. Les sourates et les questions ont une pièce pâle avec « 1 » et « ? », lisibles à cette taille.
- (22/12, P2) La progression d'un badge à gagner montre la **situation actuelle** (série en cours, 30 derniers jours) ; c'est le meilleur de tout l'historique qui le fait gagner.
- (22/12, P2) « Un mois » dit « 15 jours de pratique en 30 jours » et compte sur 15 : « 15 jours sur 30 » de la maquette laisserait croire qu'il en faut 30.
- (22/12, P2) Le badge d'un jeu coupé n'est ni montré ni gagné ; il l'est dès que le jeu revient.
- (22/12, P2) La feuille « Nouveau badge » s'affiche aussi à la première ouverture de l'accueil, par exemple après une semaine de lecture seule. « Voir mes réussites » mène aux badges.
- (22/12, P2) Une icône par badge : le calendrier pour « Un mois », car la maquette reprend la flamme de « Une semaine ».
- (22/12, A7) FunAudioJuz est proposé une seule fois par juz, avant une partie sur ce juz seul et avec du réseau. Ensuite, il s'ouvre depuis la ligne « Récitation » ou les réglages. Fermer la feuille sans répondre ne lance rien.
- (22/12, A7) La taille annoncée est celle qui reste : les versets déjà venus de Devine ne sont pas redemandés. La durée est comptée en minutes, avec les pauses qui ménagent les serveurs.
- (22/12, A7) Un verset en échec est repris tout seul après son délai (30 s puis 1 min) au lieu d'attendre le prochain lancement. Cela vaut aussi pour Devine. Au bout de 3 échecs, le juz affiche « à reprendre ».
- (22/12, A7) Les juz demandés et déjà proposés sont gardés dans les préférences (`QuizSettings`), sans changement de base. « Vider le cache » les oublie.
- (22/12, A7) Pas de bouton pour annuler un juz en cours : « Vider le cache audio » l'arrête, mais efface aussi le reste. À ajouter si Saliou le souhaite.
- (22/12, M2) « Quel verset vient après ? » est posée seulement si le verset suivant est aussi dans la zone. Un refrain est montré avec le verset d'avant. Les textes sont comparés par leurs lettres seules : deux versets qui ne diffèrent que par une voyelle ou un signe de pause ne sont jamais proposés ensemble.
- (22/12, M2) Les deux formats sont tirés à parts égales quand la zone le permet. Une nouvelle série sur la même zone garde les versets de la précédente pour la fin.
- (22/12, M1) Petite zone (moins de 5 questions) : élargir est proposé, la série réduite reste jouable. Al-Ikhlas donne 3 questions, Al-Kawthar 2.
- (22/12, M1) Une seule partie de mémorisation en cours. En commencer une autre demande confirmation et arrête la première ; ses réponses restent enregistrées.
- (22/12, M3) « Réussite aux exercices » compte la dernière réponse à chaque verset, quel que soit le format. Le second essai d'une révision ne compte pas, la réponse vient d'être montrée.
- (22/12, M3) La note « Attention, des versets se ressemblent » n'apparaît que si c'est vrai, la note « toutes de la zone » aussi. La maquette les affiche toujours.
- (22/12, M3) « Confusion à travailler » montre au plus trois paires, et seulement des versets qui se ressemblent vraiment.
- (22/12, M3) Avant la réponse, seule la récitation est proposée : le tafsir en wolof pourrait donner la sourate. Il revient avec le résultat.
- (22/12, M3) Les versets s'affichent en entier dans les réponses, même les très longs (2:282 dépasse l'écran). Couper le texte pourrait cacher la différence entre deux versets.
- (22/12, M3) Le groupe des réglages s'appelle « RÉCITATION DANS LES JEUX » au lieu de « RÉCITATION (DEVINE LA SOURATE) ».
- (22/12, V15) Vibrations sur Android : le Galaxy A16 refuse les effets prédéfinis de `HapticFeedback` (`ignored_unsupported`, vu dans `dumpsys vibrator_manager`). `QuizHaptics` (Dart et Kotlin) joue l'effet prédéfini si le téléphone le déclare, sinon une vibration simple : 40 ms (bonne réponse), 100 ms (erreur). Nouvelle permission `VIBRATE` (accordée d'office, rien n'est demandé) ; le réglage de vibration au toucher du téléphone reste respecté. iPhone inchangé. Vérifié sur émulateur ; à sentir sur l'A16.
- (21/12, C3) « Mes médailles » montre seulement les médailles de sourates **gagnées** : 114 pièces grises cacheraient les autres. Ouverte depuis la collection, la page met les sourates avant les récits.
- (21/12, C3) Une sourate avec médaille a un cadre doré dans la grille des 114.
- (21/12, C2) Une épreuve ratée bloque l'essai suivant tant que ses versets ne sont pas relus, même si l'on quitte l'écran. Les versets se lisent un par un ; l'écoute est proposée, pas obligatoire.
- (21/12, C2) Les parties d'une longue sourate se passent dans n'importe quel ordre.
- (21/12, C2) Une médaille gagnée ne se perd jamais, même si les règles changent à distance.
- (21/12, C2) « Repasser » après une médaille n'est pas proposé : la fiche mène à la médaille.
- (21/12, C2) `bilans.epreuve_ratee_texte` dit « réussir l'épreuve » et non « gagner la médaille », faux quand il reste une partie.
- (21/12, C1) **La carte de la question ne donne jamais la réponse.** La maquette FunCollQ montre le numéro et le nom arabe au-dessus de chaque question : « Quelle est la sourate numéro 67 ? » s'afficherait sous « الملك ». Le nom arabe n'apparaît que si la question nomme déjà la sourate, sinon « سورة ». Même raison pour « Dernier savoir pour cette sourate », sans son nom.
- (21/12, C1, à la demande de Saliou) « Al-Fatiha est à toi ! » : confettis seuls autour du carré doré. Les rayons sont réservés aux médailles, pour ne pas les confondre.
- (21/12, C1) Pas de coups de pouce dans la collection, comme dans la maquette (retirer une réponse sur trois donnerait presque le numéro).
- (21/12, C1) Fiche d'une sourate : un seul bouton « Lire et écouter le tafsir » au lieu de « Lire » et « Tafsir », parce que les deux mènent au même écran de l'app.
- (21/12, C1) Depuis une fiche, l'entraînement commence toujours par le savoir manquant ; une série commencée depuis cette fiche n'est pas reprise, donc la quitter ne montre pas le panneau « Tu reprendras à la question N ». La série générale, elle, se reprend.
- (21/12, C1) Tirage : sourates en cours, puis nouvelles, puis complétées. Les 10 sourates d'une première série réussie reviennent donc à la suivante avec leur deuxième savoir.
- (21/12, C1) La carte « médaille » de la fiche et le bouton « Gagner la médaille » de FunCollFin arrivent avec l'épreuve (C2).
- (21/12, C1) Fin d'une série : le même bilan court que la manche rapide, la maquette n'en prévoit pas.
- (21/12, correctifs, `4d7cddd`) Trouvés en préparant la phase 5. (1) Garder ou voir un rappel utilisait un UPSERT SQL que le SQLite d'Android 10 et moins ne connaît pas : l'action y aurait échoué. Remplacé, et un test interdit l'UPSERT dans `lib/`. (2) « Recommencer à zéro » laissait les records et confusions de Devine et les passages Après l'écoute en attente : ils sont maintenant effacés.
- (19/12, R9) Les traductions vont dans les packs `rappels` et `invocations` en champs `<champ>_<langue>` (`titre_en`, `qui_ar`, `invocation_en`) au lieu de fichiers `rappels.<langue>.json` séparés (proposition R) : un seul pack à vérifier et installer, 50 Ko de plus. La langue reste activée par `jeux.rappels.langues`.
- (19/12, R9) En anglais, la traduction des versets est Saheeh International (package `quran`), pas le réglage de traduction de l'app : le dépôt n'a pas accès aux réglages. À brancher sur le réglage si Saliou le souhaite.
- (19/12, R3) Les noms de sourates sont ceux du package `quran`, comme dans le reste de l'app (« Ash Sharh 94:5-6 », « As Sura 42:11 ») et non ceux des maquettes (« Al-Inshirah »).
- (19/12, R1) L'accueil n'affiche rien à la place du rappel pendant son chargement (une fraction de seconde), plutôt que la carte « Verset du jour » remplacée aussitôt.
- (19/12, R1) Textes de l'interface des rappels dans les ARB de l'app (fr, en, ar) et non dans `textes-quiz.json` (brief section 5) : 37 textes et 27 noms de thèmes, à relire dans `lib/l10n/app_*.arb` (clés `reminder*`).
- (17/12, proposition bloc A phase 3) Validée par Saliou le 17/12 (« si tu penses que c'est bon pour toi vas-y »). Rendu du tafsir en pause par défaut, reprise uniquement explicite ; commande de lecture du casque bloquée pendant que le quiz détient l'audio ; cinq tables additives en base v7. La proposition E1 pour l'événement « verset écouté » reste à faire avant E1.
- (17/12, A0) Hors `quiz/` : `lib/core/services/audio_coordinator.dart`, `lib/core/services/quiz_recitation_player.dart`, `lib/core/services/audio_player_service.dart`, `lib/core/services/quran_audio_handler.dart`, `lib/service_locator.dart`. Le contrôle des commandes est dans le handler ; `AudioPlayerService.resume()` refuse une reprise pendant le bail. Aucun lecteur de quiz n'est instancié avant une demande de récitation.
- (18/12, E1) Hors `quiz/` : `lib/core/services/audio_player_service.dart` (flux `verseCompleted`, `playFromAyah`), `lib/core/services/verse_completion.dart` (nouveau), `lib/core/services/tafsir_verse_player.dart` (nouveau), `lib/core/services/quiz_recitation_player.dart` (flux d'état), `lib/presentation/widgets/audio/surah_fullscreen_player.dart` (carte), `lib/core/navigation/app_routes.dart`, `lib/service_locator.dart`. Aucun changement de schéma.
- (18/12, point C phase 3) **Mini-lecteur absent des écrans du quiz** : la recette a montré qu'il recouvrait les coups de pouce et « Continuer » pendant Après l'écoute (le tafsir joue). `AppRoutes` n'enveloppe plus les routes `/quiz…` dans `GlobalMiniPlayerShell` ; le tafsir continue, ses commandes reviennent en quittant le quiz. Tranche le risque 7 de la phase 1.
- (18/12, point C phase 3) Hors `quiz/` : `surah_fullscreen_player.dart` ne retire plus que sa propre route quand la lecture s'arrête ; avant, `pop()` aurait fermé l'écran du quiz ouvert par-dessus (fin de sourate pendant les questions).
- (18/12, point C phase 3) Le verset d'un fichier de tafsir se lit dans son nom (`SSS-AAA.mp3`) : une sourate complète commence par son introduction `SSS-000`, sans quoi chaque verset aurait été décalé d'un rang. L'introduction ne compte jamais dans un passage.
- (18/12, E1) La carte n'est que dans le lecteur plein écran, comme dans la proposition validée ; la maquette FunLecteur la montre sur la liste des sourates du tafsir, où le mini-lecteur occupe déjà le bas de l'écran. La tuile de l'accueil reprend toujours le passage. À trancher : ajouter la carte sur la liste ?
- (18/12, E1) Tant que « Répondre » n'est pas ouvert, la carte suit l'écoute : versets 9 à 26 si l'écoute continue, questions retirées sur tout le passage (maquette « versets 9 à 26 »). Une fois ouverte, le passage et ses questions sont figés. Une nouvelle carte remplace une carte jamais ouverte.
- (18/12, E1) « Réécouter le verset N en wolof » compte comme coup de pouce (réponse « avec indice »), comme « Voir le verset » ailleurs. Il joue le fichier de tafsir du verset sur le lecteur du quiz, puis laisse le tafsir en pause. Bouton grisé si la sourate n'est plus téléchargée.
- (18/12, E1) « Plus tard » masque la carte jusqu'au prochain lancement de l'app ; le passage reste sur la tuile de l'accueil. Une erreur envoie la carte `epreuve:<s>:<v>:<A|B>` en révision.
- (18/12, E1) Le signal natif (`positionDiscontinuityStream` en avance automatique, état `completed`) n'a pas de test unitaire : le lecteur est un singleton sur la plateforme. La conversion piste → verset est testée ; le signal réel se vérifie au point C.
- (18/12, A6) « Garder les versets écoutés » coupé supprime du cache les versets qui n'appartiennent à aucun lot de Devine, tout de suite puis à chaque lancement. En phase 3 tous les extraits joués sont dans les lots : l'option n'aura d'effet visible qu'avec la Mémorisation (phase 5). Les lots ne sont jamais supprimés par cette option, seulement par « Vider le cache audio ».
- (18/12, A6) Le groupe s'appelle « RÉCITATION (DEVINE LA SOURATE) » et la ligne « Hors connexion » dit « Les extraits de Devine restent sur le téléphone » : la maquette parle de Mémorisation et de juz, qui arrivent en phase 5. Le groupe n'apparaît que si Devine est proposé (vague 2 ouverte), comme la tuile.
- (18/12, A6) Un lot pas encore commencé affiche « {n} versets · arrive quand tu joues ce niveau » et « 0,0 / 9,9 Mo » : la maquette ne montre pas ce cas. Les lots ne se téléchargent toujours qu'au fil des parties (niveau en cours), pas depuis cet écran.
- (18/12, A6) Tailles en Mo décimaux avec virgule (« 9,4 Mo » comme la maquette, 9 381 600 octets). FunAudioPrep affiche encore des Mo binaires avec un point (« 0.4 / 1.0 Mo ») : à aligner en D3.
- (18/12, A6) Hors `quiz/` : `lib/service_locator.dart` (dépôt du stockage, nettoyage au lancement si l'option est coupée).
- (18/12, D3) **Mode avion dans Devine** : sans aucun réseau, « Continuer en lecture ? » est proposé dès que le cache est vérifié, au lieu d'attendre 10 s (rien ne peut arriver). Avec un réseau lent, la proposition reste à 10 s. L'acceptation du dossier (« en mode avion, chaque jeu reste jouable ») est tenue sans bascule automatique, comme décidé le 15/12.
- (18/12, D3) **Série déjà en cache** : FunDevine s'ouvre directement, sans passer par FunAudioPrep et son bouton « Commencer » (Flow 4, étape 1.1 du dossier). Écart avec D2, qui montrait toujours la préparation.
- (18/12, D3) Défauts trouvés par le test à 320 de large et police ×2, corrigés : le choix du mode de Devine (Écouter / Lire en silence) débordait de 267 px (il défile maintenant) ; le nom arabe des réponses de Devine débordait à droite (il passe à la ligne) ; la taille d'un lot (« 3,7 / 9,2 Mo ») débordait dans FunAudioStockage (l'action est limitée à 40 % de la ligne).
- (18/12, D3) FunAudioPrep affiche maintenant les Mo comme FunAudioStockage (« 0,8 / 0,8 Mo », décimaux avec virgule).
- (18/12, D3) Écoute de contrôle faite par mesure, pas à l'oreille : tailles et durées identiques entre EveryAyah et Islamic Network sur 8 versets, détection des silences. L'absence de basmala avant 2:1 et l'enchaînement sans blanc entre deux versets d'un extrait restent à écouter (A-FAIRE).
- (18/12, R1, Q3 bis sans réponse) Appliquer la recommandation du brief : chaque langue est activée séparément par jeux.rappels.langues après relecture ; une langue non relue peut être activée à distance plus tard, sans nouvelle version. À valider avant R1.
- (18/12, R1, Q6 sans réponse) Appliquer la recommandation : le fil commence par le rappel du jour, puis les cartes jamais vues en variant les thèmes, puis les plus anciennes ; une carte devient vue après deux secondes d'affichage continu. À valider avant R1.
- (18/12, R1, Q7 sans réponse) Appliquer la recommandation : table additive reminder_cards en version 8 avec identifiant, type, vue, favori et date du rappel du jour ; la remise à zéro du quiz ne touche pas cette table. À valider avant R1.
- (18/12, R1, Q8 sans réponse) Appliquer la recommandation : Écouter réutilise le service audio du quiz et le cache ; Tafsir utilise la fenêtre de téléchargement habituelle si la sourate manque. À valider avant R4.
- (18/12, R1, Q10 sans réponse) Appliquer la recommandation : ajouter QuizFeature.reminders et QuizFeature.invocations, charger les packs selon les capacités compilées, puis laisser les règles distantes décider de l'affichage. À valider avant R1.
- (17/12, A2) Hors `quiz/` : `lib/data/datasources/database_helper.dart` (version 7). Le schéma se trouve dans `lib/data/datasources/quiz/quiz_schema.dart`. Le cache vérifie à chaque lecture la présence, la taille et l'en-tête du fichier ; pour une source de secours, la taille stockée est celle déclarée par son serveur, pas celle d'EveryAyah.
- (17/12, A4) Hors `quiz/` : `lib/service_locator.dart` initialise la file au démarrage si le pack `audio` est installé. Sans ce pack (état actuel de l'app 1.5.0), il n'y a ni file active ni téléchargement. D2 appellera aussi l'initialisation après installation du pack audio.
- (17/12, D1) La source de vérité du niveau courant est la ligne `quiz_devine_stats` du mode avec `updated_at` le plus récent ; les meilleurs scores des autres niveaux restent conservés. Le tirage compte comme « nouveau » un extrait jamais répondu dans ce mode. Les mauvaises réponses candidates partagent le juz du premier verset ou ont une longueur à ± un tiers (au moins 5 versets), puis le tirage complète avec les autres sourates. Devine n'utilise pas de coup de pouce en D1 (`QuizGameParams.devine`) ; à relire si la maquette D2 en exige un. Les records sont enregistrés par D2 à la fin de la série, en même temps que l'affichage du bilan.
- (17/12, A5) La préparation donne un bouton de lecture toujours utilisable pendant le téléchargement, et n'active « Commencer » qu'une fois tous les extraits de la série en cache. Le panneau d'erreur audio laisse la question sans réponse jusqu'au nouvel essai ou au choix de la lecture. Le récitant affiché est Basfar, seul choix de cette phase.
- (18/12, D2) Si l'utilisateur choisit « Continuer en lecture » pendant une partie en écoute, la partie écoutée reste en cours et ses réponses demeurent enregistrées ; la partie en lecture reprend sa propre progression, avec un tirage distinct. Le texte de la proposition dit « continuer en lisant les extraits » sans promettre les mêmes extraits. À valider avec M4. La tuile Devine exige capacité dans l'app, vague 2 ouverte et règle active ; les packs `devine` et `audio` sont désormais installés par l'app même si la vague 2 est fermée, pour être prêts à son activation.
- (18/12, R3) La révision d'une carte Devine en écoute utilise un extrait déjà vérifié dans le cache ; si celui-ci manque, elle propose explicitement de lire l'arabe et garde les réponses désactivées jusque-là, sans téléchargement à la question pour ménager les CDN. À valider pour les extraits exclus du mode lecture (par exemple la sourate 114 n'a pas d'autre extrait lisible dans le pack). Les cartes Épreuve sont préparées mais ne seront possibles dans l'app qu'après l'installation de ce pack en E1.
- (18/12, proposition E1) **Accord bloquant demandé** sur `PROPOSITION-E1-PHASE-3.md` avant de modifier `AudioPlayerService` ou le lecteur plein écran : signal à la fin native d'un verset, carte `pending` conservée après « Plus tard », reprise du tafsir seulement sur action finale. La base v7 existante suffit ; pas de notification ni dépendance nouvelle.

- (15/12, brief) Nouvelle tentative après une erreur : en révision seulement ; en manche, la liste reste fixe et l'erreur part en révision le lendemain.
- (15/12, brief) FunRev : lignes neutres, sans texte de question ni nom du prophète (la maquette de la ligne 7 les montre et donne la réponse de FunRevQ). Maquette à mettre à jour.
- (15/12, brief) Ordre des récits et noms arabes ajoutés dans `config/recits.json` (pack `recits`, clé `recits`) : ordre proposé, à confirmer.

- (15/12, P0-2) La page « Quiz (prototype) », la route `/quiz-prototype` et la tuile d'accueil (visible seulement avec `QUIZ_PROTOTYPE=true`) arrivent dès la phase 0 : la fin de phase 0 en a besoin. La tuile du brief (phase 1) est donc déjà là.
- (15/12, P0-2) Les libellés de la page prototype sont des textes de debug en anglais écrits en dur (ce n'est pas un écran de maquette, et elle doit pouvoir afficher une erreur quand le pack `textes` n'est pas encore installé). Les écrans du quiz liront le pack.
- (15/12, P0-2) Une version déjà installée n'est pas retéléchargée : seul `manifest.json` est relu. Après une installation réussie, les dossiers des autres versions sont supprimés (une partie en cours lit son instantané, pas les packs).
- (15/12, P0-2) Un `schema` de manifeste différent de 1 est refusé (l'installé reste). `app_version_min` est lu mais pas encore appliqué (V1).
- (15/12, P0-3) Ajout de Poppins **ExtraBold (800)** en plus de 500 et 600 : les maquettes l'utilisent (24 fois dans les 13 écrans du prototype, 212 fois en tout : « Bravo ! », « Presque ! », chiffres du bilan). Le brief ne citait que 400 à 700.
- (15/12, P0-3) Les nouveaux poids sont en version 4.004 (google/fonts actuel) ; Regular et Bold déjà embarqués sont en 3.010. Même dessin ; à surveiller si un écart de chasse se voit.
- (15/12, P0-3) `QuizColors` n'est pas enregistré dans les thèmes de l'app : `QuizColors.of(context)` renvoie la palette claire si l'extension manque. Aucun changement dans `theme.dart`, et le quiz garde ses couleurs claires en thème sombre (prototype en clair seulement). **Remplacé le 23/12** : voir « Thème sombre ».
- (15/12, P0-3) Bordure des réponses : `#DDE3E1` (35 usages dans les écrans du prototype). `#E3E7E6` cité par le brief n'apparaît que dans FunColl et FunCollVide ; `#E6E2D6` seulement dans FunRevVide (ombre des cartes crème, gardée sous le nom `warmShadow`).
- (15/12, fin de phase 0) Le téléchargement du quiz utilise son propre client Dio avec un `connectTimeout` de 10 s (le client partagé de l'app n'en a pas). Vu sur simulateur : un hôte injoignable laissait la page en chargement plusieurs secondes.
- (15/12, P0-4) Le changement de fuseau ne peut pas se simuler dans un test Dart déjà lancé (le fuseau est lu au démarrage). Les tests de dates passent quel que soit le fuseau, et ont été lancés sous 6 valeurs de `TZ` : `TZ=Pacific/Kiritimati fvm flutter test test/core/quiz/quiz_clock_test.dart`. La règle qui protège d'un changement de fuseau : le jour d'une réponse est enregistré en `YYYY-MM-DD` au moment de la réponse, jamais recalculé depuis l'instant UTC.
- (15/12, P0-4) « Avancer d'un jour » décale de jours calendaires (même heure murale), pas de 24 h, pour ne jamais sauter ni répéter un jour au passage à l'heure d'été. Le décalage est ignoré en release et n'est pas sauvegardé (perdu au redémarrage) ; on pourra le garder dans les préférences en T8 si le test à la main le demande.
- (15/12, P0-4) `LocalDate.today()` (objectifs de lecture) reste sur `DateTime.now()` : hors périmètre. Le quiz n'utilise que `QuizClock.today()`.
- (15/12, T1) Texte manquant dans le pack : `QuizTexts.get` affiche `section.clé` (visible à l'écran pour qu'on le remarque) et le journalise en debug. Variable manquante : laissée telle quelle (`{reponse}`), journalisée en debug.
- (15/12, T1) Règles : chaque valeur invalide du pack `regles` (paliers vides, non croissants, palier de retour hors limites…) retombe sur sa valeur par défaut, le reste du pack est gardé. Pack absent : toutes les valeurs par défaut. Pack `recits` ou `textes` absent : erreur `QuizContentUnavailable` (pas de valeur par défaut possible).
- (15/12, T1) Une question v1 retirée disparaîtrait aussi de sa manche (la manche aurait une question de moins). Aucun cas aujourd'hui : les 5 retraits sont des v2.
- (15/12, T2) Référence d'une plage : nom de sourate devant aussi (« An Naml · 27:20-22 »), comme les maquettes FunOups et FunQVerset. Les maquettes écrivent parfois la référence en majuscules (« AL-QASAS · 28:8 ») : ce sera un style du widget, le service rend la forme normale.
- (16/12, T3/T4) **Validé par Saliou le 16/12** (les 5 réponses ci-après sont confirmées). Codés d'abord sans validation explicite : Saliou est parti dormir en demandant d'enchaîner (« si ce step se termine enchaine avec les suivants »). J'ai suivi la proposition `PROPOSITION-T3-T4.md` avec mes réponses à ses 5 questions, à confirmer : (1) instants en millisecondes UTC ; (2) une bonne réponse avec coup de pouce garde la série « d'affilée », seule une erreur la casse ; (3) `indice_meme_palier` à `false` : une réponse avec aide compte comme seul ; (4) nouvelle tentative en révision : choix remélangés ; (5) ordre de jeu dans `queue_json`, `items_json` immuable. Tout changement ici est localisé (une fonction pure ou une colonne JSON).
- (16/12, T5) Barre de progression : segment vert = trouvé seul, or foncé = avec aide, corail = erreur, or clair = question en cours, gris = à venir. La maquette ne montre que vert / or / gris ; les couleurs avec aide et erreur sont mon choix.
- (16/12, T5) Icônes Material à la place des icônes à trait des maquettes (flamme, livre, ampoule, horloge de révision). Chip « Écouter le tafsir » absent (`TODO(A0)`, phase 3).
- (16/12, T6) Pastille de série « xN » affichée à partir de 2 bonnes réponses d'affilée ; « · N d'affilée » ajouté au sous-titre de Bravo dans le même cas.
- (16/12, T6) Une réponse sur un tour qui n'est pas le tour courant est refusée (`StateError`) ; une réponse déjà enregistrée renvoie l'issue enregistrée sans rien changer.
- (16/12, T6) Révision : la barre du haut est une jauge avec « 1 / N » (N = longueur de la file, qui grandit avec une nouvelle tentative), comme FunRevQ ; une manche garde ses segments.
- (16/12, T7) Puces « Lire le récit dans les sourates » : ouvrent le Mushaf à la page du début de la sourate (`MushafArguments(initialPage: quran.getPageNumber(sourate, 1))`) ; noms du package (« 28 · Al Qasas »).
- (16/12, T7) FunRecit : une manche déjà terminée garde un bouton discret « Jouer la manche N » pour la rejouer (meilleure note gardée) ; la manche suivante a le gros bouton. Le bouton reprend la partie en cours s'il y en a une.
- (16/12, T7) FunBilan : bouton vers la manche suivante en or, « Retour au quiz » revient à la fiche du récit (l'accueil du quiz n'existe pas encore). La médaille montre `bilans.medaille_progression` sur une ligne (« Médaille de Musa · 1 manche(s) sur 3 ») au lieu des deux lignes de la maquette.
- (16/12, T7) FunBilanFin montre la phrase `hudhud.recit_fini`, qui annonce « Une nouvelle médaille t'attend ! » alors que la médaille arrive en V13. À reformuler si gênant.
- (16/12, T8) FunRev : une seule phrase de contexte, avec le jour de l'erreur la plus récente (« Tu les avais manquées lundi »). Jour à moins d'une semaine (avant ou après) : nom du jour ; plus loin : « 3 décembre » (format `intl`, pas de texte écrit en dur).
- (16/12, T8) Fermer une révision en cours ne demande rien (pas de FunQuitManche) : la partie est gardée et « Commencer la révision » la reprend.
- (16/12, T8) FunRevFin quand une réponse est ratée : titre `bilans.revision_fin_titre_partiel` (« Tu as retrouvé 1 réponse(s) sur 2 ») et icône « à refaire » ; la maquette ne montre que le cas tout réussi.
- (16/12, T8) Plafond provisoire de 20 cartes par révision (`StartRevisionUseCase.maxCards`), les plus anciennes d'abord.
- (16/12, vérif simulateur) Sur FunBilan avec 1 étoile, la grande étoile du milieu est vide (les étoiles se remplissent de gauche à droite). Conforme à la règle, à voir si la maquette veut une autre disposition.
- (16/12, V4) Les packs à installer viennent des seules capacités de l'app (`regles`, `textes`, `recits` en 1.5.0), pas de `regles.jeux` : la liste est connue avant que le pack `regles` soit installé, et un jeu activé à distance trouve son contenu déjà là. `epreuve` et `sourates` ne sont plus téléchargés.
- (16/12, V4) Le plafond de 20 cartes par révision reste une constante (`StartRevisionUseCase.maxCards`) : `regles.json` n'a pas de clé pour lui et je ne modifie pas les fichiers de contenu. À ajouter à `regles.json` (par exemple `revision.cartes_max`) si Saliou veut le régler à distance.
- (16/12, V4) Un texte s'appelle maintenant par sa constante (`texts.of(QuizTextKeys.questionBravo)`). En debug, des variables différentes de celles déclarées sont signalées dans le journal de l'app.
- (16/12, V1) Hors `quiz/` : une ligne dans `lib/main.dart` (vérification du contenu au lancement, en arrière-plan, sans effet tant que le quiz n'a jamais été ouvert) et la version de l'app passée à l'installateur dans `service_locator.dart` (`AppInfoService.getAppVersionLabel`).
- (16/12, V1) Une vérification ratée (pas de réseau) n'est pas marquée comme faite : la prochaine ouverture réessaie. Une vérification qui trouve `app_version_min` trop haut est marquée faite pour la journée, sans garder l'ETag, pour relire le manifeste en entier le lendemain. Une version d'app inconnue (`--`) ne bloque jamais.
- (16/12, V1) Ancienne version : la décision P0-2 tient (supprimée après une installation réussie, une partie lit son instantané). Le plan disait de la garder tant qu'une partie l'utilise : inutile avec les instantanés.
- (16/12, V1) L'ouverture du quiz attend encore la vérification (la page prototype l'attend) ; avec la vérification quotidienne, elle ne lit plus rien les autres fois de la journée. L'écran de V3 et l'accueil (V7) la lanceront en arrière-plan quand le contenu est déjà là.
- (16/12, V2) Une partie dont toutes les questions sont retirées se termine sans étoiles et **sans** résultat de manche : elle ne débloque pas la manche suivante (le brief proposait l'inverse, « à confirmer »). Raison : `best_stars` est obligatoire, et ce cas ne peut pas arriver avec le contenu actuel (une manche est faite de ses questions v1 ; si elles étaient toutes retirées, la manche n'aurait plus de question dans le pack et ne se jouerait plus). À revoir si Saliou préfère le déblocage.
- (16/12, V2) Une question est « retirée » pour une partie quand le catalogue installé ne la donne plus (`RecitsCatalog.question(id) == null`), donc aussi si elle disparaissait du pack. Les retraits s'appliquent à la reprise d'une partie, pas pendant qu'un écran de question est ouvert : la mise à jour du contenu se fait au lancement et à l'ouverture du quiz.
- (16/12, V2) Seules les cartes **dues** sont nettoyées (à l'ouverture de FunRev et au lancement de la révision) ; une carte future sans variante le sera le jour où elle devient due. Le compteur « N à revoir » ne compte donc jamais une carte injouable.
- (16/12, V3) FunContenuPrep : « Commencer » s'active quand le contenu est prêt, comme la maquette (pas de passage automatique). La barre est verte unie (la maquette a un dégradé vert → vert succès).
- (16/12, V3) Libellé du paquet : « Récits et versets » au lieu de « Récits, sourates, versets » (le pack `sourates` n'est plus téléchargé, Q1). Taille annoncée hors connexion : « 0,1 Mo » écrit dans le texte (le manifeste n'est pas lisible sans réseau ; les 3 packs font 67 Ko compressés), au lieu de « 0,2 Mo ».
- (16/12, V3) Écran « mise à jour de l'app » sans maquette : même mise en page que FunContenuHorsLigne, sans pastille. Il n'apparaît que sans contenu installé ; avec un contenu installé, le quiz garde ce contenu sans rien dire (V1).
- (16/12, V3) Hors `quiz/` : route `/quiz` dans `AppRoutes`, tuile de développement de l'accueil vers `/quiz`.
- (16/12, V6) Hors `quiz/` : `mushaf_page.dart` (un champ et 3 appels), `lib/core/reading/practice_page_timer.dart`, `lib/domain/entities/practice/`, `lib/domain/repositories/practice_activity_repository.dart`, `lib/domain/usecases/practice_activity_usecases.dart`, `lib/data/datasources/daily_activity_local_data_source.dart`, `lib/data/repositories/practice_activity_repository_impl.dart`, enregistrements dans `service_locator.dart`. La série et le jour de pratique ne sont pas propres au quiz : ces fichiers sont hors des dossiers `quiz/`.
- (16/12, V6) Une page revue plus tard le même jour compte de nouveau (`reading_pages` compte des lectures de page, pas des pages distinctes). Seul « au moins une » compte pour le jour de pratique en 1.5.0 ; à revoir si Mes performances (phase 6) veut des pages distinctes.
- (16/12, V6) Une erreur d'écriture du compte de pages est journalisée et ignorée : le lecteur ne doit jamais échouer à cause du quiz.
- (16/12, V5) Hors `quiz/` : `lib/core/services/app_notifications.dart` (nouveau), `lib/core/services/reading_reminder_service.dart` (le planificateur de la lecture n'est plus qu'un adaptateur ; le code du plugin a été déplacé, pas changé), `service_locator.dart`. Effets pour la lecture : un changement d'objectif n'efface plus les notifications du quiz, un toucher de notification du quiz n'ouvre plus la page des objectifs, et le toucher qui lance l'app n'est plus perdu s'il arrive avant l'abonnement de l'écran.
- (16/12, V9) Carte « En cours » : le dernier récit joué en manche, tant qu'il lui reste une manche à finir ; elle disparaît avant la première manche et quand ce récit est fini (le dossier ne dit pas quoi montrer alors).
- (16/12, V9) Bilan de la manche rapide sans maquette : fond vert du bilan, « Manche rapide », Hudhud, « {n} sur {total} trouvées », phrase selon les erreurs, les trois compteurs du bilan, « Terminer » (revient à l'écran d'avant). Quitter une manche rapide ouvre la même feuille que la manche (FunQuitManche) ; la partie est gardée et reprise par la tuile.
- (16/12, V9) La manche rapide puise dans tous les récits (le dossier dit « récits et sourates déjà débloqués » : tous les récits sont ouverts, les sourates attendent Q1). Le nombre de questions vient de `regles.jeux.manche_rapide.questions`.
- (16/12, V9) Fond gris `#F4F4F4` de FunRecits et 4 paires de couleurs de tuiles, gardés en constantes statiques de `QuizColors` (pas dans l'extension de thème).
- (16/12, V9) `jeux.recit_resume` passe de « {m} manche(s) · {n} questions » à « {m} manches · {n} questions », avec `jeux.recit_resume_une` pour une manche.
- (16/12, V8) Hors `quiz/` : `database_helper.dart` passe en version 6 (`if (oldVersion < 6) QuizSchema.createVersion6`). Un test existant du schéma est modifié (version attendue 5 → 6) : c'est le changement validé en B6.
- (16/12, V8) Choix de la question : premier récit pas fini (ordre des prophètes), première question v1 de ce récit dont le fait n'a jamais reçu de réponse ni été choisi un autre jour (60 jours en arrière et les jours à venir) ; sinon n'importe quel récit ; tout répondu : le fait répondu il y a le plus longtemps. Conséquence : un nouvel utilisateur commence par Adam, question 1.
- (16/12, V8) Phrase de Hudhud dans FunQdjFin et FunQdjOups : `hudhud.qdj_bonne_sulayman` quand la question ou sa réponse parle de la huppe, sinon `hudhud.qdj_bonne` (juste) ou `hudhud.qdj_mauvaise` (erreur). La maquette montre toujours une bulle ; le contenu n'a pas de phrase par question.
- (16/12, V8) « Rattrape-toi : 3 questions » lance, comme « Encore 3 questions sur … », une manche rapide du récit de la question (le dossier ne précise pas le récit pour le rattrapage).
- (16/12, V8) La pastille de l'en-tête montre la série avant la réponse (« 14 jours »), puis la série avec aujourd'hui (« Jour validé · 15 jours »). Série à 0 : pastille masquée.
- (16/12, V8) Élision : `QuizTexts.get` écrit « d’{prophete} » au lieu de « de {prophete} » quand le nom commence par une voyelle (Adam, Ibrahim, Ayyub, Idris…). Corrige aussi les textes du prototype (« Récit d’Ibrahim · 1/4 », « Médaille d’Adam »).
- (16/12, V10) FunRevVide n'affiche pas l'exemple de question de la maquette (« dont « Qui recueille le bébé Musa ? » ») : comme dans FunRev, la question manquée donnerait la réponse d'une révision à venir. Maquette à mettre à jour avec la ligne 7.
- (16/12, V7) Hors `quiz/` : `RemoteConfigService` (clé `quiz_enabled`, `false` par défaut), `home_actions_grid.dart` (la tuile « Quiz (prototype) » devient « Quiz »), clé `quizTile` dans les trois fichiers ARB (texte de l'accueil de l'app, pas d'un écran du quiz : le pack `textes` n'est pas encore installé à ce moment), `app_routes.dart`.
- (16/12, V7) **À faire par Saliou au moment de la sortie** : ajouter `"quiz_enabled": true` dans le Gist quand la 1.5.0 est acceptée par les stores (L7). Avant, la tuile n'apparaît qu'en debug.
- (16/12, V7) Pas d'icône Réglages dans l'en-tête tant que FunReglages n'existe pas (V12). Pastille « N jours » non cliquable (Q3). Carte FunHubFait après une erreur : « Jour validé. La prochaine arrive demain » (clé ajoutée) au lieu de « Bravo ! … ».
- (16/12, V7) Ligne de la semaine : jour fait = rond orange clair avec flamme, aujourd'hui = orange plein, jour de grâce = vert clair avec bouclier (pas dans la maquette), manqué et à venir = gris.
- (16/12, V7) Tests : une requête lancée par `runAsync` juste après l'affichage de l'accueil bloquait le test (le catalogue chargé dans la zone de test de Flutter). Contourné en préparant les données avant d'ouvrir l'écran ; sans effet dans l'app.
- (16/12, V14) Hors `quiz/` : `main.dart` (le widget `QuizNotificationTaps` autour de l'arbre ; le reformatage décale l'indentation de tout le bloc, sans autre changement).
- (16/12, V11) Refus de la permission : la feuille affiche « Les notifications sont bloquées. Autorise-les dans les réglages du téléphone… », sans bouton vers les réglages du téléphone (il faudrait une nouvelle dépendance, `app_settings` ou `permission_handler`). À ajouter si Saliou le veut.
- (16/12, V11) Les textes `notifications.serie_en_jeu_*` et `notifications.recit_a_finir_*` ne sont pas utilisés : le dossier ne prévoit que le texte de révision ou celui de la question du jour.
- (16/12, V11) Aperçu de FunRappel : la notification réelle de demain (révision ou question du jour), pas l'exemple « Tu avais hésité entre deux sourates » de la maquette (sourates hors 1.5.0).
- (16/12, V11) Hors `quiz/` : une ligne dans `main.dart` (planification au démarrage).
- (16/12, V12) La remise à zéro garde les réglages de l'utilisateur (rappel, moment, vibrations, coups de pouce) : le dossier dit « progression du quiz » ; seuls les indicateurs « déjà montré » repartent. Groupe Récitation, Sons et Chrono du Défi masqués (Q6, phases suivantes). `reglages.recommencer_texte` réécrit : « Efface médailles, étoiles et révisions » (la collection et les records n'existent pas en 1.5.0).
- (16/12, V12) `QuizProgressRepository.clear()` ne remet plus `quiz_answers` à zéro dans `daily_activity` (écart 9 : les jours de pratique restent). Le test de `clear` est adapté en conséquence.
- (16/12, V13) « Trouvées seul » de FunMedaille : la somme des « trouvées seul » de la dernière partie terminée de chaque manche (pas de meilleur score par question stocké).
- (16/12, V13) Texte de FunMedaille : « Tu as terminé toutes les manches du récit de {prophete}. » (le contenu n'a pas de résumé par récit, la maquette en montre un). Image de partage : la mention des stores (`partage.image_bas`) plutôt qu'un QR code ; l'icône de l'app vient de `assets/icon/app_icon.png`.
- (16/12, V13) Non vérifié par un test automatique : l'écriture du PNG (`path_provider` n'existe pas dans les tests) ; à essayer à la main (partage vers WhatsApp, `A-FAIRE-SALIOU.md`).
- (16/12, V13) `bilans.medaille_progression` passe aux pluriels (« 3 manches sur 3 », clé `_une`). `jeux.recit_progression` (« 1 manche(s) sur 3 · 3 étoile(s) sur 9 ») garde ses « (s) » : 4 combinaisons de pluriels, à reprendre si Saliou le veut.

## Devine la sourate : nouveau bilan (22/12)

- Maquette de Saliou « Devine : bilan » : score sur une pièce dorée, record, meilleure série, une case par sourate, barre vers le niveau suivant, extraits ratés avec la sourate choisie à la place, « Nouvelle série », « Retour au quiz ». Fichier : `devine_end_page.dart`.
- Ajout à la maquette : une ligne sous la barre rappelle la vraie règle (8 sur 10, deux séries de suite, avec au moins 7 extraits nouveaux ; ce dernier point n'est pas écrit).
- Tous les extraits ratés sont montrés, pas seulement deux. En lecture, « Relire » ouvre la page du mushaf ; en écoute, « Réécouter » rejoue l'extrait.
- Contenu `20261222-785beeeb` construit dans `dist/`, **pas publié** : à publier avant d'ouvrir Devine, sinon les nouveaux textes manquent.

## Progression commune à pastilles (22/12)

- Demande de Saliou : la même progression dans les quiz. `QuizStepper` (`quiz_stepper.dart`) remplace les segments (récits, manche rapide, Devine, collection, épreuve) et la barre avec compteur (révision, après l'écoute, mémorisation).
- Une pastille par question : coche verte (trouvée seul), coche dorée (avec un indice), croix rouge (erreur), numéro dans un anneau doré (en cours), gris (à venir).
- Au-delà de 10 questions : dizaine par dizaine, avec « 13 / 20 » à côté.
- Inchangés : question du jour (une seule question), Défi (vies, sans fin connue), Duel (écran partagé, peu de place).

## Page de lancement du Défi, plus soignée (22/12)

Saliou préfère la page existante à trois maquettes nouvelles : même organisation, dessin amélioré. En-tête aux coins arrondis, cœur du milieu plus grand, record en pastille dorée ; modes et questions en cases de même largeur avec cœurs ou icône ; chrono avec son icône. L'en-tête garde la même hauteur dans les deux modes. Aucun texte ajouté. Moins d'espaces sous 780 de haut. `challenge_fit_test` vérifie que tout tient sans défiler de 360 × 640 à 430 × 932 (outils partagés avec le Duel dans `fit_phones.dart`).

## Duel plus compact (22/12)

- Demande de Saliou : rien ne doit dépasser de l'écran. Départ : prénoms sur une ligne, « VS » à cheval entre les deux cartes, consigne plus petite.
- Partie : trois tailles selon la hauteur de chaque moitié (serrée, normale, large). Serrée : verset plus petit, sans le rappel « Le plus rapide… ».
- `duel_fit_test.dart` vérifie, avec les vraies polices, le départ et les 532 questions des récits et des sourates (question puis résultat) sur 7 écrans, de 360 × 640 à 430 × 932. Avec une grande police, la page défile toujours.

## Thème sombre (23/12)

- Demande de Saliou : le quiz restait clair quand l'app est en sombre. Tous les écrans suivent maintenant le thème choisi dans l'app.
- `QuizColors` a deux palettes, `light` (les maquettes) et `dark` ; `QuizColors.of(context)` choisit selon la luminosité du thème. Ce n'est plus une `ThemeExtension` : elle n'était enregistrée nulle part, `copyWith` et `lerp` ne servaient à rien.
- **Un rôle, un usage.** Une couleur à la fois fond et texte ne marche pas dans les deux thèmes : `greenFill` (sous un texte) et `green` (texte, icône), `onFill` (texte sur un fond coloré) et `surface` (carte), `goldInk` (texte sur l'or) et `brownInk` (texte brun ailleurs), `error` (fond) et `danger` (texte).
- **L'image de partage d'une médaille reste claire** : celui qui la reçoit a son propre thème.
- Contrastes : au moins 4,5 pour chaque texte de la palette sombre sur ses fonds (`quiz_colors_test.dart`). Exception voulue : ce qui est désactivé ou écarté (réponse retirée, bouton en attente) est estompé.
- `quiz_dark_theme_test.dart` ouvre 16 pages en sombre et échoue si une surface claire y reste.
- Thème clair : 953 écrans des tests comparés avant et après, identiques sauf de petits changements voulus : textes d'erreur, chrono et « Effacer » un peu plus foncés (`#C0402B`), rail des interrupteurs coupés un peu plus gris, deux nuances de crème.
- Les couleurs des badges, des pièces dorées et des confettis sont les mêmes dans les deux thèmes.

## Petits et grands écrans (23/12)

- Demande de Saliou : vérifier l'affichage du quiz sur les petits et les grands écrans. Toutes les pages capturées à 360 × 640, 740 × 360, 820 × 1180 et 1180 × 820. Aucun débordement, mais des ajustements à faire.
- **Tablettes** : les pages s'étiraient d'un bord à l'autre. Le contenu est maintenant centré, 640 au plus pour les questions, bilans et réglages, 760 pour les listes de cartes (les largeurs du reste de l'app) ; les fonds gardent toute la largeur. Jeux de l'accueil sur deux colonnes, récits sur trois, médailles sur quatre. Duel : textes agrandis de 30 %, la tablette est posée à plat entre les joueurs.
- **Téléphone couché** (moins de 500 de haut, au moins 600 de large) : la question à gauche, les réponses à droite ; contenu hors de l'encoche, mais les fonds (bandeau de la question du jour, panneau du résultat) vont d'un bord à l'autre. Le Duel reste debout.
- **Petits téléphones** : dans le panneau du résultat, « Continuer » reste visible et l'explication défile au-dessus (avant, il fallait défiler jusqu'au bouton). Si le texte est si grand qu'il ne resterait plus de place à l'explication, tout défile comme avant.
- **Partout** : plus de « ? » seul à la ligne (`frenchSpaces`, espace insécable au moment d'afficher, les packs ne changent pas) ; lettres A, B, C entières avec un grand texte ; les trois cases des bilans à la même hauteur ; pastille « à revoir » et « Après la manche » alignées à droite.
- Outils : `quiz_layout.dart` (`QuizColumn` pour un bloc, `QuizLayout.padding` pour une liste ou sous un widget qui mesure son contenu). `quiz_screen_sizes_test.dart` ouvre 16 pages à six tailles, la fenêtre changeant sous la page comme lors d'une rotation.
- Regardé sur le Galaxy A16, debout et couché : accueil et question du jour. C'est là que le bandeau coupé au niveau de la caméra a été vu ; corrigé, testé et revu sur l'appareil, couché des deux côtés. Pas vérifié sur une vraie tablette.

## Clés de textes ajoutées à `textes-quiz.json`

À relire par Saliou (style).

| Clé | Texte | Écran |
| --- | --- | --- |
| `reglages.moment_libre` | « Une autre heure » | Choix de l'heure du rappel (30/12) |
| `devine.fin_entete` | Devine la sourate · Série terminée | Bilan de Devine (22/12) |
| `devine.fin_record_egale` | Record égalé | Bilan de Devine (22/12) |
| `devine.fin_serie_x` | Meilleure série x{n} | Bilan de Devine (22/12) |
| `devine.fin_vers_niveau` | Vers le niveau {niveau} | Bilan de Devine (22/12) |
| `devine.fin_niveau_regle` | Il faut {seuil} sur {total}, deux séries de suite. | Bilan de Devine (22/12) |
| `devine.fin_niveau_encore` | Encore une série à {seuil} ou plus. | Bilan de Devine (22/12) |
| `devine.fin_niveau_gagne` | Niveau {niveau} débloqué ! | Bilan de Devine (22/12) |
| `devine.fin_niveau_retour` | Prochaine série au niveau {niveau} | Bilan de Devine (22/12) |
| `devine.fin_relire_titre` | À relire tranquillement | Bilan de Devine (22/12) |
| `devine.fin_relire` | Relire | Bilan de Devine (22/12) |
| `devine.fin_reecouter` | Réécouter | Bilan de Devine (22/12) |
| `devine.fin_prise_pour` | prise pour {autre} | Bilan de Devine (22/12) |
| `devine.fin_nouvelle_serie` | Nouvelle série | Bilan de Devine (22/12) |
| `devine.fin_case_trouvee` | {sourate}, trouvée | Bilan de Devine (22/12) |
| `devine.fin_case_ratee` | {sourate}, ratée | Bilan de Devine (22/12) |
| `defi.intro` | Réponds juste le plus longtemps possible. Au bout de {n} erreurs, c'est fini. | FunDefi (F1) |
| `defi.intro_sans_faute` | Réponds juste le plus longtemps possible. À la première erreur, c'est fini. | FunDefi (F1) |
| `defi.record` | Ton record : {n} bonnes réponses | FunDefi (F1) |
| `defi.record_un` | Ton record : 1 bonne réponse | FunDefi (F1) |
| `defi.record_aucun` | Pas encore de record | FunDefi (F1) |
| `defi.mode` | Mode | FunDefi (F1) |
| `defi.mode_vies` | {n} vies | FunDefi (F1) |
| `defi.mode_sans_faute` | Sans faute | FunDefi (F1) |
| `defi.questions` | Questions | FunDefi (F1) |
| `defi.theme_tout` | Tout mélanger | FunDefi (F1) |
| `defi.theme_recits` | Récits | FunDefi (F1) |
| `defi.theme_sourates` | Sourates | FunDefi (F1) |
| `defi.chrono` | Chrono de {s} secondes | FunDefi (F1) |
| `defi.chrono_non` | Désactivé : prends le temps de lire | FunDefi (F1) |
| `defi.chrono_oui` | Temps écoulé : une vie en moins | FunDefi (F1) |
| `defi.lancer` | Lancer le défi | FunDefi (F1) |
| `defi.tuile_record` | Ton record : {n} | Accueil du quiz (F1) |
| `defi.question_n` | Question {n} | FunDefiQ (F1) |
| `defi.bonnes` | {n} bonnes réponses | FunDefiQ (F1) |
| `defi.bonnes_une` | {n} bonne réponse | FunDefiQ (F1) |
| `defi.record_court` | Record {n} | FunDefiQ (F1) |
| `defi.encore` | Encore {n} pour battre ton record | FunDefiQ (F1) |
| `defi.premier` | Ton premier record se joue maintenant | FunDefiQ (F1) |
| `defi.battu` | Record battu ! Jusqu'où iras-tu ? | FunDefiQ (F1) |
| `defi.carte_recit` | Récit de {prophete} | FunDefiQ (F1) |
| `defi.carte_sourates` | SOURATES | FunDefiQ (F1) |
| `defi.pas_indice` | Pas d'indice dans le défi : à toi de jouer ! | FunDefiQ (F1) |
| `defi.vies_description` | Vies restantes : {n} sur {total} | FunDefiQ (F1) |
| `defi.secondes` | {n} s | FunDefiQ (F1) |
| `defi.temps_ecoule` | Temps écoulé ! | FunDefiVie (F1) |
| `defi.reste_vies` | Il te reste {n} vies. | FunDefiVie (F1) |
| `defi.plus_de_vie` | C'était ta dernière vie. | FunDefiVie (F1) |
| `defi.sans_faute_fin` | Sans faute : la partie s'arrête ici. | FunDefiVie (F1) |
| `defi.ira_revision` | Cette question ira dans ta révision. | FunDefiVie (F1) |
| `defi.quitter_score` | Ton score : {n} bonnes réponses | FunQuitDefi (F1) |
| `defi.quitter_score_un` | Ton score : 1 bonne réponse | FunQuitDefi (F1) |
| `defi.quitter_score_zero` | Ton score : aucune bonne réponse | FunQuitDefi (F1) |
| `defi.quitter_record` | Ton record reste à {n} | FunQuitDefi (F1) |
| `defi.quitter_nouveau` | C'est ton nouveau record | FunQuitDefi (F1) |
| `defi.quitter_terminer` | Terminer la partie | FunQuitDefi (F1) |
| `defi.fin_nouveau_record` | NOUVEAU RECORD | FunDefiFin (F1) |
| `defi.fin_titre` | DÉFI TERMINÉ | FunDefiFin (F1) |
| `defi.fin_tout` | TU AS JOUÉ TOUTES LES QUESTIONS | FunDefiFin (F1) |
| `defi.fin_score` | bonnes réponses dans ce défi | FunDefiFin (F1) |
| `defi.fin_score_un` | bonne réponse dans ce défi | FunDefiFin (F1) |
| `defi.fin_ancien` | ancien record {n} | FunDefiFin (F1) |
| `defi.fin_record` | ton record : {n} | FunDefiFin (F1) |
| `defi.fin_jouees` | questions jouées | FunDefiFin (F1) |
| `defi.fin_jouee` | question jouée | FunDefiFin (F1) |
| `defi.fin_moyenne` | par question en moyenne | FunDefiFin (F1) |
| `defi.fin_erreurs` | Tes {n} erreurs, ajoutées à ta révision | FunDefiFin (F1) |
| `defi.fin_erreur` | Ton erreur, ajoutée à ta révision | FunDefiFin (F1) |
| `dialogues.reset_defi` | Tes records au Défi | FunReset (F1) |
| `duel.titre` | Duel face à face | FunDuel (U1) |
| `duel.joueur1` | JOUEUR 1 · EN BAS | FunDuel (U1) |
| `duel.joueur2` | JOUEUR 2 · EN HAUT | FunDuel (U1) |
| `duel.prenom` | Prénom | FunDuel (U1) |
| `duel.nom1` | Joueur 1 | FunDuel (U1) |
| `duel.nom2` | Joueur 2 | FunDuel (U1) |
| `duel.vs` | VS | FunDuel (U1) |
| `duel.questions` | Questions | FunDuel (U1) |
| `duel.theme` | Thème | FunDuel (U1) |
| `duel.consigne` | Posez le téléphone à plat entre vous deux. Chacun joue sur sa moitié d'écran, en même temps. | FunDuel (U1) |
| `duel.lancer` | C'est parti | FunDuel (U1) |
| `duel.prets` | Prêts ? | FunDuelPret (U1) |
| `duel.n_questions` | {n} questions | FunDuelPret (U1) |
| `duel.pret_aide` | Touche quand tu es prêt à jouer | FunDuelPret (U1) |
| `duel.pret` | Je suis prêt | FunDuelPret (U1) |
| `duel.pret_fait` | C'est bon ! | FunDuelPret (U1) |
| `duel.question` | Q {n} / {total} | FunDuelVis (U1) |
| `duel.envoyee` | Réponse envoyée · on attend {nom} | FunDuelVis (U1) |
| `duel.rapidite` | Le plus rapide avec la bonne réponse gagne +{n} | FunDuelVis (U1) |
| `duel.pause_bouton` | Mettre le duel en pause | FunDuelVis (U1) |
| `duel.bonne` | Bonne réponse | FunDuelVisRes (U1) |
| `duel.rate` | Raté | FunDuelVisRes (U1) |
| `duel.verset` | Verset {ref} | FunDuelVisRes (U1) |
| `duel.temps` | Temps écoulé | FunDuelVisRes (U1) |
| `duel.points` | +{n} | FunDuelVisRes (U1) |
| `duel.points_bonus` | +{n} · +{b} rapidité | FunDuelVisRes (U1) |
| `duel.fin` | Fin | FunDuelFin (U1) |
| `duel.score` | {a} – {b} | FunDuelFin (U1) |
| `duel.victoire` | Victoire, {nom} ! | FunDuelFin (U1) |
| `duel.bien_joue` | Bien joué, {nom} ! | FunDuelFin (U1) |
| `duel.egalite` | Égalité ! | FunDuelFin (U1) |
| `duel.pts` | {n} pts | FunDuelFin (U1) |
| `duel.justes` | {n} / {total} justes | FunDuelFin (U1) |
| `duel.revanche` | Revanche | FunDuelFin (U1) |
| `duel.terminer` | Terminer | FunDuelFin (U1) |
| `performances.titre` | Mes performances | FunPerf (P1) |
| `performances.jours_affilee` | jours d’affilée | FunPerf (P1) |
| `performances.jours_affilee_un` | jour d’affilée | FunPerf (P1) |
| `performances.cette_semaine` | cette semaine | FunPerf (P1) |
| `performances.ton_record` | ton record | FunPerf (P1) |
| `performances.ta_semaine` | Ta semaine | FunPerf (P1) |
| `performances.questions` | questions | FunPerf (P1) |
| `performances.questions_une` | question | FunPerf (P1) |
| `performances.premier_coup` | dont {n} trouvées du premier coup | FunPerf (P1) |
| `performances.premier_coup_une` | dont 1 trouvée du premier coup | FunPerf (P1) |
| `performances.retrouvees` | réponses retrouvées | FunPerf (P1) |
| `performances.retrouvees_une` | réponse retrouvée | FunPerf (P1) |
| `performances.en_revision` | en révision | FunPerf (P1) |
| `performances.recit_semaine` | TON RÉCIT DE LA SEMAINE | FunPerf (P1) |
| `performances.recit_manches` | {prophete}, {n} manches jouées | FunPerf (P1) |
| `performances.recit_manches_une` | {prophete}, 1 manche jouée | FunPerf (P1) |
| `performances.explorer` | Explorer | FunPerf (P1) |
| `performances.calendrier_titre` | Mon calendrier | FunPerf (P1) |
| `performances.calendrier_texte` | Jours de pratique et questions par jour | FunPerf (P1) |
| `performances.reussites_titre` | Mes réussites | FunPerf (P1) |
| `performances.reussites_medailles` | {n} médailles de récits | FunPerf (P1) |
| `performances.reussites_medailles_une` | {n} médaille de récit | FunPerf (P1) |
| `performances.reussites_badges` | {n} badges | FunPerf (P1) |
| `performances.reussites_badges_un` | {n} badge | FunPerf (P1) |
| `performances.chiffres_titre` | Tous mes chiffres | FunPerf (P1) |
| `performances.chiffres_texte` | {n} questions · {p} % du premier coup | FunPerf (P1) |
| `performances.chiffres_texte_une` | 1 question · {p} % du premier coup | FunPerf (P1) |
| `performances.chiffres_texte_aucune` | Quiz et lecture | FunPerf (P1) |
| `performances.jour_les_deux` | Lecture et quiz | FunPerfCal (P1) |
| `performances.jour_lecture` | Lecture | FunPerfCal (P1) |
| `performances.jour_quiz` | Quiz | FunPerfCal (P1) |
| `performances.jour_grace` | Jour de grâce | FunPerfCal (P1) |
| `performances.jour_rien` | Pas de pratique | FunPerfCal (P1) |
| `performances.jour_a_venir` | À venir | FunPerfCal (P1) |
| `performances.jour_fait` | Jour validé | FunPerfCal (P1) |
| `performances.aujourdhui` | aujourd’hui | FunPerfCal (P1) |
| `performances.mois_precedent` | Mois précédent | FunPerfCal (P1) |
| `performances.mois_suivant` | Mois suivant | FunPerfCal (P1) |
| `performances.questions_par_jour` | Questions par jour | FunPerfCal (P1) |
| `performances.periode` | {n} j | FunPerfCal (P1) |
| `performances.maximum` | max {n} | FunPerfCal (P1) |
| `performances.graphique_vide` | Pas encore de question sur cette période. | FunPerfCal (P1) |
| `performances.graphique_lecteur` | {n} questions en {jours} jours, {max} au plus en un jour. | FunPerfCal (P1) |
| `performances.grace_disponible` | Ton jour de grâce de la semaine est encore disponible : une journée manquée ne casse pas ta série. | FunPerfCal (P1) |
| `performances.grace_utilisee` | Ton jour de grâce de la semaine est utilisé : il a gardé ta série. | FunPerfCal (P1) |
| `performances.medailles_recits` | Médailles des récits | FunPerfReussites (P1, P2) |
| `performances.tout_voir` | Tout voir | FunPerfReussites (P1, P2) |
| `performances.compte` | {n} sur {total} | FunPerfReussites (P1, P2) |
| `performances.badges` | Badges | FunPerfReussites (P1, P2) |
| `performances.badge_obtenu` | Obtenu le {date} | FunPerfReussites (P1, P2) |
| `performances.commencer` | Commencer | FunPerfReussites (P1, P2) |
| `performances.recit_nom` | Récit de {prophete} | FunPerfReussites (P1, P2) |
| `performances.section_quiz` | Quiz | FunPerfChiffres (P1) |
| `performances.section_lecture` | Lecture | FunPerfChiffres (P1) |
| `performances.avec_ou_sans_objectif` | avec ou sans objectif | FunPerfChiffres (P1, renommé par I6) |
| `performances.repondues` | questions répondues | FunPerfChiffres (P1) |
| `performances.repondues_une` | question répondue | FunPerfChiffres (P1) |
| `performances.trouvees_premier_coup` | trouvées du premier coup | FunPerfChiffres (P1) |
| `performances.maitrisees` | questions maîtrisées après révision | FunPerfChiffres (P1) |
| `performances.maitrisees_une` | question maîtrisée après révision | FunPerfChiffres (P1) |
| `performances.record_defi` | record du Défi 3 vies | FunPerfChiffres (P1) |
| `performances.sourates_collection` | sourates de la collection | FunPerfChiffres (P1) |
| `performances.duels_gagnes` | duels gagnés | FunPerfChiffres (P1) |
| `performances.duels_gagnes_un` | duel gagné | FunPerfChiffres (P1) |
| `performances.pages_lues` | pages lues | FunPerfChiffres (P1) |
| `performances.pages_lues_une` | page lue | FunPerfChiffres (P1) |
| `performances.khatms` | khatms terminés | FunPerfChiffres (P1) |
| `performances.khatms_un` | khatm terminé | FunPerfChiffres (P1) |
| `performances.lecture_active` | de lecture active | FunPerfChiffres (P1) |
| `performances.heures` | {n} h | FunPerfChiffres (P1) |
| `performances.minutes` | {n} min | FunPerfChiffres (P1) |
| `performances.moyenne` | pages par jour en moyenne (30 jours) | FunPerfChiffres (P1) |
| `performances.ma_lecture` | Ma lecture | FunPerfChiffres (P1) |
| `performances.ma_lecture_texte` | Le détail de tes pages lues | FunPerfChiffres (P1) |
| `performances.vide_jour` | jour | FunPerfVide (P1) |
| `performances.vide_attend` | Ce qui t’attend | FunPerfVide (P1) |
| `performances.vide_medailles` | médailles de récits | FunPerfVide (P1) |
| `performances.vide_sourates` | sourates gagnées | FunPerfVide (P1) |
| `performances.vide_questions` | questions trouvées | FunPerfVide (P1) |
| `performances.vide_jouer` | Jouer ma première question | FunPerfVide (P1) |
| `badges.nouveau` | NOUVEAU BADGE | Feuille « Nouveau badge » (P2) |
| `badges.nouveaux` | {n} NOUVEAUX BADGES | Feuille « Nouveau badge » (P2) |
| `badges.pour_toujours` | Il est à toi pour toujours. | Feuille « Nouveau badge » (P2) |
| `badges.pour_toujours_plusieurs` | Ils sont à toi pour toujours. | Feuille « Nouveau badge » (P2) |
| `badges.voir` | Voir mes réussites | Feuille « Nouveau badge » (P2) |
| `badges.continuer` | Continuer | Feuille « Nouveau badge » (P2) |
| `badges.une_semaine_titre` | Une semaine | FunPerfReussites et feuille (P2) |
| `badges.une_semaine_texte` | {n} jours de pratique d’affilée | FunPerfReussites et feuille (P2) |
| `badges.defi_reussi_titre` | Défi réussi | FunPerfReussites et feuille (P2) |
| `badges.defi_reussi_texte` | Plus de {n} dans le Défi 3 vies | FunPerfReussites et feuille (P2) |
| `badges.memoire_solide_titre` | Mémoire solide | FunPerfReussites et feuille (P2) |
| `badges.memoire_solide_texte` | {n} questions maîtrisées en révision | FunPerfReussites et feuille (P2) |
| `badges.un_mois_titre` | Un mois | FunPerfReussites et feuille (P2) |
| `badges.un_mois_texte` | {n} jours de pratique en {total} jours | FunPerfReussites et feuille (P2) |
| `badges.demi_collection_titre` | Demi-collection | FunPerfReussites et feuille (P2) |
| `badges.demi_collection_texte` | {n} sourates dont tu sais le numéro | FunPerfReussites et feuille (P2) |
| `badges.champion_duel_titre` | Champion du duel | FunPerfReussites et feuille (P2) |
| `badges.champion_duel_texte` | {n} duels gagnés | FunPerfReussites et feuille (P2) |
| `audio.stockage_groupe_juz` | MÉMORISATION · PAR JUZ | FunAudioJuz, FunAudioStockage (A7) |
| `audio.stockage_juz_tous` | Les 30 juz | FunAudioJuz, FunAudioStockage (A7) |
| `audio.stockage_juz_total` | {taille} en tout | FunAudioJuz, FunAudioStockage (A7) |
| `audio.stockage_juz_voir` | Voir | FunAudioJuz, FunAudioStockage (A7) |
| `audio.stockage_juz_reduire` | Réduire | FunAudioJuz, FunAudioStockage (A7) |
| `audio.stockage_juz_partiel` | {n} versets · à reprendre | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_titre` | Juz {n} pas encore téléchargé | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_titre_partiel` | Juz {n} téléchargé en partie | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_texte_jeu` | Tu peux le télécharger pour jouer partout, ou jouer tout de suite : chaque verset se charge quand tu l'écoutes. | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_texte` | Une fois téléchargé, tu écoutes ses versets sans connexion. | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_detail` | {taille} · {n} versets · {recitateur} | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_wifi` | En Wi-Fi : environ {n} min | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_attente` | Tu n'es pas en Wi-Fi : le téléchargement commencera dès que tu le seras. | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_mobile` | Tu es en données mobiles : {taille} seront utilisés. | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_telecharger` | Télécharger le juz {n} | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_jouer` | Jouer en ligne maintenant | FunAudioJuz, FunAudioStockage (A7) |
| `audio.juz_plus_tard` | Plus tard | FunAudioJuz, FunAudioStockage (A7) |
| `memorisation.recitation_ecoute` | Chaque verset se charge quand tu l'écoutes | FunMemoZone (A7) |
| `memorisation.recitation_pret` | Juz {n} téléchargé | FunMemoZone (A7) |
| `memorisation.recitation_a_telecharger` | Juz {n} à télécharger · {taille} | FunMemoZone (A7) |
| `memorisation.recitation_en_cours` | Juz {n} en cours · {fait} / {total} | FunMemoZone (A7) |
| `memorisation.recitation_attente` | Juz {n} · attend le Wi-Fi | FunMemoZone (A7) |
| `memorisation.titre` | Mémorisation | Mémorisation (M1 à M3) |
| `memorisation.arabe` | حفظ | Mémorisation (M1 à M3) |
| `memorisation.retour` | Revenir à ma partie | Mémorisation (M1 à M3) |
| `memorisation.tuile_texte` | Teste ce que tu connais par cœur | Mémorisation (M1 à M3) |
| `memorisation.tuile_zone` | {zone} · {p} % de réussite | Mémorisation (M1 à M3) |
| `memorisation.ou` | Où veux-tu te tester ? | Mémorisation (M1 à M3) |
| `memorisation.onglet_sourates` | Sourates | Mémorisation (M1 à M3) |
| `memorisation.onglet_juz` | Juz | Mémorisation (M1 à M3) |
| `memorisation.onglet_hizb` | Hizb | Mémorisation (M1 à M3) |
| `memorisation.onglet_quart` | Quart | Mémorisation (M1 à M3) |
| `memorisation.onglet_tout` | Tout | Mémorisation (M1 à M3) |
| `memorisation.zone_juz` | Juz {n} | Mémorisation (M1 à M3) |
| `memorisation.zone_hizb` | Hizb {n} | Mémorisation (M1 à M3) |
| `memorisation.zone_quart` | Quart {n} | Mémorisation (M1 à M3) |
| `memorisation.zone_tout` | Tout le Coran | Mémorisation (M1 à M3) |
| `memorisation.zone_juz_plusieurs` | {n} juz | Mémorisation (M1 à M3) |
| `memorisation.zone_hizb_plusieurs` | {n} hizb | Mémorisation (M1 à M3) |
| `memorisation.zone_quart_plusieurs` | {n} quarts | Mémorisation (M1 à M3) |
| `memorisation.zone_sourates_plusieurs` | {n} sourates | Mémorisation (M1 à M3) |
| `memorisation.resume_sourates` | {n} sourates | Mémorisation (M1 à M3) |
| `memorisation.resume_sourates_une` | 1 sourate | Mémorisation (M1 à M3) |
| `memorisation.resume_versets` | {n} versets | Mémorisation (M1 à M3) |
| `memorisation.deja_travaille` | Déjà travaillé | Mémorisation (M1 à M3) |
| `memorisation.choisir` | Choisis au moins une zone | Mémorisation (M1 à M3) |
| `memorisation.recitation` | Récitation : {recitateur} | Mémorisation (M1 à M3) |
| `memorisation.niveau` | Niveau | Mémorisation (M1 à M3) |
| `memorisation.normal` | Normal | Mémorisation (M1 à M3) |
| `memorisation.normal_texte` | Mauvaises réponses prises dans la zone | Mémorisation (M1 à M3) |
| `memorisation.pieges` | Pièges | Mémorisation (M1 à M3) |
| `memorisation.pieges_texte` | Des versets qui se ressemblent | Mémorisation (M1 à M3) |
| `memorisation.nombre` | Nombre de questions | Mémorisation (M1 à M3) |
| `memorisation.possibles` | {n} questions possibles sur cette zone. | Mémorisation (M1 à M3) |
| `memorisation.possibles_une` | 1 question possible sur cette zone. | Mémorisation (M1 à M3) |
| `memorisation.aucune` | Cette zone est trop courte pour poser une question. | Mémorisation (M1 à M3) |
| `memorisation.elargir` | Elle est toute petite. Tu peux l'élargir : | Mémorisation (M1 à M3) |
| `memorisation.elargir_voisines` | Ajouter les sourates voisines | Mémorisation (M1 à M3) |
| `memorisation.elargir_zone` | Prendre {zone} | Mémorisation (M1 à M3) |
| `memorisation.commencer` | Commencer · {zone} · {n} questions | Mémorisation (M1 à M3) |
| `memorisation.commencer_une` | Commencer · {zone} · 1 question | Mémorisation (M1 à M3) |
| `memorisation.en_cours_titre` | Tu as une partie en cours | Mémorisation (M1 à M3) |
| `memorisation.en_cours_texte` | {zone} · question {q} sur {total} | Mémorisation (M1 à M3) |
| `memorisation.reprendre` | Reprendre | Mémorisation (M1 à M3) |
| `memorisation.nouvelle` | Nouvelle partie | Mémorisation (M1 à M3) |
| `memorisation.nouvelle_texte` | La partie en cours s'arrêtera là. Tes réponses déjà données restent enregistrées. | Mémorisation (M1 à M3) |
| `memorisation.question_sourate` | De quelle sourate vient ce verset ? | Mémorisation (M1 à M3) |
| `memorisation.question_suite` | Quel verset vient après ? | Mémorisation (M1 à M3) |
| `memorisation.sourate_numero` | Sourate {n} | Mémorisation (M1 à M3) |
| `memorisation.note_zone` | Les propositions viennent toutes de la zone choisie. | Mémorisation (M1 à M3) |
| `memorisation.note_pieges` | Attention, des versets se ressemblent. | Mémorisation (M1 à M3) |
| `memorisation.note_refrain` | Ce verset revient plusieurs fois : le verset d'avant est affiché aussi. | Mémorisation (M1 à M3) |
| `memorisation.verset_avant` | Le verset d'avant | Mémorisation (M1 à M3) |
| `memorisation.suite_bon` | C'est bien le verset {ref}. | Mémorisation (M1 à M3) |
| `memorisation.suite_faux` | La suite était le verset {ref}. | Mémorisation (M1 à M3) |
| `memorisation.sourate_bon` | C'est bien {sourate}, verset {n}. | Mémorisation (M1 à M3) |
| `memorisation.sourate_faux` | Il vient de {sourate}, verset {n}. | Mémorisation (M1 à M3) |
| `memorisation.verset_affiche` | LE VERSET | Mémorisation (M1 à M3) |
| `memorisation.verset_suivant` | LA SUITE | Mémorisation (M1 à M3) |
| `memorisation.explication_suite` | Après {avant} vient {apres}. | Mémorisation (M1 à M3) |
| `memorisation.explication_sourate` | C'est le verset {n} de {sourate}. | Mémorisation (M1 à M3) |
| `memorisation.bilan_titre` | {zone} · niveau {niveau} | Mémorisation (M1 à M3) |
| `memorisation.bilan_reussite` | Réussite aux exercices : {p} % | Mémorisation (M1 à M3) |
| `memorisation.bilan_ecart_plus` | (+{n}) | Mémorisation (M1 à M3) |
| `memorisation.bilan_ecart_moins` | (−{n}) | Mémorisation (M1 à M3) |
| `memorisation.bilan_vus` | sur {vus} versets vus, zone de {total} | Mémorisation (M1 à M3) |
| `memorisation.bilan_vus_un` | sur 1 verset vu, zone de {total} | Mémorisation (M1 à M3) |
| `memorisation.bilan_par_sourate` | Par sourate | Mémorisation (M1 à M3) |
| `memorisation.bilan_confusion` | CONFUSION À TRAVAILLER | Mémorisation (M1 à M3) |
| `memorisation.bilan_confusions` | CONFUSIONS À TRAVAILLER | Mémorisation (M1 à M3) |
| `memorisation.bilan_erreurs` | {n} versets ratés sont envoyés dans ta révision. | Mémorisation (M1 à M3) |
| `memorisation.bilan_erreurs_une` | 1 verset raté est envoyé dans ta révision. | Mémorisation (M1 à M3) |
| `memorisation.bilan_sans_faute` | Aucune erreur : rien à revoir. | Mémorisation (M1 à M3) |
| `memorisation.recommencer` | Rejouer cette zone | Mémorisation (M1 à M3) |
| `memorisation.changer` | Changer de zone | Mémorisation (M1 à M3) |
| `dialogues.reset_memorisation` / `_un` | {n} versets testés en mémorisation / 1 verset testé en mémorisation | FunReset |
| `reglages.groupe_recitation` (modifiée) | RÉCITATION DANS LES JEUX | FunReglages |
| `reglages.hors_connexion_texte_lots` (modifiée) | Extraits de Devine et juz téléchargés | FunReglages |
| `epreuve.resultat_bon` | Bonne réponse ! | Épreuve et médaille (C2, C3) |
| `epreuve.resultat_faux` | Pas cette fois | Épreuve et médaille (C2, C3) |
| `epreuve.bonne_reponse` | BONNE RÉPONSE | Épreuve et médaille (C2, C3) |
| `epreuve.ton_choix` | TON CHOIX | Épreuve et médaille (C2, C3) |
| `epreuve.ecouter` | Écouter | Épreuve et médaille (C2, C3) |
| `epreuve.arreter` | Arrêter | Épreuve et médaille (C2, C3) |
| `epreuve.son_indisponible` | La récitation n'est pas disponible pour l'instant. | Épreuve et médaille (C2, C3) |
| `epreuve.suivante` | Question suivante | Épreuve et médaille (C2, C3) |
| `epreuve.voir_resultat` | Voir mon résultat | Épreuve et médaille (C2, C3) |
| `epreuve.verset_court` | v. {n} | Épreuve et médaille (C2, C3) |
| `partage.image_progression_sourates` | Versets appris · {n} médailles de sourates | Épreuve et médaille (C2, C3) |
| `partage.image_progression_sourates_une` | Versets appris · 1 médaille de sourate | Épreuve et médaille (C2, C3) |
| `partage.image_decouvre_sourates` | Apprends les sourates du Coran avec le tafsir en wolof | Épreuve et médaille (C2, C3) |
| `bilans.medailles_groupe_sourates` | Sourates du Coran | Épreuve et médaille (C2, C3) |
| `bilans.medailles_regle_sourates` | une médaille par sourate apprise | Épreuve et médaille (C2, C3) |
| `bilans.medailles_sourates_vide` | Apprends la traduction de tous les versets d'une sourate pour gagner sa médaille. | Épreuve et médaille (C2, C3) |
| `bilans.medaille_sourate_texte` | Tu connais la traduction de tous ses versets, et tu l'as confirmé un autre jour. | Épreuve et médaille (C2, C3) |
| `bilans.voir_sourate` | Voir la sourate | Épreuve et médaille (C2, C3) |
| `dialogues.reset_sourates` | {n} sourates complétées | Épreuve et médaille (C2, C3) |
| `dialogues.reset_sourates_une` | 1 sourate complétée | Épreuve et médaille (C2, C3) |
| `dialogues.reset_medailles_sourates` | {n} médailles de sourates | Épreuve et médaille (C2, C3) |
| `dialogues.reset_medailles_sourates_une` | 1 médaille de sourate | Épreuve et médaille (C2, C3) |
| `collection.tuile_compte` | {n} / {total} | Collection (C1) |
| `collection.completees` | {n} sourates complétées | Collection (C1) |
| `collection.completees_une` | 1 sourate complétée | Collection (C1) |
| `collection.completees_zero` | Ta collection commence | Collection (C1) |
| `collection.sous_titre` | Une sourate est à toi quand tu sais son numéro par cœur. | Collection (C1) |
| `collection.filtre_toutes` | Toutes | Collection (C1) |
| `collection.filtre_en_cours` | En cours | Collection (C1) |
| `collection.filtre_juz_amma` | Juz ‘Amma | Collection (C1) |
| `collection.filtre_a_decouvrir` | À découvrir | Collection (C1) |
| `collection.legende_completee` | Complétée | Collection (C1) |
| `collection.filtre_vide` | Aucune sourate ici pour l'instant. | Collection (C1) |
| `collection.reprendre` | Reprendre l'entraînement | Collection (C1) |
| `collection.comment_titre` | Comment gagner une sourate ? | Collection (C1) |
| `collection.comment_note` | Chaque étape allume un point sous la case. | Collection (C1) |
| `collection.case_description` | Sourate {n}, {sourate} : {etat} | Collection (C1) |
| `collection.fiche_sourate` | SOURATE {n} | Collection (C1) |
| `collection.fiche_mecquoise` | {n} versets · Mecquoise | Collection (C1) |
| `collection.fiche_medinoise` | {n} versets · Médinoise | Collection (C1) |
| `collection.fiche_ce_que_tu_sais` | Ce que tu sais de cette sourate | Collection (C1) |
| `collection.savoir_numero` | Son numéro | Collection (C1) |
| `collection.savoir_sens` | Le sens de son nom | Collection (C1) |
| `collection.savoir_sens_trouve` | {sourate} : {sens} | Collection (C1) |
| `collection.savoir_a_decouvrir` | Encore à découvrir | Collection (C1) |
| `collection.trouver_sens` | Trouver le sens de son nom | Collection (C1) |
| `collection.lire` | Lire et écouter le tafsir | Collection (C1) |
| `collection.question_sens` | Le sens d'un nom | Collection (C1) |
| `collection.question_arabe` | سورة | Collection (C1) |
| `audio.prep_titre`, `audio.prep_sous_titre`, `audio.prep_partie`, `audio.prep_taille` | Je prépare ta partie… ; {n} extraits : quelques secondes. ; Ta première partie · {n} extraits ; {fait} / {total} Mo | FunAudioPrep |
| `audio.prep_mobile`, `audio.prep_wifi`, `audio.prep_reste`, `audio.prep_recitation`, `audio.prep_quitter` | Données mobiles ; Wi-Fi ; Le reste des extraits arrive ensuite, en Wi-Fi. ; Récitation : {recitateur}, verset par verset. ; Tu peux quitter : le téléchargement continue. | FunAudioPrep |
| `audio.prep_attente`, `audio.prep_commencer`, `audio.prep_lire` | Commencer · bientôt prêt ; Commencer ; Jouer en silence en attendant | FunAudioPrep |
| `audio.continuer_lecture_titre`, `audio.continuer_lecture_texte`, `audio.continuer_lecture_bouton`, `audio.continuer_lecture_attendre` | Continuer en lecture ? ; Le son n'est pas disponible. Tu peux continuer en lisant les extraits ; tes réponses déjà données restent enregistrées. ; Continuer en lecture ; Attendre le son | FunAudioSilence remplacé par une proposition |
| `audio.erreur_titre`, `audio.erreur_texte`, `audio.erreur_reessayer`, `audio.erreur_lire` | Le son ne charge pas ; Cette question ne compte pas tant que tu n'as pas pu l'entendre ou la lire. ; Réessayer ; Lire le verset | FunAudioErreur |
| `devine.titre`, `devine.mode_ecoute`, `devine.mode_lecture`, `devine.choisir_mode`, `devine.niveau`, `devine.compteur` | Devine la sourate ; Écouter ; Lire en silence ; Choisis comment jouer ; Niveau {niveau} ; {n} / {total} | Accueil, FunDevine |
| `devine.rejouer`, `devine.jouer`, `devine.chargement`, `devine.quitter` | Rejouer ; Écouter l'extrait ; L'extrait se prépare… ; Quitter pour l'instant | FunDevine |
| `devine.bonne_reponse`, `devine.mauvaise_reponse`, `devine.a_revoir`, `devine.continuer` | Bravo ! C'est la sourate {sourate}. ; C'était la sourate {sourate}. ; Tu la reverras en révision. ; Continuer | FunDevineOk, FunDevineOups |
| `devine.fin_titre`, `devine.fin_score`, `devine.fin_record`, `devine.fin_serie`, `devine.fin_revoir`, `devine.fin_terminer` | Série terminée ! ; {score} / {total} sourates trouvées ; Record : {score} / {total} ; Meilleure série : {n} ; À réécouter tranquillement ; Terminer | FunDevineFin |
| `devine.erreur_lecture` | Ce passage n'est pas disponible en lecture. Essaie l'écoute. | Réservée au repli de lecture |
| `epreuve.traduction_question`, `epreuve.verset_question` | Quelle est sa traduction ? ; Quel est ce verset en arabe ? | FunRevQ Épreuve (R3) |
| `ecoute.carte_label`, `ecoute.carte_question`, `ecoute.carte_info`, `ecoute.repondre`, `ecoute.plus_tard` | Après l'écoute · {n} questions ; Qu'as-tu retenu des versets {debut} à {fin} ? ; L'écoute continue pendant que tu réponds. ; Répondre ; Plus tard | FunLecteur (E1) |
| `ecoute.question_carte`, `ecoute.reecouter` | Après l'écoute · versets {debut} à {fin} ; Réécouter le verset {n} en wolof | FunEcoute (E1) |
| `ecoute.fin_titre`, `ecoute.fin_score`, `ecoute.fin_texte`, `ecoute.fin_texte_erreurs`, `ecoute.reprendre`, `ecoute.voir_recit` | Après l'écoute ; {n} sur {total} ! ; Tu as bien suivi les versets {debut} à {fin} de la sourate {sourate}. ; Les versets manqués reviendront dans ta révision. ; Reprendre l'écoute au verset {n} ; Voir le récit de {prophete} | FunEcouteFin (E1) |
| `ecoute.tuile_attente`, `ecoute.tuile_vide`, `ecoute.tuile_vide_bouton` | Versets {debut} à {fin} · {sourate} ; Écoute un passage, les questions arrivent ensuite. ; Écouter le tafsir | Tuile de l'accueil (E1) |
| `ecoute.indisponible`, `ecoute.tafsir_indisponible` | Ce passage n'est plus disponible. ; Télécharge la sourate pour écouter l'explication en wolof. | Réservées (passage supprimé, tafsir absent) |
| `reglages.groupe_recitation`, `reglages.recitateur_bientot`, `reglages.hors_connexion_texte_lots` | RÉCITATION (DEVINE LA SOURATE) ; {recitateur} · d'autres récitateurs bientôt ; Les extraits de Devine restent sur le téléphone | FunReglages (A6) ; constantes ajoutées pour `reglages.recitateur`, `recitateur_defaut`, `hors_connexion`, `gerer` déjà présents |
| `audio.stockage_place`, `audio.stockage_groupe_devine`, `audio.stockage_facile`, `audio.stockage_moyen`, `audio.stockage_difficile` | {taille} sur ce téléphone ; DEVINE LA SOURATE ; Facile ; Moyen ; Difficile | FunAudioStockage (A6) |
| `audio.stockage_versets`, `audio.stockage_versets_attente_wifi`, `audio.stockage_versets_en_cours`, `audio.stockage_versets_a_venir`, `audio.stockage_taille`, `audio.stockage_taille_partielle`, `audio.mo` | {n} versets ; {n} versets · attend le Wi-Fi ; {n} versets · en cours ; {n} versets · arrive quand tu joues ce niveau ; {taille} ; {fait} / {total} ; {n} Mo | FunAudioStockage (A6) |
| `audio.stockage_groupe_options`, `audio.stockage_wifi`, `audio.stockage_wifi_texte`, `audio.stockage_garder`, `audio.stockage_garder_texte`, `audio.stockage_vider` | OPTIONS ; Seulement en Wi-Fi ; Sauf les extraits de la partie en cours (environ 1 Mo) ; Garder les versets écoutés ; Ils restent à écouter sans connexion ; Vider le cache audio ({taille}) | FunAudioStockage (A6) |
| `audio.vider_titre`, `audio.vider_texte`, `audio.vider_confirmer`, `audio.vider_garder` | Vider le cache audio ? ; Les récitations enregistrées ({taille}) seront supprimées. Elles se téléchargeront de nouveau quand tu joueras. ; Oui, vider le cache ; Garder les récitations | Confirmation (A6, pas de maquette) |
| `question.devine_question` | De quelle sourate vient cet extrait ? | FunDevine (D1, D2) |
| `question.carte_recit` | Récit de {prophete} · {n}/{total} | FunQuestion, FunBravo |
| `question.trouve_seul` | Trouvé seul | FunQuestion, FunBravo |
| `question.trouve_avec_indice` | Trouvé avec un indice | FunQuestion, FunBravo |
| `question.d_affilee` | {n} d’affilée | FunQuestion, FunBravo |
| `question.revision_label` | Révision | FunQuestion, FunBravo |
| `question.revision_arabe` | مراجعة | FunQuestion, FunBravo |
| `dialogues.quitter_manche_gardees` | {n} bonne(s) réponse(s) gardée(s) | FunQuitManche |
| `jeux.recit_label` | Récit | FunRecit, FunRecitNew |
| `jeux.recit_resume` | {m} manches · {n} questions | FunRecit, FunRecitNew |
| `jeux.recit_progression` | {m} manche(s) sur {total} · {n} étoile(s) sur {max} | FunRecit, FunRecitNew |
| `jeux.manche_entete` | Manche {m} · {n} questions | FunRecit, FunRecitNew |
| `jeux.jouer_manche` | Jouer la manche {m} | FunRecit, FunRecitNew |
| `jeux.commencer_recit` | Commencer le récit | FunRecit, FunRecitNew |
| `jeux.lire_dans_sourates` | Lire le récit dans les sourates | FunRecit, FunRecitNew |
| `jeux.revision_titre` | Révision | FunRev, FunRevQ |
| `jeux.revision_a_revoir` | {n} à revoir | FunRev, FunRevQ |
| `jeux.revision_attend_une` | 1 question t’attend | FunRev, FunRevQ |
| `jeux.revision_attendent` | {n} questions t’attendent | FunRev, FunRevQ |
| `jeux.revision_manquee_une` | Tu l’avais manquée {jour}. La revoir aujourd’hui t’aide à t’en souvenir pour de bon. | FunRev, FunRevQ |
| `jeux.revision_manquees` | Tu les avais manquées {jour}. Les revoir aujourd’hui t’aide à t’en souvenir pour de bon. | FunRev, FunRevQ |
| `jeux.revision_ligne_manquee` | Manquée {jour} | FunRev, FunRevQ |
| `jeux.revision_paliers` | Chaque réussite espace la prochaine révision | FunRev, FunRevQ |
| `jeux.revision_palier_jours` | {n} j | FunRev, FunRevQ |
| `jeux.commencer_revision` | Commencer la révision | FunRev, FunRevQ |
| `jeux.revision_compteur` | {n} / {total} | FunRev, FunRevQ |
| `bilans.bilan_titre_manche` | Récit de {prophete} · Manche {m} | FunBilan, FunBilanFin |
| `bilans.bilan_titre_fin` | Récit de {prophete} · Manche {m} sur {total} | FunBilan, FunBilanFin |
| `bilans.manche_suivante` | Manche {m} : {titre} | FunBilan, FunBilanFin |
| `bilans.retour_quiz` | Retour au quiz | FunBilan, FunBilanFin |
| `bilans.revision_fin_titre` | Tu as retrouvé les {n} réponses ! | FunRevFin |
| `bilans.revision_fin_titre_une` | Tu as retrouvé la réponse ! | FunRevFin |
| `bilans.revision_fin_titre_partiel` | Tu as retrouvé {n} réponse(s) sur {total} | FunRevFin |
| `bilans.revision_fin_texte` | Elles reviendront plus tard, pour bien s’ancrer. | FunRevFin |
| `bilans.revision_prochaine_dans` | Prochaine révision dans {n} jours | FunRevFin |
| `bilans.revision_prochaine_demain` | Prochaine révision demain | FunRevFin |
| `bilans.revision_maitrisee` | Maîtrisée : elle ne reviendra plus | FunRevFin |
| `bilans.terminer` | Terminer | FunRevFin |
| `messages.manche_finie` | Belle manche ! Chaque réponse t’aide à mieux connaître le récit de {prophete}. | FunBilan, FunBilanFin |
| `contenu.titre` | Quiz | FunContenuPrep, FunContenuHorsLigne |
| `contenu.prep_titre` | Je prépare tes questions… | FunContenuPrep |
| `contenu.prep_sous_titre` | Une seule fois, quelques secondes. | FunContenuPrep |
| `contenu.prep_paquet` | Récits et versets | FunContenuPrep |
| `contenu.prep_taille` | {fait} / {total} Mo | FunContenuPrep |
| `contenu.prep_hors_ligne` | Ensuite, le quiz marche sans connexion. | FunContenuPrep |
| `contenu.prep_mises_a_jour` | Les questions se mettent à jour toutes seules quand on en corrige ou en ajoute. | FunContenuPrep |
| `contenu.prep_bouton_attente` | Commencer · bientôt prêt | FunContenuPrep |
| `contenu.prep_bouton` | Commencer | FunContenuPrep |
| `contenu.hors_ligne_titre` | Il me faut une connexion, juste une fois | FunContenuHorsLigne |
| `contenu.hors_ligne_texte` | Pour ta première visite, le quiz télécharge ses questions (0,1 Mo). Ensuite, il marche sans connexion. | FunContenuHorsLigne |
| `contenu.hors_ligne_badge` | Pas de connexion pour l’instant | FunContenuHorsLigne |
| `contenu.reessayer` | Réessayer | FunContenuHorsLigne |
| `contenu.retour_lecture` | Retour à la lecture | FunContenuHorsLigne, mise à jour |
| `contenu.maj_titre` | Une mise à jour de l’app est nécessaire | Mise à jour de l'app (sans maquette) |
| `contenu.maj_texte` | Les questions du quiz demandent la version {version} de Coran Wolof. Mets l’app à jour pour continuer. | Mise à jour de l'app |
| `contenu.maj_bouton` | Mettre à jour l’app | Mise à jour de l'app |
| `jeux.recit_resume_une` | 1 manche · {n} questions | FunRecits, FunRecit |
| `jeux.recits_resume` | {n} récits · {m} manches | FunRecits |
| `jeux.recits_en_cours` | EN COURS | FunRecits |
| `jeux.recits_en_cours_manche` | Manche {m} · {titre} | FunRecits |
| `jeux.recits_ordre` | Dans l’ordre des prophètes | FunRecits |
| `jeux.etoiles_sur` | {n} / {total} | FunRecits |
| `bilans.rapide_score` | {n} sur {total} trouvées | Bilan de manche rapide (sans maquette) |
| `bilans.rapide_score_une` | {n} sur 1 trouvée | Bilan de manche rapide |
| `bilans.rapide_texte` | Les questions manquées reviendront demain dans ta révision. | Bilan de manche rapide |
| `bilans.rapide_texte_parfait` | Tout trouvé ! Rien à revoir demain. | Bilan de manche rapide |
| `question.qdj_titre` | QUESTION DU JOUR | FunQdj |
| `question.qdj_carte` | Récit de {prophete} | FunQdj |
| `question.qdj_jour_valide` / `_un` | Jour validé · {n} jours / Jour validé · 1 jour | FunQdjFin |
| `question.qdj_jour_valide_quand_meme` / `_un` | Jour validé quand même · {n} jours. / … · 1 jour. | FunQdjOups |
| `question.qdj_revient` | La question revient demain dans ta révision. | FunQdjOups |
| `question.qdj_encore` | Encore {n} questions sur {prophete} | FunQdjFin |
| `question.qdj_rattrape` | Rattrape-toi : {n} questions | FunQdjOups |
| `accueil.jours_un` | 1 jour | FunQdj (et accueil) |
| `etats_vides.recit_vu_qdj` | Tu l’as déjà croisé dans ta question du jour. | FunRecitNew |
| `etats_vides.revision_prochaine_titre` | Prochaine révision {jour} | FunRevVide |
| `etats_vides.revision_prochaine_nombre` / `_une` | {n} questions / 1 question | FunRevVide |
| `etats_vides.revision_en_attendant` | En attendant, tu peux… | FunRevVide |
| `etats_vides.revision_continuer` | Continuer {prophete} | FunRevVide |
| `etats_vides.revision_manche_rapide` | Une manche rapide | FunRevVide |
| `etats_vides.revision_manche_rapide_ar` | سورة | FunRevVide |
| `accueil.recits_badge` | {n} RÉCITS | FunHub |
| `accueil.qdj_faite_titre_erreur` | Jour validé. La prochaine arrive demain | FunHubFait (après une erreur) |
| `notifications.revision_titre_une` | 1 question à revoir | Notification |
| `notifications.qdj_fajr_texte_sans` / `midi` / `soir` | Textes sans avant-goût (question trop longue) | Notification |
| `messages.rappel_proposition` | Belle première manche ! Veux-tu un rappel demain ? | FunRappel |
| `reglages.rappel_titre` | À quel moment de la journée ? | FunRappel |
| `reglages.rappel_vers` | vers {heure} | FunRappel |
| `reglages.rappel_apercu` | TU RECEVRAS QUELQUE CHOSE COMME : | FunRappel |
| `reglages.rappel_apercu_app` / `_quand` | Coran Wolof / maintenant | FunRappel |
| `reglages.rappel_activer` / `_plus_tard` / `_enregistrer` | Activer le rappel / Plus tard / Enregistrer | FunRappel |
| `reglages.rappel_refus` | Les notifications sont bloquées… | FunRappel |
| `reglages.groupe_rappel` / `_jeu` / `_progression` | RAPPEL / PENDANT LE JEU / MA PROGRESSION | FunReglages |
| `reglages.changer` | Changer | FunReglages |
| `reglages.moment_texte` | {moment} · {heure} | FunReglages |
| `dialogues.reset_medailles` / `_une` | {n} médailles de récits / 1 médaille de récit | FunReset |
| `dialogues.reset_etoiles` / `_une` | {n} étoiles gagnées / 1 étoile gagnée | FunReset |
| `dialogues.reset_revisions` | Tes questions à revoir | FunReset |
| `bilans.medaille_progression_une` | Médaille de {prophete} · 1 manche sur {total} | FunBilan |
| `bilans.medaille_nouvelle`, `medaille_texte`, `medaille_compte`, `voir_medailles` | NOUVELLE MÉDAILLE, Tu as terminé toutes les manches du récit de {prophete}., {n} sur {total}, Voir mes médailles | FunMedUnlock |
| `bilans.medaille_titre_page`, `medaille_obtenue_le`, `medaille_etoiles`, `medaille_trouvees_seul`, `medaille_sourates`, `rejouer_recit` | Médaille, OBTENUE LE {date}, étoiles, trouvées seul, sourates, Rejouer le récit | FunMedaille |
| `bilans.medailles_titre`, `medailles_groupe`, `medailles_sur`, `medailles_regle`, `medaille_prochaine`, `reprendre`, `medaille_obtenue`, `medaille_en_cours`, `medaille_a_gagner`, `medaille_obtenue_court`, `medaille_manches_faites` / `_une` | Textes de FunMedailles | FunMedailles |
| `partage.partager`, `partager_ma_medaille`, `ecran_texte` | Partager, Partager ma médaille, Format vertical 9:16… | FunMedUnlock, FunMedaille, FunMedShare |
| `partage.image_app`, `image_titre`, `image_progression` / `_une`, `image_decouvre` | Coran Wolof, J’AI DÉBLOQUÉ LA MÉDAILLE, Récit terminé · {n} médailles sur {total}, Découvre les récits sur | Image 9:16 |
| `accueil.recits_sous_titre_suivant` | Continue avec {prophete} | FunHub (récit suivant) |
| `partage.image_decouvre` (modifiée) | Découvre les récits du Coran avec le tafsir en wolof | Image 9:16 |
| `maitrise.carte_label` | SOURATE {n} · {versets} VERSETS | Parcours de maîtrise (P3) |
| `maitrise.regle` | Apprends la traduction de tous ses versets, étape par étape. Un autre jour, tu les confirmes : une fois tous confirmés, la médaille est à toi. | Parcours de maîtrise (P3) |
| `maitrise.confirmes` | {n} versets confirmés sur {total} | Parcours de maîtrise (P3) |
| `maitrise.confirmes_un` | {n} verset confirmé sur {total} | Parcours de maîtrise (P3) |
| `maitrise.sus` | {n} versets sus sur {total} | Parcours de maîtrise (P3) |
| `maitrise.sus_un` | {n} verset su sur {total} | Parcours de maîtrise (P3) |
| `maitrise.etapes_titre` | Les étapes | Parcours de maîtrise (P3) |
| `maitrise.etape` | Étape {n} | Parcours de maîtrise (P3) |
| `maitrise.etape_versets` | Versets {debut} à {fin} | Parcours de maîtrise (P3) |
| `maitrise.etape_verset` | Verset {n} | Parcours de maîtrise (P3) |
| `maitrise.etat_a_decouvrir` | À découvrir | Parcours de maîtrise (P3) |
| `maitrise.etat_en_cours` | {n} sur {total} | Parcours de maîtrise (P3) |
| `maitrise.etat_a_confirmer` | À confirmer | Parcours de maîtrise (P3) |
| `maitrise.etat_confirmee` | Confirmée | Parcours de maîtrise (P3) |
| `maitrise.a_confirmer` | {n} versets à confirmer aujourd'hui | Parcours de maîtrise (P3) |
| `maitrise.a_confirmer_un` | 1 verset à confirmer aujourd'hui | Parcours de maîtrise (P3) |
| `maitrise.a_confirmer_texte` | Tu les as appris un autre jour. Une bonne réponse, et le verset est confirmé. | Parcours de maîtrise (P3) |
| `maitrise.a_verifier` | {n} versets à vérifier | Parcours de maîtrise (P3) |
| `maitrise.a_verifier_un` | 1 verset à vérifier | Parcours de maîtrise (P3) |
| `maitrise.a_verifier_texte` | Quelques questions pour voir ce que tu as gardé. Rien de ce que tu as gagné ne se perd. | Parcours de maîtrise (P3) |
| `maitrise.demain` | Reviens demain | Parcours de maîtrise (P3) |
| `maitrise.demain_texte` | Tu sais tous ses versets. Il t'en reste {n} à confirmer, un autre jour que celui où tu les as appris. | Parcours de maîtrise (P3) |
| `maitrise.demain_texte_un` | Tu sais tous ses versets. Il t'en reste 1 à confirmer, un autre jour que celui où tu l'as appris. | Parcours de maîtrise (P3) |
| `maitrise.rafraichir` | À rafraîchir | Parcours de maîtrise (P3) |
| `maitrise.rafraichir_texte` | Un verset t'a échappé : il te sera redemandé demain. Rien de ce que tu as gagné ne se perd. | Parcours de maîtrise (P3) |
| `maitrise.gagnee` | Médaille obtenue le {date} | Parcours de maîtrise (P3) |
| `maitrise.gagnee_texte` | Tu connais la traduction de tous ses versets. | Parcours de maîtrise (P3) |
| `maitrise.bouton_decouvrir` | Découvrir l'étape {n} | Parcours de maîtrise (P3) |
| `maitrise.bouton_exercer` | M'exercer sur l'étape {n} | Parcours de maîtrise (P3) |
| `maitrise.bouton_reprendre` | Reprendre l'étape {n} | Parcours de maîtrise (P3) |
| `maitrise.bouton_confirmer` | Confirmer mes versets | Parcours de maîtrise (P3) |
| `maitrise.bouton_verifier` | Vérifier mes versets | Parcours de maîtrise (P3) |
| `maitrise.bouton_suivante` | Sourate suivante · {sourate} | Parcours de maîtrise (P3) |
| `maitrise.autre_sourate` | Choisir une autre sourate | Parcours de maîtrise (P3) |
| `maitrise.decouvrir_compteur` | {n} sur {total} | Parcours de maîtrise (P3) |
| `maitrise.decouvrir_texte` | Lis chaque verset, écoute-le, puis passe au suivant. | Parcours de maîtrise (P3) |
| `maitrise.verset_suivant` | Verset suivant | Parcours de maîtrise (P3) |
| `maitrise.verset_precedent` | Verset précédent | Parcours de maîtrise (P3) |
| `maitrise.pret` | Je suis prêt | Parcours de maîtrise (P3) |
| `maitrise.relu` | J'ai fini de relire | Parcours de maîtrise (P3) |
| `maitrise.note_lettres` | Des lettres isolées : elles ne te seront pas demandées. | Parcours de maîtrise (P3) |
| `maitrise.note_refrain` | Ce verset revient dans la sourate : tu l'apprends une seule fois. | Parcours de maîtrise (P3) |
| `maitrise.carte` | {sourate} · Étape {n} | Parcours de maîtrise (P3) |
| `maitrise.carte_confirmation` | {sourate} · Confirmation | Parcours de maîtrise (P3) |
| `maitrise.carte_verification` | {sourate} · Vérification | Parcours de maîtrise (P3) |
| `maitrise.bon_su` | Tu sais ce verset. | Parcours de maîtrise (P3) |
| `maitrise.bon_encore` | Il reviendra une fois dans l'autre sens. | Parcours de maîtrise (P3) |
| `maitrise.bon_confirme` | Ce verset est confirmé. | Parcours de maîtrise (P3) |
| `maitrise.bon_verifie` | Tu t'en souviens. | Parcours de maîtrise (P3) |
| `maitrise.faux_exercice` | La bonne réponse était la {lettre}. Ce verset reviendra un peu plus tard. | Parcours de maîtrise (P3) |
| `maitrise.faux_confirme` | La bonne réponse était la {lettre}. Ce verset est à réapprendre. | Parcours de maîtrise (P3) |
| `maitrise.faux_verifie` | La bonne réponse était la {lettre}. Ce verset te sera redemandé demain. | Parcours de maîtrise (P3) |
| `maitrise.fin_etape_titre` | Étape {n} apprise ! | Parcours de maîtrise (P3) |
| `maitrise.fin_etape_texte` | Tu sais ses versets dans les deux sens. Tu les confirmeras un autre jour. | Parcours de maîtrise (P3) |
| `maitrise.fin_etape_suivante` | Étape suivante | Parcours de maîtrise (P3) |
| `maitrise.fin_retour` | Revenir à la sourate | Parcours de maîtrise (P3) |
| `maitrise.fin_continuer` | Continuer | Parcours de maîtrise (P3) |
| `maitrise.fin_confirmes` | {n} versets confirmés ! | Parcours de maîtrise (P3) |
| `maitrise.fin_confirmes_un` | 1 verset confirmé ! | Parcours de maîtrise (P3) |
| `maitrise.fin_confirmes_zero` | Rien n'est perdu | Parcours de maîtrise (P3) |
| `maitrise.fin_reste` | Encore {n} versets à confirmer pour gagner la médaille. | Parcours de maîtrise (P3) |
| `maitrise.fin_reste_un` | Encore 1 verset à confirmer pour gagner la médaille. | Parcours de maîtrise (P3) |
| `maitrise.fin_reapprendre` | À réapprendre | Parcours de maîtrise (P3) |
| `maitrise.fin_reapprendre_bouton` | Réapprendre ces versets | Parcours de maîtrise (P3) |
| `maitrise.fin_verifies_titre` | Tu t'en souviens ! | Parcours de maîtrise (P3) |
| `maitrise.fin_verifies_texte` | {n} bonnes réponses sur {total}. | Parcours de maîtrise (P3) |
| `maitrise.fin_verifies_texte_une` | {n} bonne réponse sur {total}. | Parcours de maîtrise (P3) |
| `maitrise.fin_demain` | Ces versets te seront redemandés demain. Rien n'est perdu. | Parcours de maîtrise (P3) |
| `maitrise.fin_medaille_texte` | Tu connais la traduction de tous ses versets, et tu l'as confirmé un autre jour. | Parcours de maîtrise (P3) |
| `maitrise.tuile_titre` | Apprendre une sourate | Parcours de maîtrise (P3) |
| `maitrise.tuile_debut` | Verset par verset, en commençant par {sourate} | Parcours de maîtrise (P3) |
| `maitrise.tuile_sus` | {sourate} · {n} versets sus sur {total} | Parcours de maîtrise (P3) |
| `maitrise.tuile_sus_un` | {sourate} · {n} verset su sur {total} | Parcours de maîtrise (P3) |
| `maitrise.tuile_confirmer` | {sourate} · {n} versets à confirmer aujourd'hui | Parcours de maîtrise (P3) |
| `maitrise.tuile_confirmer_un` | {sourate} · 1 verset à confirmer aujourd'hui | Parcours de maîtrise (P3) |
| `maitrise.tuile_verifier` | {sourate} · {n} versets à vérifier | Parcours de maîtrise (P3) |
| `maitrise.tuile_verifier_un` | {sourate} · 1 verset à vérifier | Parcours de maîtrise (P3) |
| `maitrise.tuile_demain` | {sourate} · à confirmer demain | Parcours de maîtrise (P3) |
| `maitrise.tuile_fini` | Tu as les 114 médailles | Parcours de maîtrise (P3) |
| `maitrise.fiche_medaille` | La médaille | Parcours de maîtrise (P3) |
| `maitrise.fiche_a_commencer` | Apprends la traduction de ses {n} versets | Parcours de maîtrise (P3) |
| `maitrise.fiche_gagnee` | Obtenue le {date} | Parcours de maîtrise (P3) |
| `maitrise.apprendre` | Apprendre ses versets | Parcours de maîtrise (P3) |
| `maitrise.continuer` | Continuer d'apprendre | Parcours de maîtrise (P3) |
| `maitrise.voir_medaille` | Voir sa médaille | Parcours de maîtrise (P3) |
| `maitrise.medaille_versets` | versets | Parcours de maîtrise (P3) |
| `maitrise.medaille_etapes` | étapes | Parcours de maîtrise (P3) |
| `maitrise.medaille_etapes_une` | étape | Parcours de maîtrise (P3) |
| `maitrise.medaille_jours` | jours | Parcours de maîtrise (P3) |
| `dialogues.reset_versets` / `_un` | {n} versets appris / 1 verset appris | Tout recommencer (P4) |
| `collection.comment_apprendre` | Apprends son numéro, par groupes de {n} sourates | Numéros des sourates (P5) |
| `collection.comment_exercer` | Exerce-toi dans les deux sens : du nom au numéro, puis du numéro au nom | Numéros des sourates (P5) |
| `collection.comment_confirmer` | Un autre jour, écris son numéro de mémoire | Numéros des sourates (P5) |
| `badges.collection_complete_titre` | Les 114 sourates | Numéros des sourates (P5) |
| `badges.collection_complete_texte` | Tous leurs numéros sus par cœur | Numéros des sourates (P5) |
| `numeros.question_numero` | Quel est le numéro de la sourate {sourate} ? | Numéros des sourates (P5) |
| `numeros.question_nom` | Quelle est la sourate numéro {n} ? | Numéros des sourates (P5) |
| `numeros.groupe` | Sourates {debut} à {fin} | Numéros des sourates (P5) |
| `numeros.sus` | {n} numéros sus sur {total} | Numéros des sourates (P5) |
| `numeros.sus_un` | {n} numéro su sur {total} | Numéros des sourates (P5) |
| `numeros.a_confirmer` | {n} numéros à confirmer aujourd'hui | Numéros des sourates (P5) |
| `numeros.a_confirmer_un` | 1 numéro à confirmer aujourd'hui | Numéros des sourates (P5) |
| `numeros.a_confirmer_texte` | Tu les as appris un autre jour. Écris le numéro d'une sourate de mémoire, et elle est à toi. | Numéros des sourates (P5) |
| `numeros.a_verifier` | {n} numéros à vérifier | Numéros des sourates (P5) |
| `numeros.a_verifier_un` | 1 numéro à vérifier | Numéros des sourates (P5) |
| `numeros.demain_texte` | Il te reste {n} numéros à confirmer, un autre jour que celui où tu les as appris. | Numéros des sourates (P5) |
| `numeros.demain_texte_un` | Il te reste 1 numéro à confirmer, un autre jour que celui où tu l'as appris. | Numéros des sourates (P5) |
| `numeros.rafraichir_texte` | Un numéro t'a échappé : il te sera redemandé demain. Tes sourates restent à toi. | Numéros des sourates (P5) |
| `numeros.fini` | Tu sais par cœur le numéro des 114 sourates. | Numéros des sourates (P5) |
| `numeros.bouton_apprendre` | Apprendre · Sourates {debut} à {fin} | Numéros des sourates (P5) |
| `numeros.bouton_exercer` | M'exercer · Sourates {debut} à {fin} | Numéros des sourates (P5) |
| `numeros.bouton_reprendre` | Reprendre · Sourates {debut} à {fin} | Numéros des sourates (P5) |
| `numeros.bouton_confirmer` | Confirmer mes numéros | Numéros des sourates (P5) |
| `numeros.bouton_verifier` | Vérifier mes numéros | Numéros des sourates (P5) |
| `numeros.sens` | Le sens des noms | Numéros des sourates (P5) |
| `numeros.decouvrir_texte` | Lis ces sourates dans l'ordre, avec leur numéro. Les questions viennent après. | Numéros des sourates (P5) |
| `numeros.carte_confirmation` | Numéros · Confirmation | Numéros des sourates (P5) |
| `numeros.carte_verification` | Numéros · Vérification | Numéros des sourates (P5) |
| `numeros.saisie_aide` | Écris son numéro | Numéros des sourates (P5) |
| `numeros.saisie_effacer` | Effacer | Numéros des sourates (P5) |
| `numeros.saisie_valider` | Valider | Numéros des sourates (P5) |
| `numeros.bon_su` | Tu sais son numéro. | Numéros des sourates (P5) |
| `numeros.bon_encore` | Elle reviendra une fois dans l'autre sens. | Numéros des sourates (P5) |
| `numeros.bon_confirme` | {sourate} rejoint ta collection. | Numéros des sourates (P5) |
| `numeros.faux_exercice` | Elle reviendra un peu plus tard. | Numéros des sourates (P5) |
| `numeros.faux_confirme` | Son numéro est à réapprendre. | Numéros des sourates (P5) |
| `numeros.faux_verifie` | Son numéro te sera redemandé demain. | Numéros des sourates (P5) |
| `numeros.fin_groupe_titre` | Sourates {debut} à {fin} apprises ! | Numéros des sourates (P5) |
| `numeros.fin_groupe_texte` | Tu sais leurs numéros dans les deux sens. Tu les confirmeras un autre jour. | Numéros des sourates (P5) |
| `numeros.fin_groupe_suivant` | Groupe suivant | Numéros des sourates (P5) |
| `numeros.fin_confirmes` | {n} sourates de plus ! | Numéros des sourates (P5) |
| `numeros.fin_confirmes_un` | 1 sourate de plus ! | Numéros des sourates (P5) |
| `numeros.fin_compte` | Ta collection : {n} sourates sur {total}. | Numéros des sourates (P5) |
| `numeros.fin_compte_un` | Ta collection : {n} sourate sur {total}. | Numéros des sourates (P5) |
| `numeros.fin_reapprendre_bouton` | Réapprendre ces numéros | Numéros des sourates (P5) |
| `numeros.fin_demain` | Ces numéros te seront redemandés demain. Rien n'est perdu. | Numéros des sourates (P5) |
| `numeros.fin_retour` | Revenir à la collection | Numéros des sourates (P5) |
| `numeros.fiche_apprendre` | Apprendre son numéro | Numéros des sourates (P5) |
| `numeros.fiche_en_cours` | En cours d'apprentissage | Numéros des sourates (P5) |
| `numeros.fiche_a_confirmer` | Su, à confirmer un autre jour | Numéros des sourates (P5) |
| `numeros.fiche_su` | Su par cœur depuis le {date} | Numéros des sourates (P5) |
| `partage.sauvegarder` | Sauvegarder ma progression | Page d'une médaille (S2) |
| `signaler.bouton` | Signaler une erreur | Tous les jeux (I1) |
| `signaler.objet` | Quiz · erreur dans la question {id} | Tous les jeux (I1) |
| `signaler.corps` | Écris ici ce qui ne va pas : … (question, réponse attendue, versions) | Tous les jeux (I1) |
| `signaler.copie` | Aucune messagerie trouvée. Le signalement est copié : envoie-le à {email}. | Tous les jeux (I1) |
| `memorisation.elargir_juz` | Prendre le juz {n} | Mémorisation, en deux langues (T1) |
| `ma_priere.titre` | Comprendre ma prière | Comprendre ma prière (PR1) |
| `ma_priere.sous_titre` | Le sens d'Al-Fatiha et des dix dernières sourates | Comprendre ma prière (PR1) |
| `ma_priere.ligne` | Sourate {n} · {versets} versets | Comprendre ma prière (PR1) |
| `ma_priere.compte` | {n} sourates acquises sur {total} | Comprendre ma prière (PR1) |
| `ma_priere.compte_une` | {n} sourate acquise sur {total} | Comprendre ma prière (PR1) |
| `ma_priere.etat_acquise` | Acquise | Comprendre ma prière (PR1) |
| `ma_priere.etat_demain` | Demain | Comprendre ma prière (PR1) |
| `ma_priere.regle_titre` | Ce que tu récites, tu le comprends | Comprendre ma prière (PR1) |
| `ma_priere.regle` | Al-Fatiha revient à chaque prière, souvent suivie de l'une de ces petites sourates. Apprends leur sens, une sourate après l'autre. | Comprendre ma prière (PR1) |
| `ma_priere.rythme` | D'ici la Korité, {n} versets par jour suffisent | Comprendre ma prière (PR1) |
| `ma_priere.rythme_un` | D'ici la Korité, 1 verset par jour suffit | Comprendre ma prière (PR1) |
| `ma_priere.rythme_texte` | Un verset s'apprend un jour et se confirme un autre. | Comprendre ma prière (PR1) |
| `ma_priere.sans_presse` | Prends ton temps | Comprendre ma prière (PR1) |
| `ma_priere.sans_presse_texte` | Ce parcours reste ouvert après la Korité, et rien de ce que tu as appris ne se perd. | Comprendre ma prière (PR1) |
| `ma_priere.presque` | Il ne reste qu'à confirmer | Comprendre ma prière (PR1) |
| `ma_priere.presque_texte` | Tu as appris tous les versets. Chacun se confirme un autre jour que celui où tu l'as appris. | Comprendre ma prière (PR1) |
| `ma_priere.fini_titre` | Tu connais le sens de ces onze sourates | Comprendre ma prière (PR1) |
| `ma_priere.fini_texte` | Objectif atteint le {date}. Des versets te seront redemandés de temps en temps, pour ne pas les oublier. | Comprendre ma prière (PR1) |
| `ma_priere.bouton_commencer` | Commencer · {sourate} | Comprendre ma prière (PR1) |
| `ma_priere.bouton_continuer` | Continuer · {sourate} | Comprendre ma prière (PR1) |
| `ma_priere.bouton_voir` | Voir mes onze sourates | Comprendre ma prière (PR1) |
| `ma_priere.fin_compte` | Comprendre ma prière · {n} sur {total} | Comprendre ma prière (PR1) |
| `ma_priere.fin_complet` | C'était la dernière : tu connais le sens d'Al-Fatiha et des dix dernières sourates. | Comprendre ma prière (PR1) |
| `ma_priere.tuile_fini` | Tu connais le sens des onze sourates | Comprendre ma prière (PR1) |
| `ma_priere.medaille_nom` | Ma prière | Comprendre ma prière (PR1) |
| `ma_priere.message_partage` | J'ai appris le sens d'Al-Fatiha et des dix dernières sourates avec Coran Wolof 🏅 Apprends le Coran avec le tafsir en wolof : … (liens des stores) | Comprendre ma prière (PR1) |
| `oreille.choix_lire` | En lisant | Maîtrise à l'oreille (I4) |
| `oreille.choix_ecouter` | À l'oreille | Maîtrise à l'oreille (I4) |
| `oreille.regle` | Écoute la traduction de ses versets en wolof, étape par étape, et apprends à les reconnaître. Un autre jour, tu les confirmes : une fois tous confirmés, la médaille est à toi. | Maîtrise à l'oreille (I4) |
| `oreille.regle_medaille` | Tu as déjà sa médaille. Ici, tu apprends à reconnaître ses versets à l'oreille, en wolof. | Maîtrise à l'oreille (I4) |
| `oreille.regle_medaille_lire` | Tu as déjà sa médaille. Ici, tu apprends la traduction de ses versets en la lisant. | Maîtrise à l'oreille (I4) |
| `oreille.gagnee_texte` | Tu reconnais tous ses versets à l'oreille, en wolof. | Maîtrise à l'oreille (I4) |
| `oreille.deux_facons` | Tu connais tous ses versets, en les lisant et à l'oreille. | Maîtrise à l'oreille (I4) |
| `oreille.fin_medaille_texte` | Tu reconnais tous ses versets à l'oreille, en wolof, et tu l'as confirmé un autre jour. | Maîtrise à l'oreille (I4) |
| `oreille.reste` | Encore {n} versets à confirmer. | Maîtrise à l'oreille (I4) |
| `oreille.reste_un` | Encore 1 verset à confirmer. | Maîtrise à l'oreille (I4) |
| `oreille.audio_titre` | Il te faut l'audio de la sourate | Maîtrise à l'oreille (I4) |
| `oreille.audio_texte` | L'imam donne la traduction de chaque verset en wolof. À télécharger une seule fois, environ {taille} Mo. | Maîtrise à l'oreille (I4) |
| `oreille.audio_ancien_titre` | L'audio de cette sourate a changé | Maîtrise à l'oreille (I4) |
| `oreille.audio_ancien_texte` | Télécharge-le à nouveau pour apprendre à l'oreille, environ {taille} Mo. | Maîtrise à l'oreille (I4) |
| `oreille.audio_bouton` | Télécharger l'audio | Maîtrise à l'oreille (I4) |
| `oreille.audio_attente` | Téléchargement en cours : {n} % | Maîtrise à l'oreille (I4) |
| `oreille.audio_attente_texte` | Tu peux quitter cette page, il continue. | Maîtrise à l'oreille (I4) |
| `oreille.audio_echec_titre` | Le téléchargement n'a pas abouti | Maîtrise à l'oreille (I4) |
| `oreille.audio_echec_texte` | Vérifie ta connexion et la place libre sur ton téléphone, puis réessaie. | Maîtrise à l'oreille (I4) |
| `oreille.audio_place_titre` | L'audio n'a pas pu être préparé | Maîtrise à l'oreille (I4) |
| `oreille.audio_place_texte` | Il manque peut-être de la place sur ton téléphone. Libères-en un peu, puis réessaie. | Maîtrise à l'oreille (I4) |
| `oreille.decouvrir_texte` | Écoute chaque verset et sa traduction en wolof, puis passe au suivant. | Maîtrise à l'oreille (I4) |
| `oreille.ecouter_verset` | Verset et traduction | Maîtrise à l'oreille (I4) |
| `oreille.ecouter_traduction` | Traduction seule | Maîtrise à l'oreille (I4) |
| `oreille.ecouter` | Écouter la traduction | Maîtrise à l'oreille (I4) |
| `oreille.question_verset` | Quel verset est traduit ici ? | Maîtrise à l'oreille (I4) |
| `oreille.question_traduction` | Quelle est sa traduction en wolof ? | Maîtrise à l'oreille (I4) |
| `oreille.choix_aide` | Écoute, puis choisis | Maîtrise à l'oreille (I4) |
| `oreille.choix` | Traduction {lettre} | Maîtrise à l'oreille (I4) |
| `oreille.choisir` | Choisir la traduction {lettre} | Maîtrise à l'oreille (I4) |
| `oreille.son_indisponible` | Ce verset ne peut pas être lu pour l'instant. | Maîtrise à l'oreille (I4) |
| `oreille.medaille_lire` | Apprise en lisant | Maîtrise à l'oreille (I4) |
| `oreille.medaille_ecouter` | Apprise à l'oreille, en wolof | Maîtrise à l'oreille (I4) |
| `oreille.medaille_deux` | Apprise en lisant et à l'oreille | Maîtrise à l'oreille (I4) |

## Manques de contenu constatés

| Date | Manque | Contournement |
| --- | --- | --- |
| 15/12 | Pas de phrase de bilan par manche (FunBilan montre une phrase propre à la manche) | Phrase générique du pack : `hudhud.manche_finie` (ajoutée le 16/12) |
| 16/12 | 38 textes d'interface manquants pour les écrans du prototype (voir la liste ci-dessus) | Ajoutés à `textes-quiz.json`, `dist/` reconstruit : version `20261215-b5f96e4e`, publiée dans `wolof_quran_content` le 16/12 |
| 16/12 | 17 textes des écrans de préparation du contenu (section `contenu`, V3) | Ajoutés à `textes-quiz.json`, `dist/` reconstruit : version `20261216-04dcca27`. **Pas encore publiée** dans `wolof_quran_content` ; l'app n'en a pas besoin pour ces écrans (copie embarquée), mais la publier garde le pack à jour |
| 15/12 | Pas de liste de noms de sourates translittérés (« Al-Qasas » dans les maquettes, « Al Qasas » dans le package `quran`) | Noms du package, comme le reste de l'app |

## Points d'arrêt

(Résumé à chaque point d'arrêt : fait, reste, décisions, questions.)

### Point d'arrêt 1 · fin de la phase 0 (15/12)

**Fait.** P0-1, P0-2, P0-3, P0-4 et P0-6 (P0-5 était déjà fait), sur la branche `feat/quiz`, un commit par tâche, rien de poussé. `fvm flutter analyze` : aucun problème. `fvm flutter test` : 419 tests verts (dont 34 du quiz) et 1 échec, `AyahPlayButton opens modal and downloads surah when confirmed`, qui échoue aussi sur `main` (problème déjà connu, sans lien avec le quiz).

**Vérifié sur simulateur iOS** (build debug avec `QUIZ_PROTOTYPE=true`, depuis une copie du dépôt pour ne pas toucher aux fichiers iOS) :
1. Premier lancement en ligne : la tuile « Quiz (prototype) » ouvre la page, qui télécharge depuis GitHub et affiche `20261215-291898ac`, 18 récits, 33 manches, 280 questions (275 utilisables), « downloaded now ». Sur le disque : `Library/Application Support/quiz_content/current.json` et les trois packs, chacun de la taille `octets_json` du manifeste.
2. Relance sans réseau (le simulateur n'a pas de mode avion : application réinstallée par-dessus, avec ses données, et une URL de contenu qui ne se résout pas) : mêmes chiffres, lus depuis le contenu installé (« installed (offline copy) »), plus l'erreur.
3. Premier lancement sans réseau : « No content installed. » et l'erreur.

**Reste à faire.** La phase 1 (T1 à T9). T3 (base v5) et T4 (contrat de progression) seront présentés avant d'être codés.

**Questions à Saliou.**
- Les fichiers modifiés hors quiz (`README.md`, `ios/Podfile.lock`, `ios/Runner.xcodeproj/project.pbxproj`) et les fichiers non suivis (`Claude outputs/`, `docs/assistant-vocal-propositions.md`) sont restés tels quels, hors de tout commit. Faut-il les traiter à part ?
- Les décisions du 15/12 ci-dessus (P0-2 à P0-4), en particulier Poppins ExtraBold et `QuizColors` non enregistré dans le thème.

### Points d'arrêt 2, 3 et 4 · phase 1 terminée (16/12)

Saliou a demandé d'enchaîner sans attendre (« si ce step se termine enchaine avec les suivants ») : T3 et T4 ont été codés selon `PROPOSITION-T3-T4.md`, avec mes réponses à ses 5 questions (section « Décisions à valider »). Rien n'a été poussé.

**Fait.** T1 à T9 sur `feat/quiz`, un commit par tâche (plus un commit de contenu pour les textes). `fvm flutter analyze` : aucun problème. `fvm flutter test` : 523 tests verts (dont 138 du quiz), 1 échec, le test AyahPlayButton déjà connu, qui échoue aussi sur `main`. Trois passes complètes identiques.

**Vérifié sur simulateur iOS** (copie du dépôt, contenu local de `dist/` parce que les nouveaux textes ne sont pas encore en ligne) :
1. FunRecitNew, puis la manche 1 : FunQuestion, FunQVerset, Bravo « Trouvé avec un indice », Presque ! avec la note de révision.
2. Pause à la question 3 (FunQuitManche), **application tuée**, relancée : la fiche montre « Jouer la manche 1 » et la manche reprend à la question 3 sur 4, avec le même ordre de réponses.
3. Fin de manche : FunBilan avec 1 étoile, 2 / 1 / 1, médaille 1 manche sur 3, manche 2 débloquée sur la fiche (FunRecit).
4. « Avancer d'un jour » : « Révision (1 à revoir) », FunRev neutre (« Manquée mercredi »), FunRevQ avec « مراجعة », « RÉVISION » et « Formulée autrement », sans le nom du prophète (la réponse est Musa), puis FunRevFin avec le nom arabe, la bonne réponse, le palier 3 j atteint et « Prochaine révision dans 3 jours ».

**Reste.** Publier `dist/` (version `20261215-b5f96e4e`) dans `wolof_quran_content`. Puis valider les décisions ci-dessus et la réestimation, et ouvrir le brief de la phase 2.

**Questions à Saliou.**
- Les 5 réponses provisoires de T3/T4 (série avec aide, choix remélangés à la nouvelle tentative, `queue_json`, millisecondes, `indice_meme_palier`).
- La couleur du segment « avec aide » sur la barre (risque 5).
- Les 38 textes ajoutés (liste ci-dessus), en particulier `hudhud.manche_finie` et la phrase de FunBilanFin qui annonce une médaille.
- Les fichiers hors quiz modifiés et non suivis : toujours laissés tels quels.



### Point d'arrêt A · phase 2, contenu distant et règles (16/12)

**Fait.** V4, V1, V2, V3 sur `feat/quiz`, un commit par tâche (plus un commit de contenu), rien de poussé. `fvm flutter analyze` : aucun problème. `fvm flutter test` : 649 tests verts, 1 échec, le test AyahPlayButton déjà connu.

- **V4** : un jeu s'affiche si l'app le sait faire et si `regles` l'active ; les packs installés sont ceux des jeux de l'app (`regles`, `textes`, `recits`). Toutes les clés de textes du code sont déclarées et vérifiées contre `textes-quiz.json` par un test.
- **V1** : une vérification du manifeste par jour (au lancement de l'app si le quiz a déjà été ouvert, et à l'ouverture du quiz), avec ETag ; un pack inchangé est copié, pas retéléchargé ; `app_version_min` trop haut garde le contenu installé.
- **V2** : une question retirée sort de la partie en cours à la reprise, jouée ou non ; les étoiles sont recalculées sur les questions restantes ; une carte sans formulation valide est supprimée. Testé avec un manifeste de retrait réellement installé (`quiz_withdrawals_test.dart`).
- **V3** : porte du quiz `/quiz` avec FunContenuPrep (progression réelle), FunContenuHorsLigne et un écran « mise à jour de l'app ».

**Vérifié sur simulateur iOS** (copie du dépôt, `QUIZ_PROTOTYPE=true`) : app réinstallée, tuile Quiz → FunContenuPrep pendant le téléchargement depuis GitHub, puis « Commencer » → page prototype (« installed, up to date ») ; avec une adresse de contenu injoignable → FunContenuHorsLigne après le délai de 10 s. Deux écarts vus et corrigés : le chiffre téléchargé arrondi vers le haut (« 0,1 / 0,1 Mo » à 7 %), « Retour à la lecture » gris au lieu de vert. Le bouton « Check for an update » de la page prototype force maintenant la vérification.

**Reste.** Bloc B (V6, V5) : propositions à écrire et à faire valider avant de coder. Contenu `20261216-04dcca27` (section `contenu`) construit mais pas publié.

**Questions à Saliou.**
- Une partie dont toutes les questions sont retirées ne débloque pas la manche suivante (cas impossible avec le contenu actuel). D'accord ?
- Les libellés de FunContenuPrep : « Récits et versets » et « (0,1 Mo) » au lieu de la maquette (sourates retirées par Q1).
- Publier `20261216-04dcca27` maintenant ou avec le prochain lot ?

### Point d'arrêt B · propositions avant de coder (16/12)

`PROPOSITION-BLOC-B.md` : V6 (page lue = 5 s affichée, avec ou sans objectif ; 3 appels dans le lecteur ; série calculée par une fonction pure), V5 (`AppNotifications` seul propriétaire du plugin, plages d'identifiants et préfixe `quiz:`, la lecture n'annule plus que ses rappels, toucher de lancement gardé pour le premier abonné) et le stockage de la question du jour (table `quiz_daily_picks` en base v6, partie de sorte `qdj`). Rien n'est codé. Questions B1 à B7 dans le document, avec mes recommandations. **Validé par Saliou le 16/12** : les sept recommandations sont retenues.

Constat en lisant le code : aujourd'hui, un toucher sur une notification qui n'est pas celle d'un objectif ouvre la page des objectifs, et le toucher qui lance l'app peut se perdre si personne n'écoute encore. V5 corrige les deux.

## Recette de la 1.5.0 (V16, 17/12)

**Automatique** (`fvm flutter test`, 873 tests dont environ 490 du quiz ; seul échec : AyahPlayButton, déjà connu sur `main`) :
- temps et dates : minuit pendant une partie, lendemain, fuseau (règle du jour enregistré), jour de grâce, série, question du jour qui change à minuit, rappel planifié au bon jour ;
- cycle de vie : reprise après fermeture, mise à jour du contenu sans perte, retraits, remise à zéro (progression effacée, jours de pratique et données de l'app gardés) ;
- affichage : `quiz_small_screen_test.dart` passe 13 écrans à 320 de large avec la police système doublée. Il a trouvé 9 débordements, corrigés (en-têtes qui ne rétrécissaient pas, zones fixes trop hautes devenues défilantes, image de partage soumise à la police du système) ;
- contenu : chaque clé de texte du code existe dans `textes-quiz.json` avec ses variables ; message de partage avec les deux liens des stores.

**Sur simulateur iOS** (17/12, copie du dépôt, contenu local) : préparation du contenu, FunHubNew, question du jour (en-tête or jusqu'en haut, FunQdjOups), FunHubFait, fiche d'Adam avec « Tu l’as déjà croisé dans ta question du jour », manche complète, FunRappel après la première manche, FunBilanFin avec « Recevoir ma médaille », FunMedUnlock, FunMedailles, FunMedaille, FunMedShare et **feuille de partage iOS avec l'image et le texte**. Le lendemain réel : nouvelle question (Nuh) et « 2 à revoir ».

**Trouvé et corrigé pendant la recette sur simulateur :**
- le partage échouait sans rien dire : iOS exige `sharePositionOrigin` (position du bouton) ;
- les rayons de l'image de partage débordaient sur la page ;
- l'aperçu de FunRappel montrait la notification d'aujourd'hui au lieu de celle de demain ; la bulle de Hudhud était blanche sur fond blanc ;
- la date de l'en-tête de la question du jour et le nom arabe de la fiche récit étaient poussés au milieu par une largeur partagée ;
- la tuile « Obtenue le 16 décembre » débordait ;
- la tuile Récits disait encore « Commence par Adam » une fois Adam fini : elle propose maintenant le récit suivant (« Continue avec Nuh », clé ajoutée) ;
- aucun chemin ne ramenait aux médailles une fois FunMedUnlock fermé : la pastille d'étoiles de FunRecits ouvre maintenant « Mes médailles ».

**Non vérifié (à faire sur appareils réels, voir `A-FAIRE-SALIOU.md`)** : Android (l'émulateur demande des mises à jour temporaires de Gradle et AGP), notification reçue à l'heure et toucher qui ouvre la question du jour, mini-lecteur audio au-dessus des écrans du quiz, partage vers WhatsApp, vibrations sur un vrai téléphone, lecteur d'écran.

### Point d'arrêt C · phase 3, Après l'écoute (18/12)

Recette sur simulateur `claude-iphone` (copie temporaire, contenu local), tafsir de la Fatiha d'Imam Sarr (le téléchargement s'est terminé au relancement de l'app) :
- **Signal du lecteur** : passage créé à la fin du verset 5 (versets 1 à 5, reprise 6), étendu à 1 à 6 pendant l'écoute ; questions `s1-v1-A` et `s1-v5-B` puis retirées sur le passage étendu.
- **FunLecteur** dans le lecteur plein écran pendant la lecture ; « Répondre » ouvre FunEcoute (« Après l'écoute · versets 1 à 6 », 1 / 2, A puis B).
- **Réécouter le verset 4 en wolof** : le tafsir s'est mis en pause et y est resté ; réponse comptée « Trouvé avec un indice ». Puce « Écouter l'explication en wolof » visible dans le résultat.
- **Fin de sourate pendant les questions** : l'écran du quiz est resté ouvert (correctif ci-dessus).
- **FunEcouteFin** : « 2 sur 2 », versets 1:6 et 1:1, « Reprendre l'écoute au verset 7 » a rechargé la sourate et repris au début du verset 7 (1:40) ; passage `completed`, partie `ecoute` terminée.
- Deux défauts trouvés et corrigés : mini-lecteur sur les écrans du quiz, `pop()` du lecteur plein écran.

**Non vérifié** : appareil réel (Android, son, casque, arrière-plan), « Plus tard » puis tuile de l'accueil sur l'appareil (couvert par les tests), récit lié (la Fatiha n'en a pas).

### Point d'arrêt D et fin de la phase 2 (17/12)

**Fait.** V11, V12, V13, V15, V16, un commit par tâche (plus les commits de contenu et de corrections de recette), rien de poussé. Toute la phase 2 est codée : V1 à V16.

**Reste pour la sortie.** Les actions de `A-FAIRE-SALIOU.md` (publier le contenu, recette sur appareils, `quiz_enabled` dans le Gist après acceptation). Dernier contenu `20261217-e99c68fa` publié le 17/12.

**Questions à Saliou.** Les décisions du 16 et 17/12 de cette section et de « Décisions à valider » (V11 à V16), en particulier : pas de bouton vers les réglages du téléphone après un refus de permission ; « trouvées seul » de FunMedaille ; la pastille d'étoiles comme chemin vers les médailles ; `jeux.recit_progression` qui garde ses « (s) ».

### Point d'arrêt C · les jeux de la 1.5.0 (16/12)

**Fait.** V6 et V5 (bloc B, validés par Saliou), puis V9, V8, V10, V7, V14 sur `feat/quiz`, un commit par tâche (plus un commit de contenu par lot de textes), rien de poussé. `fvm flutter analyze` : aucun problème. `fvm flutter test` : 755 tests verts, 1 échec, le test AyahPlayButton déjà connu.

**Vérifié sur simulateur iOS** (copie du dépôt, contenu local de `dist/` : les textes ajoutés depuis `20261215-b5f96e4e` ne sont pas en ligne) : app réinstallée, tuile « Quiz » → FunContenuPrep → « Commencer » → FunHubNew (« Jour 1 », bulle de Hudhud, carte « TA PREMIÈRE QUESTION » avec la question d'Adam) → FunQdj (« RÉCIT D’ADAM », date) → bonne réponse : FunQdjFin (« Jour validé · 1 jour », bulle, « Encore 3 questions sur Adam ») → « Terminer » : FunHubFait sans redémarrer (semaine avec mercredi fait, « 0 à revoir »). FunRecits (0 / 99, tuiles colorées, pastilles). Manche rapide (« RÉCIT DE YOUSSOUF · 1/3 ») et sa feuille de pause.

**Non vérifié.** Le mini-lecteur audio au-dessus des écrans du quiz (risque 7) : le téléchargement d'une sourate reste à 0 % sur ce simulateur, pas de lecture possible. À refaire sur un appareil ou à la recette (V16).

**Écart vu, non corrigé.** Sur FunQdj, le dégradé or de l'en-tête commence sous la barre d'état (la maquette le fait monter jusqu'en haut). La vue de question est dans une `SafeArea` ; à reprendre avec le reste de l'affichage à la recette.

**Reste.** Bloc D (V11 rappel quotidien, V12 réglages et remise à zéro, V13 médaille et partage, V15 vibrations), puis V16. Contenu `20261216-9dc211ca` construit, pas publié.

**Questions à Saliou.**
- Les décisions du 16/12 ci-dessus (V6 à V14), en particulier : la règle de choix de la question du jour (Adam d'abord), la phrase de Hudhud selon la huppe, l'élision « d’ », la carte « En cours » de FunRecits, FunRevVide sans exemple de question.
- Publier le contenu maintenant (beaucoup de textes ajoutés) ou au prochain point ?
