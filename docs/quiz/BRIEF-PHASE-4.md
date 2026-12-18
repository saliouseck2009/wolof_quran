# Brief Claude Code : rappels et invocations, phase 4 (évolution à part)

Rédigé le 18/12/2026, après la phase 3 (`BRIEF-PHASE-3.md`, journal : « Point d'arrêt D et fin de la phase 3 »). Ce brief prend la suite des trois précédents : les règles de travail de `BRIEF-CLAUDE-CODE.md` (section 3), de `BRIEF-PHASE-2.md` (section 5) et de `BRIEF-PHASE-3.md` (section 5) restent valables, sauf ce qui est écrit ici. Il couvre les tâches R1 et R3 à R8 du plan (il n'y a pas de R2 : l'ouverture automatique a été retirée le 15/12). R0 (mise à jour de la maquette) est abandonnée, voir Q1.

## 0. Comment travailler avec ce brief

1. Lis ce brief, puis le journal (décisions des phases 2 et 3), puis le flow 13 de `plan/dossier-implementation-detaillee.md`, l'écart 15, et les rapports de `rappels/` (`rapport-rappels.md`, `rapport-titres.md`, `rapport-duaas-v2.md`).
2. **Avant la première tâche**, vérifie les réponses aux questions (section 3) dans le journal. Une question sans réponse quand une tâche en dépend : applique la recommandation et note-la dans « Décisions à valider ».
3. Une tâche à la fois, dans l'ordre de la section 7. Pour chaque tâche : lire les fichiers cités et les maquettes (PNG puis HTML), coder, tester, `fvm flutter analyze` sans nouvel avertissement, `fvm flutter test` vert, journal à jour, commit.
4. **À faire valider avant de coder** (proposition `PROPOSITION-BLOC-R.md`) : la table de la base version 8 (cartes vues, favoris, rappel du jour), et le remplacement de la carte « Verset du jour » sur l'accueil de l'app, parce qu'il touche un écran hors quiz utilisé par tous.
5. Arrête-toi aux points d'arrêt (section 9), sauf si Saliou demande d'enchaîner. Ce que Saliou doit faire lui-même va dans `A-FAIRE-SALIOU.md`.

**Ordre de priorité des sources** : ce brief > les briefs précédents > les décisions du journal > `plan/plan-implementation.md` (décision du 15/12 : le rappel du jour est une carte, il ne s'ouvre plus tout seul) > le flow 13 du dossier > les maquettes. **FunRappelModal et la note de FunAppHome (« Le rappel s'ouvre aussi tout seul ») sont périmées** : aucune fenêtre ne s'ouvre d'elle-même.

## 1. Objectif

Une évolution distincte du quiz, publiée seule après la 1.6.0. La carte « Verset du jour » de l'accueil de l'app devient « Ton rappel du jour » : une entrée compacte qui change chaque jour et ouvre un fil plein écran de rappels (499 versets choisis, avec titre et thème) et d'invocations du Coran (71). On peut écouter la récitation et le tafsir wolof, garder une carte et la partager en image.

**Phase 4 terminée quand** :
1. La carte du rappel change chaque jour, reste la même toute la journée, et ne s'ouvre jamais d'elle-même.
2. Le fil se fait défiler vers le haut, avec les onglets Rappels et Invocations, et évite les cartes vues récemment.
3. Un rappel s'écoute (récitation Basfar) hors connexion une fois téléchargé ; le tafsir wolof du passage se joue verset par verset.
4. Une carte gardée se retrouve dans Mes rappels après un redémarrage, et après une remise à zéro du quiz.
5. Un rappel et une invocation se partagent en image 9:16.
6. Rappels coupés à distance (`regles.jeux.rappels.active` à false) : l'accueil montre l'ancienne carte « Verset du jour », comme aujourd'hui.

`fvm flutter analyze` et `fvm flutter test` passent.

## 2. Prérequis

- **Phase 3 sur `feat/quiz`** (dernier commit `762b1fd` ou plus récent). On continue sur cette branche : la phase 4 réutilise le contenu distant (T1), le service audio (A0 à A3) et le partage des médailles (V13).
- **Contenu** : les packs `rappels` (400 Ko) et `invocations` (95 Ko) existent déjà dans `dist/` (vague 0) ; `regles.jeux.rappels` et `regles.jeux.invocations` sont à `active: false`. Ils ne sont pas encore téléchargés par l'app : `QuizFeatures.requiredPackIds` ne prend que les packs des capacités.
- **Fichiers hors quiz** modifiés ou non suivis : toujours laissés tels quels.
- **Bloquant pour la sortie, pas pour coder** : la relecture des rappels (Q2).

## 3. Questions à trancher (réponses dans le journal)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | R0 : faut-il refaire la maquette avant de coder ? **Réponse du 18/12 : laisser les maquettes de côté ; partir de l'existant.** | Pas de nouvelle maquette ni de R0. L'entrée du rappel part de la carte actuelle de l'app (`DailyInspirationCard`, `lib/presentation/widgets/daily_inspiration_card.dart`) : mêmes couleurs, rayons et typographie, contenu remplacé par le rappel (thème, titre, référence, « Ouvrir »). Le dessin est décrit, avec une capture de la carte actuelle, dans `PROPOSITION-BLOC-R.md` et validé avec elle. FunRappelModal est abandonnée ; FunRappelFeed, FunDuaList, FunDuaCard, FunRappelFavoris, FunRappelTafsir et FunRappelShare restent les références des autres écrans. |
| Q2 | Le contenu n'est pas relu : 495 rappels sur 499 ont `verifie: false` (les 71 invocations sont `ok`). | On code avec les 499 ; aucun filtre sur `verifie` dans l'app. La relecture des rappels est ajoutée à `A-FAIRE-SALIOU.md`, avant la sortie. Le script de contenu peut sortir une liste à relire par thème. |
| Q3 | Langue : les rappels n'existent qu'en français, l'app est aussi en anglais et en arabe. **Réponse du 18/12 : prévoir les langues manquantes.** | Le code est multilingue dès R1 : textes de l'interface des rappels dans les fichiers ARB de l'app (fr, en, ar), puisque c'est un écran de l'app et non du quiz ; contenu par langue avec repli sur l'ancienne carte quand une langue manque. Traduction des versets en anglais : celle du package `quran` choisie dans les réglages, pas de nouveau texte. À produire (tâche R9) : titres, thèmes, `qui`, `contexte` et invocations partielles en anglais et en arabe ; en arabe, la carte montre le texte du Coran sans traduction. |
| Q3 bis | Sortie : attendre l'anglais et l'arabe, ou sortir en français d'abord ? | Une règle par langue (`jeux.rappels.langues`) : on sort avec les langues relues, les autres s'activent à distance plus tard, sans nouvelle version. |
| Q4 | Ramadan : pendant le thème saisonnier, la carte « Verset du jour » montre le verset du jour du mois (`SeasonalThemeCubit.pickVerse`). | Pendant un Ramadan daté, la carte du Ramadan garde la place du haut ; l'entrée du rappel du jour s'affiche juste en dessous. Hors Ramadan, l'entrée remplace la carte. |
| Q5 | Choix du rappel du jour. | Le premier affichage de la journée tire un rappel jamais vu, d'un autre thème que les 3 jours précédents, hors type `mise_en_garde` (24 cartes, gardées dans le fil). Il est enregistré avec la date locale : même rappel toute la journée, et au changement de jour un nouveau. Tous vus : on recommence par les plus anciennement vus. |
| Q6 | Ordre du fil et carte « vue ». | Le fil commence par le rappel du jour, puis les cartes jamais vues mélangées en variant les thèmes, puis les plus anciennement vues. Une carte compte comme vue quand elle reste affichée 2 secondes. |
| Q7 | Où garder les cartes vues, les favoris et le rappel du jour ? La remise à zéro du quiz ne doit pas les effacer (flow 8). | Base version 8 : une table `reminder_cards` (id, sorte rappel ou invocation, vue le, gardée le), dans la proposition du bloc R. La remise à zéro du quiz ne la touche pas. |
| Q8 | « Écouter » (écart 15) et « Tafsir wolof ». | Écouter : la récitation Basfar du passage par le service du quiz (`QuizAudioVerseSource`, cache et source de secours), versets enchaînés, téléchargée à la demande sur tout réseau ; les versets restent en cache selon « Garder les versets écoutés ». Tafsir : `TafsirVersePlayer`, sourate téléchargée ; sinon la fenêtre de téléchargement habituelle de l'app (contrairement au quiz, Q10 de la phase 3, parce qu'ici c'est l'action demandée). |
| Q9 | « Enregistrer dans la galerie » (FunRappelShare) demande une nouvelle dépendance. | Pas de nouvelle dépendance : seulement « Partager l'image » (`share_plus`) ; la feuille de partage d'iOS propose déjà « Enregistrer l'image ». À revoir si Saliou y tient. |
| Q10 | Activation à distance. | `QuizFeature.reminders` (`rappels`, packs `rappels` + `invocations`) et `QuizFeature.invocations` ajoutés aux capacités ; l'onglet Invocations n'apparaît que si sa règle est active. Saliou passe `active` à true après acceptation de la version par les stores. |

## 4. Ce qui existe

**Dans le quiz** — à réutiliser :
- contenu distant, packs vérifiés, `QuizFeatures` et `QuizTextKeys` (toutes les clés vérifiées par un test) ;
- service audio de la phase 3 : `QuizAudioVerseSource` (EveryAyah puis Islamic Network), `QuizAudioCache`, `QuizRecitationPlayer` et `AudioCoordinator` (le rappel qui joue met le tafsir en pause et lui rend la main), `TafsirVersePlayer` ;
- image de partage 9:16 des médailles (`medal_pages.dart`, `RepaintBoundary` puis `Share.shareXFiles`, liens des stores dans le message) ;
- tests : `QuizGameHarness`, `quiz_small_screen_test.dart` (320 de large, police ×2).

**Dans l'app** — à connaître avant R1 :
- `HomePage` (`lib/presentation/views/home_page.dart`) et `DailyInspirationCubit` : verset tiré au hasard, « un autre verset », traduction suivant les réglages, choix du Ramadan par `SeasonalThemeCubit.pickVerse` ;
- `DailyInspirationShareModal` (2 238 lignes) : partage de l'ancienne carte, laissé tel quel ;
- favoris de lecture (`BookmarkCubit`, `bookmark_repository`) : marque-pages du Coran, **sans rapport** avec les rappels gardés ;
- routes `AppRoutes`, ouverture du lecteur au verset.

**Contenu** :
- `rappels` : 499 cartes `{id, sourate, verset_debut, verset_fin, type, theme, themes_secondaires, titre, ar, fr, contexte}` ; 16 thèmes ; types rappel 248, conseil 125, espérance 83, mise en garde 24, invocation 19 ; `contexte` rempli sur 4 cartes ;
- `invocations` : 71 `{id, sourate, verset_debut, verset_fin, autres_references, qui, theme, titre, ar_verset, fr_verset, ar_invocation, fr_invocation, contexte}` ; 12 thèmes ; 59 invocations ne sont qu'une partie de leur verset (« Voir le verset complet ») ;
- `regles.jeux.rappels` et `regles.jeux.invocations` : `active: false`, sans vague.

## 5. Règles de travail : ce qui change

- **Code** : la fonctionnalité est hors quiz pour l'utilisateur, mais dépend du contenu du quiz. Elle vit dans un sous-dossier `reminders/` de chaque couche (`domain/entities/reminders/`, `presentation/views/reminders/`…), et réutilise les services du quiz sans les copier.
- **Périmètre hors `quiz/` et `reminders/`**, et seulement : `home_page.dart` (l'entrée du rappel, R1), `DatabaseHelper` (version 8 si elle est validée), `service_locator.dart`, `AppRoutes`. Chaque modification est listée dans le journal. Les tests de l'accueil et de la carte « Verset du jour » restent verts sans être modifiés.
- **Textes** : interface des rappels dans les ARB de l'app (`app_fr.arb`, `app_en.arb`, `app_ar.arb`, Q3), pas dans `textes-quiz.json` ; noms des thèmes en clés ARB. Contenu traduit dans les packs, produit par le script de contenu.
- **Contenu** : aucune modification de `rappels_v2.json` ni de `duaas_v2.json` ; une erreur trouvée va dans le journal pour Saliou.

## 6. Règles métier nouvelles

### Entrée de l'accueil (R1)

- « Ton rappel du jour · <thème> · <Sourate> <s>:<début>-<fin> · Ouvrir » (FunAppHome). Toucher l'entrée ouvre le fil sur le rappel du jour.
- Affichée si : la langue de l'app est dans `jeux.rappels.langues` et son contenu est installé (Q3), règle `rappels` active. Sinon l'ancienne carte, inchangée.
- Le rappel du jour (Q5) est calculé à l'affichage, jamais par une notification ni une ouverture automatique.

### Fil (R3)

- Plein écran, une carte par écran, `PageView` vertical ; aperçu de la carte suivante en bas (« Glisse vers le haut · Gratitude · Al-Baqara 2:152 »).
- Onglets Rappels / Invocations ; le cœur en haut ouvre Mes rappels.
- Carte : thème, titre, arabe, traduction, référence, `contexte` s'il existe ; actions latérales Gardé, Partager, Coran ; boutons Écouter et Tafsir wolof.
- Long passage (`nb_mots_arabes` élevé) : le texte défile dans la carte, il n'est jamais coupé.
- « Coran » ouvre le lecteur de l'app au premier verset du passage.

### Écoute (R4)

- Écouter : récitation des versets `verset_debut` à `verset_fin` enchaînés, sans basmala ajoutée, par le coordinateur audio. Un verset indisponible : message court, l'écoute s'arrête, rien d'autre ne change.
- FunRappelTafsir : tafsir wolof découpé par verset (« Verset 5 · 1:04 »), lecteur, « Ouvrir dans le Coran ».
- Quitter le fil arrête la récitation et rend la main au tafsir comme dans le quiz.

### Invocations (R6)

- FunDuaList : « Invocations du Coran », filtres par thème (« Toutes · 71 », puis les thèmes présents), liste groupée par thème : titre, référence, début en arabe, qui l'a dite.
- FunDuaCard : « 1 / 16 · Pardon », l'invocation (`ar_invocation`, `fr_invocation`), « Voir le verset complet » quand elle n'est qu'une partie du verset, `autres_references` affichées ; glisser pour la suivante du thème. Al-Falaq et An-Nas gardées entières.

### Favoris et partage (R5, R7)

- Garder / ne plus garder, d'un seul geste, depuis le fil, la carte d'invocation et Mes rappels.
- Mes rappels (FunRappelFavoris) : « Mes rappels · N versets gardés » (pluriel par paire de clés), rappels et invocations, du plus récent au plus ancien ; une carte ouvre le fil sur elle.
- Image 9:16 (FunRappelShare) : « Un rappel du Coran », arabe, traduction, référence, Coran Wolof, stores ; message avec les liens des stores. Un passage trop long pour l'image : texte réduit jusqu'à un minimum, puis arabe seul avec la référence.

## 7. Les tâches

Estimations en jours, tests compris. Total : 7,5 j de code (6,5 j de la réestimation du point D, plus 1 j pour l'anglais et l'arabe, R9), plus les relectures pour Saliou.

### Bloc R1 · Accueil (proposition à faire valider avant de coder)

Proposition `PROPOSITION-BLOC-R.md` : la table v8, le dépôt des rappels, le choix du rappel du jour (Q5), l'intégration dans `HomePage` (avec Ramadan, Q4, et langue, Q3), le dessin de l'entrée tiré de la carte actuelle (Q1, capture avant / après sur simulateur), le format des packs par langue (R9).

#### R1 · Entrée du rappel du jour (1 j)

- `ReminderRepository` (packs `rappels` et `invocations`, état en base), `DailyReminderCubit`, `ReminderHomeEntry` dans `HomePage`.
- **Tests** : même rappel toute la journée, nouveau le lendemain (horloge injectée) ; jamais vu d'abord, thème différent des 3 jours précédents, pas de mise en garde ; règle coupée ou langue anglaise = ancienne carte ; Ramadan = deux cartes.

→ **Point d'arrêt A** : accueil sur simulateur, en français et en anglais, puis avec le Ramadan simulé.

### Bloc R2 · Fil, écoute, invocations, favoris

#### R3 · Fil plein écran (1,5 j)

- FunRappelFeed (section 6), ordre du fil (Q6), cartes vues, onglets, « Coran ».
- **Tests** : ordre (rappel du jour en premier, jamais vues, puis anciennes) ; carte vue après 2 s seulement ; onglet Invocations caché quand sa règle est coupée.

#### R4 · Écouter et tafsir (0,5 j)

- Bouton Écouter (Q8), FunRappelTafsir, sortie du fil qui rend la main au tafsir.
- **Tests** : versets enchaînés du passage ; lecture du cache en mode avion ; verset indisponible sans blocage ; sourate de tafsir non téléchargée = fenêtre de téléchargement.

#### R6 · Invocations (1 j)

- FunDuaList, FunDuaCard (section 6).
- **Tests** : filtres et compteurs ; verset complet quand l'invocation est partielle ; autres références.

#### R5 · Favoris et Mes rappels (1 j)

- Garder, FunRappelFavoris.
- **Tests** : favori gardé après redémarrage (base rouverte) ; remise à zéro du quiz sans effet ; pluriel du compteur.

→ **Point d'arrêt B** : fil, écoute en ligne puis en mode avion, invocations et favoris sur simulateur.

### Bloc R3 · Partage et recette

#### R7 · Image de partage (0,5 j)

- FunRappelShare à partir du partage des médailles ; rappel et invocation.
- **Tests** : image rendue à 1080 × 1920 ; passage le plus long du contenu sans débordement.

#### R9 · Contenu en anglais et en arabe (1 j de code et de script, plus la relecture)

- Format des packs par langue (proposé dans `PROPOSITION-BLOC-R.md`), traduction des titres, thèmes, `qui`, `contexte` et invocations partielles par Claude, marquée « à relire » ; liste à relire pour Saliou (et un relecteur arabophone pour l'arabe).
- **Tests** : carte et fil en anglais et en arabe (droite à gauche) ; langue non activée = ancienne carte.

#### R8 · Recette (1 j)

- `quiz_small_screen_test.dart` étendu (ou un équivalent `reminders`) : entrée de l'accueil, fil, carte d'invocation, Mes rappels, à 320 de large et police ×2.
- Recette sur simulateur : changement de jour (date du simulateur), écoute hors connexion, favoris après redémarrage, partage.

→ **Point d'arrêt C** : bilan, captures en français, anglais et arabe, réestimation des phases 5 et 6.

## 8. Tests attendus (récapitulatif)

| Domaine | Cas |
| --- | --- |
| Rappel du jour | Même rappel toute la journée ; nouveau le lendemain ; jamais vu d'abord ; thèmes variés ; pas de mise en garde ; tous vus = les plus anciens |
| Accueil | Règle coupée, langue non activée = ancienne carte ; anglais et arabe ; Ramadan = deux cartes ; jamais d'ouverture automatique |
| Fil | Ordre ; carte vue après 2 s ; onglet Invocations selon sa règle |
| Écoute | Passage enchaîné ; hors connexion depuis le cache ; échec non bloquant ; tafsir rendu à la sortie |
| Invocations | Filtres ; verset complet ; autres références |
| Favoris | Après redémarrage ; après remise à zéro du quiz |
| Partage | Image 9:16 ; passage le plus long |
| Affichage | Nouveaux écrans à 320 de large, police ×2 |

## 9. Points d'arrêt

- **A**, après R1 (proposition validée avant de coder) : accueil sur simulateur.
- **B**, après R3 à R6 : fil, écoute, invocations et favoris sur simulateur.
- **C**, après R7, R9 et R8 : bilan et réestimation.

## 10. Hors périmètre de la phase 4

Notification du rappel du jour (le rappel quotidien reste celui du quiz), ouverture automatique (abandonnée le 15/12), enregistrement dans la galerie (Q9), autres récitateurs que Basfar, langues autres que le français, l'anglais et l'arabe, collection, épreuve et mémorisation (phase 5), Défi, Duel, badges (phase 6), sortie sur les stores.
