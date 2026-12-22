# Brief Claude Code : Défi, Duel, performances et badges, phase 6 (version 1.8.0)

Rédigé le 22/12/2026, après la phase 5 (journal : « Points d'arrêt C et D · fin de la phase 5 »). Les règles de travail de `BRIEF-CLAUDE-CODE.md` (section 3), `BRIEF-PHASE-2.md` (section 5) et `BRIEF-PHASE-3.md` (section 5) restent valables, sauf ce qui est écrit ici. Ce brief couvre les tâches F1, U1, P1, P2 et Q6 du plan ; P3 est reportée si Q12 est validée.

## 0. Comment travailler avec ce brief

1. Lis `REPRISE.md`, ce brief, les décisions de la phase 5 dans le journal, puis les flows 5, 9 et 11 de `plan/dossier-implementation-detaillee.md` et les écarts 1, 8, 9, 13 et 20.
2. Vérifie les réponses aux questions (section 3) dans le journal. Une question sans réponse quand une tâche en dépend : applique la recommandation et note-la dans « Décisions à valider ».
3. Une tâche à la fois, dans l'ordre de la section 7 : maquettes (PNG puis HTML), code, tests, `fvm flutter analyze`, suite complète, journal, commit.
4. **À faire valider avant de coder** : `PROPOSITION-PHASE-6.md` (base version 10, partie de Défi, règles ajoutées à `regles.json`).
5. Arrête-toi aux points d'arrêt (section 9), sauf si Saliou demande d'enchaîner.

**Ordre de priorité des sources** : ce brief > les briefs précédents > les décisions du journal > `plan/plan-implementation.md` > le dossier > les maquettes.

**Rappels qui valent pour tout agent** :
- « Fait » veut dire : un test le prouve et la suite complète a tourné.
- Les tests d'acceptation de la section 8 s'écrivent avant le code du bloc, sur le vrai contenu de `dist/`. Ils ne se modifient pas pour passer.
- Un changement de schéma change le numéro de version de la base.

## 1. Objectif de la 1.8.0

Deux jeux pour s'amuser, et une page pour voir le chemin parcouru. **Le Défi** : répondre juste le plus longtemps possible. **Le Duel** : deux joueurs, un téléphone posé à plat. **Mes performances** : jours de pratique, calendrier, réussites, chiffres et badges.

**Phase 6 terminée quand** :
1. Un Défi se joue jusqu'à la troisième erreur ; le record ne change que s'il est battu ; les erreurs sont en révision le lendemain.
2. Deux joueurs finissent un Duel sur un même téléphone, revanche comprise. Deux réponses touchées en même temps sont toutes les deux prises.
3. Rien de ce que fait le second joueur n'entre dans la révision, les savoirs ou les chiffres du propriétaire.
4. Un jour avec seulement de la lecture apparaît dans le calendrier et compte.
5. Chaque badge se débloque à son seuil, une seule fois, et reste acquis.

## 2. Prérequis

- **Phase 5 sur `feat/quiz`** (commit `b283929` ou plus récent).
- **Aucun nouveau pack** : Défi et Duel utilisent `recits` et `sourates`, déjà installés. Les textes s'ajoutent au pack `textes`.
- **Aucune dépendance nouvelle** : `wakelock_plus` est déjà là (Mushaf), le graphique se dessine comme celui de `ReadingStatsPage`.
- **Pour la sortie, pas pour coder** : la relecture des 63 sens de noms du pack `sourates`, déjà dans `A-FAIRE-SALIOU.md`.
- **Fichiers hors quiz** modifiés ou non suivis : toujours laissés tels quels.

## 3. Questions à trancher (réponses dans le journal)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | Défi : une bonne réponse sur une sourate fait-elle gagner le savoir dans la collection ? | Oui. La règle de la phase 5 est « une bonne réponse, où qu'elle soit donnée ». Si une sourate est complétée ainsi, l'écran de fin du Défi le dit ; la partie n'est pas interrompue. |
| Q2 | Défi : quelles questions, dans quel ordre ? | « Tout mélanger » alterne à parts égales récits (140) et sourates (303), sinon les sourates feraient les deux tiers. Les 10 premières questions sont de niveau 1, ensuite tout. Les 140 questions de récits sont toutes de niveau 1 : la difficulté ne monte que par les sourates. |
| Q3 | Défi : quitter ou fermer l'app en cours ? | Quitter termine la partie et le score compte, record compris. App en arrière-plan : avec le chrono, le temps continue (sinon on cherche la réponse ailleurs) ; sans chrono, on reprend. Dans les deux cas, plus de 5 minutes d'absence, ou une app fermée, terminent la partie avec son score. |
| Q4 | Duel : combien de temps par question ? Aucune source ne le dit (la maquette montre 0:09). | 20 secondes, réglable à distance (`duel.chrono_s`, à ajouter à `regles.json`). 15 secondes, comme au Défi, serait court : une question de récit compte 154 caractères en moyenne avec ses réponses, jusqu'à 256. |
| Q5 | Duel : qui gagne les +5 ? Le dossier dit « au plus rapide des deux s'il a juste » ; dans la maquette, Awa répond en second, a seule juste, et gagne les +5. | La **bonne réponse la plus rapide**, comme dans la maquette et la synthèse : seul à avoir juste, on gagne 15. Deux bonnes réponses au même instant : +5 chacun. |
| Q6 | Duel : textes longs sur une demi-page. | Écarter les 8 questions de récits de plus de 200 caractères (il en reste 132) et limiter l'agrandissement du texte à ×1,3 dans ce seul écran. Si ça ne tient toujours pas, la moitié défile. |
| Q7 | Duel : le jour compte-t-il ? Et les chiffres ? | Un Duel terminé fait compter la journée. Ses réponses n'entrent ni dans « questions répondues », ni dans le pourcentage, ni dans la révision, ni dans la collection. Seuls « duels gagnés » (par le joueur 1, sans les égalités) sont comptés. |
| Q8 | Deux pages s'appelleraient « Mes performances » : celle du quiz et celle des objectifs de lecture, déjà en ligne. | La page du quiz garde ce nom, car elle réunit quiz et lecture. Celle des objectifs devient « Ma lecture » (un titre à changer hors quiz, en 3 langues), et « Tous mes chiffres » y mène. |
| Q9 | Chiffres de lecture : l'app ne sait pas combien de pages différentes ont été lues hors objectif (idée mise de côté après la 1.4.0). | Ne pas l'ajouter ici. « Tous mes chiffres » reprend les chiffres de la page des objectifs, avec la mention « dans tes objectifs ». Le calendrier compte aussi la lecture libre. Le journal de lecture complet reste une évolution à part. |
| Q10 | Badges : perdus si la condition n'est plus vraie ? Et après « Recommencer à zéro » ? | Acquis pour toujours. La remise à zéro efface les badges, sauf « Une semaine » et « Un mois » : ils viennent des jours de pratique, qui sont gardés (écart 9). |
| Q11 | Badge gagné : comment le dire ? Aucune maquette. | Une feuille simple avec Hudhud, le badge et une phrase, au retour sur l'accueil du quiz, jamais pendant un jeu. Plusieurs badges à la fois : une seule feuille. Pas d'image de partage. |
| Q12 | P3, entretien après le dernier palier (facultatif). | Reporter. Une carte met 32 jours au minimum à être maîtrisée (1 + 3 + 7 + 21) et le quiz n'est pas encore sorti : personne n'en a besoin avant plusieurs semaines. |
| Q13 | Étiquettes des tuiles de l'accueil (SIGNATURE, NOUVEAU, RECORD 12, 2 JOUEURS). | Seulement l'utile, dans le sous-titre comme pour les autres tuiles : « Ton record : 12 » et « 2 joueurs, 1 téléphone ». Pas de SIGNATURE ni de NOUVEAU. |

## 4. Ce qui existe

**Moteur** :
- `QuizGameCubit`, `QuizQuestionView` et `QuizQuestionChrome` (en-tête, panneau de résultat et `beforeNext` remplaçables), parties figées, `recordAnswer` en une transaction ;
- `QuizFeature.challenge` et `QuizFeature.duel` sont déclarés avec leurs packs ; il manque leur capacité dans `appCapabilities` ;
- `QuizGameParams.sendsToRevision` existe ;
- `quiz_answers.duration_ms` est déjà enregistré : le temps moyen se calcule.

**Régularité** : `daily_activity` (pages du Mushaf affichées 5 secondes, réponses du quiz, par jour), `PracticeSummary` (série, record, semaine, jour de grâce), `LoadPracticeSummaryUseCase` (400 jours en arrière).

**Lecture** : `ReadingStatsCalculator` et `ReadingStatsPage` (pages validées, khatm, temps, moyenne, graphique en barres dessiné à la main). Ces chiffres ne couvrent que les objectifs suivis.

**Réussites** : `MedalsPage` (récits et sourates), `MedalCoin`, collection et sourates complétées, `quiz_review_cards.mastered`.

**Contenu, mesuré le 22/12** :

| Source | Questions utilisables |
| --- | --- |
| Récits, variante 1 | 140, toutes vérifiées, toutes de niveau 1. 132 font 200 caractères ou moins avec leurs réponses |
| Sourates : numéro et nom | 228 (114 × 2) |
| Sourates : sens du nom | 63 (une variante par partie) |
| Sourates : faits généraux | 12 (« Quelle est la seule sourate qui ne commence pas par la Basmala ? ») |
| **Total** | **443**, une par savoir |

**Quatre pièges trouvés en préparant ce brief** :
1. **27 faits du pack `sourates` sont des doublons** d'un savoir de la collection : 21 `sourates-NNN-sens`, et 6 numéros (`sourates-maryam`, `-quraysh`, `-yasin`, `-rahman`, `-mulk`, `-ikhlas`). Ils sont écartés, sinon la même question revient deux fois et crée deux cartes.
2. **Les 12 faits généraux ne se jouent pas encore en révision** : `surahReviewItem` ne connaît que `num` et `sens`. Sans correction, une erreur du Défi créerait une carte injouable.
3. **Un temps écoulé n'a pas de réponse choisie** : `recordAnswer` lit `choices[chosenIndex]` et planterait. Il lui faut un cas « sans réponse », compté comme une erreur.
4. **Les scores des maquettes du Duel sont impossibles** : 75 points avec 4 bonnes réponses, alors que le maximum est 60. Les règles de la section 6 font foi.

## 5. Règles de travail : ce qui change

- **Code** : `quiz/` de chaque couche. Hors `quiz/`, seulement `DatabaseHelper` (version 10), `daily_activity` et ses cas d'usage, `service_locator.dart`, `AppRoutes`, et le titre de la page des objectifs (Q8).
- **Base** : version 10, migration depuis la version 9 testée avec des données. Contenu proposé, à détailler dans `PROPOSITION-PHASE-6.md` :
  - `quiz_duels` : date, thème, nombre de questions, scores, gagnant. Pas de prénom ;
  - `quiz_badges` : badge, date, déjà annoncé ou non ;
  - `daily_activity.duels` : nombre de Duels terminés ce jour-là.
- **Record du Défi** : calculé depuis les parties terminées, sans table.
- **Prénoms du Duel** : les derniers saisis sont proposés à nouveau (`shared_preferences`), jamais envoyés ni partagés. Vides : « Joueur 1 » et « Joueur 2 ».
- **Textes** : pack `textes` (sections `defi`, `duel`, `performances`, `badges`), méthode habituelle, en français.
- **Activation** : `defi` et `duel` sont en vague 3 et `active: false` ; Saliou les active après acceptation de la version. Mes performances n'a pas d'interrupteur : la page arrive avec la 1.8.0. Tant qu'un jeu est coupé, son badge et ses chiffres sont masqués.
- **Règles** : `regles.json` gagne `duel.chrono_s` (Q4). Une valeur absente prend celle du code.

## 6. Règles métier nouvelles

### Défi (F1)

- **Modes** : 3 vies, ou Sans faute (1 vie). Un record par mode, quels que soient le thème et le chrono.
- **Questions** : Tout mélanger, Récits ou Sourates (Q2). Jamais deux fois le même savoir dans une partie. Celles de la partie précédente viennent en dernier.
- **Tout le stock joué** : la partie se termine sur un bilan de victoire.
- **Pas de coup de pouce**, quel que soit le réglage.
- **Bonne réponse** : retour bref (environ une seconde), puis la suivante sans toucher.
- **Erreur** : FunDefiVie avec la bonne réponse et l'explication ; le chrono attend « Continuer ». La carte part en révision.
- **Chrono** : 15 secondes (`defi.chrono_s`), désactivé par défaut, réglage partagé avec FunReglages. Temps écoulé : une vie de moins et une carte en révision.
- **Fin** : score, record battu ou non, questions jouées, temps moyen, erreurs. « Nouveau record » seulement si l'ancien est **dépassé** ; une première partie à 0 n'est pas un record.
- **Technique** : la partie n'a pas de longueur connue. Figer 443 questions d'un coup serait lourd, car la partie est relue à chaque réponse. La proposition décrit un tirage par lots et la fin anticipée.

### Duel (U1)

- **Moteur à part** : `DuelMatch`, une machine à états en Dart pur, sans `recordAnswer` ni `QuizSession`. C'est ce qui garantit que le second joueur ne touche pas à la progression.
- **Écran** : portrait verrouillé et écran allumé pendant le Duel, tous deux rendus en sortant, même par le bouton retour. La moitié haute est tournée de 180° ; elle tient compte de l'encoche.
- **Départ** : prénoms, 5 ou 10 questions, Récits ou Sourates. La partie démarre quand les deux ont touché « Je suis prêt ».
- **Même question, même ordre des réponses** des deux côtés. Une réponse touchée ne se change plus. L'autre joueur ne voit pas le choix, seulement « Réponse envoyée ».
- **Rapidité** : l'heure du toucher donnée par le système, pas celle où l'app le traite.
- **Points** : +10 par bonne réponse, +5 à la plus rapide (Q5). Temps écoulé : 0.
- **Résultat** affiché 4 secondes, puis la question suivante ; la pause l'arrête aussi.
- **Pause** : bouton central, app en arrière-plan ou appel. Le chrono reprend où il était. Pendant la pause, la question est cachée des deux côtés.
- **Fin** : victoire, « Bien joué » pour l'autre, et une **égalité**, absente des maquettes. Revanche : mêmes joueurs, mêmes réglages, autres questions.
- **Arrêter** ou app fermée : rien n'est enregistré, pas de reprise.

### Mes performances (P1)

- **Entrée** : la semaine et la pastille de série de l'accueil du quiz ouvrent la page.
- **Jours de pratique** : une seule mesure, `PracticeSummary`. La série des objectifs, sans jour de grâce, n'apparaît pas ici.
- **Questions** : premières réponses en jeu, hors révision. « Du premier coup » : trouvée sans coup de pouce. « Retrouvées en révision » : bonnes réponses au premier essai en révision.
- **Calendrier** : aligné sur les jours de la semaine, du lundi au dimanche (la maquette ne l'est pas), mois précédents accessibles. Trois états (lecture et quiz, lecture, quiz), plus le jour de grâce. Un Duel compte comme quiz. Les couleurs ont toujours une légende et un libellé pour le lecteur d'écran.
- **Début du calendrier** : l'installation d'une version avec le quiz. Les jours de lecture plus anciens ne sont pas reconstruits, sinon le calendrier contredirait la série.
- **Questions par jour** : 7, 14 ou 30 jours, calculé depuis les réponses. Après une remise à zéro, le graphique repart de rien et le calendrier garde ses jours.
- **Vide** : FunPerfVide tant qu'aucun jour ne compte.

### Badges (P2)

| Badge | Seuil (`regles.badges`) | Calcul |
| --- | --- | --- |
| Une semaine | 7 | Meilleure série de jours de pratique ; un jour de grâce la garde sans l'augmenter |
| Défi réussi | plus de 10, donc 11 | Record du mode 3 vies |
| Mémoire solide | 20 | Cartes de révision maîtrisées |
| Un mois | 15 sur 30 | Jours de pratique sur 30 jours glissants, sans les jours de grâce |
| Demi-collection | 57 | Sourates complétées |
| Champion du duel | 5 | Duels gagnés par le joueur 1 |

- **Mémoire solide** : le plan dit « 20 réussies en mémorisation », l'écart 20 et `regles.json` disent « 20 maîtrisées ». C'est la révision qui compte, pas le jeu de mémorisation.
- **Vérification** : au retour sur l'accueil du quiz et à l'ouverture de Mes performances, jamais dans la transaction d'une réponse.
- La maquette écrit « 5 duels gagnés sur 10 » : le seuil est 5.

## 7. Les tâches

Estimations en jours de travail du plan, tests compris. Total : 7,5 j sans P3 (8 j avec).

### Bloc F · Défi (proposition à faire valider avant de coder)

#### F1 · Défi 3 vies (2 j)

- Base version 10, tirage commun au Défi et au Duel, partie par lots, temps écoulé, FunDefi, FunDefiQ, FunDefiVie, FunQuitDefi, FunDefiFin, record, tuile, chrono dans FunReglages, révision des 12 faits généraux.

→ **Point d'arrêt A** : un Défi perdu, un record battu et une partie avec chrono, sur simulateur.

### Bloc U · Duel

#### U1 · Duel face à face (2,5 j)

- `DuelMatch` d'abord, avec ses tests, puis FunDuel, FunDuelPret, FunDuelVis, FunDuelVisRes, FunDuelPause, FunDuelFin, revanche, tuile.

→ **Point d'arrêt B** : un Duel de 5 questions avec pause et revanche. Le simulateur n'a qu'un doigt pour les réponses simultanées : elles sont prouvées par un test, puis essayées par Saliou sur un vrai téléphone.

### Bloc P · Mes performances

#### P1 · Pages (1,5 j)

- FunPerf, FunPerfVide, FunPerfCal, FunPerfReussites, FunPerfChiffres, lien vers « Ma lecture ».

#### P2 · Badges (0,5 j)

- Calcul, `quiz_badges`, progression dans FunPerfReussites, feuille « Nouveau badge ».

→ **Point d'arrêt C** : les cinq pages, avec une base remplie et une base vide.

### Recette

#### Q6 · Recette (1 j)

- Écrans nouveaux à 320 de large et police ×2 ; Duel sur petit écran avec la plus longue question gardée ; changement de jour et de mois ; remise à zéro ; mise à jour depuis une base version 9.

→ **Point d'arrêt D** : bilan du quiz complet, captures, et ce qui reste avant chaque sortie.

## 8. Tests d'acceptation (à écrire avant le code du bloc)

Sur le vrai contenu de `dist/`, pas sur des données inventées.

| Domaine | Cas |
| --- | --- |
| Tirage | 443 savoirs, aucun doublon ; 1 000 parties sans répétition ; 10 premières de niveau 1 ; moitié récits, moitié sourates en « Tout mélanger » |
| Défi | Fin à la 3e erreur, à la 1re en Sans faute ; temps écoulé = une vie et une carte ; record battu seulement si dépassé, séparé par mode ; stock épuisé |
| Défi, sortie | Quitter garde le score ; 5 minutes d'absence ou app fermée terminent la partie ; le chrono continue en arrière-plan |
| Révision | Les 12 faits généraux sont jouables ; une erreur du Défi revient le lendemain |
| Duel, points | Les deux justes, un seul juste (premier ou second), aucun, temps écoulé, même instant ; égalité finale |
| Duel, écran | Deux touchers dans la même image sont pris tous les deux ; un second toucher ne change rien ; pause pendant une question et pendant un résultat |
| Duel, isolation | Après un Duel : aucune ligne dans `quiz_answers`, `quiz_review_cards` ni `quiz_sessions` ; la journée compte ; un Duel arrêté n'écrit rien |
| Duel, affichage | Les 132 questions de récits et les 303 de sourates tiennent ou défilent, à 320 × 640, police ×2 |
| Performances | Jour de lecture seule, de quiz seul, de Duel seul, les deux ; jour de grâce ; mois commençant un dimanche ; 29 février ; pourcentage sans réponse |
| Badges | Chaque badge juste sous son seuil, puis à son seuil ; annoncé une seule fois ; gardé quand une carte maîtrisée est ratée ; jeu coupé = badge masqué |
| Base | Migration 9 vers 10 avec des données ; remise à zéro selon Q10, sans effet sur les rappels |

## 9. Points d'arrêt

- **A**, après F1 (proposition validée avant de coder).
- **B**, après U1.
- **C**, après P1 et P2.
- **D**, après Q6 : fin du plan de développement du quiz.

Chaque point : suite complète, recette sur simulateur, captures.

## 10. Hors périmètre de la phase 6

Entretien après le dernier palier (si Q12 est validée), journal de lecture libre (Q9), Duel à distance ou sur deux téléphones, classement en ligne, partage du record ou des badges, sons d'interface, étiquettes NOUVEAU et SIGNATURE, anglais et arabe pour le quiz, autres récitateurs que Basfar, sortie sur les stores.
