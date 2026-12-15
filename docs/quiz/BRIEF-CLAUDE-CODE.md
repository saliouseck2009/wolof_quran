# Brief Claude Code : quiz de Coran Wolof, phase 0 et prototype

Rédigé le 15/12/2026 pour démarrer l'implémentation. Ce document se suffit à lui-même : tout ce qu'il faut pour les phases 0 et 1 est ici ou dans les fichiers qu'il cite. Les phases suivantes sont décrites dans `docs/quiz/plan/plan-implementation.md` ; elles seront détaillées dans un nouveau brief après le prototype.

## 0. Comment travailler avec ce brief

1. Lis ce brief en entier, puis `docs/quiz/JOURNAL-IMPLEMENTATION.md`.
2. Travaille **une tâche à la fois**, dans l'ordre des sections 7 et 8. Pour chaque tâche : lire les fichiers cités, coder, écrire les tests, `fvm flutter analyze` sans nouvel avertissement, `fvm flutter test` vert, mettre à jour le journal, puis un commit.
3. Arrête-toi et fais un résumé à Saliou aux **points d'arrêt** (section 10). Ne passe pas au bloc suivant sans son accord.
4. Quand une règle manque ou se contredit : prends l'option la plus simple compatible avec ce brief, écris-la dans le journal (« Décisions à valider ») et continue. Exception : tout ce qui touche au schéma de la base ou au contrat de progression (T3, T4) se demande avant de coder.

**Ordre de priorité des sources**, en cas de conflit : ce brief > `plan/plan-implementation.md` (décisions du 15/12) > `plan/dossier-implementation-detaillee.md` (comportement écran par écran, écrit fin novembre) > maquettes. Pour les textes affichés : le pack `textes` > le texte des maquettes.

## 1. Le projet en deux paragraphes

Coran Wolof (`wolof_quran`, version 1.4.1+18) est une app Flutter de lecture du Coran avec tafsir audio en wolof. On y ajoute un quiz islamique ludique : récits des prophètes, question du jour, révision espacée, puis plus tard Devine la sourate, épreuves de sourate, mémorisation, Défi, Duel. Tout le design (84 écrans) et tout le contenu (questions vérifiées, textes, règles) sont terminés. **Rien du contenu n'est embarqué dans l'app** : elle télécharge des packs JSON et les met à jour à distance.

Le but de la phase 1 est un **prototype de bout en bout sur un seul récit, Musa** (3 manches, 13 questions) : jouer une manche, la quitter et la reprendre, voir son bilan et ses étoiles, puis réviser le lendemain les questions manquées. Il construit les briques risquées (base locale, contrat de progression, moteur de question) et sert à réestimer la suite.

## 2. Fichiers de référence

| Fichier | Contenu |
| --- | --- |
| `docs/quiz/README.md` | Le contenu, les packs, la règle des identifiants, les retraits |
| `docs/quiz/plan/plan-implementation.md` | Le plan complet (phases 0 à 6), les décisions du 15/12 |
| `docs/quiz/plan/dossier-implementation-detaillee.md` | Chaque flow écran par écran (Flow 3 récits, Flow 7 révision, « Moteur de question », « Décisions sur les 20 écarts », « Recette ») |
| `docs/quiz/maquettes/INDEX.md` | Les 84 écrans par ligne du canvas ; `maquettes/*.dc.html` (source : textes, couleurs, tailles) et `maquettes/png/*.png` (capture 390 × 844) |
| `docs/quiz/dist/manifest.json` et `dist/packs/` | Le contenu construit, tel que l'app le recevra |
| `docs/quiz/tools/build_content.py` | Construit `dist/` depuis les sources ; refuse de construire en cas d'erreur |
| `docs/quiz/textes/textes-quiz.json` | Source des textes de l'interface (pack `textes`) |
| `docs/quiz/config/regles.json`, `retraits.json`, `recits.json` | Règles, retraits, ordre et nom arabe des récits |
| `docs/quiz/verification/comparaison-textes-package-quran.md` | Pourquoi l'arabe vient du package `quran` et le français des packs |

Écrans du prototype (ligne 3 et ligne 7 du canvas) : `FunRecitNew`, `FunRecit`, `FunQuestion`, `FunQVerset`, `FunBravo`, `FunOups`, `FunQuitManche`, `FunBilan`, `FunBilanFin`, `FunRev`, `FunRevQ`, `FunRevFin`, `FunRevVide`. Commence chaque écran en ouvrant son PNG puis son HTML.

## 3. Règles de travail

- **Branche** : `feat/quiz` depuis `main` (convention du repo : `feat/…`). Commits petits, un par tâche au moins, messages en anglais comme l'historique. Pas de `push` ni de PR sans que Saliou le demande.
- **Le dépôt n'est pas propre** : `README.md`, `ios/Podfile.lock` et `ios/Runner.xcodeproj/project.pbxproj` sont modifiés, `Claude outputs/`, `.claude/` et `docs/assistant-vocal-propositions.md` ne sont pas suivis. Ne les annule pas, ne les mets dans aucun commit du quiz ; demande à Saliou s'il faut les traiter à part.
- **Flutter via FVM** : `fvm flutter …` (version dans `.fvmrc`). Jamais `flutter` seul.
- **Langue** : code, noms, commentaires et commits en anglais, comme le code existant. Textes affichés en français, lus dans le pack `textes`, jamais écrits en dur dans un widget. Le quiz n'utilise pas les fichiers ARB de l'app.
- **Texte manquant** dans le pack : ajoute la clé dans `docs/quiz/textes/textes-quiz.json` (section qui convient, texte de la maquette), relance `python3 docs/quiz/tools/build_content.py`, et liste la clé dans le journal pour relecture.
- **Contenu** : ne modifie aucun fichier source de contenu (questions, manches, épreuve, rappels…) ni les maquettes. Seules exceptions : `textes-quiz.json` (clés manquantes) et un bug du script de build, à signaler.
- **Dépendances** : ajouts autorisés sans demander : `crypto` (SHA-256), `clock` (horloge simulable), `sqflite_common_ffi` et `fake_async` en `dev_dependencies`. Toute autre dépendance se demande d'abord (par exemple `flutter_svg` : voir T5).
- **Périmètre** : ne touche pas au lecteur, à l'audio, aux objectifs de lecture ni aux notifications existants pendant ce prototype. Les seules modifications hors `quiz/` permises sont listées dans les tâches (migration de `DatabaseHelper`, enregistrement dans `service_locator.dart`, route dans `AppRoutes`, entrée de développement sur l'accueil, polices).
- **Pas de contenu dans le binaire de release** : aucun pack dans les assets.
- Avant de dire qu'une tâche est finie : analyse sans nouvel avertissement, tests verts, critères d'acceptation vérifiés, journal à jour.

## 4. Ce qui existe déjà dans le code (vérifié le 15/12)

- **Architecture en couches** dans `lib/` : `core/` (config, navigation, services, reading, helpers, widgets), `data/` (datasources, models, repositories), `domain/` (entities, repositories abstraits, usecases), `presentation/` (cubits, blocs, views, widgets). Le quiz ajoute un sous-dossier `quiz/` dans chaque couche (`lib/data/datasources/quiz/`, `lib/domain/entities/quiz/`, `lib/presentation/views/quiz/`, etc.), pas un module à part.
- **État** : `flutter_bloc`, surtout des Cubits (`lib/presentation/cubits/`). Exemples à suivre : `reading_goals_cubit.dart`, `daily_inspiration_cubit.dart`.
- **Injection** : `get_it`, tout est enregistré dans `lib/service_locator.dart` (`setupDependencies`). Le motif : datasource → repository (interface dans `domain/repositories/`, impl dans `data/repositories/`) → usecases → cubit.
- **Navigation** : routes nommées en chaînes dans `lib/core/navigation/app_routes.dart` (`AppRoutes.onGenerateRoutes`, un `case` par route, `static const routeName` dans chaque page, arguments dans des classes `*_arguments.dart`).
- **Base** : `lib/data/datasources/database_helper.dart`, sqflite, fichier `quran_downloads.db`, **version 4**, migrations dans `_onUpgrade` (`if (oldVersion < N)`), tables créées aussi dans `_createTables`. Exemple de datasource : `reading_goal_local_data_source.dart`.
- **Jour local** : `lib/core/reading/local_date.dart` (`LocalDate`, comparaison en jours calendaires, `parse`/`toString` en `YYYY-MM-DD`). À utiliser pour toutes les dates du quiz.
- **Contenu distant existant** : `lib/data/datasources/remote_config_service.dart` (Gist GitHub, cache local, valeurs par défaut hors ligne). Lis-le avant P0-2 pour reprendre ses conventions.
- **Textes du Coran** : package `quran` 1.3.3 (`getVerse(surah, ayah)`, `getSurahName`, `getPageNumber`…). Police arabe de l'app : famille `Hafs` (KFGQPC). Polices embarquées : `Hafs`, `Poppins` Regular et Bold seulement.
- **Accueil** : `lib/presentation/widgets/home_actions_grid.dart` (tuiles `_MenuTile` avec `routeName`).
- **Tests** : `test/core`, `test/data`, `test/presentation`, `test/support` (faux dépôts). Pas encore de test sur une vraie base sqflite (d'où `sqflite_common_ffi`).
- **Pièges connus pour plus tard** (pas dans le prototype) : `ReadingReminderService.sync()` appelle `cancelAll()` sur toutes les notifications ; les sessions de lecture du Mushaf n'existent qu'avec un objectif actif (`_openSession` ne fait rien sans objectif). Ne pas s'appuyer dessus pour l'activité du quiz.

## 5. Le contenu : contrats de données

### Manifeste (`dist/manifest.json`)

```json
{
  "schema": 1,
  "version_contenu": "20261215-291898ac",
  "app_version_min": "1.0.0",
  "retraits": ["nuh-N09-v2", "adam-AD04-v2", "musa-MS13-v2", "luqman-L03-v2", "luqman-L10-v2"],
  "packs": [
    {"id": "recits", "version": "…", "fichier": "packs/recits-<12 hex>.json.gz",
     "sha256_json": "<64 hex>", "octets_gz": 62600, "octets_json": 280000, "requis_des_vague": 1}
  ]
}
```

- `sha256_json` est l'empreinte du **JSON décompressé**, pas du `.gz`.
- Lire toujours le fichier indiqué par le manifeste : `dist/packs/` peut contenir d'anciennes versions.
- Packs du prototype : `regles`, `textes`, `recits`. Ne charge pas `epreuve` (1,8 Mo ouvert) ni les autres.

### Pack `recits`

```text
recits:    18 entrées {id, ordre, personnage, nom_ar, manches:[id…], nb_manches, nb_questions, etoiles_max, sourates:[n…]}
manches:   33 entrées {id "m-musa-2", personnage "Musa", manche 2, titre, accroche, nb_questions, versets "20:24-36", verifie}
questions: 280 entrées {id "musa-MS05-v1", fait_id "musa-MS05", variante 1|2, personnage, manche, manche_titre, niveau, theme,
                        question{fr}, choix[{fr, correct}] (3 choix, 1 juste), explication{fr},
                        lien{surah, ayah, ayah_fin}, verset_indice{surah, ayah, raison} | null, verifie}
textes_fr: {"28:9": "Et la femme de Pharaon dit : …"}  (260 versets : liens et indices)
```

- Une manche = les questions de **variante 1** dont `personnage` et `manche` correspondent, **dans l'ordre du fichier**. La variante 2 sert à la révision.
- Musa : `m-musa-1` « L'enfance de Musa » (MS01 à MS04), `m-musa-2` « Musa face à Pharaon » (MS05 à MS09), `m-musa-3` « La sortie d'Égypte » (MS10 à MS13). Sourates du récit : 7, 20, 26, 28. 9 étoiles possibles.
- **Les choix ne sont pas mélangés dans le fichier** (la bonne réponse est souvent la première) : l'app les mélange à la création de la partie et fige l'ordre.
- `verset_indice` à `null` : pas de coup de pouce « Voir le verset » pour cette question.
- `retraits` : identifiants à ne plus jamais proposer. `musa-MS13-v2` est retiré : en révision, le fait `musa-MS13` se montre avec `musa-MS13-v1`, choix remélangés. C'est le cas de test du prototype.
- Règle des identifiants : un identifiant n'est jamais réutilisé ; la progression ne pointe que vers des identifiants (`fait_id`, `id` de question, `id` de manche).

### Pack `regles` (extrait utile au prototype)

```json
"etoiles": {"1": "au moins une erreur", "2": "au moins un coup de pouce, aucune erreur", "3": "tout trouvé seul"},
"revision": {"paliers_jours": [1, 3, 7, 21], "erreur_retour_palier": 1, "indice_meme_palier": true},
"jeux": {"recits": {"active": true, "vague": 1}, "revision": {"active": true, "vague": 1}, …}
```

Aucun seuil en dur dans le code : lire les paliers et la règle de l'indice dans ce pack (avec des valeurs par défaut identiques si le pack manque).

### Pack `textes`

Sections `hudhud`, `accueil`, `jeux`, `question`, `bilans`, `etats_vides`, `dialogues`, `notifications`, `reglages`, `partage`. Les variables s'écrivent `{prophete}`, `{n}`, `{m}`, `{total}`, `{reponse}`… Prévoir un petit formateur qui remplace les variables et signale en debug une variable manquante.

### Textes du Coran (décision P0-5, déjà prise)

- **Arabe** : `quran.getVerse(surah, ayah)` du package (même texte que la source validée, seul l'encodage diffère), affiché avec la police `Hafs`.
- **Français** : `textes_fr` du pack `recits` (édition Quran.ai de Hamidullah, celle qui a servi à vérifier les questions). **Jamais** la traduction du package `quran` : c'est une autre édition, différente sur 26 % des versets. Si une référence manque dans `textes_fr`, ne rien afficher en français et le journaliser.
- Nom de sourate : `quran.getSurahName(n)`, comme le reste de l'app (`lib/core/helpers/verse_reference.dart`). Il renvoie « Al Qasas » (espace) là où les maquettes écrivent « Al-Qasas » : garder le package pour le prototype et noter l'écart dans le journal (une liste de noms translittérés pourra être ajoutée au contenu). Référence affichée : `Al Qasas · 28:9`, ou `28:7-9` pour une plage.

## 6. Règles métier du prototype

### Issue d'une réponse

Trois issues : **seul** (bonne réponse sans coup de pouce), **avec aide** (bonne réponse après « Retirer une réponse » ou « Voir le verset »), **erreur**. Les coups de pouce utilisés sur la question en cours sont enregistrés dans la partie dès leur usage, pour qu'une reprise ne les efface pas.

### Contrat de progression (T4)

- Une **carte de révision par connaissance**, pas par question. Clé de connaissance (`knowledge_key`) : `recit:<fait_id>` pour les récits (ex. `recit:musa-MS13`). Le contrat doit accepter plus tard `epreuve:<sourate>:<verset>:<A|B>`, `devine:<sourate>:<ecoute|lecture>`, `sourate:<fait_id>` sans changer le schéma. Les variantes ne sont que des présentations d'une même connaissance.
- Paliers lus dans `regles.revision.paliers_jours` (1, 3, 7, 21). Les dates d'échéance sont des `LocalDate` (jour calendaire local), jamais des durées.

| Événement | Effet sur la carte |
| --- | --- |
| Erreur dans une manche (ou ailleurs) | Carte créée au palier 1, due le lendemain ; si la carte existe déjà, elle repart au palier 1 (jamais de doublon) |
| Bonne réponse hors révision | Aucun effet sur une carte existante |
| Révision : bonne réponse seul | Palier suivant, échéance = aujourd'hui + nouveau palier ; réussite seul au palier 21 = carte maîtrisée, elle ne revient plus |
| Révision : bonne réponse avec aide | Même palier, échéance = aujourd'hui + ce palier |
| Révision : erreur | Palier 1, due le lendemain ; la question est reposée **plus loin dans la même révision** (au moins 2 autres questions entre les deux quand c'est possible, sinon à la fin), une seule fois ; cette nouvelle tentative est enregistrée mais ne change plus la carte |

Interprétation retenue pour « erreur = nouvelle tentative quelques questions plus loin, puis palier 1 » du plan : la nouvelle tentative a lieu **en révision seulement**. En manche, la liste des questions reste fixe (les étoiles et le bilan comptent une réponse par question) et l'erreur part en révision le lendemain, comme le disent les maquettes. Note-le dans le journal comme décision à confirmer.

Acceptation (dossier, Flow 7) : une erreur du lundi est due mardi ; réussie seul mardi, elle revient vendredi ; réussie avec aide, elle revient le lendemain ; une carte maîtrisée ne revient plus.

### Variante montrée en révision

Pour une carte `recit:<fait_id>` : la variante 2 si elle existe et n'est pas retirée, étiquette « Formulée autrement » ; sinon la variante 1 avec les choix remélangés, sans l'étiquette ; si aucune variante n'est valide, la carte est ignorée et journalisée (la suppression propre viendra en V2).

### Règle d'affichage en révision (décision du 14/12)

Avant la réponse, ne jamais montrer le nom du prophète, son nom arabe, ni le titre de la manche : 31 questions de révision ont pour réponse le personnage du récit. Bandeau neutre « مراجعة » + « RÉVISION » dans FunRevQ.

**Conséquence sur FunRev (écart avec la maquette)** : la maquette liste chaque carte avec « RÉCIT DE MUSA » et le texte de la question manquée, ce qui donne la réponse de FunRevQ (exemple de la maquette : la question liste « Qui recueille le bébé Musa… », la révision demande « Quel bébé… est recueilli par les gens de Pharaon ? »). Dans FunRev, chaque ligne montre seulement le badge « مراجعة », le jeu (« Récits du Coran ») et le jour où la question a été manquée, sans texte de question ni nom. Après les réponses, FunRevFin montre tout (nom arabe, question, bonne réponse, palier). Note l'écart dans le journal pour mise à jour de la maquette (ligne 7).

### Étoiles d'une manche

Calculées sur la manche terminée : au moins une erreur → 1 étoile ; aucune erreur et au moins une aide → 2 ; tout trouvé seul → 3. Règles lues dans `regles.etoiles` et **figées dans la partie**. Rejouer une manche garde la meilleure note. Une manche est débloquée quand la précédente est terminée (quelle que soit sa note) ; la manche 1 est toujours ouverte.

### Partie sauvegardée

- Une partie (`session`) est créée au lancement d'une manche ou d'une révision. Elle **fige** : la `version_contenu`, les règles de notation (étoiles, paliers, règle de l'indice), la liste ordonnée des questions avec un **instantané** de chacune (texte, choix dans l'ordre affiché, explication, lien, indice) et l'ordre des choix. Une reprise lit l'instantané, jamais le pack : un changement de contenu ne casse pas une partie en cours.
- Une seule partie en cours par manche. « Jouer la manche N » reprend la partie en cours s'il y en a une.
- Quitter (FunQuitManche) garde tout ; on reprend à la première question sans réponse (« Tu reprendras à la question 2 sur 4 »).

### Enregistrement d'une réponse : une seule transaction, une seule fois

- Un seul point d'écriture de la progression (un use case, par exemple `RecordAnswer`). Dans **une transaction sqflite** : insérer la réponse ; avancer la position de la partie (et la série « d'affilée ») ; créer ou mettre à jour la carte de révision ; incrémenter l'activité du jour. Si c'est la dernière question d'une manche, **terminer la partie dans la même transaction** (étoiles, meilleure note, déblocage) : tuer l'app pendant le bilan ne perd rien.
- Une tentative n'est comptée qu'une fois : contrainte d'unicité `(session_id, item_index, attempt)`. Un deuxième appel identique ne change rien et renvoie l'issue déjà enregistrée. Côté interface, les réponses sont désactivées dès le premier appui.
- Fermer l'app juste après la réponse (panneau résultat affiché) : à la reprise, la question n'est pas reposée, on repart à la suivante.
- Le jour d'une réponse est le `LocalDate` de l'horloge au moment de la réponse (une partie qui passe minuit compte chaque réponse à sa date).

### Horloge

Toute lecture de l'heure passe par une horloge injectable (`package:clock` ou une petite interface dans `core/`). Les tests simulent minuit, le lendemain, un changement de fuseau. En debug seulement, l'écran prototype propose « Avancer d'un jour » (décalage de l'horloge) pour tester la révision à la main.

## 7. Phase 0 · Préparation

### P0-1 · Branche, contenu suivi, dossiers (0,5 j)

1. Créer `feat/quiz` depuis `main`.
2. Lancer `python3 docs/quiz/tools/build_content.py` (il doit finir par `OK version …` et nettoyer les anciens packs de `dist/packs/`).
3. Premier commit : tout `docs/quiz/` (environ 38 Mo, dont 14 Mo de JSON d'épreuve et 7 Mo de PNG), message du type `Add quiz content, design exports and implementation brief`. Vérifier avec `git status` qu'aucun autre fichier n'y entre.
4. Créer les dossiers `quiz/` dans chaque couche (un fichier par dossier suffit, pas de `.gitkeep` vide si un vrai fichier arrive à la tâche suivante).
5. Ajouter à la racine un `CLAUDE.md` court (ou une section s'il existe) : commandes FVM, architecture en couches, et « Quiz : lire `docs/quiz/BRIEF-CLAUDE-CODE.md` et `docs/quiz/JOURNAL-IMPLEMENTATION.md` avant toute tâche ».

### P0-2 · Lire les packs hébergés (0,5 j)

- Abstraction de source : `QuizContentSource` qui lit un chemin relatif (`manifest.json`, `packs/…`). Deux implémentations : HTTP (dio) avec une URL de base, et système de fichiers (pour les tests, qui lisent directement `docs/quiz/dist/` depuis la racine du projet).
- Installation : lire le manifeste ; pour chaque pack requis (prototype : `regles`, `textes`, `recits`), télécharger, décompresser (`dart:io` gzip), vérifier `sha256_json`, écrire dans le dossier de support de l'app (`<support>/quiz_content/<version_contenu>/<id>.json`) via fichier temporaire puis renommage ; écrire en dernier un pointeur `current.json`. Au moindre échec, garder la version précédente. C'est une version réduite de V1 (pas d'ETag ni de vérification quotidienne).
- **Hébergement** : le contenu est en ligne dans le repo public GitHub `saliouseck2009/wolof_quran_content` (même principe que le tafsir). URL de base : `https://raw.githubusercontent.com/saliouseck2009/wolof_quran_content/main/` (`manifest.json` et `packs/…` dessous ; servis en `application/octet-stream`, sans `Content-Encoding`, cache de 5 minutes). Dans le code : une constante `quizContentBaseUrl` avec cette valeur, surchargeable par `--dart-define=QUIZ_CONTENT_URL=…`. Pas de serveur local, pas de HTTP en clair : aucune modification de sécurité réseau Android ou iOS.
- Le serveur peut renvoyer un `.gz` déjà décompressé (en-tête `Content-Encoding: gzip` ajouté par l'hébergeur, que dio décompresse) : ne décompresser que si les octets commencent par `1f 8b`, puis vérifier `sha256_json` dans tous les cas.
- Le manifeste distant peut avoir une `version_contenu` différente de `docs/quiz/dist/` (contenu mis à jour en ligne) : c'est normal, l'app suit le manifeste téléchargé.
- Sans réseau ou URL injoignable au premier lancement : l'écran prototype affiche l'erreur (texte de debug). Une fois installé, le contenu se lit hors connexion.

### P0-3 · Polices et couleurs du quiz (0,5 j)

- Ajouter Poppins Medium (500) et SemiBold (600) dans `fonts/` et `pubspec.yaml` (dépôt `google/fonts`, licence OFL). Les maquettes utilisent 400, 500, 600 et 700.
- L'arabe des maquettes est en Amiri : dans l'app, utiliser `Hafs`.
- Couleurs relevées dans les maquettes, à mettre dans une `ThemeExtension` du quiz (réutiliser `AppColor` quand la valeur est la même) : fond `#F7F4EC`, texte `#1C2B28`, texte secondaire `#55605D`, vert `#00695F` (l'app : `#006E62`), vert foncé `#004D40`, vert clair `#DCEBE7` / `#CFE6E1`, bordures `#E3E7E6` / `#E6E2D6`, or `#F6D06A` / `#E8B83A` / `#F2D27A`, texte sur or `#7A5F12`, succès `#2E9E6A`, erreur `#D2553F` / `#A63A26`. Vérifie chaque valeur dans le HTML de l'écran concerné. Prototype en thème clair ; ne rien casser en thème sombre.

### P0-4 · Horloge et tests de dates (0,5 j)

Horloge injectable (section 6) et premiers tests : passage de minuit, lendemain, changement de fuseau, `LocalDate` des réponses.

### P0-6 · Vérifier le package `quran` du cache (0,25 j)

La comparaison P0-5 a lu `~/.pub-cache/hosted/pub.dev/quran-1.3.3/`. Son `lib/quran.dart` porte une date de modification (30/04/2026) plus récente que le reste du package (18/02). Télécharge l'archive officielle (`https://pub.dev/api/archives/quran-1.3.3.tar.gz`) dans un dossier temporaire et compare avec `diff -r`. **Ne modifie pas le cache.** Écris le résultat dans le journal ; s'il y a une différence, signale-la à Saliou.

**Fin de la phase 0** : `fvm flutter run --dart-define=QUIZ_PROTOTYPE=true` ouvre une page « Quiz (prototype) » qui télécharge le contenu depuis l'URL hébergée, puis affiche la `version_contenu` et le nombre de questions et de manches ; relancée en mode avion, elle affiche la même chose depuis le contenu installé. → **Point d'arrêt 1.**

## 8. Phase 1 · Prototype de bout en bout (Musa)

Entrée du prototype : une tuile « Quiz (prototype) » dans `home_actions_grid.dart`, visible seulement avec `--dart-define=QUIZ_PROTOTYPE=true`, vers une route `/quiz-prototype`. La page prototype (pas une maquette) propose : état du contenu, « Récit de Musa », « Révision (N à revoir) », et en debug « Avancer d'un jour » et « Effacer la progression du quiz ». L'accueil du quiz (FunHub), la question du jour, la liste des récits et la médaille viennent en phase 2.

### T1 · Charger les packs en mémoire (1 j)

Un dépôt par pack (`QuizRulesRepository`, `QuizTextsRepository`, `RecitsRepository`), lecture paresseuse depuis la version installée, modèles typés (entités dans `domain/entities/quiz/`, modèles JSON dans `data/models/quiz/`). Les retraits du manifeste s'appliquent au chargement (une question retirée n'est plus jamais tirée). Tests sur le vrai `docs/quiz/dist/` : 18 récits, 33 manches, 280 questions dans le pack dont 275 utilisables après les 5 retraits (`musa-MS13-v2` exclu), chaque manche a autant de questions v1 que son `nb_questions`, 184 questions sur 280 ont la bonne réponse en premier (d'où le mélange).

### T2 · Texte d'un verset (0,5 j)

Service `VerseTextService` : `arabic(surah, ayah)` (package `quran`), `french(surah, ayah)` (pack, section 5), `reference(lien)` (« Al Qasas · 28:9 »). Tests sur 28:9 (le français doit commencer par « Et la femme de Pharaon dit ») et sur une plage.

### T3 · Base locale version 5 (1,5 j) — à faire valider avant de coder

Passer `DatabaseHelper` à la version 5 : nouvelles tables dans `_createTables` et dans `_onUpgrade` (`if (oldVersion < 5)`). Proposition (adapte les noms au style du fichier, garde les principes) :

| Table | Colonnes principales |
| --- | --- |
| `quiz_sessions` | `id` (uuid), `kind` (`manche`, `revision`), `ref` (id de manche ou null), `content_version`, `rules_json`, `items_json` (instantané ordonné), `position`, `streak`, `pending_help_json`, `status` (`in_progress`, `completed`, `abandoned`), `result_json`, `created_at`, `updated_at` |
| `quiz_answers` | `id`, `session_id`, `item_index`, `attempt`, `question_id`, `knowledge_key`, `game`, `outcome` (`alone`, `with_help`, `wrong`), `help_json`, `chosen_index`, `duration_ms`, `answered_at` (UTC ISO), `local_date` ; `UNIQUE(session_id, item_index, attempt)` |
| `quiz_review_cards` | `knowledge_key` (clé primaire), `game`, `step_index`, `due_date` (`YYYY-MM-DD`), `mastered`, `last_question_id`, `last_wrong_date`, `lapses`, `created_at`, `updated_at` |
| `quiz_manche_results` | `manche_id` (clé primaire), `recit_id`, `best_stars`, `last_stars`, `completed_count`, `first_completed_at`, `last_completed_at` |
| `daily_activity` | `local_date` (clé primaire), `quiz_answers`, `reading_pages`, `grace_used` (table commune : la lecture du Mushaf l'alimentera en V6) |

Tests avec `sqflite_common_ffi` : création neuve en v5 ; migration d'une base v4 avec des objectifs de lecture existants, qui restent intacts.

### T4 · Contrat de progression (1,5 j) — à faire valider avant de coder

Dans `domain/` : clé de connaissance, issue d'une réponse, carte de révision, planificateur (table de la section 6), sélection de la variante, calcul des étoiles. Tout est pur (sans base ni Flutter) et testé à 100 % des cas de la section 6, y compris : pas de doublon, maîtrise au palier 21, `musa-MS13` montré en v1 sans « Formulée autrement », règles lues depuis `regles` et figées dans la partie.

→ **Point d'arrêt 2** après T3 et T4 : présente le schéma, le contrat et les tests à Saliou avant l'interface.

### T5 · Kit d'interface (3 j)

Dans `presentation/widgets/quiz/` : bouton de réponse en relief (lettre A/B/C ; états normal, choisi, juste, faux, retiré), panneau résultat (Bravo, Presque !), barre de progression en segments (couleur par issue), pastille (« x2 », « 2 à revoir »), carte d'en-tête du récit (dégradé vert, nom arabe en or), feuille du bas (FunQVerset, FunQuitManche), Hudhud. Hudhud est un SVG simple dans le HTML des maquettes (cherche `aria-label="Hudhud, la huppe"`, viewBox 120 × 120) : le redessiner en `CustomPainter` ; si c'est trop long, demander l'ajout de `flutter_svg`. Icônes : équivalents Material des icônes à trait des maquettes. Zones tactiles d'au moins 44 points ; pas de texte coupé à 320 de large ni avec une grande police système. Tests de widgets sur les états.

### T6 · Moteur de question (3 j)

Un Cubit de partie qui reçoit une session et des paramètres de jeu (coups de pouce permis, envoi en révision, nouvelle tentative après erreur) et qui ne sait rien des récits.

- FunQuestion : en-tête (fermer → FunQuitManche, segments, pastille de série), carte du récit (« RÉCIT DE MUSA · 2/4 »), question, 3 réponses, « Un coup de pouce ? ».
- « Retirer une réponse » : retire une mauvaise réponse au hasard, une fois par question. « Voir le verset » : feuille FunQVerset (référence, arabe, français, rappel « la réponse compte avec un indice », « Revenir à la question ») ; **caché** si `verset_indice` est `null`.
- Réponse → enregistrement (section 6) → FunBravo (« Trouvé seul · 3 d'affilée », ou avec aide) ou FunOups (« Presque ! », bonne réponse, « cette question revient demain dans ta révision »), avec explication et référence du `lien`, puis « Continuer ».
- « Écouter le tafsir » et « Écouter l'explication en wolof » : hors prototype (coordinateur audio, phase 3). Ne pas afficher les boutons ; laisser un `TODO(A0)`.
- Tests : double appui = une seule réponse enregistrée ; fermeture juste après la réponse = la question n'est pas reposée ; coup de pouce puis reprise = l'issue reste « avec aide ».

### T7 · Le récit de Musa (2 j)

- FunRecitNew (jamais joué : « Pas encore commencé · 9 étoiles à gagner », « Commencer le récit ») et FunRecit (progression « 1 manche sur 3 · 2 étoiles sur 9 », frise des 3 manches avec titre, accroche, nombre de questions, étoiles, verrou « Après la manche N », bouton « Jouer la manche N » qui reprend une partie en cours, puces « Lire le récit dans les sourates » : 7, 20, 26, 28).
- Les puces ouvrent le Mushaf à la page de la sourate si c'est direct (`MushafArguments(initialPage: quran.getPageNumber(sourate, 1))`) ; sinon les afficher sans action et le noter (V9).
- Boucle de manche, pause (FunQuitManche), reprise, FunBilan (« RÉCIT DE MUSA · MANCHE 1 », étoiles, phrase de Hudhud, trouvées seul / avec un indice / à revoir, progression « Médaille de Musa · 1 manche sur 3 », bouton vers la manche suivante ou « Retour au quiz »). Il n'y a pas de phrase de bilan par manche dans le contenu : prends une phrase générique du pack (à ajouter si besoin) et note le manque. Dernière manche : FunBilanFin, sans le bouton « Recevoir ma médaille » (médaille = V13).
- Tests : quitter à la question 2 puis revenir reprend à la question 2 ; la manche 3 reste verrouillée tant que la 2 n'est pas finie ; la meilleure note est gardée ; tuer l'app pendant le bilan ne perd pas les étoiles.

→ **Point d'arrêt 3.**

### T8 · Révision de ce récit (1 j)

- FunRev : « N questions t'attendent », « Tu les avais manquées {jour} », lignes neutres (section 6), frise des paliers, « Commencer la révision ». Rien de dû : un écran vide simple (FunRevVide complet = V10).
- FunRevQ : « 1 / N », bandeau neutre « مراجعة » + « RÉVISION », étiquette « Formulée autrement » si v2, coups de pouce, nouvelle tentative plus loin après une erreur.
- FunRevFin : pour chaque carte, nom arabe, question, bonne réponse, palier atteint, « Prochaine révision dans N jours » (ou « demain »), « Terminer ».
- Toutes les cartes dues au lancement entrent dans la partie (plafond provisoire de 20, à noter).
- Tests de bout en bout avec horloge simulée : erreur lundi → due mardi ; réussie seul mardi → vendredi ; aide → lendemain ; `musa-MS13` en v1 ; FunRev et FunRevQ n'affichent ni « Musa », ni « موسى », ni le titre de la manche avant la réponse.

### T9 · Bilan du prototype (0,5 j)

Dans le journal : ce qui a pris plus ou moins de temps que prévu, les risques découverts, une réestimation chiffrée des phases 2 à 6 du plan, les décisions à valider, la liste des clés de textes ajoutées. → **Point d'arrêt 4.**

**Phase 1 terminée quand** : on joue une manche, on la quitte et on la reprend au même endroit ; une erreur revient en révision le lendemain (horloge simulée) ; les deux formulations d'un fait partagent la même carte ; un double appui ou une fermeture juste après la réponse ne compte la tentative qu'une fois ; `fvm flutter analyze` et `fvm flutter test` passent.

## 9. Tests attendus (récapitulatif)

| Domaine | Cas |
| --- | --- |
| Contenu | SHA-256 faux refusé, version précédente gardée ; vrai `dist/` chargé (18 récits, 33 manches, 275 questions utilisables) ; retraits appliqués |
| Base | Création v5 ; migration v4 → v5 sans perte |
| Progression | Tous les cas de la section 6 ; étoiles 3 / 2 / 1 ; meilleure note gardée ; déblocage |
| Transaction | Double appel = une réponse, une activité, une mise à jour de carte ; dernière réponse = partie terminée dans la même transaction |
| Dates | Minuit pendant une partie ; lendemain ; fuseau changé ; échéances en `LocalDate` |
| Interface | Double appui ; « Voir le verset » caché sans indice ; reprise après fermeture ; règle d'affichage de la révision |

## 10. Points d'arrêt

1. Fin de la phase 0 : résumé, sortie de P0-6, captures de la page prototype.
2. Après T3 et T4 : schéma, contrat de progression, tests. **Attendre l'accord de Saliou** avant T5.
3. Fin de T7 : une manche jouable sur simulateur (captures).
4. Fin de T9 : bilan et réestimation.

À chaque point : ce qui est fait, ce qui reste, les décisions prises seul, les questions.

## 11. Hors périmètre du prototype

Accueil du quiz (FunHub…), question du jour, liste des 18 récits, téléchargement distant complet (ETag, vérification quotidienne, activation par vague), écrans FunContenuPrep et FunContenuHorsLigne, retraits pendant une partie en cours (V2), médailles et partage, notifications et rappel, réglages et remise à zéro de l'utilisateur, sons et vibrations, audio (tafsir et récitation), Après l'écoute, Devine, épreuve, collection, mémorisation, Défi, Duel, performances, badges, rappels et invocations. Ne pas les commencer, même partiellement, sans accord.
