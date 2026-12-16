# Proposition · bloc B de la phase 2 (V6, V5) et stockage de la question du jour (V8)

Rédigé le 16/12/2026 au point d'arrêt B. **Validé par Saliou le 16/12 : les recommandations B1 à B7 sont retenues.** Le brief (`BRIEF-PHASE-2.md`, section 0) demande de faire valider avant de coder tout ce qui touche le lecteur Mushaf, les notifications existantes et le schéma de la base. Rien de ce qui suit n'est codé.

Chaque partie finit par les questions à trancher, avec ma recommandation en premier.

## 1. V6 · Activité quotidienne, série, jour de grâce

### Ce qui existe

- La table `daily_activity` (`local_date`, `quiz_answers`, `reading_pages`, `grace_used`) est créée en v5. Le quiz y écrit déjà : `recordAnswer` incrémente `quiz_answers` dans sa transaction.
- Le lecteur Mushaf mesure le temps passé sur chaque page (`MushafReadingTracker`), mais **seulement quand un objectif est suivi** (`isTracking` exige un `goalId`). `recordPageViewed` ne fait rien non plus sans objectif. Rien ne dit donc aujourd'hui qu'une page a été lue sans objectif.

### Ce que je propose

**Le signal « page lue »** : une page est comptée quand elle reste affichée au moins **5 secondes**, avec l'app au premier plan et le Mushaf visible, qu'il y ait un objectif ou non. Je ne réutilise pas le réglage de suivi automatique des objectifs : il peut être désactivé, et il sert à valider une page d'objectif, ce qui est une autre règle.

**Ce qui change dans le lecteur** : trois appels dans `mushaf_page.dart`, rien d'autre.

| Où | Appel |
| --- | --- |
| `_handlePageViewed(page)` (déjà appelé à chaque page affichée) | `_practice.onPageShown(page)` |
| `_setAppVisible(false)` et `_setRouteVisible(false)` (app en arrière-plan, autre écran par-dessus) | `_practice.pause()` |
| `dispose()` | `_practice.dispose()` |

`_practice` est un petit objet sans Flutter, `PracticePageTimer` (dans `lib/core/reading/`). Il lance une minuterie de 5 s à chaque page affichée et annule la précédente. Quand la minuterie arrive au bout, il appelle `RecordReadingPageUseCase`, qui fait `reading_pages + 1` pour la date de `QuizClock.today()`. Le lecteur n'importe rien du quiz : le use case et son dépôt sont dans des fichiers à part, `domain/repositories/practice_activity_repository.dart` et l'implémentation dans `data/`.

**Calcul de la série** : une fonction pure, `PracticeStreak.compute`, prend les jours pratiqués (au moins une réponse ou une page), aujourd'hui et le nombre de jours de grâce par semaine (`regles.jours_de_pratique.grace_par_semaine`). Elle rend :
- `current` : la série en cours ;
- `best` : le record ;
- `week` : l'état des 7 jours de la semaine (lundi à dimanche), chacun « fait », « grâce », « manqué », « aujourd'hui » ou « à venir ».

Elle parcourt les jours en arrière depuis aujourd'hui :
- aujourd'hui sans pratique ne casse pas la série ;
- un jour manqué est comblé si sa semaine calendaire a encore un jour de grâce ;
- sinon la série s'arrête.

Rien de dérivé n'est stocké : la série se recalcule à chaque lecture, sur au plus une année de lignes. `grace_used` reste inutilisé.

**Pas de rattrapage** des jours lus avant la 1.5.0 : les séances de lecture existantes n'existent qu'avec un objectif, et leurs dates ne disent pas qu'au moins 5 s ont été passées sur une page.

**Tests** :
- la fonction pure, avec un jour manqué comblé, deux jours manqués, une semaine sans grâce restante, un jour avec seulement de la lecture, le passage de minuit et le record ;
- `PracticePageTimer` avec une horloge simulée (page tournée avant 5 s, mise en arrière-plan) ;
- les tests du lecteur et des objectifs restent verts **sans être modifiés**.

### Questions

- **B1** : un jour de grâce garde la série, mais l'ajoute-t-il au compte de « N jours » ? **Recommandation : non**, il garde la série sans l'allonger (par exemple 5 jours, un jour de grâce, puis 6 jours).
- **B2** : est-ce que 5 secondes sur une page suffisent pour que « la journée compte » ? **Recommandation : oui**. C'est assez court pour quelqu'un qui lit une page, et assez long pour ignorer les pages qu'on fait défiler.
- **B3** : rattraper les jours lus avant la 1.5.0 ? **Recommandation : non** (voir plus haut).

## 2. V5 · Planificateur de notifications commun

### Ce qui existe

- `ReadingReminderService.sync()` appelle `ReminderScheduler.cancelAll()`, que `LocalNotificationsReminderScheduler` traduit en `_plugin.cancelAll()` : **toutes** les notifications de l'app sont supprimées à chaque changement d'objectif.
- Les identifiants des rappels de lecture vont de 0 à 10 079 (`jour × 1440 + minute`, sur 7 jours).
- Le flux `taps` est écouté par `ReadingGoalsLifecycle` : toute charge utile qui n'est pas `goal:<id>` ouvre la page des objectifs. Une notification du quiz y mènerait donc aussi.
- Le toucher qui a lancé l'app passe par un flux « broadcast » : il est perdu si personne n'écoute encore au moment où il arrive.

### Ce que je propose

**Un seul propriétaire du plugin** : `AppNotifications` (`lib/core/services/app_notifications.dart`), enregistré une fois dans `service_locator.dart`. Il :
- initialise le plugin une seule fois ;
- demande la permission ;
- planifie une notification ;
- annule par fonctionnalité ;
- répartit les touchers.

**Fonctionnalités et identifiants** :

| Fonctionnalité | Identifiants | Préfixe de la charge utile | Canal Android |
| --- | --- | --- | --- |
| Lecture | 0 à 19 999 (inchangés, 0 à 10 079 utilisés) | aucun (`goal:…`, `goals`, inchangés) | `reading_reminders` (inchangé) |
| Quiz | 20 000 à 20 999 | `quiz:` (par exemple `quiz:qdj`) | `quiz_reminders`, nom « Quiz » |

`cancelFeature(feature)` lit les notifications en attente (`pendingNotificationRequests`) et n'annule que celles de la plage de la fonctionnalité.

**Ce qui change pour la lecture** : seulement `LocalNotificationsReminderScheduler`, qui devient un adaptateur de `AppNotifications` pour la fonctionnalité « lecture » :
- son `cancelAll()` n'annule plus que les rappels de lecture (le nom est gardé pour ne pas toucher à l'interface `ReminderScheduler` ni à ses tests ; la documentation le dit) ;
- son `taps` ne laisse passer que les charges utiles sans préfixe `quiz:`.

`ReadingReminderService`, `ReadingGoalsLifecycle` et `reading_reminder_service_test.dart` ne changent pas.

**Ce que le quiz aura** : un adaptateur `QuizReminderScheduler`, même interface, fonctionnalité « quiz », utilisé par V11.

**Toucher qui lance l'app** : `AppNotifications` garde ce toucher et le donne au premier abonné de sa fonctionnalité, même si cet abonné arrive après. Aujourd'hui, ce toucher peut se perdre si personne n'écoute encore. Le changement corrige donc aussi la lecture.

**Limite d'iOS (64 notifications en attente)** : la lecture en planifie 7 par heure de rappel différente, le quiz au plus 7 (une par jour sur 7 jours). Pas de budget à faire respecter en 1.5.0. Je l'écris dans le code pour qui ajoutera une troisième fonctionnalité.

**Tests** (faux plugin) :
- planifier le quiz puis resynchroniser la lecture garde la notification du quiz, et l'inverse ;
- un toucher `quiz:` ne va pas à la lecture, un toucher `goal:` ne va pas au quiz ;
- un toucher reçu avant tout abonné est délivré au premier abonné de sa fonctionnalité ;
- les tests existants de `ReadingReminderService` passent sans modification.

### Questions

- **B4** : garder le nom `cancelAll()` dans l'interface de la lecture (avec un sens réduit) plutôt que de le renommer ? **Recommandation : oui**, cela laisse le service et les tests de la lecture intacts. Le renommer obligerait à modifier un test existant.
- **B5** : nom du canal Android du quiz, visible dans les réglages du téléphone ? **Recommandation : « Quiz »**, écrit dans le code comme « Reading reminders » pour la lecture. Ce n'est pas un texte d'écran du quiz.

## 3. Stockage de la question du jour (V8)

### Le besoin

La même question toute la journée, la même dans la notification planifiée d'avance et sur l'écran. Le choix d'un jour est figé dès qu'une notification l'utilise ou que le jour arrive.

### Ce que je propose

**Une table, en base version 6** :

```sql
CREATE TABLE IF NOT EXISTS quiz_daily_picks (
  local_date TEXT PRIMARY KEY,   -- YYYY-MM-DD
  question_id TEXT NOT NULL,     -- variante 1 au moment du choix
  knowledge_key TEXT NOT NULL,   -- recit:<fait_id>
  created_at INTEGER NOT NULL    -- ms UTC
);
```

- **Migration** : `if (oldVersion < 6)` crée la table. Les utilisateurs de la 1.4.1 passent de 4 à 6 d'un coup (la v5 n'est jamais sortie). La migration ne touche aucune autre table. Test : une base v4 avec objectifs, puis une base v5 avec une partie en cours, migrées sans perte.
- **Choix** : quand l'accueil, l'écran ou le planificateur de rappels demande la question d'une date, on lit la ligne. S'il n'y en a pas, on choisit (règle de la section 6 du brief) et on l'écrit avec `INSERT OR IGNORE` : deux demandes simultanées gardent le même choix. Le planificateur demande les 7 prochains jours.
- **Question retirée** : une question choisie puis retirée est remplacée, mais seulement pour un jour pas encore joué.
- **La partie** : une partie de sorte `qdj` (nouvelle valeur de `QuizSessionKind`, la colonne `kind` est du texte : pas de changement de schéma), `ref` = la date, une question. Elle est créée à l'ouverture de FunQdj, ce qui fige l'ordre des choix. **Quitter avant de répondre** n'enregistre ni réponse ni activité. La partie reste ouverte et on la reprend telle quelle le même jour (un coup de pouce déjà utilisé reste compté, comme dans une manche).
- **Relecture** : la réponse se relit dans `quiz_answers` à travers la partie `qdj` du jour.
- **Remise à zéro (V12)** : la table est vidée avec le reste de la progression.

**Autre option écartée** : garder les choix dans les préférences (`shared_preferences`), sans migration. Plus simple, mais hors de la base : la remise à zéro et les tests sur vraie base ne les verraient pas, et deux écritures simultanées pourraient choisir deux questions différentes.

**Manche rapide** : même principe, une sorte de partie `rapide`, sans table.

**Indicateurs simples** (« rappel déjà proposé », « médaille déjà vue ») : dans `shared_preferences`, préfixés `quiz_`. La remise à zéro les efface aussi.

### Questions

- **B6** : stocker les choix de la question du jour dans une table en base v6 ? **Recommandation : oui** (voir plus haut).
- **B7** : quitter FunQdj avant de répondre garde la partie ouverte, avec ses coups de pouce déjà utilisés, pour la reprendre telle quelle le même jour ? **Recommandation : oui**. Le dossier dit « rien n'est enregistré » : c'est vrai de la réponse et du jour validé, pas de l'ordre des choix.

## Hors `quiz/`, récapitulatif

| Fichier | Changement |
| --- | --- |
| `lib/presentation/views/mushaf_page.dart` | 3 appels à `PracticePageTimer` (V6) |
| `lib/core/reading/practice_page_timer.dart` | nouveau (V6) |
| `lib/core/services/app_notifications.dart` | nouveau (V5) |
| `lib/core/services/reading_reminder_service.dart` | `LocalNotificationsReminderScheduler` devient un adaptateur de `AppNotifications` (V5) |
| `lib/service_locator.dart` | enregistrements (V5, V6) |
| `lib/data/datasources/database_helper.dart` | version 6, `if (oldVersion < 6)` (V8) |

Ordre de travail une fois validé : V6, V5, puis le bloc C (V9, V8 avec la table, V10, V7, V14).
