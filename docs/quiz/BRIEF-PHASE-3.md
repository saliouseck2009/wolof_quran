# Brief Claude Code : quiz de Coran Wolof, phase 3 (version 1.6.0)

Rédigé le 17/12/2026, après la phase 2 (`BRIEF-PHASE-2.md`, journal : « Point d'arrêt D et fin de la phase 2 »). Ce brief prend la suite des deux précédents : les règles de travail de `BRIEF-CLAUDE-CODE.md` (section 3) et de `BRIEF-PHASE-2.md` (section 5) restent valables, sauf ce qui est écrit ici. Il couvre les tâches A0 à A6, E1 et D1 à D3 du plan. M4 (mise à jour des maquettes) revient à Saliou.

## 0. Comment travailler avec ce brief

1. Lis ce brief, puis le journal (décisions de la phase 2, risques), puis les flows 4, 6 et 14 de `plan/dossier-implementation-detaillee.md` et `audio/rapport-audio.md`.
2. **Avant la première tâche**, vérifie les prérequis (section 2) et les réponses aux questions (section 3) dans le journal. Une question sans réponse quand une tâche en dépend : applique la recommandation et note-la dans « Décisions à valider ».
3. Une tâche à la fois, dans l'ordre de la section 7. Pour chaque tâche : lire les fichiers cités et les maquettes (PNG puis HTML), coder, tester, `fvm flutter analyze` sans nouvel avertissement, `fvm flutter test` vert, journal à jour, commit.
4. **À faire valider avant de coder** : le coordinateur audio (A0), parce qu'il touche le lecteur principal (`AudioPlayerService`, `audio_service`) ; tout changement du schéma de la base (version 7) ; l'événement « passage écouté » ajouté au lecteur (E1). Propositions dans `docs/quiz/PROPOSITION-BLOC-<x>.md`, puis accord de Saliou.
5. Arrête-toi aux points d'arrêt (section 9), sauf si Saliou demande d'enchaîner. Ce que Saliou doit faire lui-même va dans `A-FAIRE-SALIOU.md` ; une action bloquante lui est signalée tout de suite.

**Ordre de priorité des sources** : ce brief > les briefs précédents > les décisions du journal > `plan/plan-implementation.md` (décisions du 15/12 : Devine sans son, progression écoute / lecture séparée) > `plan/dossier-implementation-detaillee.md` (flows 4, 6, 14, écarts 4, 5, 7, 11, 12, 15, 16, 19) > les maquettes. **Les maquettes des lignes 4 et 14 ne sont pas à jour** des décisions du 15/12 (M4) : le plan fait foi (voir section 6).

## 1. Objectif de la 1.6.0

L'audio entre dans le quiz : un service de récitation (Basfar, verset par verset, avec cache et source de secours), un coordinateur qui partage l'audio avec le lecteur de tafsir, **Après l'écoute** (la signature du quiz : des questions sur les versets qu'on vient d'écouter, sans couper l'écoute) et **Devine la sourate** (10 extraits récités, trouver la sourate). Aucun jeu n'attend le son pour être jouable.

**Phase 3 terminée quand** :
1. Une série de Devine se joue en ligne, puis en mode avion une fois les extraits en cache.
2. Les deux sources injoignables : l'app propose « Continuer en lecture » et la série se termine en lecture.
3. Après 5 versets de tafsir écoutés, la carte Après l'écoute apparaît dans le lecteur ; on répond aux 2 questions pendant que l'écoute continue ; « Reprendre l'écoute au verset N » relance le tafsir au bon endroit.
4. Après une partie de Devine, le tafsir reprend là où il était.
5. Une erreur de Devine ou d'Après l'écoute revient en révision le lendemain, jouable avec ou sans son.
6. Un fichier tronqué n'entre jamais dans le cache.

`fvm flutter analyze` et `fvm flutter test` passent.

## 2. Prérequis

- **Phase 2 sur `feat/quiz`**, contenu `20261217-e99c68fa` ou plus récent en ligne.
- **Correctifs ANR d'`audio_service`** (1.4.1) : ils sont dans `main` (PR #29). Vérifie qu'ils sont aussi dans `feat/quiz` avant de toucher au lecteur ; sinon, préviens Saliou.
- **Fichiers hors quiz** modifiés ou non suivis (`README.md`, fichiers iOS, `Claude outputs/`, `docs/assistant-vocal-propositions.md`) : toujours laissés tels quels.
- **Non bloquant pour coder, bloquant pour la sortie** : conditions d'Islamic Network et d'EveryAyah (L3, le mail est rédigé, voir Q1). À reporter dans `A-FAIRE-SALIOU.md`.

## 3. Questions à trancher (réponses dans le journal)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | Sources de la récitation : EveryAyah n'autorise pas explicitement la redistribution, AlQuran.cloud autorise « stream, embed and download » pour un usage personnel et éducatif. | L'app télécharge chaque verset directement depuis le CDN, sur le téléphone de l'utilisateur, et ne republie rien. On code ainsi ; Saliou envoie le mail (L3) avant la sortie. |
| Q2 | Débit de la récitation. | 32 kbit/s (`audio.recitateurs[].debit_quiz`) : 28 Mo pour les 582 versets de Devine, 455 Mo pour tout le Coran. |
| Q3 | Passage au niveau suivant de Devine (le plan dit « calculé sur plusieurs séries et des extraits variés »). | Deux séries d'affilée à 8/10 ou plus (`regles.jeux.devine.passage_niveau_suivant`) sur le niveau, chacune avec au moins 7 extraits jamais joués à ce niveau. Une série sous 5/10 au niveau moyen ou difficile fait redescendre d'un niveau. |
| Q4 | Extraits à exclure en lecture silencieuse (nom de la sourate, lettres isolées partagées) : le contenu n'a pas de champ. | Calcul dans le code : un extrait est exclu s'il commence au verset 1 d'une des 29 sourates à lettres isolées, ou si son texte (sans voyelles) contient le nom arabe de la sourate. Liste des extraits exclus produite par un test, à relire par Saliou. |
| Q5 | Détecter le son du téléphone coupé (recette : « bascule en lecture silencieuse »). | Pas de détection automatique (peu fiable sur iOS) : la bascule « Écouter / Lire en silence » est toujours visible. |
| Q6 | Après l'écoute : quand un verset compte comme écouté, et quel délai entre deux cartes ? | Un verset compte quand son segment de tafsir est joué jusqu'au bout. Carte après 5 versets consécutifs écoutés dans la séance (`regles.jeux.apres_ecoute.versets_min`) ou à la fin de la sourate (écart 5) ; au plus une carte par passage, et 30 minutes au moins entre deux cartes. |
| Q7 | Téléchargement par juz (FunAudioJuz, section juz de FunAudioStockage). | En phase 5, avec la Mémorisation. FunAudioStockage de la 1.6.0 : place utilisée, lots de Devine, options, vider le cache. |
| Q8 | Les cartes de révision de Devine et de l'épreuve (aujourd'hui la révision ne sait jouer que les récits). | Devine : le même extrait, deux autres mauvaises réponses, avec le son s'il est disponible, sinon en lecture. Épreuve : la même question avec de nouvelles mauvaises réponses sur le même verset (écart 7). |
| Q9 | Où garder l'index du cache audio, la file de téléchargement, les passages en attente d'Après l'écoute et les records de Devine ? | Base version 7 (tables proposées avant de coder, voir A2, A4, E1, D1). Les fichiers audio restent dans le dossier de l'app. |
| Q10 | « Écouter le tafsir » dans les panneaux de résultat et FunQVerset (`TODO(A0)` depuis le prototype). | Ajouté en 1.6.0 : joue le segment wolof du verset de référence si la sourate est téléchargée ; sinon la puce n'apparaît pas (pas de téléchargement imposé depuis le quiz). |

## 4. Ce qui existe

**Dans le quiz (phases 1 et 2)** — à réutiliser :
- moteur de question indépendant des jeux (`QuizGameCubit`, `QuizQuestionView` avec `QuizQuestionChrome` : en-tête, panneau de résultat, coups de pouce, vibrations) ;
- partie sauvegardée et transaction unique (`recordAnswer`), cartes par `KnowledgeKey` (le contrat accepte déjà `epreuve:<s>:<v>:<A|B>` et `devine:<s>:<ecoute|lecture>`), `QuizGameParams.sendsToRevision` ;
- `QuizFeatures` (capacités de l'app ∩ `regles`), `QuizTextKeys` (toutes les clés vérifiées par un test), pluriels par paires de clés, élision « d’ » ;
- `AppNotifications`, `QuizSettings` (préférences), accueil du quiz avec tuiles masquées par `QuizFeatures`, révision avec `playableDueCards` ;
- tests : `QuizGameHarness`, `quiz_page_harness.dart`, `quiz_small_screen_test.dart` (320 de large, police ×2) à étendre aux nouveaux écrans.

**Dans l'app** — à connaître avant A0 :
- `AudioPlayerService` (`lib/core/services/audio_player_service.dart`, 1 300 lignes) : un seul `AudioPlayer` (just_audio) derrière `audio_service` (`QuranAudioHandler`), session `music`, interruptions et casque gérés ; lecture du **tafsir wolof** verset par verset (`playAyah`, `playSurahPlaylist`, `playAyahRange`, segments par verset avec leurs durées), `PlayingAudioInfo.verseNumber` donne le verset en cours.
- Le tafsir d'une sourate doit être **téléchargé** pour être joué (`AudioDownloadQueueService`, fenêtre « Audio non disponible. Veuillez d'abord télécharger la sourate »).
- Mini-lecteur global (`GlobalMiniPlayerShell`, `SurahMiniPlayerCubit`).
- Dépendances déjà là : `just_audio`, `audio_session`, `connectivity_plus`, `audio_service`, `dio`. Aucune nouvelle dépendance prévue.

**Contenu** :
- pack `audio` : `recitateurs` (Basfar par défaut, modèles d'URL EveryAyah `{SSSAAA}` et Islamic Network `{N}`), `lots` (33, dont `devine-facile` / `moyen` / `difficile`, refs et tailles), `tailles_basfar_32` (taille exacte de chaque verset) ;
- pack `devine` : 335 extraits `{id, sourate, debut, fin, niveau, note}` ;
- pack `epreuve` : 11 284 questions `{id, s, v, f: A|B, c: [3 refs], ok, p}` et `textes_fr` (1,8 Mo ouvert : mesurer le chargement, voir E1) ;
- `regles` : `jeux.devine` (10 questions, passage 8), `jeux.apres_ecoute` (2 questions, 5 versets), `audio` (4 téléchargements en parallèle, 10 extraits pour la première partie, Wi-Fi seulement par défaut).

## 5. Règles de travail : ce qui change

- **Périmètre hors `quiz/`** élargi, et seulement à :
  - `AudioPlayerService` et `QuranAudioHandler`, pour le coordinateur (A0) et l'événement « verset écouté » (E1), après validation ;
  - l'écran du lecteur de tafsir, pour la carte Après l'écoute (E1) ;
  - `DatabaseHelper`, pour la version 7 si elle est validée ;
  - `service_locator.dart`, `AppRoutes`.

  Chaque modification hors `quiz/` est listée dans le journal avec son fichier. Les tests existants du lecteur et de l'audio restent verts sans être modifiés.
- **Réseau** : HTTPS seulement, aucune modification de sécurité réseau Android ou iOS. Tests réseau avec de faux clients (`HttpClientAdapter`), jamais de vrais téléchargements dans `fvm flutter test`.
- **Écoute de contrôle (D3)** : sur simulateur ou appareil, depuis une copie du dépôt (comme avant).
- **Vagues** : Devine est en vague 2, Après l'écoute en vague 1 dans `regles.json`. Le code ajoute les deux aux capacités ; l'activation de la vague 2 est une action de Saliou après acceptation par les stores (`A-FAIRE-SALIOU.md`).

## 6. Règles métier nouvelles

### Récupérer un verset (service audio)

1. Clé de cache : récitateur + débit + `sourate:verset`. Fichier présent **et** taille égale à `tailles_basfar_32` : lecture locale.
2. Sinon EveryAyah (`modele_url_quiz`). Échec (délai, HTTP ≠ 200, `Content-Type` non audio, taille différente du catalogue, en-tête MP3 absent) : Islamic Network (`modele_url_secours`, `N` = position globale 1 à 6 236), contrôlé avec la taille annoncée par le serveur.
3. Deuxième échec : verset indisponible pour la partie ; le jeu passe en lecture ou affiche FunAudioErreur. **Un échec audio ne pénalise jamais le joueur** : la question n'est pas comptée.
4. Écriture atomique (fichier temporaire puis renommage) ; un fichier invalide en cache est supprimé avant une nouvelle tentative.
5. Au plus `regles.audio.telechargements_paralleles` téléchargements à la fois.

### Coordinateur audio (A0)

- Un seul propriétaire de « qui parle » : le lecteur de tafsir (`audio_service`) ou le quiz (un second `AudioPlayer` just_audio, sans notification).
- Le quiz qui joue une récitation **met le tafsir en pause et garde sa position** ; à la sortie du quiz (ou à la fin d'Après l'écoute), il la rend : le tafsir reprend en pause au même verset et à la même position, ou en lecture si c'est « Reprendre l'écoute au verset N ».
- Après l'écoute : le tafsir continue pendant les questions ; « Réécouter le verset N en wolof » le met en pause, joue le segment, puis lui rend la main.
- Interruptions (appel, autre app), casque débranché, commandes du casque : la règle de l'app reste celle du tafsir ; pendant une récitation du quiz, une interruption met la récitation en pause.

### Devine la sourate

- **Série** : 10 extraits (`regles.jeux.devine.questions`) du niveau courant, jamais joués d'abord, sans répéter une sourate dans la série.
- **Lecture d'un extrait** : versets `debut` à `fin` enchaînés sans blanc (just_audio `ConcatenatingAudioSource`), **jamais de basmala ajoutée** ; récitation seule.
- **Mauvaises réponses (écart 11)** : 2 sourates de longueur proche ou du même juz, jamais la même deux fois de suite dans la série.
- **Niveaux (écart 12, Q3)** : facile, puis moyen, puis difficile.
- **Sans son (décision du 15/12, remplace le dossier)** : pas de bascule automatique. Son indisponible : l'app **propose** « Continuer en lecture » ; la progression et les cartes sont **séparées** pour l'écoute et la lecture (`devine:<s>:ecoute`, `devine:<s>:lecture`). En lecture, l'extrait s'affiche en arabe et les extraits exclus (Q4) ne sont pas tirés.
- **Records** : meilleure série d'affilée et meilleur score sur 10, par mode (écoute / lecture). Confusions : la sourate prise pour une autre (pour « À réécouter tranquillement »).
- Erreur → carte de révision ; une question au son indisponible ne compte pas.

### Après l'écoute

- **Événement** : le lecteur de tafsir signale chaque verset joué jusqu'au bout (sourate, verset). Le quiz forme des passages de versets consécutifs (Q6).
- **Questions** : 2 (`regles.jeux.apres_ecoute.questions`) tirées du pack `epreuve` parmi les versets du passage, formats A (arabe → traduction) et B (traduction → arabe), jamais A et B du même verset, en évitant un verset interrogé dans les 7 derniers jours. Aucune question pour ces versets : pas de carte.
- **Carte dans le lecteur** (FunLecteur) : « Répondre » ou « Plus tard » ; « Plus tard » garde le passage en attente, repris par la tuile de l'accueil.
- **Bilan** (FunEcouteFin, écart 6) : les versets retrouvés (référence et début de la traduction), « Reprendre l'écoute au verset N » (le verset qui suit le passage), lien vers un récit lié quand un récit cite ces versets.
- Tuile Après l'écoute sans passage en attente (écart 19) : ouvre le lecteur avec « Écoute un passage, les questions arrivent ensuite ».

### Téléchargements et réseau

| Quoi | Quand | Réseau |
| --- | --- | --- |
| Extraits de la série (environ 0,8 Mo) | À l'ouverture de Devine, s'ils manquent | Tout réseau, sans demander |
| Extraits suivants de la série | Pendant le jeu (2 d'avance) | Tout réseau |
| Lot du niveau courant, puis des suivants | En arrière-plan, après la première partie | Wi-Fi seulement par défaut (`regles.audio.wifi_seulement_par_defaut`, réglage) |
| Versets écoutés ailleurs | Au moment de l'écoute | Gardés si « Garder les versets écoutés » |

La file reprend au lancement suivant ; elle s'arrête sans Wi-Fi quand le réglage le demande.

**Ménager les CDN (décision du 17/12)** : Saliou voulait éviter de télécharger verset par verset. Vérifié le 17/12 : pour Basfar, EveryAyah ne sert que des fichiers par verset (ou un zip de 456 Mo pour tout le Coran) ; Islamic Network sert des sourates entières seulement à 128 kbit/s (Al-Baqara : 115 Mo, la version 32 kbit/s est refusée) ; aucun repère de temps par verset n'existe pour Basfar, donc on ne peut pas découper un extrait dans un fichier de sourate. On garde donc les fichiers par verset, mais regroupés :
- on télécharge par extrait ou par lot (jamais au fil de la lecture, sauf « Garder les versets écoutés ») ;
- une seule connexion réutilisée (HTTP/2, keep-alive), au plus 4 fichiers à la fois, une courte pause entre deux lots en arrière-plan ;
- un fichier valide du cache n'est jamais redemandé ; un échec attend avant de réessayer (délai croissant, 3 essais au plus) ;
- ordre de grandeur : environ 17 fichiers pour une série, 582 fichiers (28 Mo) pour tout Devine, une seule fois par téléphone.

Si EveryAyah autorise un jour la redistribution (question à ajouter au mail L3), des paquets par niveau hébergés dans `wolof_quran_content` pourront remplacer cette file sans toucher au reste : le cache garde la même clé.

## 7. Les tâches

Estimations en jours, tests compris. Total : 17,5 j (réestimation de T9 : 17 j ; +0,5 j pour la révision des cartes Devine et épreuve, Q8).

### Bloc A · Service audio (proposition à faire valider avant de coder)

Proposition `PROPOSITION-BLOC-A-PHASE-3.md` : le coordinateur (A0) et ses points d'entrée dans `AudioPlayerService`, les tables de la base v7 (cache, file de téléchargement), la reprise du tafsir.

#### A0 · Coordinateur audio commun (1,5 j)

- `AudioCoordinator` (dans `lib/core/services/`) : `requestQuizAudio()` (pause du tafsir, position gardée), `releaseQuizAudio({resume})`, état observable. `QuizRecitationPlayer` : son propre `AudioPlayer`, sans `audio_service`.
- **Tests** : faux lecteurs ; pause et reprise au même verset et à la même position ; interruption pendant une récitation ; le tafsir n'est jamais repris en lecture sans demande.

#### A1 · Client de téléchargement (1 j)

- Dio dédié (délai de connexion 10 s, de réception 30 s), connexion réutilisée, au plus 4 téléchargements en parallèle, nouvel essai avec délai croissant (3 au plus), annulation.
- **Tests** : faux adaptateur ; parallélisme borné ; annulation.

#### A2 · Validation et cache (1 j)

- Contrôles de la section 6 ; écriture atomique ; index du cache (table v7 ou fichiers, selon la proposition) ; calcul de la place utilisée ; vidage.
- **Tests** : fichier tronqué refusé, réponse HTML refusée, taille fausse refusée, fichier invalide en cache supprimé puis retéléchargé.

#### A3 · Source de secours et enchaînement (1,5 j)

- Bascule EveryAyah → Islamic Network (`N` calculé avec le package `quran`, vérifié sur 1:1 = 1, 2:1 = 8, 114:6 = 6236) ; lecteur d'extrait qui enchaîne les versets sans blanc.
- **Tests** : bascule transparente ; second échec = verset indisponible ; table `N` sur les 6 236 versets.

#### A4 · File de téléchargement et réseau (1,5 j)

- File persistée (lots, extraits d'avance), reprise au lancement, `connectivity_plus` (Wi-Fi, données, aucun), réglage « Seulement en Wi-Fi » respecté, première partie comprise.
- **Tests** : reprise après redémarrage ; attente du Wi-Fi ; données mobiles quand le réglage est coupé.

→ **Point d'arrêt A** : tests, plus écoute sur simulateur de 1:1, 2:1 (pas de basmala), 9:1, 18:10.

### Bloc B · Devine la sourate

#### D1 · Tirage, niveaux, mauvaises réponses (2 j)

- Pack `devine` chargé (`DevineRepository`), série (section 6), niveaux (Q3), mauvaises réponses (écart 11), filtre de lecture (Q4, avec la liste des exclus en test), records et confusions (stockage selon la proposition), sorte de partie `devine`, cartes `devine:<s>:<mode>`.

#### A5 · Écrans audio (2 j)

- FunAudioPrep (progression en Mo, « Commencer · bientôt prêt », « Jouer en silence en attendant »), FunAudioSilence **remplacé par la proposition « Continuer en lecture »** (décision du 15/12 ; maquette M4 à venir), FunAudioErreur (« Réessayer », « Lire le verset », question non comptée).

#### D2 · Écrans de Devine et mode lecture (1,5 j)

- FunDevine (compteur, série, bascule « Écouter / Lire en silence », lecteur avec onde dessinée, temps, « Rejouer », 3 réponses avec numéro, nom, nom arabe), FunDevineOk, FunDevineOups (envoi en révision), FunDevineFin (score, meilleure série, record, grille, « À réécouter tranquillement »).
- Tuile Devine sur l'accueil du quiz (visible avec la vague 2).

#### Révision des nouvelles cartes (0,5 j)

- `RevisionVariant` étendu : Devine et épreuve (Q8) ; FunRevQ joue l'extrait ou affiche l'arabe.

→ **Point d'arrêt B** : une série jouée sur simulateur, en ligne puis en mode lecture.

### Bloc C · Après l'écoute (proposition à faire valider pour l'événement du lecteur)

#### E1 · Après l'écoute (3 j)

- **Proposition** : l'événement « verset écouté » dans `AudioPlayerService` (un flux, sans dépendance au quiz) et la carte dans l'écran du lecteur ; table v7 des passages en attente.
- Chargement du pack `epreuve` : **mesurer** le temps de lecture du pack (1,8 Mo) sur simulateur ; s'il dépasse 300 ms, index par sourate chargé à la demande.
- Carte FunLecteur, FunEcoute (coups de pouce « Réécouter le verset N en wolof » et « Retirer une réponse »), FunEcouteFin, tuile Après l'écoute (passages en attente, écart 19), cartes `epreuve:<s>:<v>:<A|B>`.
- « Écouter le tafsir » dans les panneaux de résultat et FunQVerset (Q10).
- **Tests** : passage formé après 5 versets ; pas de carte sans question ; « Plus tard » garde le passage ; reprise au bon verset (faux lecteur) ; répondre ne met pas le tafsir en pause.

→ **Point d'arrêt C** : sur simulateur, tafsir écouté, carte, 2 questions pendant l'écoute, reprise au verset suivant.

### Bloc D · Réglages et recette

#### A6 · Réglages audio (0,5 j)

- FunReglages : groupe « Récitation » (récitateur Basfar, sans « Changer » tant qu'il est seul, écart 16 ; « Hors connexion » → FunAudioStockage), réglage « Sons » toujours masqué (Q6 de la phase 2 : les sons viennent quand le coordinateur est en place, à décider avec Saliou).
- FunAudioStockage sans la section juz (Q7) : place utilisée, lots de Devine, « Seulement en Wi-Fi », « Garder les versets écoutés », « Vider le cache audio » avec confirmation.

#### D3 · Écoute de contrôle et tests réseau (1 j)

- Écoute de 1:1, 2:1, 9:1, 18:10 et de débuts de sourate ; durées comparées entre les deux sources.
- Réseau lent (la première partie de Devine démarre en moins de 10 s ou propose la lecture), mode avion, fichier tronqué, EveryAyah coupé.
- `quiz_small_screen_test.dart` étendu aux nouveaux écrans ; recette de la liste du dossier (réseau et son).

→ **Point d'arrêt D** : bilan, captures, réestimation des phases 4 à 6.

## 8. Tests attendus (récapitulatif)

| Domaine | Cas |
| --- | --- |
| Coordinateur | Pause et reprise du tafsir au même endroit ; interruption ; jamais de reprise en lecture non demandée |
| Cache | Tronqué, HTML, taille fausse refusés ; invalide supprimé ; écriture atomique ; place utilisée |
| Sources | Bascule transparente ; second échec non pénalisant ; `N` sur 6 236 versets |
| File | Reprise après redémarrage ; Wi-Fi seulement ; parallélisme borné |
| Devine | Série sans doublon ; niveaux ; mauvaises réponses ; exclus en lecture ; écoute et lecture séparées ; records |
| Après l'écoute | Passage de 5 versets ; pas de carte sans question ; « Plus tard » ; reprise au bon verset ; épreuve A et B jamais sur le même verset |
| Révision | Cartes Devine et épreuve jouables avec et sans son |
| Affichage | Nouveaux écrans à 320 de large, police ×2 |

## 9. Points d'arrêt

- **A**, après A0 à A4 (proposition validée avant de coder) : tests et écoute de contrôle.
- **B**, après D1, A5, D2 et la révision : série sur simulateur, en ligne et en lecture.
- **C**, après E1 (proposition validée avant de coder) : Après l'écoute sur simulateur.
- **D**, après A6 et D3 : bilan et réestimation.

## 10. Hors périmètre de la phase 3

Rappels et invocations (phase 4), collection, épreuve complète et médaille de sourate, mémorisation et téléchargement par juz (phase 5), Défi, Duel, badges, Mes performances (phase 6), autres récitateurs que Basfar, sons d'interface tant que Saliou n'a pas décidé, sortie sur les stores.
