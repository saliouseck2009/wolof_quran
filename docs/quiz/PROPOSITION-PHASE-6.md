# Proposition technique · Phase 6

Statut : **validée par Saliou le 22/12/2026**. Rédigée le même jour à partir de `BRIEF-PHASE-6.md` (Q1 à Q13 validées le 22/12), du code actuel et du contenu `20261222-aeb12e3d`. Aucune dépendance nouvelle. Les choix qui ne sont pas dans le brief sont repris à la fin.

## 1. Base version 10

Migration additive `QuizSchema.createVersion10()`, appelée par `create` et par `if (oldVersion < 10)`. Pas d'UPSERT.

| Table | Colonnes | Usage |
| --- | --- | --- |
| `quiz_duels` | `id` (clé), `played_at`, `local_date`, `theme`, `question_count`, `score_1`, `score_2`, `correct_1`, `correct_2` | Une ligne par Duel terminé. Le gagnant se déduit des scores. Pas de prénom |
| `quiz_badges` | `badge` (clé), `earned_at`, `announced_at` | Badge acquis pour toujours ; `announced_at` vide tant que la feuille n'a pas été montrée |
| `daily_activity` | nouvelle colonne `duels`, 0 par défaut | La journée compte (Q7) |

- **Jour de pratique** : `practicedDaysSince` accepte aussi `duels > 0`. Rien d'autre ne change dans le calcul de la série.
- **Record du Défi** : meilleur nombre de bonnes réponses des parties `defi` terminées, par mode. Pas de table.
- **Remise à zéro** (Q10) : elle vide `quiz_duels` et `quiz_badges`, sauf « Une semaine » et « Un mois ». `daily_activity` est gardée, comme aujourd'hui.

## 2. Défi : une partie sans longueur connue

Une partie est figée dans `quiz_sessions` et relue à chaque réponse. Les 443 questions pèsent environ 240 Ko : les figer d'un coup alourdirait chaque réponse et garderait 240 Ko par partie jouée.

- **Tirage par lots de 30** (environ 18 Ko). Quand il reste 5 questions, le lot suivant s'ajoute à la partie, sans aucun savoir déjà présent.
- **Référence** : `3_vies` ou `sans_faute`. Thème, chrono et record à battre sont figés dans `context_json`.
- **Vies** : nouveau paramètre `lives` de `QuizGameParams`, absent des autres jeux. La réponse qui prend la dernière vie termine la partie **dans la même transaction** : fermer l'app juste après ne fait pas perdre le score.
- **Quitter** : `finishEarly` retire les questions non jouées et termine la partie. Sans aucune réponse, la partie est abandonnée et ne compte pas.
- **App fermée** : la partie restée ouverte est terminée avec son score à la prochaine ouverture du quiz.
- **Temps écoulé** : `recordAnswer` accepte une réponse absente, enregistrée `chosen_index = -1` et comptée comme une erreur. Un toucher et la fin du chrono au même moment : le premier traité gagne, l'autre est ignoré.
- **Chrono en arrière-plan** (Q3) : calculé sur l'heure, pas sur un compteur que le système arrête.

## 3. Tirage commun au Défi et au Duel

`QuestionPool`, en Dart pur, avec un tirage injecté : récits (variante 1) et sourates (numéro, nom, sens, 12 faits généraux), sans les 27 doublons.

- **Doublons** : les 21 `sourates-NNN-sens` sont reconnus à leur identifiant, les 6 numéros à leur texte, identique à celui de `num-NNN-v1`. Aucune liste à tenir à la main.
- **Faits généraux en révision** : clé `sourate:sourates-basmala`. On repose **la même question**, réponses mélangées, et pas la variante 2. Dans ce groupe, la variante 2 demande souvent autre chose : `sourates-longue` passe de « quelle sourate a le plus de versets ? » à « combien de versets compte Al-Baqarah ? ».
- Ces clés commencent par `sourate:`, comme les savoirs. La collection cherche des clés exactes : elles n'y comptent pas, et un test le garantit.

## 4. Duel : aucun lien avec la progression

- **`DuelMatch`** : machine à états en Dart pur (prêts, question, résultat, pause, fin). Elle reçoit les touchers avec leur heure et calcule points et gagnant.
- **Temps** : horloge du système qui n'avance que vers l'avant, pour qu'un changement d'heure ne fausse rien. L'heure retenue est celle du doigt posé, pas celle du traitement.
- **Une seule écriture**, à la fin : la ligne `quiz_duels` et `daily_activity.duels`, en une transaction. L'identifiant du Duel empêche de le compter deux fois.
- **Isolation** : `DuelMatch` n'a pas accès à `QuizProgressRepository`. L'écriture passe par un `DuelRepository` séparé.
- **Revanche** : les questions déjà vues depuis l'ouverture du Duel sont écartées tant qu'il en reste assez.
- **Portrait** : verrouillé pendant le Duel, puis rendu. Un iPad en écran partagé peut ignorer ce verrou : la page reste alors coupée en haut et en bas, et défile si besoin.

## 5. Mes performances

- **`PerformanceRepository`** (lecture seule) : réponses par jour, premières réponses, trouvées sans aide, retrouvées en révision, cartes maîtrisées, duels gagnés. Des requêtes groupées, pas de table de cumul.
- **Hors révision** : les réponses de révision portent déjà `game = 'revision'`.
- **Calendrier** : lu mois par mois dans `daily_activity`. Le jour de grâce vient de `PracticeSummary`, étendu pour donner tous les jours de grâce de la série et pas seulement ceux de la semaine.
- **Lecture** : `ReadingStatsCalculator` sans modification.
- **« Ma lecture »** (Q8) : seul `statsTitle` change dans les trois fichiers de traduction.

## 6. Badges

- **`CheckBadgesUseCase`** calcule les six progressions, ajoute les badges atteints (`INSERT OR IGNORE`) et renvoie ceux à annoncer. `announced_at` s'écrit quand la feuille s'affiche.
- **« Un mois »** : on cherche 15 jours sur 30 dans tout l'historique, pas seulement les 30 derniers jours. Sinon, quelqu'un qui lit sans ouvrir le quiz pourrait le manquer.
- **Seuils** lus dans `regles.badges`, valeurs du code si une valeur manque. Relever un seuil à distance ne retire pas un badge acquis.

## 7. Règles à distance

`regles.json` gagne une valeur : `jeux.duel.chrono_s: 20`. `QuizRules` lit en plus `defi.vies`, `defi.chrono_s`, `defi.chrono_par_defaut`, `duel.points_juste`, `duel.bonus_rapidite` et `badges`, déjà dans le fichier mais ignorés aujourd'hui. Une valeur absente ou absurde prend celle du code. `defi` et `duel` restent `active: false`.

## 8. Fichiers touchés hors `quiz/`

`DatabaseHelper` (version 10), `daily_activity` (source, dépôt), `PracticeSummary`, `service_locator.dart`, `AppRoutes`, `statsTitle` dans les trois `app_*.arb` et leurs fichiers générés.

## 9. Tests écrits avant le code

- Les cas « Tirage », « Défi », « Révision » et « Base » de la section 8 du brief avant F1 ; « Duel » avant U1 ; « Performances » et « Badges » avant P1 et P2.
- Migration de v9 à v10 avec une épreuve en cours, des médailles et des jours de pratique.
- Partie de Défi de plus de 30 questions : lot ajouté, aucune répétition, position gardée.
- Après un Duel complet, le contenu de `quiz_answers`, `quiz_review_cards` et `quiz_sessions` est identique à celui d'avant.

## 10. Risques

- **Réponses simultanées** : un test envoie deux touchers dans la même image, mais seul un vrai téléphone à deux joueurs dira si c'est agréable.
- **Moitié haute et encoche** : le haut de l'écran devient le bas de la page du second joueur. À regarder sur simulateur dès les premiers écrans.
- **Lecteur d'écran** : le Duel, chronométré et à deux, sera peu praticable avec VoiceOver ou TalkBack. Le Défi reste jouable, son chrono est facultatif.

## Validation demandée

Ce qui n'était pas dans le brief :

1. **Défi par lots de 30 questions**, au lieu de tout figer au départ.
2. **Faits généraux en révision** : la même question, jamais la variante 2.
3. **« Un mois »** cherché dans tout l'historique.
4. **Un temps écoulé** enregistré `chosen_index = -1`.

Et, comme prévu : la base version 10 et `duel.chrono_s: 20` dans `regles.json`.
