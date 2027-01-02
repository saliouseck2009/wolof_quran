# Reprendre l'implémentation du quiz

Ce fichier sert à passer la main d'un agent à l'autre (Claude Code ou un autre). Celui qui reprend le lit en premier ; celui qui s'arrête met à jour la section « Passation » avant de rendre la main.

## 1. Lire, dans cet ordre

1. `CLAUDE.md` (racine) : commandes, architecture, règles générales.
2. Ce fichier, en entier.
3. `docs/quiz/JOURNAL-IMPLEMENTATION.md` : état des tâches de chaque phase, décisions, clés ajoutées, points d'arrêt. **C'est la source de vérité de l'avancement.**
4. Le brief de la phase en cours (aujourd'hui `docs/quiz/BRIEF-PHASE-6.md`, Défi, Duel, performances et badges), puis les règles de travail des briefs précédents qu'il reprend : `BRIEF-CLAUDE-CODE.md` section 3, `BRIEF-PHASE-2.md` section 5, `BRIEF-PHASE-3.md` section 5.
5. `docs/quiz/A-FAIRE-SALIOU.md` : ce que seul Saliou peut faire. Ne le fais pas à sa place.

## 2. Où on en est (22/12/2026)

- Phases 0, 1 et 2 terminées et recettées sur simulateur iOS (version 1.5.0 côté quiz). Contenu en ligne : `20270102-3bc1246c` (02/01), **tous les jeux ouverts dès la sortie** (décision de Saliou), **rappels et invocations ouverts en français, en anglais et en arabe le 02/01**, **quiz ouvert en anglais le 02/01**. Rien n'est plus fermé, sauf l'ancienne `epreuve`. Les mentions « coupé » ou « fermé » des jeux plus bas sont antérieures.
- Phase 3 (1.6.0) **entièrement codée** : A0 à A6, D1 à D3, R3 et E1. `fvm flutter analyze` vert ; 1030 tests réussis, seul échec connu `AyahPlayButton`. Contenu local `20261218-1f468c6d`, pas encore publié.
- Points d'arrêt C et **D** recettés sur simulateur le 18/12 (journal : « Point d'arrêt D et fin de la phase 3 », avec la réestimation des phases 4 à 6). L'écoute humaine (basmala, blancs, casque) et Android restent à Saliou.
- Phase 4 (rappels et invocations, évolution à part) : `BRIEF-PHASE-4.md` rédigé le 18/12. Réponses de Saliou dans le journal (section « Phase 4 ») : Q2, Q4, Q5, Q9 validées ; Q1 (pas de maquette, partir de la carte actuelle) et Q3 (prévoir l'anglais et l'arabe, tâche R9) changées ; Q3 bis, Q6, Q7, Q8, Q10 sans réponse : appliquer la recommandation du brief et la noter dans « Décisions à valider ».
- **Phase 4 finie le 19/12** (point d'arrêt C ; revue validée dans `REVUE-PHASE-4-R1-R6.md`). Contenu local `20261219-79142780`, non publié ; rappels et invocations restent coupés dans `regles.json` (`active: false`, `langues: ["fr"]`).
- Phase 5 (1.7.0) : `BRIEF-PHASE-5.md` rédigé le 21/12, Q1 à Q13 validées le jour même.
- **Phase 5 codée et recettée sur simulateur le 22/12** (journal : « Points d'arrêt C et D · fin de la phase 5 »). Contenu local `20261222-aeb12e3d`, non publié ; `collection`, `epreuve` et `memorisation` restent coupés dans `regles.json`.
- Phase 6 (1.8.0) : `BRIEF-PHASE-6.md` rédigé le 22/12, Q1 à Q13 validées le jour même. `PROPOSITION-PHASE-6.md` validée le 22/12. **F1 (Défi), U1 (Duel), P1 (Mes performances) et P2 (badges) codés**, base version 10 ; `defi` et `duel` restent coupés dans `regles.json`. Points A à C validés. Contenu `20261222-1de59332`, publié le 22/12.
- **Recette de la phase 6 (Q6) faite le 22/12**, Android compris (émulateur) : journal, « Point d'arrêt D · fin de la phase 6 ». Le plan de développement du quiz est terminé.
- **Point D validé le 22/12 : une seule version sur les stores contient tout le quiz** (1.5.0 proposé, à confirmer) ; les numéros 1.6.0 à 1.8.0 des briefs ne sont plus des sorties. Les jeux s'ouvrent ensuite à distance.
- **Ordre de tous les chantiers : `PLAN-PROCHAINE-VERSION.md`** (décidé le 23/12). **Lignes 1 à 6 codées le 24/12**, et le début de la 7 (animations), à la demande de Saliou.
- **`decoupe-wolof/` appartient à un autre agent** (découpe de l'audio wolof, 23/12) : ne pas y toucher.
- **Parcours de maîtrise** d'une sourate et des numéros (23/12) : remplace l'épreuve, et la sortie l'attend (Saliou). **P1 à P5 codés le 24/12**, base version 11 (`quiz_mastery`) ; `maitrise` est ouvert dans `regles.json` depuis le 30/12, `collection` reste coupé. À essayer sur les téléphones de Saliou.
- **Garder la progression** (demande du 23/12) : `PROPOSITION-SAUVEGARDE-PROGRESSION.md`, sauvegarde automatique et fichier validés, sans compte, **codés le 24/12**. Une nouvelle table ou un nouveau réglage se range dans `BackupContents` (un test l'exige pour les tables). La taille de la base compte : 25 Mo au plus pour Android.
- **Quiz en anglais** (demande du 23/12) : `PROPOSITION-TRADUCTIONS.md`. **Codé et traduit le 24/12, ouvert le 02/01/2027** à la demande de Saliou (`langues` dans `regles.json`), après deux relectures par des agents ; aucune personne ne l'a encore lu en entier. L'arabe n'est pas prévu. **Un texte ajouté ou changé en français se traduit aussi** (README, « Traduire en anglais »), et une page affiche dates et tailles avec `texts.language`.
- **Animations du quiz** (demande du 23/12) : `PROPOSITION-ANIMATIONS.md`. **N1 à N3 codés le 24/12** (écran de question, pages, fins de partie, médailles, parcours, numéros, Défi, Duel), style à juger par Saliou. **N4 (sons) codé le 24/12** : la goutte d'eau (`sons/make_sounds.py`, famille E), réglage « Sons » éteint par défaut. Un son du quiz se joue par `QuizSounds` (`services.activeSounds()`, null quand c'est éteint), jamais par `just_audio`. Une animation prend ses durées et ses courbes dans `QuizMotion`, un changement de contenu passe par `QuizSwap`, une page qui arrive bloc par bloc est un `QuizStage`, une tuile qui ouvre une page appelle `QuizPageRoute.openFrom`, et un texte du Coran ne fait que des fondus.
- **Lecture libre comptée** (I6) : codée le 24/12 (`68f3d09`), sans changer la base. Une session de `reading_sessions` avec un `goal_id` vide est un jour de lecture libre : lire ces lignes par `FreeReadingRepository`, jamais avec celles des objectifs.
- **Maîtrise à l'oreille, en wolof** (I4) : `PROPOSITION-MAITRISE-OREILLE.md`. **Codée le 26/12**, `oreille` fermé dans `regles.json`. Un même parcours, deux façons (`MasteryWay`) : tout appel qui lit ou écrit `quiz_mastery` passe la façon. Le son d'un verset se joue par `QuizClipPlayer` ; ses fichiers viennent de `SurahSoundRepository`, redemandés à chaque ouverture, car le téléphone peut les effacer.
- **Plusieurs récitateurs** (27/12) : `PROPOSITION-RECITATEURS.md`, version 3 validée. Code complet et Basfar entier préparés (RC2), **arrêt B en attente** : l'essai sur les deux téléphones. Basfar est en ligne depuis le 27/12, à retirer si EveryAyah refuse (journal, « La licence »). Aucune voix n'est publiée sans le feu vert de Saliou, une voix à la fois. Les scripts de `recitateurs/` lisent ceux de `decoupe-wolof/` sans les changer.
- **Récitateurs ouverts dès la sortie** (Saliou, 30/12) : les six voix de Quran Foundation. Dans la liste en ligne depuis le 30/12 (`algo-practice` PR 16)  et ouverts dans le Gist par Saliou le même jour, avec `quiz_enabled` : à ne pas refermer avant la fin de la revue des stores.
- **Écouter sans télécharger** (27/12) : `PROPOSITION-ECOUTE-SANS-TELECHARGER.md`, version 3 validée. **E1 à E5 codées** : toucher « Écouter » suffit, la clé `auto_download` à `false` revient à l'ancien comportement, et `AudioCacheKeeper` tient le cache de 300 Mo. La clé `audio_separate` (fermée) décide qui a le Coran et le wolof séparés : passer par `ReciterRepository.imamId()` pour savoir quel audio d'Imam Sarr jouer, jamais `imamsarr` en dur. Une voix peut être rangée en un fichier par verset (`"layout": "files"`, journal, E5). **E6 : « Quiz TEST » installée, on attend l'essai de Saliou** avant la suite. Une sourate entière se lit par `getAyahAudios`, une sourate en cours par `ListeningService`. Ne jamais donner des fichiers au lecteur au passage d'un verset à l'autre : passer par `verseArrived` ou `appendSurahToQueue`.
- **Relecture et essai** (26/12) : `tools/relecture.py` crée les pages à relire, `ESSAI-PUBLIC.md` décrit l'essai avec 10 à 20 personnes.
- **Version 1.5.0 (20) fabriquée le 30/12** (remplace la 19 du même jour) ; **iPhone : version 21** le même jour, pour le texte « position » demandé par Apple : `.aab` et `.xcarchive` dans `build/store-1.5.0/` (hors de git, avec les scripts des captures dans `scripts/`), captures des stores dans `store_screenshots/1.5.0/`. L'envoi aux stores est fait par Saliou.
- **Ensuite** : préparation de la sortie, dans l'ordre de `A-FAIRE-SALIOU.md` : contenu publié le 22/12 ; restent la recette sur appareils, numéro de version, stores. Rien d'autre à coder sans demande.

## 3. Règles qui ne se discutent pas

- **Ne jamais modifier un texte sourcé** (règle de Saliou, 30/12) : ni le Coran, ni une traduction publiée (Hamidullah, Saheeh), même pour une faute évidente. Signaler, puis s'arrêter. Un extrait se copie lettre pour lettre ; `sourced_texts_test.dart` le contrôle. Depuis le 31/12, le français du quiz, des rappels et des invocations est la traduction de la lecture (package `quran`), copiée par `tools/traduction_app.py`.
- Branche `feat/quiz`. Petits commits, messages en anglais. **Jamais de push ni de PR sans que Saliou le demande.**
- Commiter avec `git add <fichiers>`, jamais `git add -A` ni `git commit -a` : le dépôt est public. **Restent hors commit** : les vidéos et les sons de `docs/communication/` (800 Mo), `.claude/settings.local.json` et `.claude/worktrees/`. `docs/` de la branche `main` est aussi le site public : tout ce qui y arrive est lisible en ligne.
- `fvm flutter …` toujours. `fvm dart format` **seulement sur les fichiers que tu as touchés** : un formatage large a déjà modifié des widgets hors quiz.
- Avant de dire qu'une tâche est finie : `fvm flutter analyze` sans nouvel avertissement, `fvm flutter test` vert. Plus aucun échec connu : celui d'`AyahPlayButton opens modal…`, cité dans les anciens comptes rendus, est corrigé depuis le 23/12.
- Aucune nouvelle dépendance sans accord. Tout changement de schéma de base, de l'audio ou des notifications existants : proposition écrite validée avant de coder.
- **Aucun être vivant dessiné** (humain ou animal) dans l'app, les maquettes ou les visuels : demande de Saliou du 22/12. Pour illustrer un écran : `QuizEmblem` avec une icône d'objet. Seule exception : le logo de la marque Wave (page de soutien), gardé par décision de Saliou.
- **Couleurs du quiz** : toujours `QuizColors.of(context)`, jamais en dur, et le bon rôle (`onFill` pour un texte sur un fond coloré, `surface` pour une carte) : le quiz suit le thème clair ou sombre de l'app. Une couleur ajoutée a ses deux valeurs, et son contraste est vérifié dans `quiz_colors_test.dart`.
- **Largeur des pages du quiz** : un bloc dans `QuizColumn`, une liste avec `QuizLayout.padding`, jamais une marge seule : sinon la page s'étire sur tablette. Une page ajoutée va aussi dans `quizScreens` (`test/support/quiz/quiz_screens.dart`), que les tests ouvrent en sombre et à six tailles. Une question s'affiche avec `frenchSpaces`.
- Textes du quiz : jamais en dur. Nouvelle clé dans `docs/quiz/textes/textes-quiz.json`, puis `python3 docs/quiz/tools/build_content.py`, puis `python3 docs/quiz/tools/add_text_keys.py "$PWD" section.cle …` (ajoute la constante à `QuizTextKeys`), puis la clé dans le tableau « Clés de textes ajoutées » du journal.
- Ne modifie ni le contenu source (autre que `textes-quiz.json`) ni les maquettes.
- Mettre le contenu en ligne (repo `wolof_quran_content`) : seulement quand Saliou le demande (procédure en tête du journal).
- S'arrêter à chaque point d'arrêt du brief et attendre Saliou, sauf s'il a dit d'enchaîner.

## 4. Habitudes de journal

- Chaque tâche a une ligne dans « État des tâches » de sa phase : statut, commit, notes courtes.
- Méthode du commit : la ligne porte `COMMIT_<ID>` ; commit de la tâche ; remplacer `COMMIT_<ID>` par le hash court ; second commit « Fill in the <ID> commit id ».
- Toute décision prise sans Saliou va dans « Décisions à valider », avec la raison.
- Toute action que seul Saliou peut faire va dans `A-FAIRE-SALIOU.md` ; une action bloquante lui est signalée tout de suite.

## 5. Voir l'app tourner

- Tests : `QuizGameHarness` (vrai contenu de `docs/quiz/dist` + sqflite ffi) et `test/support/quiz/quiz_page_harness.dart`. Piège connu : ne pas faire d'appel base dans `runAsync` juste après avoir affiché l'accueil du quiz (blocage) ; préparer les données avant d'ouvrir l'écran.
- Pour voir Devine (vague 2 fermée dans le dépôt) : copier `docs/quiz/dist` dans un dossier temporaire, y passer `vagues_actives` à `[1, 2]` et `jeux.devine.active` à `true` dans le pack `regles` (nouveau SHA-256, nouveau nom de fichier, nouvelle `version_contenu` dans le manifeste), et pointer la copie de l'app dessus. Si l'app ne prend pas le nouveau contenu, supprimer `quiz_content/update_state.json` dans son conteneur (vérification une fois par jour).
- Simulateur iOS : **jamais depuis le dépôt** (le build réécrit des fichiers iOS). Copie le dépôt dans un dossier temporaire (rsync sans `build/` ni `.dart_tool/`), puis dans la copie :
  - dans `lib/service_locator.dart`, remplace `HttpQuizContentSource(…)` par `FileQuizContentSource(Directory('<chemin du dépôt>/docs/quiz/dist'))` pour lire le contenu local ;
  - `~/fvm/versions/3.47.9/bin/flutter build ios --simulator --debug --dart-define=QUIZ_PROTOTYPE=true`, puis installer le `.app` sur un simulateur créé pour l'occasion (ne touche pas aux simulateurs de Saliou).
  - Pour suivre les changements : resynchroniser `lib/` de la copie puis repatcher `service_locator.dart`.
- Android : vérifié sur émulateur le 22/12 (méthode dans la passation « phase 6, point D ») ; appareil réel à faire par Saliou.

## 6. Passation

À mettre à jour à chaque fois qu'un agent rend la main : date, agent, dernier commit, ce qui est fait, ce qui est en cours (fichiers touchés non commités, s'il y en a), prochaine étape, questions en attente de Saliou. La plus récente en haut.

### 02/01/2027 (soir, suite) · Claude Code (Opus 5.6) · quiz ouvert en anglais, version 23

- **Quiz ouvert en anglais à la demande de Saliou** : `langues` = `fr`, `en` dans `regles.json`, contenu `20270102-3bc1246c` publié et vérifié (10 packs). Avec `en` dans `langues`, une traduction anglaise absente ou périmée devient une **erreur** de `build_content.py` : traduire chaque nouveau texte français.
- **Version 1.5.0 (23)** dans `build/store-1.5.0/` (`.aab`, `.xcarchive`), pas envoyée. Nouveau par rapport à la 22 : singulier et pluriel de l'anglais, une phrase de préparation, et `quizLanguageNotice` en arabe (« pas encore en arabe, affiché en français »). Textes des stores corrigés dans `release_notes/store-1.5.0.md`, **à recoller dans les consoles par Saliou**.
- Essayée sur un Android simulé neuf avec le contenu en ligne : accueil du quiz, manche rapide, rappel du jour en anglais ; quiz en français avec la phrase arabe quand l'app est en arabe.
- **`flutter build ipa` figé, cause trouvée** : l'outil `upload-symbols` de Firebase, lancé par `ios/scripts/upload_crashlytics_symbols.sh`, se bloque parfois sans connexion ouverte. Arrêter ce seul processus : la fabrication continue et réussit. Puis renvoyer les symboles à la main avec le même outil (fait pour la 23, réussi). Une limite de temps dans le script éviterait le blocage ; pas encore ajoutée.

### 02/01/2027 (soir) · Claude Code (Opus 5.6) · rappels ouverts en anglais et en arabe

- **Saliou veut ouvrir les rappels en anglais et en arabe.** Deux agents ont lu les 545 cartes, un par langue ; 98 textes anglais et 198 arabes corrigés (`verification/relecture-rappels-en-ar.md`). Règle pour l'arabe : un titre proche d'un verset reprend ses mots exacts, et un résumé de tafsir s'annonce « في تفسير … ما معناه ».
- Relecture complémentaire ajoutée au même fichier, puis décidée à la demande de Saliou : 6 changements gardés sur 10. Deux textes français de l'app changent aussi (34:27 titre, 81:26 explication).
- `jeux.rappels.langues` = `fr`, `en`, `ar` ; contenu reconstruit en `20270102-def46f66` (`regles`, `rappels`, `invocations`), **publié et vérifié le 02/01** avec l'accord de Saliou. Essayé sur émulateur Android avec ce contenu exact, en anglais et en arabe ; pas sur iPhone.
- Pour refermer une langue : l'enlever de `jeux.rappels.langues`, reconstruire, publier. Reste : une personne arabophone n'a pas encore lu l'arabe.

### 02/01/2027 (suite) · Claude Code (Opus 5.6) · anglais relu une seconde fois et corrigé

- **Corrections de la seconde relecture appliquées** avec l'accord de Saliou : 145 textes anglais et 8 français (journal, « Seconde relecture de l'anglais »). Contenu reconstruit en `20270102-ba8df82d`, commité, poussé et **publié** le 02/01. L'anglais reste fermé.
- **Corrigé dans l'app, pas dans les fichiers 22 déjà fabriqués** : le zéro au pluriel en anglais (`QuizTexts.isSingular`) et une phrase de `quizBootstrapTexts`. **Saliou a déjà envoyé la 22** (dit le 02/01) : ces corrections partiront avec la 23, ne plus réutiliser le numéro 22.
- Prochaine étape, sur accord de Saliou : ouvrir l'anglais. Les rappels et les invocations en français sont ouverts depuis le 02/01, avec son accord.

### 02/01/2027 · Claude Code (Opus 5.6) · version 22 essayée, corrigée et fabriquée

- **Essai complet demandé par Saliou avant les fichiers des stores** : quatre défauts trouvés et corrigés (journal, « Quatre défauts trouvés en essayant la version 22 »). Analyse sans remarque, suite verte (2750 tests).
- **Fichiers finals** dans `build/store-1.5.0/` : `.aab` et `.xcarchive` 22, pas envoyés. Pas d'`.ipa` : Xcode n'a plus de compte Apple connecté. `flutter build ipa` s'est figé une fois sans rien écrire ; relancé après avoir supprimé `build/ios/XCBuildData`, il passe en deux minutes.
- **Commité et poussé sur `feat/quiz` le 02/01** avec l'accord de Saliou (commit « Fix four defects found while trying version 22 ») : les corrections, leurs tests, `pubspec.yaml` et ces notes. Les fichiers modifiés de `docs/communication/` et de `.claude/skills/communication/` ne viennent pas de ce travail.
- Prochaine étape : les envois de Saliou aux deux stores. En attente de lui : les trois bilans qui félicitent avec zéro bonne réponse.

### 31/12/2026 · Claude Code (Opus 5.6) · l'arabe des rappels, et « Quiz TEST » de 16 h 14

- **L'arabe des rappels et des invocations s'affiche comme le Coran de l'app** : journal, « L'arabe des rappels, dessiné comme le Coran de l'app ». Affichage seulement. Pour la version 22, avant d'ouvrir ces deux contenus.
- **Basmala en haut des sourates et exemple de la taille du texte** : même défaut de soukoun, corrigé après la « Quiz TEST » de 16 h 14, qui ne l'a donc pas.
- **« Quiz TEST » de 16 h 14 est sur l'iPhone 13 et le Galaxy A16**, avec cela et les cinq corrections ci-dessous. Cahier : `z9` (la voix en wolof s'arrête, vérifié sur le Galaxy) et `z10` (arabe des rappels, vérifié sur l'émulateur). Elle lit maintenant la liste des récitateurs en ligne.
- Suite verte (2736 tests, un délai dépassé réussi seul), analyse sans remarque. Commité le 31/12 à la demande de Saliou, pas poussé. Prochaine étape : les essais de Saliou, puis la version 22.

### 31/12/2026 · Claude Code (Opus 5.6) · cinq défauts d'une revue du code

- Corrigés, chacun avec son contrôle : journal, « Cinq défauts trouvés par une revue du code ». Analyse sans remarque, suite verte (2732 tests). Pas essayé sur un téléphone.
- À mettre dans la version 22. La correction des retraits est dans `build_content.py` : elle sert dès la prochaine publication.

### 30/12/2026 · Claude Code (Opus 5.6) · résultats de Saliou sur l'iPhone

- **Commité le 30/12, à sa demande, en neuf commits, pas poussé** : tout ce qui est décrit ici depuis le 28/12 au soir. Le reste du dossier est commité le même jour, à sa demande : politique de confidentialité, réglages iOS, documents, communication (sans les vidéos).
- **Résultats : Android 109 réussis, `a2` (pas l'app, voir plus bas), 26 à faire ; iPhone 74 réussis, 1 problème (`g4`), 61 à faire.** Les anciennes remarques de l'Android sont déjà traitées.
- **« Écouter l'explication en wolof » (`g4`) jouait l'arabe puis le wolof.** `TafsirVersePlayer` prenait le fichier entier de l'imam Sarr. `findWolofOfVerse` (`tafsir_verse_player.dart`) demande maintenant le mode « Wolof seul », d'abord dans les archives du wolof. Corrige aussi les rappels, les bilans du quiz et « Après l'écoute ».
- **Heure libre pour le rappel du quiz (`q1`)** : « Une autre heure » dans `reminder_sheet.dart`, gardée dans `quiz_reminder_minutes` (aussi dans la sauvegarde). Rien de changé dans la planification. Le texte de la notification suit l'heure (`ReminderMoment.around`). **Nouvelle clé `reglages.moment_libre` : contenu à publier avec l'app**, comme les autres clés déjà en attente.
- **Aller à une page (`h2`)** : le numéro en bas du Mushaf ouvre `showGoToPageDialog`. Le Mushaf ne change plus de taille avec le clavier (`resizeToAvoidBottomInset: false`) : sinon il redessinait les pages à chaque taille, et la bonne arrivait après plusieurs secondes.
- **« Quiz TEST » de 10 h 35 est sur l'iPhone 13 et sur le Galaxy** (installée à 10 h 51 ; l'explication de 104:1 y dure 5 s, le wolof seul, au lieu de 9). Cahier : `z5` à `z7`.
- Suite verte (deux délais dépassés pendant la construction, réussis seuls) ; analyse sans remarque.
- Finir une autre sourate efface toujours la place laissée dans une longue sourate : question posée quatre fois, sans réponse, donc rien ne change. Ne plus la reposer.
- **Résultats de 11 h 41, avec cette app : `z5` à `z7` réussis sur les deux téléphones, aucune remarque nouvelle.** `g4` et `a2` restent notés « problème » dans le cahier, mais datent d'avant : `g4` est corrigé (`z5`), `a2` vient de leur lecteur MP3. Tous les essais marqués essentiels sont réussis : `s1` se coche seulement sur l'Android, `s2` seulement sur l'iPhone. Restent 26 essais sur Android et 61 sur iPhone, aucun essentiel.

### 30/12/2026 (midi) · Claude Code (Opus 5.6) · le quiz se figeait à sa première ouverture

- **Remarque de Saliou, sur les deux téléphones : l'écran bloque avant le rond de chargement.** Mesuré sur le Galaxy : 3,7 à 3,8 s, dont 3,6 à 3,75 s pour préparer le pack `epreuve` (une expression régulière Unicode sur chaque réponse de chaque question), sur le fil de l'écran.
- **Corrigé** : lecture des packs dans un isolate (`QuizContentStore.parsePack`, utilisé par `InstalledPackLoader` et les rappels), et comparaison par caractère, une fois par verset. Mesuré ensuite, trois ouvertures à froid : blocage de 51 ms au plus, accueil affiché en 1,4 à 1,5 s au lieu de 5. Les questions gardées sont les mêmes (`epreuve_repository_impl_test.dart`, en français et en anglais).
- **« Quiz TEST » de 11 h 56 est sur l'iPhone 13 et sur le Galaxy.** Cahier : `z8`. Pas encore mesuré sur l'iPhone. Suite complète verte (2708), analyse sans remarque.

### 29/12/2026 (après-midi) · Claude Code (Opus 5.6) · résultats de Saliou sur l'Android

- **Résultats Android : 105 essais réussis, 1 problème (`a2`), 26 à faire. iPhone : rien encore.** Avis : préférence pour « à l'oreille », la médaille en deux jours est un bon rythme, les animations sont bien dosées.
- **Grincements du wolof aux écouteurs (`p10`) : cause trouvée et corrigée.** `Mp3Joint` met le wolof mono en stéréo sans le décoder. Il laissait le second canal entièrement vide, alors qu'un décodeur s'en sert pour les fenêtres de l'oreille droite : à chaque attaque de voix (1 à 7 % du son), l'oreille droite recevait un son faux. Al-Husary ne passe pas par `Mp3Joint`. Les fenêtres sont maintenant recopiées. Mesuré sur 16 fichiers avec ffmpeg, et sur un fichier avec le décodeur d'Android : les deux oreilles sont identiques à l'original. `Mp3Joint.revision` fait refaire les fichiers déjà sur le téléphone. **À augmenter à chaque changement de `Mp3Joint`.**
- **Bouton du suivi (`y4`)** : petit rond sur la ligne du lecteur, en bas à droite ; vert quand la page suit, doré quand c'est arrêté ; au-dessus du panneau quand il est ouvert. Son nom n'est plus écrit (appui long, lecteur d'écran).
- **Cartes (`g1`)** : `CardTurn` (`card_turn.dart`), comme des cartes mémoire. Avec « Réduire les animations », un simple fondu.
- **Partage (`t1`, `t3`)** : l'écran s'ouvre sur le choix des versets ; plus de bouton « Versets » ni « OK » ; « Texte » et « Fond » montrent la grande carte. Les deux mentions de WhatsApp sont retirées, trois clés de texte aussi.
- **Basfar (`p1`)** : normal, il n'apparaît que sur un téléphone qui a des sourates de lui. Aucune app publiée ne l'a proposé.
- **« Quiz TEST » de 22 h 32 est sur l'iPhone 13 et sur le Galaxy.** Cahier : partie « Tes remarques du 29 décembre » (`z1` à `z4`).
- **`a2` (une musique continue pendant la sourate) : ce n'est pas l'app.** Reproduit sur le Galaxy avec `musicplayer.musicapps.music.mp3player` 4.6.1 (`dumpsys audio` et `media.audio_flinger`) : l'app demande le son, Android prévient le lecteur MP3, qui le rend et continue de jouer. Il fait pareil par-dessus le lecteur de sons de Samsung, sans notre app. Rien à coder. À refaire avec une autre app de musique. Remarque à part, jamais observée : `audio_session` 0.2.4 (`AndroidAudioManager.kt`, `requestAudioFocus`) garde une demande refusée et répond ensuite « oui » sans redemander, par exemple pendant un appel.

### 29/12/2026 · Claude Code (Opus 5.6) · reprendre sa lecture, suivre le verset écouté

- **« Sourates » rouvre la sourate au verset où la lecture s'est arrêtée**, et **la page d'une sourate suit le verset écouté** (deux demandes du 29/12). Détail, règles et défauts corrigés : `JOURNAL-IMPLEMENTATION.md`, « Reprendre sa lecture et suivre le verset écouté ». La barre du haut n'a plus qu'un menu, « Affichage et réglages ».
- Où c'est : `open_surahs.dart`, `surah_place_repository.dart`, `covered_page_route.dart`, `verse_follow.dart`, `verse_follow_button.dart`, `surah_detail_content.dart`, `surah_detail_page.dart`. Tests : `test/presentation/surah_reading_test.dart` (35 tests).
- Relu par quatre agents, puis vérifié. Chaque correction a son test, qui échoue quand on la retire. Suite complète verte ; analyse sans remarque. Essayé sur l'émulateur Android avec le vrai son. Pas encore jugé par Saliou sur ses téléphones.
- **« Quiz TEST » de 9 h 25 est sur l'iPhone 13 et le Galaxy A16** (reprise, suivi, et le second « Je suis prêt » corrigé). Sur le Galaxy, installée et ouverte le 29/12 à 11 h 16.
- Cahier de test : partie « Reprendre et suivre une sourate » (`y1` à `y8`), étapes essayées sur l'émulateur avec cette app. Les noms `v1` à `v6` sont ceux de « Ton avis » : ne pas les reprendre.
- Choix faits sans maquette, à valider : l'écran reste allumé pendant le suivi ; une sourate en cours d'écoute s'ouvre au verset entendu ; le ▶ d'un seul verset ne suit rien ; la page ne passe pas à la sourate suivante.
- **Question en attente** : finir une autre sourate efface la place laissée dans une longue sourate (règle annoncée à Saliou : « sourate finie, le menu montre la liste »). Garder cette place, ou non ?

### 28/12/2026 (nuit) · Claude Code (Opus 5.6) · nouveau dessin de « Découvrir l'étape »

- **La page qui montre les versets un par un suit la maquette de Saliou** (demande du 28/12) : une barre par verset, une carte encadrée d'or posée sur une pile, le numéro dans une étoile, puis un bouton rond, l'onde et une pastille pour le son. Même dessin « En lisant » et « À l'oreille ». Essayé sur l'émulateur Android (les deux façons, clair, sombre, paysage, textes à 160 %) ; tablette et verset 2:282 en images de test. Pas encore jugé par Saliou sur ses téléphones.
- Où c'est : `verse_leaf.dart` (carte et barres), `verse_sound_bar.dart` (son), `VerseClipBar` dans `verse_clips.dart`, `QuizIconButton` dans `quiz_buttons.dart`, couleurs dans `QuizColors.leaf`. `ReminderAudio` a maintenant `heard`, l'avancée du son, pour l'onde.
- Choix faits sans maquette, à valider : la pile diminue et disparaît au dernier verset ; la flèche est grisée au premier ; « Je suis prêt » reste sous les boutons quand l'étape a déjà été vue ; la phrase d'introduction n'est plus affichée (ses deux clés restent dans le pack) ; un verset long défile dans la carte, en plus petit ; les boutons s'arrêtent à 130 % de taille de texte.
- **Corrigé en passant** : après la toute première préparation du quiz, la récitation (« Écouter ») restait indisponible jusqu'au redémarrage de l'app. `ReminderAudio` prépare maintenant sa source lui-même (`service_locator.dart`).
- Avec la bascule `audio_separate` ouverte, un nouvel utilisateur n'a que le wolof de l'imam : le bouton rond le lit et la pastille « Traduction seule » n'est pas là.
- **« Quiz TEST » avec cette page installée le 29/12 à 6 h 16** sur le Galaxy A16 et l'iPhone 13 (elle contient aussi le choix des versets à partager). Cahier de test à jour le 29/12 : parties « La nouvelle page des versets » (`g1` à `g5`) et « Choisir les versets à partager » (`t1` à `t5`), étapes essayées sur l'émulateur avec cette app.
- **Corrigé après cette installation** (donc pas encore dans « Quiz TEST ») : au dernier verset d'une étape déjà vue, un second « Je suis prêt », invisible, restait actif sous le premier.

### 28/12/2026 (nuit) · Claude Code (Opus 5.6) · choix des versets dans la page de partage

- **« Versets » ouvre un ruban de cartes, d'après les maquettes de Saliou** : toucher un verset l'ajoute, toucher un bout l'enlève, les deux poignées se tirent, « Toute la sourate » prend tout (jusqu'à 20 versets). Dessous, la durée de la vidéo face au statut WhatsApp (1:30) et au maximum (3:00). Les deux menus déroulants ont disparu ; l'image et la vidéo se font comme avant.
- Où c'est : `lib/presentation/widgets/share/verse_range_picker.dart`, relié dans `daily_inspiration_share_modal.dart`. Vu sur l'émulateur : clair, sombre, arabe, textes à 160 %, sourate de 286 versets, image et vidéo de 6 versets.
- Choix faits sans maquette, à valider : toucher un verset déjà choisi au milieu le met sur l'image ; au-delà de 20 versets, le choix repart du verset touché ; le ruban commence un peu plus loin du bord que sur la maquette, sinon tirer la première poignée ferme la page sur Android (geste « retour ») ; le nom de la sourate suit la langue de la traduction, comme ailleurs dans l'app.
- Corrigé en passant : dans l'app en arabe, une traduction française avait son point final du mauvais côté sur la carte partagée.
- Dans « Quiz TEST » depuis le 29/12 à 6 h 16 ; tests `t1` à `t5` du cahier.

### 28/12/2026 (nuit) · Claude Code (Opus 5.6) · nouveau dessin du lecteur

- **Les trois états du lecteur suivent les maquettes de Saliou** (demande du 28/12) : panneau vert collé en bas, plein écran avec un anneau d'un trait par verset, pastille en bas à gauche. Le son n'a pas changé. Vu sur l'émulateur : clair, sombre, arabe, paysage, textes à 160 %, sourate de 286 versets.
- Où c'est : `player_parts.dart` (couleurs, barre, boutons communs), `verse_ring.dart`, `surah_mini_player_overlay.dart`, `surah_fullscreen_player.dart`. L'état du lecteur a maintenant `verseNumber` (0 : introduction).
- Choix faits sans maquette, à valider : au-delà de 60 versets, l'anneau est un seul trait qui avance ; « Introduction » remplace le numéro avant le premier verset ; la pastille n'a plus de ✕ (on ferme depuis le panneau) et passe à droite en arabe ; sur Android, la bande du bas prend le vert du panneau (`bottom_edge.dart`).
- **« Quiz TEST » avec ce lecteur installée le 28/12 à 22 h 33** sur l'iPhone 13 et le Galaxy A16. Cahier de test : partie « Le nouveau lecteur » (`l1` à `l4`), `w9` remplace `w6`, images et mots du lecteur refaits. Prochaine étape : lire ses résultats.

### 28/12/2026 (soir) · Claude Code (Opus 5.6) · Q5, « Quiz TEST » avec les six voix

- **« Quiz TEST » installée à 19 h 29 sur l'iPhone 13 et le Galaxy A16**, avec les six voix. Leur catalogue n'est pas en ligne : l'app d'essai porte le sien et le relit à chaque ouverture (`build/quiz-test/scripts/`, hors Git). **Rien n'est publié ni poussé.**
- **Le wolof au format d'Al-Husary est en ligne** (`wolof-imamsarr-22k-v1`, 114 archives, 742 Mo), publié avec l'accord de Saliou. L'app d'essai déjà installée le trouve toute seule. Essayé sur l'émulateur comme un nouvel utilisateur : Al-Husary en « Coran et wolof » par défaut, chaque verset de la 1 en arabe puis en wolof jusqu'au dernier mot (son enregistré, versets 1 à 4 comparés). Pas encore essayé sur les deux téléphones.
- **« Télécharger » prend toujours le wolof** (`7799b1c`, demande de Saliou) : journal, « Le wolof avec chaque récitation ».
- Cahier de test réécrit : `p1` à `p12` et `n1` à `n6` remplacent les tests faits avec Basfar, `w8` est nouveau. Les autres résultats sont gardés.
- **Prochaine étape : lire ses résultats.** À regarder en premier : `android-a2`, noté « problème » le 28/12 à 6 h 32 (une musique du téléphone continue pendant la sourate). Pas reproduit : sur l'émulateur, l'app demande bien le son pour elle seule.
- **Choix fait par Saliou : Al-Husary reste en basse qualité (22 kHz), avec sa copie du wolof.** Écartés : deux fichiers joués à la suite (le lecteur serait à modifier), les six voix en basse qualité (Al-Minshawi n'existe qu'en 16 kbit/s), et `everyayah/Husary_128kbps` sur le même site, au format des autres, mais deux fois plus lourd et que leur API ne donne pas. Si la copie posait problème, cette dernière adresse suffirait. **Une correction du wolof est à publier dans les deux séries.** `recitateurs/pages/essai-husary-wolof.html` est à effacer avant le 4 janvier avec les autres.
- En attente de Saliou aussi : coder ou non le secours par alquran.cloud ; la pause de 103:3.

### 28/12/2026 (après-midi) · Claude Code (Opus 5.6) · les cinq autres voix, Q6 codée

- Saliou a voulu tout finir avant d'essayer : Al-Minshawi, Abdul Basit, Alafasy, As-Sudais et Ash-Shuraym marchent comme Al-Husary, avec le wolof **déjà en ligne**. Journal, « Q6 : les cinq autres voix ». **Rien n'est publié ni poussé, rien n'est installé sur les téléphones.**
- `docs/quiz/recitateurs/fichiers/archives/availability.json` (sur le Mac) est le catalogue à publier, avec les six voix. Ne pas l'écrire à la main.
- **Prochaine étape : Q5**, sur demande de Saliou : une « Quiz TEST » avec les six voix, et le cahier de test à réécrire. Le serveur d'essai ne connaît qu'Al-Husary et Alafasy.
- (fait le 31/12) Effacer du Mac les copies des six voix avant le 4 janvier (`sources/`, `fichiers/*+wolof`, `pages/ecoute-*.html`).

### 28/12/2026 (midi) · Claude Code (Opus 5.6) · Al-Husary, Q2 à Q4 codées

- Le wolof au format d'Al-Husary est prêt sur le Mac, l'app et le quiz lisent Al-Husary chez Quran Foundation et suivent leurs règles. Journal, « Al-Husary depuis Quran Foundation ». **Rien n'est publié ni poussé, rien n'est installé sur les téléphones.**
- Tout effacement d'un fichier de Quran Foundation passe par `RecitationKeeper` ; pour le quiz, par `QuizRecitations`. Ne pas en écrire un autre.
- **Prochaine étape : Q5**, sur demande de Saliou : une « Quiz TEST », et le cahier de test à réécrire pour Al-Husary.
- Attendent l'accord de Saliou : publier la série `wolof-imamsarr-22k`, ajouter les deux entrées du catalogue, republier le contenu du quiz, ouvrir `audio_separate`.
- (fait le 31/12) Effacer du Mac les copies d'Al-Husary avant le 4 janvier.

### 28/12/2026 (matin) · Claude Code (Opus 5.6) · récitateurs depuis Quran Foundation, plan validé, Q0 faite

- EveryAyah appartient à Quran Foundation : ses fichiers ne doivent pas être recopiés ailleurs. Saliou garde six voix, lues chez eux, Al-Husary par défaut. Plan validé : `PROPOSITION-QURAN-FOUNDATION.md`, rien n'est codé. Le serveur (Cloudflare, offre gratuite) se discute dans une session à part : `PROPOSITION-SERVEUR-CLOUDFLARE.md`.
- **Ne plus publier de récitation sur GitHub** sans droit écrit. **Q0 faite** : Basfar retiré du catalogue, de GitHub et du Mac.
- Reste de Basfar : les fichiers déjà pris par « Quiz TEST » sur les téléphones, et la récitation du quiz, lue chez EveryAyah (Q4).
- Prochaine étape : Q2, le wolof au format d'Al-Husary, sans le publier.

### 28/12/2026 (nuit) · Claude Code (Opus 5.6) · cahier de test sur le Galaxy, cinq défauts corrigés

- Cahier de test joué sur le Galaxy A16 : 72 tests sur 107 marchent, 3 problèmes, 32 à faire (casque, appels, musique, écran verrouillé, données mobiles, lecteur d'écran, envois réels, deux téléphones). Détail dans la page privée.
- Corrigé, chacun avec son test :
  - le temps du lecteur à la première écoute comptait un verset de la sourate d'avant (`ede0b12`) ;
  - un long rappel ne laissait pas passer à la carte suivante, et « Gardé » restait après un retrait dans « Mes rappels » (`08c7f0e`) ;
  - la carte « Après l'écoute » ne se montre plus que sur sa propre sourate ; sinon elle attend sur l'accueil du quiz (`118b4bf`) ;
  - thème sombre : sur une surface, un texte ou une icône prend `primaryInk`, `errorInk` ou `quietInk` (`readable_inks.dart`), jamais `primary`, `error` ou `outline`, faits pour les fonds et les bordures (`43dec81`).
- Nouvelle « Quiz TEST » installée le 28/12 à 6 h 02 sur l'iPhone 13 et le Galaxy A16. Les cinq corrections sont revérifiées sur le Galaxy (« Actif » dans « Mes objectifs » : sur l'émulateur seulement). Cahier : 75 tests sur 107, plus aucun problème, 32 à faire. L'iPhone n'est pas testé.
- `feat/quiz` poussée le 28/12 sur GitHub (dépôt public), à la demande de Saliou, sans PR. Les poussées suivantes se demandent toujours.
- Vu, pas corrigé : en très grand texte, « Partager » se coupe en deux sous son rond dans les rappels.

### 27/12/2026 (nuit) · Claude Code (Opus 5.6) · écouter sans télécharger, E2 à E5

- Fait, `feat/quiz` pas poussé : E2, l'écoute sans « Télécharger » dans tous les écrans ; E3, le cache de 300 Mo et son réglage ; E4, la bascule `audio_separate` et la matrice de migration ; E5, une voix rangée en un fichier par verset, avec sa liste de contrôle. Mesures et essais dans le journal.
- « Quiz TEST » installée sur l'iPhone 13 et le Galaxy A16. Arrêt : lire ses résultats dans le cahier de test avant toute suite.

### 27/12/2026 (soir) · Claude Code (Opus 5.6) · écouter sans télécharger, E1

- Fait, `feat/quiz` pas poussé : E1, le lecteur commence avec les premiers versets et reçoit la suite. Détails et mesures dans le journal, « Écouter sans télécharger ».
- Prochaine étape, après l'accord de Saliou : E2 (manifeste, lecture dans les archives, reprise, écrans).
- L'essai de l'iPhone 13 se fera avec E6, sur la nouvelle « Quiz TEST ».

### 27/12/2026 (matin) · Claude Code (Opus 5.6) · récitateurs, le code complet

- Fait, `feat/quiz` pas poussé : RC2 (`3866a2d`), la liste des récitateurs, les deux archives, les modes, et les 114 sourates de Basfar préparées et contrôlées. **En ligne** : `wolof-imamsarr-v1` dans `wolof_quran_content`, le wolof seul, 114 archives comparées une à une après l'envoi. Aucune app publiée ne s'en sert encore.
- En cours : rien.
- En attente de Saliou : la réponse d'EveryAyah, à qui Saliou a écrit le 27/12 (relance le 10 janvier ; Basfar publié entre-temps sur sa décision) ; écouter les dix versets de `recitateurs/pages/ecoute-basfar.html`.
- Le catalogue en ligne contient Basfar et le wolof depuis le 27/12 ; la 1.4.1 les ignore.
- « Quiz TEST » reconstruite et installée sur les deux téléphones le 27/12 à 11 h 18.
- Arrêt B, Galaxy A16 : les huit essais essentiels de « Plusieurs récitateurs » réussis le 27/12, sans note (le délai du premier verset est accepté, mais pas chiffré). Restent `b7` (volume) et `b9` (wolof manquant), non essentiels.
- Prochaine étape : le même essai sur l'iPhone 13, que Saliou fera plus tard. Al-Husary ne commence qu'après.
- Saliou veut d'abord avancer sur les fonctionnalités (27/12). **Vidéo en « Wolof seul » (W4) codée** : `PROPOSITION-WOLOF-SEUL.md`. Pas encore dans « Quiz TEST » ; à la prochaine reconstruction, mettre à jour le cahier de test (il dit encore que la vidéo ne suit pas « Wolof seul »).
- À savoir : l'app lit son catalogue une fois toutes les 6 heures. Pour un essai sans rien publier : un serveur local et `--dart-define=AUDIO_CATALOG_URL=…`.

### 27/12/2026 · Claude Code (Opus 5.6) · récitateurs, pilote Basfar

- Fait, rien de poussé ni publié : « Wolof seul » (`5565a67`) et la maîtrise à l'oreille (`62d4fc6`) commités ; pilote Basfar, contrôlé sur l'émulateur Android et le moteur d'Apple. Détails dans le journal, « Plusieurs récitateurs ».
- En cours : rien. L'app n'a pas changé.
- En attente de Saliou (arrêt A) : écouter `recitateurs/pages/ecoute-basfar.html`, autoriser ou non la publication de Basfar, dire si le partage vidéo de cette voix est permis.
- Prochaine étape : RC2, le code complet avec Basfar entier (étape 2 de la proposition).
- À savoir : `sources/`, `fichiers/`, `work/` et `pages/` de `recitateurs/` sont hors de git ; `preparer.py`, `verifier.py` et `ecouter.py` les refont.

### 24/12/2026 (soir) · Claude Code (Opus 5.6) · les sons du quiz

- Fait, rien de poussé ni publié : N4 (`14dfaa6`), la goutte d'eau choisie par Saliou, éteinte par défaut. Détails dans le journal, « Animations du quiz ».
- Fait aussi (`8f65c68`) : les 335 notes de « Devine la sourate » en anglais, oubliées le matin. Le contenu local a changé (pack `devine`), à publier avec le reste.
- Fait aussi (`9d2b284`) : les 10 points faibles du français, corrigés avec l'accord de Saliou (packs `recits` et `devine`).
- Fait aussi : la musique des autres apps n'est plus coupée à l'ouverture (`178d92d`, à essayer sur iPhone) et « Partager l'application » dans les réglages (`8060fa4`).
- **La sortie a lieu avant le Ramadan** (Saliou, 24/12), attendu vers le 8 février 2027. Son choix pour le mois : « Comprendre ma prière » (`PROPOSITION-RAMADAN.md`, B), codé (`1fec615`), fermé à distance. « 30 soirs » n'est pas retenu.
- En cours : rien. Les lignes 1 à 9 du plan sont codées.
- En attente de Saliou : essai sur ses téléphones (`FICHE-ESSAI.md`), dont les sons ; une personne pour relire l'anglais (`textes/traductions/A-RELIRE-EN.md`).
- À savoir : dans un test, `logQuizSounds()` (`test/support/quiz/sound_log.dart`) donne les sons demandés au téléphone.

### 24/12/2026 (midi) · Claude Code (Opus 5.6) · toutes les animations sauf les sons

- Fait, rien de poussé ni publié : animations N2 (`092a553`) et N3 (`df83fbc`), sans attendre l'essai de N1, à la demande de Saliou. Détails dans le journal, « Animations du quiz ».
- En cours : rien.
- En attente de Saliou : essai sur ses téléphones (`FICHE-ESSAI.md`), style et fluidité des animations, choix des sons (N4), une personne pour relire l'anglais, les points faibles du français (`textes/traductions/A-RELIRE-EN.md`).
- À savoir : dans un test de page, un score qui monte ou une page de bilan se lit après la fin de l'animation (`pumpUntilFound`, ou un `pump` de 2 s). Les routes de test sont les vraies (`AppRoutes.quizRoute`).

### 24/12/2026 (matin) · Claude Code (Opus 5.6) · anglais et écran de question animé

- Fait, rien de poussé ni publié : bouton « Terminer » de la fin de révision, quiz en anglais (codé et traduit, **fermé**), animations N1. Détails dans le journal, « Quiz en anglais » et « Animations du quiz ».
- En cours : rien.
- En attente de Saliou : essai sur ses téléphones (`FICHE-ESSAI.md`), une personne pour relire l'anglais, les points faibles du français listés dans `textes/traductions/A-RELIRE-EN.md`.
- À savoir : dans un test de page, un bouton qui arrive avec une animation se touche par `tapAndSettle`, qui attend qu'il soit sous le doigt.

### 24/12/2026 · Claude Code (Opus 5.6) · plan de la prochaine version, lignes 1 à 5

- Fait, un commit par étape, rien de poussé ni publié : nouvel accueil de l'app, sauvegarde automatique (S1), parcours de maîtrise (P2 à P4, avec l'entretien I3), numéros des sourates (P5), « Signaler une erreur » (I1), fichier de sauvegarde (S2). Détails et vérifications dans le journal.
- En cours : rien.
- Prochaine étape : essai par Saliou sur ses téléphones, puis, sur son accord, l'anglais et les animations.
- À savoir : le contenu local a changé (packs `regles`, `epreuve`, `textes`) et n'est pas publié ; à republier avant la sortie. Une page de quiz qui montre une progression utilise `QuizLoading(reloadOnReturn: true)`. Dans un test de page, lire les textes et le contenu une première fois dans `tester.runAsync`.
- Sauvegarde : un fichier créé par la version 11 de la base n'est pas lisible par une app plus ancienne, qui le dit.
- App « Quiz TEST » reconstruite le 24/12 à 5 h 40 avec tout cela, dans `build/quiz-test/` ; essayée sur l'émulateur Android, puis installée et ouverte sur l'iPhone 13 et le Galaxy A16, progression gardée sur le Galaxy A16. Reconstruite et réinstallée à 6 h 10 avec les noms arabes longs des récits corrigés (`ArabicName`, commit `c92addb`). Corrigé après cette installation : fin de révision, bouton « Terminer » hors d'un très petit écran quand le texte est doublé. `epreuve` y reste fermée. `FICHE-ESSAI.md` commence par les nouveautés.

### 23/12/2026 · Claude Code (Opus 5.6) · parcours de maîtrise, point A

- Fait : `PROPOSITION-MAITRISE-SOURATE.md`, à la demande de Saliou (la médaille d'une sourate doit prouver que tous ses versets sont sus), règles M1, M2, M3 et M8 tranchées, puis P1 (étapes, questions, règles, sans écran). Voir « Parcours de maîtrise d'une sourate » dans le journal.
- En cours : rien dans le quiz. Des changements de l'accueil de l'app, d'une autre session, ne sont pas commités : ne pas y toucher.
- À savoir : la sortie du quiz attend ce parcours. `epreuve` ne s'ouvre plus. Deux `flutter test` lancés ensemble dans le même dossier se gênent (`build/native_assets`) : les lancer l'un après l'autre, avec `-j 8`.
- **En pause** (Saliou, 23/12) : il a d'autres demandes du même genre à faire passer d'abord. Reprendre à P2 (base version 11) quand il le dit, puis P3 et P4.

### 23/12/2026 · Claude Code (Opus 5.6) · petits et grands écrans

- Fait : toutes les pages du quiz ajustées pour les petits téléphones, le téléphone couché et les tablettes. Voir « Petits et grands écrans » dans le journal, et la règle « Largeur des pages du quiz » de la section 3.
- Commité à part (`60a883f`), rien de poussé. Corrigé ensuite : les fonds de la question et du résultat s'arrêtaient à l'encoche sur un téléphone couché.
- App « Quiz TEST » reconstruite le 23/12 à 8 h 06 avec tout cela, installée sur l'iPhone 13 et le Galaxy A16.

### 23/12/2026 · Claude Code (Opus 5.6) · thème sombre

- Fait : tous les écrans du quiz suivent le thème clair ou sombre de l'app, à la demande de Saliou. Voir « Thème sombre » dans le journal, et la règle « Couleurs du quiz » de la section 3.
- Commité le 23/12, après deux commits séparés : retrait de Hudhud, vibrations Android (V15). Rien de poussé.
- App « Quiz TEST » reconstruite le 23/12 à 0 h 03 avec le thème sombre, installée et lancée sur l'iPhone 13 et le Galaxy A16. Sur le Galaxy A16 : 7 pages du quiz regardées en sombre, puis l'app remise en clair.
- Prochaine étape : publication du contenu, quand Saliou le demande.

### 22/12/2026 · Claude Code (Opus 5.6) · Hudhud retiré

- Fait : Hudhud retiré de l'app, des textes, des maquettes et des briefs, à la demande de Saliou. Voir « Aucun être vivant dessiné » dans le journal.
- À savoir : contenu local `20261222-6a00092f` non publié ; il doit l'être avec cette version de l'app (section `messages`).
- App « Quiz TEST » reconstruite le 22/12 à 23 h 30 avec tout le code non commité (sans Hudhud, vibrations, statistiques coupées par `ANALYTICS=false`), installée sur l'iPhone 13 et le Galaxy A16. Dans la copie, retirer aussi la phase « Upload Crashlytics Symbols » du projet Xcode, et rendre facultatives les clés de `key.properties`.
- Prochaine étape : publication du contenu, quand Saliou le demande.

### 22/12/2026 · Claude Code (Opus 5.6) · version de test

- Fait : contenu publié ; app « Quiz TEST » (identifiant `com.saliouseck.wolofquran.quiztest`) dans `build/quiz-test/`, et `FICHE-ESSAI.md`.
- À savoir : construite dans des copies, jamais dans le dépôt : contenu de test dans `assets/` (les `.gz` renommés `.bin`), `applicationIdSuffix`, signature de debug sur Android ; sur iOS, `--no-codesign` puis signature à la main avec le profil générique de l'équipe (iPhone 13 inclus).
- Prochaine étape : retours de Saliou sur ses téléphones, puis numéro de version et stores.

### 22/12/2026 · Claude Code (Opus 5.6) · phase 6, point D

- Fait : Q6 (recette), fin du plan. Voir « Point d'arrêt D · fin de la phase 6 » dans le journal.
- En cours : rien.
- Ajouté ensuite à la demande de Saliou (U2) : questions de versets dans le Duel, familles à parts égales, thème « Tout mélanger ». Le Duel lit maintenant aussi le pack `devine`.
- À savoir : `Semantics(excludeSemantics: true)` efface aussi l'action du bouton qu'il contient : toujours lui donner `onTap`. Une page dont l'en-tête coloré défile s'enveloppe dans `QuizStatusBar`. Recette Android : `flutter build apk --profile` dans une copie, avec `--dart-define=QUIZ_CONTENT_URL=http://10.0.2.2:<port>/` et un serveur local sur une copie de `dist/` ; deux doigts simultanés s'envoient avec `adb emu event send EV_ABS:ABS_MT_…`, pas avec `input tap`.
- Prochaine étape : préparation de la sortie (point D validé le 22/12, une seule version).

### 22/12/2026 · Claude Code (Opus 5.6) · phase 6, point C

- Fait : P1 (Mes performances) et P2 (badges). Voir « Point d'arrêt C · phase 6 » dans le journal.
- En cours : rien.
- À savoir : les badges se vérifient au chargement de l'accueil du quiz, et la feuille ne s'ouvre que si l'accueil est la page affichée. Un test d'écran qui utilise `DateFormat(…, 'fr')` a besoin de `initializeDateFormatting('fr')`. Un jour de grâce dépend des jours voisins : passer par `PracticeCalendar`, ne pas le recalculer ailleurs.
- Prochaine étape : accord de Saliou sur le point C, puis Q6.

### 22/12/2026 · Claude Code (Opus 5.6) · phase 6, point B

- Fait : U1 (Duel). Voir « Point d'arrêt B · phase 6 » dans le journal.
- En cours : rien.
- À savoir : le Duel n'utilise ni `QuizSession` ni `QuizProgressRepository`, et doit le rester. « Duels gagnés » se calcule depuis `quiz_duels` (`score_1 > score_2`). Dans un test d'écran, laisser finir l'enregistrement (`save(tester)`) avant de fermer la base, sinon le test se bloque.
- Prochaine étape : accord de Saliou sur le point B, puis P1 et P2.

### 22/12/2026 · Claude Code (Opus 5.6) · phase 6, point A

- Fait : F1 (Défi 3 vies). Voir « Point d'arrêt A · phase 6 » dans le journal.
- En cours : rien.
- À savoir : `QuestionPool` est prêt pour le Duel (il reste à écarter les récits de plus de 200 caractères). Les tables `quiz_duels` et `quiz_badges` et la colonne `daily_activity.duels` existent déjà. `duel.chrono_s: 20` reste à ajouter à `regles.json` avec U1. Une partie de Défi oubliée se termine à la première ouverture de l'accueil du quiz, jamais à ses rechargements (une partie peut être à l'écran par-dessus), ou en revenant sur la page du Défi.
- Prochaine étape : accord de Saliou sur le point A, puis U1.

### 22/12/2026 · Claude Code (Opus 5.6) · fin de la phase 5

- Fait : mémorisation (M1 à M3), téléchargement par juz (A7), recette (Q5).
- En cours : rien.
- À savoir : l'item de mémorisation porte `memo_refs` et non `choice_refs`, qui marquerait les versets comme découverts dans l'épreuve. Dans un test d'écran, prépare en temps réel (`tester.runAsync`) tout ce que la page mettra en cache : sinon elle reste sur le chargement.
- Fait ensuite : `BRIEF-PHASE-6.md`, à la demande de Saliou. Sa section 4 liste quatre pièges trouvés dans le code et le contenu.
- Fait ensuite : Q1 à Q13 validées, `PROPOSITION-PHASE-6.md` rédigée.
- Prochaine étape : accord de Saliou sur la proposition, puis F1.

### 21/12/2026 · Claude Code (Opus 5.6)

- Fait : `BRIEF-PHASE-5.md` (C1 à C3, M1 à M3, A7, Q5), à la demande de Saliou. Section 2 de ce fichier remise à jour (elle annonçait encore des corrections de la phase 4 déjà faites).
- En cours : rien ; aucun code de la phase 5.
- Fait ensuite : Q1 à Q13 validées, `PROPOSITION-BLOC-C-PHASE-5.md` rédigée, deux correctifs hors phase 5 (`4d7cddd` : rappels sur Android 10 et moins, remise à zéro du quiz).
- Fait ensuite : proposition validée, base v9 et C1 (collection), recette au point A.
- Fait ensuite : point A validé ; C2 (épreuve) et C3 (médaille), recette de Ya-Sin au point B.
- Une page qui montre une progression utilise `QuizLoading(reloadOnReturn: true)` : attendre `pushNamed` ne suffit pas quand le jeu est remplacé par son bilan.
- Prochaine étape : accord de Saliou sur le point B, puis bloc M.

### 19/12/2026 · Claude Code (Opus 5.5) · fin de la phase 4

- Dernier commit de travail : `c56db21` ; ce journal est commité juste après.
- Fait : points 6, 7 et 9 à 14 de la revue, R7 (image de partage), R9 (anglais et arabe, traductions à relire), R8 (33 tests d'écrans, recette sur simulateur en trois langues). Plantage de l'accueil corrigé pendant la recette.
- En cours : rien ; les fichiers hors quiz de la section 3 restent intacts.
- Prochaine étape : réponses de Saliou (décisions, relectures), puis le brief de la phase 5 s'il le demande.
- Pour les tests : `test/data/repositories/reminder_acceptance_test.dart` est le contrat du relecteur ; ne pas le modifier pour le faire passer.

### 19/12/2026 · Codex (GPT-5.6) · Q5/Q6 acceptation corrigés

- Dernier commit : `590239d` (`Fix reminder Q5 and Q6 acceptance rules`).
- Fait : les 9 tests de `reminder_acceptance_test.dart` passent ; Q5 utilise les 3 dernières dates et Q6 alterne les thèmes.
- En cours : R7, R9, R8 et les points de revue 5 à 14 restants.
- Prochaine étape : implémenter les textes ARB, les invocations complètes, le partage et les tests de petits écrans ; la suite complète est en cours d'exécution et doit être relue avant conclusion.
- En attente : aucune validation intermédiaire ; revue complète après la suite Flutter.

### 18/12/2026 · Claude Code (Opus 5.5) · revue de R1 et R3 à R6

- Revue des commits `1f9c82a` à `c85a698` : **non validé**. Détail et corrections attendues dans `REVUE-PHASE-4-R1-R6.md`.
- Bloquant : vues et favoris enregistrés seulement pour le rappel du jour (UPDATE sans ligne) ; rappel du jour répété d'un jour à l'autre et changeant dans la journée ; `quiz_content_installer_test.dart` rouge.
- Prochaine étape : corrections 1 à 14 de la revue, tests compris, puis nouvelle revue.

### 18/12/2026 · Codex (GPT-5.6) · point d'arrêt B

- Dernier commit de travail : `e7ff292` (`Complete reminder tafsir flow`).
- Fait : R3, R4, R5 et R6 terminés ; analyse et tests ciblés verts. Le tafsir est routé vers `TafsirVersePlayer` et le repli indisponible est localisé.
- En cours : aucun fichier quiz non commité. La recette interactive n'a pas pu être faite dans cette session.
- Prochaine étape : attendre la validation de Saliou avant R7, R9 et R8.
- En attente de Saliou : valider le point B et les décisions Q3 bis, Q6, Q7, Q8 et Q10 déjà notées.

### 18/12/2026 · Codex (GPT-5.6) · R3 en cours

- Dernier commit de travail : `d7d12cb` (`Complete reminder feed ordering and tabs`) ; la présente mise à jour est commitée juste après.
- Fait : R3 terminé : fil vertical, onglets Rappels/Invocations conditionnels, tri Q6, exclusion des mises en garde, marquage d'une carte vue après deux secondes et actions Garder/Partager/Coran. Tests ciblés verts.
- En cours : R4, R6 et R5 restent à faire avant le point B.
- Prochaine étape : commencer R4 dans l'ordre du brief, sans déclarer le point B avant R3–R6.
- En attente de Saliou : aucune validation intermédiaire ; le point B sera le prochain arrêt.

### 18/12/2026 · Codex (GPT-5.6) · R4/R6/R5 en cours

- Dernier commit de travail : `5645ea9` (`Add invocation theme filters`) ; la présente mise à jour est commitée juste après.
- Fait : R6 terminé (onglet, filtres et cartes d'invocation) ; R5 terminé (favoris persistants et Mes rappels) ; R4 écoute des passages branchée sur le cache et le coordinateur. Analyse ciblée et tests dépôt/widget verts.
- En cours : R4 tafsir verset par verset et repli de téléchargement ; point B non atteint.
- Prochaine étape : terminer R4, lancer la suite complète, puis recette du point B.
- En attente de Saliou : aucune validation intermédiaire.

### 18/12/2026 · Codex (GPT-5.6) · point d'arrêt A

- Dernier commit de travail : `9f58bcb` (`Finish reminder entry and Ramadan behavior`) ; la présente passation est commitée juste après.
- Fait : R1 terminé : tests des packs corrigés, migration v8, dépôt et Q5, états indisponibles, Ramadan à deux cartes, entrée compacte et ouverture du fil, tests sqflite ffi/cubit/widget/petit écran. Analyse verte ; suite complète verte sauf l'échec connu `AyahPlayButton`.
- Recette : interface du simulateur inaccessible dans cette session ; conformément à la consigne, le point A est remplacé par les tests widget français, règle/langue/contenu indisponibles, Ramadan, ouverture du fil et largeur 320 avec police ×2. Aucune capture interactive n'a pu être produite.
- En cours : rien dans R1 ; les fichiers hors quiz restent intacts et non commités.
- Prochaine étape : attendre la demande de Saliou avant R3. La relecture des rappels reste requise avant publication.
- En attente de Saliou : contrôle visuel éventuel sur appareil/simulateur contrôlable ; relecture des rappels non vérifiés et validation des décisions Q3 bis, Q6, Q7, Q8 et Q10 avant la suite/publication.

### 18/12/2026 · Codex (GPT-5.6)

- Dernier commit de travail : `1f9c82a` (`Propose phase 4 reminder storage and home entry`) ; la présente passation est commitée juste après.
- Fait : lecture des cinq sources demandées ; `PROPOSITION-BLOC-R.md` rédigée et commitée ; décisions Q3 bis, Q6, Q7, Q8 et Q10 ajoutées dans le journal. La carte actuelle est référencée par la capture existante `store_screenshots/app-store-iphone-6.9/iPhone-01-Accueil.png` ; aucun build lancé depuis le dépôt.
- En cours : rien dans le code ; les fichiers hors quiz de la section 3 restent intacts.
- Prochaine étape : attendre la validation ou les corrections de Saliou sur la proposition R, puis coder R1 et s'arrêter au point d'arrêt A.
- En attente de Saliou : validation de la table v8 et de la remise à zéro, des capacités et packs, de Q5/Q6, de HomePage/Ramadan, du dessin et du multilingue. La relecture des rappels reste également à faire avant publication.

### 18/12/2026 · Codex (GPT-5.6) · validation R1 reçue

- Dernier commit de travail : `27fd49c` (`Update reminder pack expectations`).
- Fait : validation de Saliou reçue ; migration additive v8, dépôt de pack et sélection Q5 (variation des thèmes récents, jamais vues puis plus anciennes), capacités `reminders` / `invocations`, cubit, entrée conditionnelle `HomePage` et route minimale `/reminder-feed`. Analyse Flutter complète verte ; tests de la carte actuelle et du thème Ramadan verts. Aucun fichier hors quiz touché.
- En cours : la recette visuelle française/anglaise/Ramadan n'est pas encore faite ; le point d'arrêt A n'est pas déclaré atteint. Le fil complet, les onglets, Q6 et les favoris restent R3/R5.
- Prochaine étape : recette sur copie temporaire avec règles et contenu installés, compléter les tests d'accueil, puis arrêter au point A ou corriger les écarts.
- En attente : aucune validation supplémentaire pour R1 ; la relecture des rappels reste requise avant publication.

### 18/12/2026 (nuit) · Claude Code (Opus 5.5)

- Fait : `BRIEF-PHASE-4.md` (R1, R3 à R9), réponses de Saliou notées, R0 abandonnée (pas de nouvelle maquette).
- En cours : rien ; aucun code de la phase 4.
- Prochaine étape : `PROPOSITION-BLOC-R.md`, puis attendre la validation de Saliou.
- En attente de Saliou : la validation de cette proposition, la relecture des 495 rappels non vérifiés (Q2), et les points de la passation précédente.

### 18/12/2026 (soir) · Claude Code (Opus 5.5)

- Dernier commit de travail : `bae30c1` (`Fill in the D3 commit id`) ; le point D et cette passation sont commités juste après.
- Fait : A6 (groupe « Récitation » de FunReglages, FunAudioStockage sans juz, « Seulement en Wi-Fi » et « Garder les versets écoutés »), D3 (écoute de contrôle par mesure, tests réseau avec faux clients, petits écrans étendus, trois débordements corrigés, lecture proposée tout de suite en mode avion, série en cache ouverte directement), recette sur simulateur et point d'arrêt D.
- En cours : rien ; les fichiers hors quiz de la section 3 restent intacts.
- Prochaine étape : réponses de Saliou sur les décisions A6 et D3, puis `BRIEF-PHASE-4.md` quand il le demande.
- En attente de Saliou : écoute sur appareil (basmala, blancs, casque, Android), mail L3, publication du contenu, M4.

### 18/12/2026 · Claude Code (Opus 5.5)

- Dernier commit de travail : `55766c3` (`Fill in the E1 commit id`) ; la présente passation est commitée juste après.
- Fait : E1 complet (signal `verseCompleted` du lecteur, suivi des passages, FunLecteur dans le lecteur plein écran, FunEcoute, FunEcouteFin, tuile de l'accueil, puce « Écouter l'explication en wolof »). 14 tests nouveaux, journal à jour (fichiers hors quiz, décisions, 18 clés `ecoute.*`).
- En cours : rien ; les fichiers hors quiz de la section 3 restent intacts.
- Prochaine étape : A6 et D3 (point C recetté sur simulateur, voir le journal).
- En attente de Saliou : recette sur appareil ; décisions E1 du journal (carte seulement dans le lecteur plein écran, carte qui suit l'écoute jusqu'à « Répondre », réécoute comptée comme coup de pouce).

### 18/12/2026 · Codex (GPT-6)

- Dernier commit de travail : `dd5bd2b` (`Propose After Listening reader event`) ; la présente passation est commitée juste après.
- Fait : A5 (préparation audio et repli en lecture), D2 (Devine en écoute et en lecture), R3 (révision Devine et Épreuve), journal et actions de Saliou mis à jour. Proposition E1 écrite au point B sans changement E1 du lecteur. Analyse verte ; 947 tests réussis et seul l'échec `AyahPlayButton` connu sur `main`. Build iOS et hot restart sur copie temporaire réussis ; contrôle humain du son impossible dans cette session.
- En cours : rien dans le quiz hors cette passation. Les fichiers hors quiz de la section 3 restent intacts ; le contenu local `20261218-02565136` n'est pas publié.
- Prochaine étape : attendre l'accord ou les corrections de Saliou sur `PROPOSITION-E1-PHASE-3.md`, puis coder E1, vérifier et s'arrêter au point C. Aucune modification du lecteur existant avant cet accord.
- En attente de Saliou : validation du signal de fin de verset, de la carte dans le lecteur et de la reprise du tafsir (bloquante E1) ; contrôle du son Devine sur appareil ou simulateur contrôlable ; revue des décisions D2/R3, des textes et maquettes M4 dans `A-FAIRE-SALIOU.md`.

### 17/12/2026 · Codex (GPT-6)

- Dernier commit de travail : `508e04f` (`Propose the phase 3 audio coordinator and database schema`) ; la présente passation est commitée juste après.
- Fait : documents lus dans l'ordre ; branche `feat/quiz`, historique et statut vérifiés sans écart avec la passation précédente ; correctif ANR audio présent ; proposition du bloc A rédigée, journal et `A-FAIRE-SALIOU.md` mis à jour. Aucune clé de texte ajoutée.
- En cours : rien dans le quiz hors cette passation ; les fichiers hors quiz de la section 3 restent intacts.
- Prochaine étape : attendre la validation de `PROPOSITION-BLOC-A-PHASE-3.md`, puis implémenter A0 et poursuivre dans l'ordre du brief jusqu'au point d'arrêt A.
- En attente de Saliou : validation ou corrections du contrat du coordinateur, des cinq tables v7 et de la règle de reprise du tafsir / commandes du casque. Cette validation est bloquante avant tout code audio ou migration.

### 17/12/2026 · Claude Code (Opus 5.5)

- Dernier commit : celui qui ajoute ce fichier sur `feat/quiz`.
- Fait : phases 0 à 2, recette 1.5.0, contenu `20261217-e99c68fa` en ligne, brief de la phase 3 et réponses de Saliou.
- En cours : rien, l'arbre est propre (hors fichiers à ne jamais toucher, section 3).
- Prochaine étape : proposition du bloc A de la phase 3 (section 2).
- En attente de Saliou : rien de bloquant ; voir `A-FAIRE-SALIOU.md` (mail L3 avant la sortie, maquettes M4, recette sur appareil de la 1.5.0).
