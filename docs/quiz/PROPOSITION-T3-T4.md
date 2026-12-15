# Proposition T3 (base v5) et T4 (contrat de progression)

Rédigé le 15/12/2026 par Claude Code, à valider par Saliou **avant d'écrire le code** (brief, section 0.4 et tâches T3, T4). Rien de ce document n'est encore codé. Les questions à trancher sont regroupées à la fin.

## T3 · Base locale version 5

### Principes

- `DatabaseHelper` passe de la version 4 à la version 5. Les nouvelles tables sont créées dans `_createTables` (installation neuve) et dans `_onUpgrade` sous `if (oldVersion < 5)` (mise à jour). Les tables existantes ne sont pas touchées.
- Style du fichier existant : un instant est un `INTEGER` en millisecondes UTC (comme `created_at` des objectifs de lecture), et non une date ISO comme le proposait le brief. Un jour local est un `TEXT` `YYYY-MM-DD` (`LocalDate.toIso()`).
- Les données qui ne servent pas aux requêtes (instantané des questions, règles figées, résultat) sont des colonnes `*_json`. Elles se lisent en entier avec la partie, et un nouveau jeu n'aura pas besoin d'une nouvelle colonne.
- SQLite d'Android 7 (minSdk 24) est en version 3.9. Je n'utilise donc pas `INSERT … ON CONFLICT DO UPDATE` (3.24). J'utilise `INSERT OR IGNORE` suivi d'un `UPDATE`, dans la même transaction. Les index partiels (3.8) sont utilisables.

### Tables

**`quiz_sessions`** : une partie (manche ou révision), avec son instantané.

| Colonne | Type | Rôle |
| --- | --- | --- |
| `id` | TEXT PK | uuid v4 |
| `kind` | TEXT NOT NULL | `manche`, `revision` (plus tard `question_du_jour`, `manche_rapide`…) |
| `ref` | TEXT NOT NULL | id de manche (`m-musa-2`) ; `revision` pour une révision |
| `content_version` | TEXT NOT NULL | version du contenu au lancement |
| `rules_json` | TEXT NOT NULL | règles figées : paliers, palier de retour, règle de l'indice, règles d'étoiles |
| `params_json` | TEXT NOT NULL | paramètres du jeu pour le moteur : coups de pouce permis, envoi en révision, nouvelle tentative après erreur |
| `items_json` | TEXT NOT NULL | liste ordonnée des questions, chacune avec son instantané (voir plus bas) |
| `queue_json` | TEXT NOT NULL | ordre de jeu : liste de `[item_index, attempt]`. Au départ `[[0,1],[1,1],…]` ; une nouvelle tentative en révision y insère `[i,2]` |
| `position` | INTEGER NOT NULL | index dans `queue_json` de la prochaine question à jouer |
| `streak` | INTEGER NOT NULL | série en cours (« x2 », « 3 d'affilée ») |
| `pending_help_json` | TEXT | coups de pouce déjà utilisés sur la question en cours : `{"removed_choice":2,"verse_shown":true}` ; remis à vide à chaque réponse |
| `status` | TEXT NOT NULL | `in_progress`, `completed`, `abandoned` |
| `result_json` | TEXT | à la fin : étoiles, nombre de réponses seul / avec aide / à revoir |
| `created_at`, `updated_at` | INTEGER NOT NULL | ms UTC |
| `completed_at` | INTEGER | ms UTC |

Index : `UNIQUE (kind, ref) WHERE status = 'in_progress'`. Il garantit une seule partie en cours par manche (et une seule révision en cours) au niveau de la base, pas seulement dans le code.

Instantané d'un élément de `items_json` :

```json
{"question_id": "musa-MS05-v2", "knowledge_key": "recit:musa-MS05", "game": "recits",
 "reformulated": true,
 "question": "…", "choices": [{"text": "…", "correct": false}, …],
 "explanation": "…", "link": {"surah": 20, "ayah": 17, "ayah_end": 18},
 "hint": {"surah": 20, "ayah": 17} | null,
 "context": {"recit_id": "musa", "manche_id": "m-musa-2"}}
```

Les choix y sont **déjà dans l'ordre affiché** (mélangés à la création de la partie). Une reprise relit cet instantané et jamais le pack. Le contexte sert à FunRevFin pour afficher le nom arabe et le titre après la réponse.

**`quiz_answers`** : une ligne par tentative, jamais modifiée.

| Colonne | Type | Rôle |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `session_id` | TEXT NOT NULL | |
| `item_index` | INTEGER NOT NULL | index dans `items_json` |
| `attempt` | INTEGER NOT NULL | 1, ou 2 pour la nouvelle tentative de révision |
| `question_id` | TEXT NOT NULL | |
| `knowledge_key` | TEXT NOT NULL | |
| `game` | TEXT NOT NULL | jeu où la réponse a été donnée (`recits`, `revision`) |
| `outcome` | TEXT NOT NULL | `alone`, `with_help`, `wrong` |
| `help_json` | TEXT NOT NULL | coups de pouce utilisés |
| `chosen_index` | INTEGER NOT NULL | index du choix touché, dans l'ordre affiché |
| `duration_ms` | INTEGER | |
| `answered_at` | INTEGER NOT NULL | ms UTC |
| `local_date` | TEXT NOT NULL | jour local au moment de la réponse |

`UNIQUE (session_id, item_index, attempt)`, plus un index sur `knowledge_key` et un sur `local_date`.

**`quiz_review_cards`** : une carte par connaissance.

| Colonne | Type | Rôle |
| --- | --- | --- |
| `knowledge_key` | TEXT PK | `recit:musa-MS13` |
| `game` | TEXT NOT NULL | jeu d'origine de la connaissance (`recits`) |
| `step_index` | INTEGER NOT NULL | palier courant, à partir de 0 (0 = palier « 1 jour » avec les règles actuelles) |
| `due_date` | TEXT NOT NULL | échéance, jour local |
| `mastered` | INTEGER NOT NULL DEFAULT 0 | |
| `mastered_date` | TEXT | |
| `last_question_id` | TEXT | dernière variante montrée |
| `last_wrong_date` | TEXT | pour « Tu les avais manquées mardi » |
| `lapses` | INTEGER NOT NULL DEFAULT 0 | nombre d'erreurs |
| `created_at`, `updated_at` | INTEGER NOT NULL | ms UTC |

Index : `(mastered, due_date)` pour compter les cartes dues.

**`quiz_manche_results`** : comme le brief (`manche_id` PK, `recit_id`, `best_stars`, `last_stars`, `completed_count`, `first_completed_at`, `last_completed_at`). Une manche est débloquée quand la précédente a une ligne.

**`daily_activity`** : comme le brief (`local_date` PK, `quiz_answers`, `reading_pages`, `grace_used`). La table est commune ; la lecture du Mushaf l'alimentera plus tard (V6).

### Testabilité

- `DatabaseHelper` est un singleton qui ouvre toujours `quran_downloads.db`. J'ajoute une seule méthode marquée `@visibleForTesting`. Elle ouvre une base avec la fabrique et le chemin qu'on lui donne, et les mêmes `version`, `_createTables` et `_onUpgrade`. Le comportement de l'app ne change pas.
- La source de données du quiz reçoit une fonction qui donne la base (`Future<Database> Function()`), et non `DatabaseHelper`. Les tests lui passent une base `sqflite_common_ffi`.
- Pour le test de migration, je fige le schéma v4 actuel dans `test/support/quiz/schema_v4.sql`, extrait d'une base créée par le code d'aujourd'hui. Le test crée une base v4 avec des objectifs de lecture, l'ouvre en v5, puis vérifie que les objectifs sont intacts et que les tables du quiz existent.
- Ajouts en `dev_dependencies`, tous deux autorisés par le brief : `sqflite_common_ffi` et `fake_async`.

## T4 · Contrat de progression (domaine pur, sans base ni Flutter)

### Types

- **`KnowledgeKey`** : une chaîne typée, avec des constructeurs nommés. `recit(factId)` donne `recit:musa-MS13`. Plus tard viendront `epreuve(sourate, verset, A|B)`, `devine(sourate, ecoute|lecture)` et `sourate(factId)`, sans changer le schéma. Le préfixe donne le jeu d'origine.
- **`AnswerOutcome`** : `alone`, `withHelp`, `wrong`. Il se calcule à partir de « juste ou non » et des coups de pouce utilisés (« Retirer une réponse » ou « Voir le verset »).
- **`HelpUsage`** : `removedChoice` (index ou null) et `verseShown`.
- **`ProgressRules`** : les règles figées dans une partie, avec `toJson` et `fromJson`. Ce sont les paliers, le palier de retour, la règle de l'indice et les règles d'étoiles. Elles sont construites depuis `QuizRules` au lancement.
- **`ReviewCard`** : les champs de la table.

### Planificateur (`ReviewScheduler.apply`)

Entrées : la carte existante (ou aucune), la clé, l'issue, le contexte (`inRevision`, `isRetry`), le jour local (`LocalDate`) et les règles figées. Sortie : la nouvelle carte, ou « pas de changement ».

| Événement | Effet |
| --- | --- |
| Erreur hors nouvelle tentative (manche, révision, plus tard question du jour) | Carte créée ou remise au palier de retour (`erreur_retour_palier`, 1 → index 0). Échéance : aujourd'hui + ce palier (demain). `lapses + 1`, `last_wrong_date` = aujourd'hui. Une carte maîtrisée redevient active. Jamais de doublon : la clé est primaire. |
| Bonne réponse hors révision | Aucun effet |
| Révision, seul | Palier suivant, échéance = aujourd'hui + nouveau palier. Seul au dernier palier (21) : carte maîtrisée, elle ne revient plus. |
| Révision, avec aide | Si `indice_meme_palier` : même palier, échéance = aujourd'hui + ce palier |
| Nouvelle tentative (attempt 2) | Enregistrée dans `quiz_answers`, aucun effet sur la carte |

Carte due : non maîtrisée et `due_date ≤ aujourd'hui`. Les échéances sont des `LocalDate` calculées en jours calendaires (`addDays`), jamais des durées.

Contrôle avec la règle d'acceptation : erreur lundi → due mardi ; seul mardi → palier 3 jours, due vendredi ; avec aide mardi → reste au palier 1 jour, due mercredi ; maîtrisée → ne revient plus.

### Autres règles pures

- **Variante en révision** : la v2 si elle est utilisable, avec `reformulated = true` (« Formulée autrement ») ; sinon la v1, sans l'étiquette ; sinon `null` (carte ignorée et journalisée). Les retraits sont déjà enlevés par `RecitsCatalog`, donc `musa-MS13` donne `musa-MS13-v1`.
- **Mélange des choix** : un `Random` injecté (graine fixe dans les tests). Il donne l'ordre affiché, figé dans l'instantané. La v1 montrée en révision est remélangée.
- **Place de la nouvelle tentative** : au moins 2 autres questions entre les deux (insertion à `position + 3`), sinon en fin de file. Une seule fois par élément : une erreur à la tentative 2 ne réinsère rien.
- **Étoiles** : calculées sur la première tentative de chaque question de la manche. Au moins une erreur → 1 ; aucune erreur et au moins une aide → 2 ; tout seul → 3. Rejouer garde le maximum (`best_stars`), `last_stars` garde la dernière note.
- **Déblocage** : la manche 1 est toujours ouverte ; la manche N l'est dès que la manche N-1 a été terminée au moins une fois, quelle que soit sa note.
- **Série** : +1 à chaque bonne réponse, remise à 0 à une erreur (voir la question 2).

### Enregistrement d'une réponse (pour T6, conséquence du schéma)

Une seule transaction :

1. Insérer la ligne de `quiz_answers`. Si elle existe déjà (même partie, élément et tentative), ne rien faire de plus et renvoyer l'issue déjà enregistrée.
2. Mettre à jour la carte (planificateur).
3. Ajouter 1 à `daily_activity` du jour local.
4. Mettre à jour la partie : position + 1, série, coups de pouce remis à vide, et en révision insertion éventuelle de `[i,2]` dans `queue_json`.
5. Si c'est la dernière question d'une manche : terminer la partie et calculer les étoiles, puis mettre à jour `quiz_manche_results`, ce qui débloque la manche suivante.

### Tests prévus

- **T4** (purs) : chaque ligne du tableau du planificateur et la règle d'acceptation sur une semaine simulée ; pas de doublon ; maîtrise au palier 21 ; nouvelle tentative sans effet ; variantes (v2 avec étiquette, `musa-MS13` en v1 sans étiquette, carte sans variante ignorée) ; étoiles 3 / 2 / 1 et meilleure note ; déblocage ; place de la nouvelle tentative (file courte et file longue) ; règles relues depuis `ProgressRules.fromJson` ; changement des paliers du pack sans effet sur une partie déjà lancée.
- **T3** (`sqflite_common_ffi`) : création neuve en v5 (toutes les tables et index) ; migration v4 → v5 avec des objectifs de lecture conservés ; contrainte d'unicité des réponses ; une seule partie en cours par manche.

## Questions pour Saliou

1. **Instants en millisecondes** (`INTEGER`) comme le reste de `DatabaseHelper`, au lieu des dates ISO du brief : d'accord ?
2. **Série « d'affilée »** : les bonnes réponses avec un coup de pouce comptent-elles ? Je propose que oui (seule une erreur casse la série). Dans les maquettes, la série « x2 » passe à « 3 d'affilée » après une bonne réponse seul, ce qui ne tranche pas.
3. **`indice_meme_palier` à `false`** (cas absent aujourd'hui) : je propose de traiter alors une réponse avec aide comme une réponse seul.
4. **Nouvelle tentative en révision** : même instantané, choix dans le même ordre, ou remélangés ? Je propose de remélanger : sinon la position seule donnerait la réponse, que FunOups vient de montrer.
5. **File `queue_json`** au lieu d'insérer un deuxième élément dans `items_json` : `items_json` reste ainsi immuable une fois la partie créée. D'accord ?
