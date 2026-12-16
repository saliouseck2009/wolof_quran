# Brief Claude Code : quiz de Coran Wolof, phase 2 (version 1.5.0)

Rédigé le 16/12/2026, après le prototype (phases 0 et 1, voir `JOURNAL-IMPLEMENTATION.md`). Ce brief prend la suite de `BRIEF-CLAUDE-CODE.md` : ses sections 3 (règles de travail), 5 (contrats de données) et 6 (règles métier) restent valables, sauf ce qui est écrit ici. Il couvre les tâches V1 à V16 du plan.

## 0. Comment travailler avec ce brief

1. Lis ce brief en entier, puis `JOURNAL-IMPLEMENTATION.md` (décisions déjà prises, risques du prototype). Relis la section 3 de `BRIEF-CLAUDE-CODE.md`.
2. **Avant la première tâche**, vérifie que les prérequis de la section 2 sont remplis. Les réponses aux questions de la section 3 sont dans le journal. Si une question n'a pas de réponse quand une tâche en dépend, applique la recommandation et note-la dans « Décisions à valider ».
3. Une tâche à la fois, dans l'ordre de la section 7. Pour chaque tâche : lire les fichiers cités et les maquettes (PNG puis HTML), coder, tester, `fvm flutter analyze` sans nouvel avertissement, `fvm flutter test` vert, mettre le journal à jour, puis committer.
4. **À faire valider avant de coder** (comme T3 et T4) : tout changement du schéma de la base (version 6), toute modification du code des notifications existant (V5) et du lecteur Mushaf (V6). Écris une courte proposition dans `docs/quiz/PROPOSITION-<tâche>.md`, puis attends l'accord de Saliou.
5. Arrête-toi aux points d'arrêt (section 9) et attends l'accord de Saliou avant de passer au bloc suivant, sauf s'il demande d'enchaîner.

**Ordre de priorité des sources** : ce brief > `BRIEF-CLAUDE-CODE.md` > les décisions du journal > `plan/plan-implementation.md` > `plan/dossier-implementation-detaillee.md` (Flows 0, 1, 2, 3, 7, 8, 11 bis, « Décisions sur les 20 écarts », « Recette ») > les maquettes. Pour les textes : le pack `textes` > le texte des maquettes.

## 1. Objectif de la 1.5.0

C'est la première version publique du quiz. Elle contient les récits, la question du jour, la révision et une progression simple : jours de pratique, série, jour de grâce. Le contenu est distant et accepte les retraits. Les médailles de récit se partagent. Après l'écoute, Devine, les badges, Mes performances et l'audio du quiz attendent les versions suivantes.

**Phase 2 terminée quand** :
1. Un nouvel utilisateur ouvre le quiz depuis l'accueil de l'app : le contenu se prépare, puis il voit FunHubNew.
2. Il fait la question du jour, puis une manche.
3. On lui propose le rappel, qu'il active.
4. Le lendemain (horloge simulée), il reçoit le rappel, et ses rappels de lecture sont toujours programmés.
5. Il fait sa révision.
6. Un retrait publié sur le serveur sort la question de sa révision au lancement suivant.
7. Il termine un récit et partage l'image de sa médaille.

`fvm flutter analyze` et `fvm flutter test` passent.

## 2. Prérequis (avant V1)

- **Contenu publié** : `docs/quiz/dist/` (version `20261215-b5f96e4e` ou plus récente) est en ligne dans `wolof_quran_content`. Vérifie-le : le `manifest.json` distant a la même `version_contenu` que `dist/manifest.json`. Sinon, préviens Saliou et travaille avec `--dart-define=QUIZ_CONTENT_URL=…` vers une copie locale.
- **Fichiers hors quiz** : `README.md`, `ios/Podfile.lock`, `ios/Runner.xcodeproj/project.pbxproj` (modifiés) et `Claude outputs/`, `docs/assistant-vocal-propositions.md` (non suivis). Laisse-les tels quels, hors de tout commit, tant que Saliou n'a pas dit quoi en faire.
- Branche `feat/quiz`, à jour. Pas de `push` ni de PR sans demande.

## 3. Questions à trancher (réponses dans le journal)

**Réponses de Saliou le 16/12** : les recommandations de Q1 à Q8 sont validées. Q9 est modifiée (voir la ligne).

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | La question du jour alterne-t-elle récits et sourates (écart 3), alors que les 432 questions du pack `sourates` sont toutes `verifie: false` ? | Récits seuls en 1.5.0, avec un drapeau prêt pour les sourates. Pack `sourates` non téléchargé. |
| Q2 | Comment l'entrée du quiz apparaît-elle sur l'accueil de l'app en release ? Le pack `regles` n'est téléchargé qu'à l'ouverture du quiz. | Une clé `quiz_enabled` dans le Gist lu par `RemoteConfigService` (comme `seasonal_theme`). Elle vaut `false` par défaut en release et `true` en debug ou avec `QUIZ_PROTOTYPE`. On l'active quand la version est acceptée par les stores (L7). |
| Q3 | La pastille « N jours » de l'accueil ouvre FunPerf, qui n'arrive qu'en phase 6. | Pastille affichée mais pas cliquable en 1.5.0. |
| Q4 | FunMedUnlock propose « Voir mes médailles » (FunMedailles, prévu en phase 6). | Une FunMedailles simple, limitée aux 18 récits (obtenue, en cours, à gagner), qui ouvre FunMedaille. Environ 0,5 j. |
| Q5 | « Enregistrer dans la galerie » demande une nouvelle dépendance (par exemple `gal`) et des permissions photo. | Partage seul en 1.5.0, avec `share_plus` (déjà présent) : la feuille de partage d'iOS et d'Android propose déjà d'enregistrer l'image. Le bouton « Enregistrer » est masqué. |
| Q6 | Sons de réponse (V15) : sans coordinateur audio (phase 3), un son joué avec `just_audio` peut couper ou baisser le tafsir en cours. | Vibrations seules en 1.5.0 (`HapticFeedback`, sans dépendance). Les sons viendront avec A0, et le réglage « Sons » reste masqué. |
| Q7 | Les textes au pluriel « (s) » (risque 6 du journal) | Des paires de clés (`…_une` / `…`), comme `jeux.revision_attend_une`. On corrige les clés existantes en « (s) » au fil des écrans touchés. |
| Q8 | Le contenu n'a pas d'avant-goût (`{teaser}`) pour les notifications de la question du jour. | Le texte de la question s'il fait 70 caractères au plus. Sinon, une variante de la notification sans `{teaser}` (clé à ajouter). |
| Q9 | `app_version_min` vaut `1.0.0`, écrit en dur dans `build_content.py`. | **Tranché le 16/12** : on n'y touche pas pour l'instant, plusieurs lots pourront partir ensemble en production. On le relèvera plus tard, au moment de publier un contenu que seule une version récente sait lire. Le code de V1 applique la règle quelle que soit la valeur. |

## 4. Ce qui existe après le prototype (16/12)

À réutiliser, ne pas réécrire. Le détail est dans le tableau des tâches du journal.

| Brique | Où |
| --- | --- |
| Contenu : source HTTP ou fichiers, installation vérifiée (SHA-256, `current.json` en dernier), chargement des packs, retraits appliqués au chargement | `lib/data/datasources/quiz/` (`quiz_content_installer.dart`, `quiz_content_store.dart`, `installed_pack_loader.dart`), `lib/data/repositories/quiz/` |
| Règles, textes, récits en mémoire | `QuizRulesRepository`, `QuizTextsRepository` (`QuizTexts.get`, `formatQuizText`), `RecitsRepository` (`RecitsCatalog`) |
| Texte d'un verset | `lib/core/quiz/verse_text_service.dart` |
| Horloge | `lib/core/quiz/quiz_clock.dart` (`today()`, jours de debug) |
| Base v5 : `quiz_sessions`, `quiz_answers`, `quiz_review_cards`, `quiz_manche_results`, `daily_activity` | `lib/data/datasources/quiz/quiz_schema.dart`, `DatabaseHelper` (`schemaVersion = 5`, `openForTesting`) |
| Contrat de progression : clé de connaissance, issues, paliers, étoiles, déblocage, variante de révision | `lib/domain/entities/quiz/progress/` |
| Partie sauvegardée et écriture unique | `lib/domain/entities/quiz/session/quiz_session.dart`, `QuizProgressLocalDataSource.recordAnswer` (une transaction) |
| Use cases | `lib/domain/usecases/quiz/` (`StartManche`, `StartRevision`, `RecordAnswer`, `SaveHelp`, `LoadRecitOverview`) |
| Moteur de question, indépendant des jeux | `QuizGameCubit`, `QuizQuestionView` (FunQuestion, FunQVerset, FunBravo, FunOups) |
| Kit d'interface | `lib/presentation/widgets/quiz/` (boutons, segments, pastilles, cartes, feuille, Hudhud, frise des paliers) |
| Écrans du prototype | `lib/presentation/views/quiz/` : fiche récit, manche, bilan, révision (FunRev, FunRevQ, FunRevFin) |
| Routes | `/quiz-prototype`, `/quiz-recit`, `/quiz-manche`, `/quiz-manche-bilan`, `/quiz-revision`, `/quiz-revision-game`, `/quiz-revision-end` |
| Tests | `test/support/quiz/` (vrai `dist/`, base sqflite_common_ffi, `quiz_page_harness` pour les parcours en widgets) |

**Règles reprises du prototype, à garder** : écritures SQLite sans `UPSERT` (minSdk 24 : `INSERT OR IGNORE` puis `UPDATE`) ; une partie lit son instantané, jamais le pack ; le jour d'une réponse est enregistré au moment de la réponse ; aucun seuil en dur, tout vient de `regles` avec des valeurs par défaut identiques ; un texte manquant s'affiche `section.clé`.

**Existant de l'app à connaître** :
- `ReadingReminderService` (`lib/core/services/reading_reminder_service.dart`) appelle `cancelAll()` sur toutes les notifications. Il planifie 7 jours d'avance (iOS : 64 notifications en attente au plus). Les touchers arrivent par le flux `taps` (charge utile), y compris celui qui a lancé l'app.
- Lecteur Mushaf (`lib/presentation/views/mushaf_page.dart`) : la session de lecture n'existe qu'avec un objectif actif (`_openSession`). `_goalsCubit.recordPageViewed(page)` n'est appelé que dans ce cas.
- Dépendances déjà là : `shared_preferences`, `share_plus`, `qr_flutter`, `image`, `package_info_plus`, `flutter_local_notifications`, `timezone`.

## 5. Règles de travail : ce qui change par rapport au prototype

- **Périmètre hors `quiz/`** élargi, et seulement à ce qui suit :
  - le lecteur Mushaf, pour un seul appel qui signale une page lue (V6) ;
  - `ReadingReminderService` et un planificateur de notifications commun dans `core/services/` (V5) ;
  - l'accueil de l'app, pour l'entrée Quiz (V7) ;
  - `RemoteConfigService`, pour la clé `quiz_enabled` (Q2) ;
  - `AppRoutes` et la gestion des touchers de notification (V14) ;
  - `DatabaseHelper`, pour la version 6 si elle est validée.

  Chaque modification hors `quiz/` est listée dans le journal avec son fichier.
- **Ne pas casser l'existant** : les tests des objectifs de lecture et des rappels de lecture restent verts sans être modifiés. Un test modifié se justifie dans le journal.
- **Dépendances** : rien de nouveau sans demander (voir Q5 et Q6).
- **Page prototype** : elle reste derrière `QUIZ_PROTOTYPE`, comme outil de debug (« Avancer d'un jour », « Effacer la progression »). Elle n'apparaît jamais en release.
- **Textes** : toujours le pack `textes`. Seule exception : les écrans de V3, affichés avant que le pack `textes` existe sur le téléphone (voir V3).

## 6. Règles métier nouvelles

### Fonctionnalités disponibles

Un jeu s'affiche si trois conditions sont réunies :
1. il est dans la liste des capacités de l'app, écrite dans le code (`question_du_jour`, `recits`, `manche_rapide`, `revision` en 1.5.0) ;
2. `regles.jeux.<jeu>.active` vaut `true` ;
3. sa `vague` est dans `vagues_actives`.

`regles.json` marque `apres_ecoute` actif en vague 1, mais l'app 1.5.0 ne le sait pas faire : la liste des capacités le masque. Les packs téléchargés sont ceux des fonctionnalités disponibles (`regles`, `textes`, `recits`), pas tous ceux de `requis_des_vague` : `epreuve` (1,8 Mo ouvert) n'est pas téléchargé.

### Jour de pratique, série, jour de grâce

- Un jour compte s'il a au moins une réponse au quiz ou une page lue dans le Mushaf, avec ou sans objectif (`daily_activity`).
- **Série** : nombre de jours de pratique consécutifs jusqu'à aujourd'hui. Aujourd'hui sans pratique ne casse pas encore la série.
- **Jour de grâce** : au plus `regles.jours_de_pratique.grace_par_semaine` par semaine calendaire (lundi à dimanche). Il comble automatiquement un jour manqué, sans action de l'utilisateur.
- **Calcul** : la série, la grâce et la ligne de la semaine sont calculées par une fonction pure à partir des lignes de `daily_activity`. Rien de dérivé n'est stocké. `grace_used` peut rester inutilisé ; note-le.
- **Record** : la plus longue série, calculée de la même façon.
- **Tests** : un jour manqué dans la semaine, la série tient ; deux jours manqués, elle repart ; une semaine sans grâce restante, elle repart. Un jour avec seulement de la lecture compte.

### Question du jour

- **Choix (écart 3)** :
  - une question de variante 1 dont le fait n'a jamais reçu de réponse, quel que soit le jeu ;
  - d'abord dans les récits pas encore terminés, dans l'ordre des récits ;
  - récits seuls en 1.5.0 (Q1) ;
  - quand tout a été répondu, le fait répondu il y a le plus longtemps.
- **La même toute la journée** : le choix est enregistré pour la date, puis lu par l'accueil, la notification et l'écran. Les notifications planifiées d'avance ont besoin des choix des jours suivants : le choix d'une date est figé dès qu'une notification l'utilise ou que la date arrive. Le stockage (table `quiz_daily_picks` en base v6, ou partie `qdj` avec `ref` = date) se propose avant de coder.
- **Une seule fois par jour** : une partie `qdj` d'une question, avec envoi en révision si erreur. Quitter avant de répondre n'enregistre rien et la question reste disponible (écart 18). Une fois répondue, toucher la carte montre la réponse en lecture seule, sans nouveau calcul.
- La réponse valide le jour (activité), qu'elle soit juste ou fausse.

### Manche rapide

3 questions (`regles.jeux.manche_rapide.questions`) de variante 1 :
- tirées au hasard parmi tous les récits (tuile de l'accueil) ;
- ou dans le récit de la question du jour (« Encore 3 questions sur … »), sans la question du jour.

Les questions jamais répondues passent en premier. Mêmes écrans que la manche, sans étoiles ni déblocage, avec un bilan court. Les erreurs partent en révision. Nouvelle sorte de partie : `rapide`.

### Médaille de récit

- Obtenue quand toutes les manches du récit sont terminées, jamais avant.
- Sa date est la plus récente des `first_completed_at` des manches du récit (`quiz_manche_results`), donc rien de plus à stocker pour l'obtenir.
- « Nouvelle médaille » ne s'affiche qu'une fois : un indicateur « vue », dans les préférences ou en base, à proposer.
- Une remise à zéro efface les médailles. Un retrait de question ne reprend jamais une médaille obtenue.

### Rappel quotidien

- Proposé une seule fois, après la première manche terminée (FunRappel).
- Trois moments fixes, lus dans `regles.rappel_heures`.
- Au plus une notification par jour. Son texte dépend de l'état prévu pour ce jour-là :
  - des cartes de révision dues ce jour : `notifications.revision_*` (les dates d'échéance sont connues d'avance) ;
  - sinon : `notifications.qdj_<moment>_*` avec l'avant-goût (Q8).
- Pas de notification le jour où la question du jour est déjà jouée : celle du jour est annulée au moment de la réponse.
- Toucher la notification ouvre FunQdj, avec l'accueil du quiz en dessous.
- Le planning est refait quand on répond à la question du jour, quand l'app revient au premier plan, quand le jour change et quand un réglage change.

## 7. Les tâches

Estimations en jours effectifs, tests compris. Total : 19,5 j (la réestimation du journal disait 19 j).

### Bloc A · Contenu distant et règles

#### V4 · Règles et textes partout, fonctionnalités disponibles (0,5 j)

- `QuizFeatures` (domaine, pur) : capacités de l'app ∩ `regles` (section 6), testé avec un pack `regles` modifié (Devine activé : toujours masqué, faute de capacité).
- Les clés de textes utilisées par le code sont déclarées à un seul endroit, par exemple des constantes par section. Un test vérifie que chacune existe dans `docs/quiz/textes/textes-quiz.json` et que les variables `{…}` passées sont celles du texte. C'est la parade au risque 1 du journal.
- Les seuils encore en dur dans le code du prototype passent par `regles` : plafond de 20 cartes par révision (à ajouter à `regles` ? sinon, garder la constante et le noter), nombre de questions de la manche rapide.

#### V1 · Mise à jour du contenu (1,5 j)

- Vérifier le manifeste au plus une fois par jour, à l'ouverture du quiz et au lancement de l'app, en arrière-plan, sans bloquer l'affichage.
- Envoyer `If-None-Match` avec l'ETag gardé : une réponse 304 ne change rien.
- Télécharger seulement les packs des fonctionnalités disponibles (section 6). Un pack déjà installé avec la même empreinte n'est pas retéléchargé, même si la version de contenu change : copie locale.
- Activation d'un seul coup : `current.json` est écrit en dernier, comme aujourd'hui. Les dépôts en mémoire rechargent à la prochaine lecture quand la version courante change, sans redémarrer.
- **Ancienne version** : la décision P0-2 tient. Une partie en cours lit son instantané, donc l'ancienne version est supprimée après une installation réussie. Note-le en face de la ligne du plan qui dit le contraire.
- **`app_version_min`** : comparé à la version de l'app (`package_info_plus`). S'il est plus haut, garder le contenu installé, ne rien télécharger, et proposer la mise à jour de l'app avec une clé de texte à ajouter. Sans contenu installé, l'écran de V3 montre ce message.
- **Tests** : 304, pack identique non retéléchargé, échec au milieu (l'ancienne version reste), version minimale trop haute, une vérification par jour (horloge simulée).

#### V2 · Retraits pendant une partie et en révision (1 j)

- **Partie en cours** : à la reprise, une question dont l'`id` est dans les retraits courants est sautée. Elle n'est comptée ni comme une erreur ni comme une réponse.
- **Résultat de la partie** : les étoiles se calculent sur les questions encore valides. Une partie sans question valide se termine sans note. Elle compte comme terminée pour le déblocage ; à confirmer dans le journal.
- **Récompenses** : une étoile ou une médaille déjà obtenue n'est jamais reprise.
- **Révision** : une carte dont la variante choisie est retirée passe à l'autre variante valide (`RevisionVariant.select`, déjà fait). Si aucune variante n'est valide, la carte est supprimée, et non plus seulement ignorée.
- **Test de bout en bout** : publier un manifeste de test qui retire `musa-MS02-v1` au milieu d'une manche. Vérifier la reprise, les étoiles recalculées et la carte de révision.

#### V3 · FunContenuPrep et FunContenuHorsLigne (0,5 j)

- Écrans `FunContenuPrep` et `FunContenuHorsLigne` (maquettes ligne 1). L'un s'affiche à l'ouverture du quiz sans contenu installé, l'autre quand il n'y a pas de réseau. Actions : « Réessayer » et « Retour à la lecture ».
- Ces deux écrans s'affichent avant que le pack `textes` existe. Leurs quelques textes sont donc dans un fichier Dart (`quiz_bootstrap_texts.dart`), et ce sont les seuls textes du quiz écrits dans le code. Ils sont copiés de `textes-quiz.json`, où les clés sont ajoutées, et un test vérifie que les deux sont identiques.

→ **Point d'arrêt A.**

### Bloc B · Progression transverse (à faire valider avant de coder)

#### V6 · Activité quotidienne, série, jour de grâce (1,5 j)

- **Proposition à faire valider** : où le Mushaf signale une page lue sans objectif actif. Reprendre le signal qui déclenche `recordPageViewed` pour les objectifs, s'il marche sans objectif. Un seul appel ajouté dans `mushaf_page.dart`, vers un service de `core/` (par exemple `PracticeActivityRecorder`), qui incrémente `daily_activity.reading_pages` à la date de `QuizClock.today()`. Pas d'import du quiz dans le lecteur. Pas de rattrapage des jours lus avant la 1.5.0 (à confirmer).
- **Calcul pur** (section 6) : série, record, grâce, ligne de la semaine (faite, grâce, manquée, à venir, aujourd'hui).
- **Tests** : les cas de la section 6, plus un passage de minuit pendant la lecture. Les tests du lecteur et des objectifs restent verts sans être modifiés.

#### V5 · Planificateur de notifications commun (1 j)

- **Proposition à faire valider** :
  - un planificateur dans `core/services/` qui possède le seul `FlutterLocalNotificationsPlugin` ;
  - des identifiants par fonctionnalité : une plage réservée au quiz, la lecture garde les siens ;
  - `cancelFeature(feature)` à la place de `cancelAll()` ;
  - des charges utiles préfixées (`quiz:` / celles de la lecture inchangées) ;
  - le flux `taps` réparti par préfixe ;
  - un budget de notifications en attente partagé sous la limite iOS de 64.
- `ReadingReminderService.sync()` n'annule plus que les siennes.
- **Tests** : planifier le quiz puis resynchroniser la lecture laisse la notification du quiz, et l'inverse. Les tests existants de `ReadingReminderService` passent.

→ **Point d'arrêt B** (ou plus tôt, avec les deux propositions).

### Bloc C · Les jeux de la 1.5.0

#### V9 · Tous les récits et manche rapide (2 j)

- `FunRecits` : « 18 récits · 33 manches », total d'étoiles (somme des `etoiles_max`), carte « En cours » (dernier récit joué et sa prochaine manche), puis la liste dans l'ordre (nom arabe, nom, manches, questions, étoiles).
- Fiche récit (déjà générique) vérifiée sur les 18 récits, y compris les récits courts d'une manche de 3 questions (Hud, Shu‘ayb, Dhoul-Qarnayn). FunRecitNew mentionne que le récit a été vu dans la question du jour, quand c'est le cas.
- **Manche rapide** (section 6) : sorte de partie `rapide`, bilan court (maquette : à défaut, FunBilan sans étoiles ni médaille ; note l'écart).
- **Tests** : la carte « En cours » suit le dernier récit joué ; une manche rapide ne change ni les étoiles ni le déblocage ; ses erreurs créent des cartes.

#### V8 · Question du jour (2 j)

- Règle de choix et stockage (section 6). Si le stockage passe par une table, la proposition de schéma v6 se valide avant de coder.
- `FunQdj`, `FunQdjFin` (« Jour validé · N jours », phrase de Hudhud quand elle existe pour la question, explication, référence), `FunQdjOups` (« Jour validé quand même », « La question revient demain dans ta révision »), relecture en lecture seule.
- Suites : « Encore 3 questions sur … » ou « Rattrape-toi : 3 questions » (manche rapide du même récit), « Terminer » (accueil, état fait).
- « Écouter le tafsir » : hors 1.5.0 (`TODO(A0)`), comme au prototype.
- **Tests** : même question toute la journée et dans la notification prévue ; un deuxième essai le même jour est impossible ; quitter avant de répondre ne compte rien ; une erreur valide le jour et revient en révision le lendemain ; à minuit, nouvelle question.

#### V10 · Révision complète (0,5 j)

- `FunRevVide` complet : date de la prochaine révision et nombre de questions (`etats_vides.revision_prochaine`), puis « En attendant » : continuer le récit en cours, manche rapide, retour au quiz.
- Compteur « N à revoir » unique (un use case ou un cubit partagé), lu par l'accueil, la page prototype et le texte des notifications.

#### V7 · Accueil du quiz et entrée dans l'app (2 j)

- `FunHubNew`, `FunHub`, `FunHubFait` (Flow 1). L'état est calculé à l'ouverture, au retour d'un jeu (`RouteAware`) et au passage de minuit (minuterie jusqu'à minuit local, plus le retour au premier plan).
- **Contenu de l'accueil** :
  - en-tête : retour, titre, réglages (→ FunReglages), pastille « N jours » non cliquable (Q3) ;
  - ligne de la semaine (V6) ;
  - « N à revoir » (V10) ;
  - « Choisis ton jeu » : la grande tuile Récits (récit en cours, barre) et la tuile Manche rapide. Les autres tuiles sont masquées (V4) et il n'y a pas de badges de tuile en 1.5.0 (NOUVEAU, RECORD… : phase 6).
- **Entrée dans l'app** : une tuile « Quiz » dans `home_actions_grid.dart`, visible selon Q2. Elle ouvre FunContenuPrep si le contenu manque, sinon l'accueil du quiz. L'entrée « Quiz (prototype) » reste seulement avec `QUIZ_PROTOTYPE`.
- **Tests** : première ouverture = FunHubNew ; après la question du jour = FunHubFait sans redémarrer ; minuit = retour à FunHub.

#### V14 · Navigation et liens profonds (0,5 j)

- Routes des nouveaux écrans dans `AppRoutes`, arguments dans `quiz_arguments.dart`.
- Toucher une notification `quiz:` ouvre l'accueil du quiz puis FunQdj, que l'app soit lancée à froid ou déjà ouverte. Le retour revient à l'accueil du quiz, puis à celui de l'app.
- Vérifier sur simulateur que le mini-lecteur audio ne recouvre pas les boutons du bas (risque 7 du journal).

→ **Point d'arrêt C** : captures sur simulateur de l'accueil (3 états), de la question du jour, de la liste des récits et d'une manche rapide.

### Bloc D · Rappel, réglages, médaille, vibrations

#### V11 · Rappel quotidien (1,5 j)

- `FunRappel` après la première manche terminée, une seule fois (indicateur dans les préférences). Il propose 3 moments (`regles.rappel_heures`), l'aperçu de la notification, « Activer le rappel » ou « Plus tard ».
- **Permission** : demandée sur Android 13+ et iOS. En cas de refus, le réglage reste désactivé, avec un lien vers les réglages du téléphone.
- Planification par V5 et texte selon l'état (section 6). `FunNotif` est la référence du contenu.
- **Tests** (horloge et planificateur simulés) :
  - une seule notification par jour ;
  - celle du jour est annulée si la question du jour est déjà jouée ;
  - le texte de révision s'affiche quand des cartes sont dues ce jour-là ;
  - changer d'heure déplace la notification du lendemain ;
  - les rappels de lecture sont toujours là.

#### V12 · Réglages du quiz et remise à zéro (1 j)

- **`FunReglages`, groupes de la 1.5.0** :
  - Rappel (interrupteur, moment → FunRappel) ;
  - Pendant le jeu (Vibrations, Coups de pouce ; Sons selon Q6) ;
  - Ma progression (Recommencer à zéro).

  Le groupe Récitation et le chrono du Défi restent masqués jusqu'à leur phase. Les réglages sont persistés avec `shared_preferences`.
- Coups de pouce désactivés : les boutons sont masqués dans tous les jeux (paramètre de `QuizGameParams`).
- **`FunReset`** : il efface les parties, les réponses, les cartes, les résultats de manches, les choix de la question du jour, l'indicateur des médailles vues et celui du rappel proposé. Il garde `daily_activity` en entier (écart 9 : les jours de pratique sont gardés). Ensuite, FunHubNew s'affiche. Réutiliser `QuizProgressLocalDataSource.clear()` en l'étendant.
- **Test** : après la remise à zéro, les objectifs de lecture, les favoris, les téléchargements et les jours de pratique sont intacts.

#### V13 · Médaille de récit et partage (2 j, plus 0,5 j pour Q4)

- **FunBilanFin** : bouton « Recevoir ma médaille » vers `FunMedUnlock` (pièce animée, « Nouvelle médaille », progression « N sur 18 »), puis vers `FunMedaille` (date d'obtention, résumé, 3 chiffres, « Partager ma médaille », « Rejouer le récit »), puis vers `FunMedShare`.
- **`MedShareImage`** : image 9:16 rendue hors écran (`RepaintBoundary` → PNG dans un fichier temporaire). Elle contient la pièce avec le nom arabe, le nom, la date, l'icône de l'app, « Coran Wolof », et la mention des stores ou un QR code (`qr_flutter`). Partage avec `share_plus` : l'image et `partage.message_recit`.
- `FunMedailles` simple, selon Q4.
- Relire `hudhud.recit_fini` : la médaille existe maintenant, la phrase devient juste.
- **Tests** : la médaille n'apparaît qu'après la dernière manche ; « Nouvelle médaille » ne s'affiche qu'une fois ; l'image a le bon ratio et n'est pas vide ; le message contient les deux liens. À essayer à la main : partage vers WhatsApp sur Android et iOS.

#### V15 · Vibrations (et sons selon Q6) (0,5 j)

- Retour haptique léger sur une bonne réponse, plus marqué sur une erreur, selon le réglage. Rien pendant la lecture d'un verset.

→ **Point d'arrêt D.**

### Bloc E · Recette

#### V16 · Recette de la version (1,5 j)

- **Liste « Recette » du dossier**, sans la partie réseau et son de l'audio :
  - temps et dates : minuit, fuseau, grâce ;
  - cycle de vie : arrière-plan, app tuée, mise à jour du contenu, remise à zéro ;
  - affichage : arabe, largeur 320, grande police, thème sombre de l'app (le quiz reste clair), 44 points, lecteur d'écran sur les réponses ;
  - contenu : tous les textes du pack, partage.
- Sur simulateur iOS et sur émulateur Android (petit et grand écran). Les captures vont dans le journal. Le build iOS se fait depuis une copie du dépôt.
- Le parcours de la section 1, de bout en bout, avec l'horloge de debug.
- Les trois passes complètes de `fvm flutter test` doivent être vertes (risque 3 du journal).
- Ne pas changer le numéro de version de l'app ni préparer la sortie (L5 à L7) sans demande.

→ **Point d'arrêt E** : bilan de la phase et réestimation de la phase 3.

## 8. Tests attendus (récapitulatif)

| Domaine | Cas |
| --- | --- |
| Contenu | 304 ; pack inchangé non retéléchargé ; échec au milieu ; `app_version_min` trop haut ; packs limités aux fonctionnalités disponibles |
| Retraits | Question retirée en cours de manche ; étoiles recalculées ; partie sans question valide ; carte supprimée faute de variante |
| Fonctionnalités | Capacités ∩ `regles` ; clés de textes présentes, variables justes |
| Activité | Lecture seule compte ; grâce ; série cassée ; record ; minuit |
| Question du jour | Même question toute la journée ; une seule fois ; quitter sans répondre ; erreur → révision le lendemain |
| Notifications | Une par jour ; annulée si déjà jouée ; texte de révision ; rappels de lecture intacts ; lancement à froid par toucher |
| Remise à zéro | Progression du quiz effacée, jours de pratique et données de l'app intacts |
| Médaille | Seulement après la dernière manche ; vue une fois ; image 9:16 |

## 9. Points d'arrêt

- **A**, après V4, V1, V2, V3 : mise à jour du contenu et retraits démontrés (tests, plus un retrait publié dans une copie locale du dépôt de contenu).
- **B**, avant de coder V6 et V5 : les deux propositions (lecteur, notifications), et la proposition de schéma v6 si V8 en a besoin. **Attendre l'accord.**
- **C**, après V9, V8, V10, V7, V14 : captures sur simulateur.
- **D**, après V11, V12, V13, V15 : rappel reçu sur simulateur, image de médaille partagée.
- **E**, après V16 : bilan et réestimation.

À chaque point : ce qui est fait, ce qui reste, les décisions prises seul, les questions.

## 10. Hors périmètre de la phase 2

Ne pas les commencer, même en partie, sans accord :
- l'audio du quiz (« Écouter le tafsir », récitation, coordinateur), Après l'écoute, Devine ;
- l'épreuve, la collection, la mémorisation, le Défi, le Duel ;
- Mes performances (FunPerf et ses pages), les badges ;
- les rappels et invocations ;
- le récitateur et le hors connexion audio ;
- les sons si Q6 suit la recommandation, l'enregistrement dans la galerie si Q5 la suit ;
- la sortie sur les stores (L5 à L7).
