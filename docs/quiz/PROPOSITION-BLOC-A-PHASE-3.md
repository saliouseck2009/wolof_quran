# Proposition du bloc A · Phase 3

Statut : **à valider par Saliou avant tout code audio ou migration de base**. Rédigée le 17/12/2026 à partir de `BRIEF-PHASE-3.md`, des flows 4, 6 et 14, du rapport audio et du code actuel. Les décisions Q1 à Q10 du journal sont reprises telles quelles. Aucune dépendance nouvelle.

## 1. Coordinateur et lecteur de tafsir (A0)

`AudioCoordinator` dans `lib/core/services/` sera le propriétaire des transferts de lecture. Il recevra une interface étroite vers le tafsir (`AudioPlayerService`) et une interface vers `QuizRecitationPlayer`, afin de tester le protocole avec de faux lecteurs. `QuizRecitationPlayer` utilisera un second `just_audio.AudioPlayer`, sans `audio_service` ni notification multimédia. Le `QuranAudioHandler` et le mini-lecteur continueront à représenter uniquement le tafsir.

### Entrées proposées dans `AudioPlayerService`

- `captureQuizHandoff()` : renvoie un instantané immuable (identité du média, sourate, verset, index de playlist, position exacte dans le segment, état lecture/pause) et met le tafsir en pause si nécessaire. L'appel est sérialisé avec les autres transferts du coordinateur. Le lecteur actuel possède déjà `currentPlayingAudio`, `currentPlaylistIndex`, `currentPosition`, `nativePlaying` et `pause()` ; l'instantané doit combiner ces valeurs sans perdre l'index réel de la source.
- `restoreQuizHandoff(snapshot, {required bool resume})` : n'agit que si le même média et la même playlist sont encore chargés. En pratique, une simple pause conserve la position native, donc aucune reconstruction de playlist ni recherche n'est prévue. Si l'utilisateur a changé ou arrêté le tafsir entre-temps, le coordinateur abandonne l'ancien instantané. `resume: false` laisse le tafsir en pause, même s'il jouait auparavant. `resume: true` le relance seulement sur action explicite de l'utilisateur.
- Pour « Reprendre l'écoute au verset N » (E1), un appel dédié devra viser le verset sur la playlist de tafsir chargée, puis relancer la lecture. Il sera proposé avec l'événement du lecteur avant E1 ; A0 ne modifiera pas la logique de navigation des versets.

`requestQuizAudio()` renverra un bail à libérer une seule fois. Le premier bail capture et suspend le tafsir ; les demandes suivantes partagent la suspension, sans écraser l'instantané initial. `releaseQuizAudio({resume: false})` arrête le lecteur du quiz et rend le tafsir quand le dernier bail se termine. Les appels sont sérialisés pour qu'un appui rapide sur lecture, fermeture et reprise ne crée pas deux lecteurs actifs. Un état observable (`tafsir`, `quiz`, `interrupted`) servira aux écrans.

La pause du tafsir est visible dans sa notification via les flux existants de `AudioPlayerService`. Pendant que le quiz détient le bail, une commande « lecture » du casque ou de la notification ne doit pas relancer le tafsir par-dessus le quiz : le coordinateur bloquera cette reprise dans `QuranAudioHandler` ou au point d'entrée du service, après vérification du chemin le plus court. Une commande « pause » arrête la récitation du quiz. L'événement `AudioSession` (interruption ou casque débranché) suspend aussi `QuizRecitationPlayer` ; une fin d'interruption ne relance aucun des deux lecteurs automatiquement. Le tafsir garde le comportement actuel hors bail.

Pour Après l'écoute, répondre aux questions n'acquiert aucun bail : le tafsir continue. Le coup de pouce « Réécouter le verset » prendra un bail temporaire, puis rendra la main en pause au point conservé. L'action de reprise du bilan est la seule qui appelle `resume: true` avec le verset suivant. Le signal « verset écouté » et la carte du lecteur restent une proposition distincte, à valider avant E1.

**Tests A0** : faux lecteurs avec deux demandes concurrentes ; position et verset conservés ; rendu en pause par défaut ; reprise uniquement explicite ; changement de média pendant le quiz ; interruption et casque débranché ; commande du casque pendant le bail. Les tests existants du lecteur et de `QuranAudioHandler` restent verts sans modification de leurs attentes.

## 2. Base v7 proposée (A2, A4, D1, E1)

La migration reste additive dans `QuizSchema.createVersion7()` et `DatabaseHelper` (`schemaVersion = 7`, `if (oldVersion < 7)`). Une base créée directement en v7 reçoit les mêmes tables. Les anciennes tables et les données de lecture sont préservées. Les instants sont des millisecondes UTC, les jours locaux des `TEXT YYYY-MM-DD`. Les écritures utilisent `INSERT OR IGNORE` puis `UPDATE` quand nécessaire, pour SQLite d'Android 7.

| Table | Colonnes et contraintes proposées | Usage |
| --- | --- | --- |
| `quiz_audio_cache` | `cache_key TEXT PRIMARY KEY` (`reciter:bitrate:surah:ayah`), `reciter_id`, `bitrate_kbps`, `surah`, `ayah`, `relative_path`, `bytes`, `source` (`everyayah` / `islamic_network`), `verified_at`, `last_used_at` ; index sur `last_used_at` | Index des fichiers validés, place utilisée, vidage. Le chemin est relatif au dossier de cache de l'app. |
| `quiz_audio_download_queue` | `id TEXT PRIMARY KEY`, `cache_key`, `group_id`, `purpose` (`series`, `prefetch`, `level`, `heard`), `priority`, `wifi_only`, `state` (`queued`, `running`, `waiting`, `failed`), `attempts`, `next_attempt_at`, `created_at`, `updated_at` ; unicité de `(cache_key, purpose, group_id)` et index sur `(state, priority, next_attempt_at)` | Reprise des lots et des extraits. Au démarrage, `running` redevient `queued`. Un fichier validé sort de la file. |
| `quiz_listening_passages` | `id TEXT PRIMARY KEY`, `surah`, `start_ayah`, `end_ayah`, `next_ayah`, `status` (`pending`, `started`, `completed`, `dismissed`), `question_ids_json`, `content_version`, `created_at`, `updated_at`, `completed_at` ; index sur `(status, created_at)` | Passage Après l'écoute en attente, y compris après « Plus tard ». Les questions sont figées avant d'afficher la carte. |
| `quiz_devine_stats` | `(mode, level) PRIMARY KEY`, `best_score`, `best_streak`, `qualifying_streak`, `updated_at` | Records séparés pour écoute et lecture et progression de niveau. Les réponses détaillées restent dans `quiz_sessions` / `quiz_answers`. |
| `quiz_devine_confusions` | `mode`, `excerpt_id`, `correct_surah`, `chosen_surah`, `wrong_count`, `last_wrong_at` ; clé primaire `(mode, excerpt_id, chosen_surah)` | Liste « À réécouter tranquillement ». |

Les quatre premiers champs de la clé du cache sont également stockés séparément pour les requêtes et le diagnostic. La présence d'une ligne **ne prouve pas** que le fichier est encore valide : avant lecture, vérifier existence, taille et en-tête MP3 ; pour EveryAyah, comparer à `tailles_basfar_32`. Un fichier invalide et sa ligne sont supprimés avant de relancer le téléchargement. Après contrôle du téléchargement, écrire `*.part`, renommer vers le chemin définitif, puis écrire l'index. Un fichier final sans ligne (arrêt entre renommage et transaction) peut être revérifié et réindexé. Le vidage supprime d'abord la file et les lignes, puis les fichiers du répertoire dédié au quiz ; il ne touche jamais aux sourates de tafsir téléchargées.

La file ne stocke aucune URL : elle la reconstruit depuis le pack `audio`, ce qui permet de corriger les sources à distance. Un téléchargement interrompu ou un `*.part` est jeté au redémarrage ; il repart du début. Les 3 essais au plus et le délai croissant du brief s'appliquent par source ; après deux CDN indisponibles, la question reste jouable en lecture et n'est pas enregistrée comme erreur. Les lots de fond attendent le Wi-Fi par défaut ; les extraits nécessaires à la série utilisent tout réseau, selon la section 6 du brief.

`quiz_listening_passages` et les deux tables Devine sont proposées dès v7 pour éviter une migration supplémentaire au milieu de la phase. Leur logique sera implémentée en D1 et E1, après les points d'arrêt prévus. La définition du signal « verset écouté » et son branchement au lecteur restent soumis à la validation distincte d'E1.

**Tests de migration** : création neuve v7 ; migrations v4, v5 et v6 vers v7 ; objectifs, rappels de lecture et progression du quiz inchangés ; contraintes d'unicité ; reprise des tâches `running` ; fichier final sans index ; nettoyage d'un fichier tronqué. Aucune requête réseau réelle dans `fvm flutter test`.

## 3. Séquence après validation

1. A0 : coordinateur et interfaces minimales avec tests de transfert.
2. A1 : client Dio dédié, connexion réutilisée, 4 transferts au plus, annulation et délais.
3. A2 : migration v7, validation et cache atomique.
4. A3 : secours Islamic Network et lecture d'extrait sans basmala ajoutée.
5. A4 : file persistante et règles de réseau.
6. Point d'arrêt A : tests et écoute sur simulateur de 1:1, 2:1, 9:1 et 18:10 depuis une copie du dépôt.

## Validation demandée

Merci de valider ou corriger : (1) le contrat du coordinateur, avec rendu du tafsir en pause par défaut ; (2) les cinq tables et la migration additive v7 ; (3) la règle de reprise explicite du tafsir et le traitement des commandes du casque pendant une récitation du quiz. Aucun code touchant l'audio ou la base ne commence avant cet accord.
