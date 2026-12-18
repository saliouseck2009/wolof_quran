# Proposition E1 · Après l'écoute

Statut : **à valider par Saliou avant toute modification du lecteur audio existant**. Rédigée le 18/12/2026 après le point B de `BRIEF-PHASE-3.md`. Le bloc A et la base v7 ont déjà été validés ; E1 demande un accord distinct pour le signal du lecteur. Aucune dépendance ni migration nouvelle.

## 1. Signal « verset écouté » dans le lecteur

Ajouter à `AudioPlayerService` un flux public `verseCompleted` de petits événements immuables `(surah, ayah, reciterId, playbackRevision)`, sans référence au quiz. Le service émet une fois quand le lecteur a réellement franchi la fin d'un fichier de verset : transition automatique de `just_audio` vers l'index suivant, ou état `completed` pour le dernier verset / un verset isolé. Il reconstitue le numéro à partir du segment courant et de `firstAyahNumber` (les playlists peuvent traverser plusieurs sourates). Une recherche, « suivant », un changement de piste, une pause, une interruption, une erreur de lecture et la simple ouverture de l'écran n'émettent rien. Un nouvel événement après une répétition complète est possible ; le consommateur déduplique.

Le point d'émission sera lié aux transitions natives (`positionDiscontinuityStream`, raison `autoAdvance`, puis `ProcessingState.completed` pour le dernier élément) et non à un seuil de position observé par l'interface : le flux doit aussi fonctionner en arrière-plan. Une petite fonction pure convertira l'ancien index global et le segment en référence de verset, avec tests aux limites de sourate. Le signal sera diffusé avant que le lecteur ne réinitialise son état à la fin. `dispose()` fermera le flux. Les flux et commandes existants du tafsir garderont leur comportement ; `QuranAudioHandler` n'a pas besoin de publier un événement quiz.

## 2. Passages et questions

Un `QuizListeningPassageTracker`, abonné au flux à l'initialisation de l'audio, forme des séquences de versets consécutifs de la même sourate, sans doublon. Il clôt un passage après cinq versets ou à la fin de la sourate (Q6), et refuse une nouvelle carte moins de 30 minutes après la précédente. Il prépare les deux questions depuis le pack `epreuve` avant toute carte : formats A et B sur des versets distincts, aucun verset interrogé dans les sept derniers jours ; si moins de deux questions valides existent, aucune carte. L'identifiant du passage et les deux identifiants de question restent figés.

Le stockage utilise **la table v7 existante** `quiz_listening_passages` : `pending` après création, `started` quand « Répondre » est ouvert, `completed` au bilan, `pending` encore après « Plus tard ». `next_ayah` garde le point de reprise. Les réponses passent par les tables de parties et cartes de révision existantes ; les clés restent `epreuve:<s>:<v>:<A|B>`. Après relancement de l'app, la carte en attente est relue. Le suivi des versets ne suspend jamais le tafsir.

Le pack `epreuve` fait 1,84 Mo JSON. Avant d'arrêter sa stratégie de lecture, chronométrer son chargement sur le simulateur dédié. S'il dépasse 300 ms, construire un index local par sourate chargé à la demande dans l'espace du quiz, sans nouveau schéma ni téléchargement distinct.

## 3. Écrans et reprise du tafsir

Afficher la carte « Après l'écoute » dans `SurahFullscreenPlayer` quand un passage `pending` existe, avec « Répondre » et « Plus tard ». La tuile de l'accueil du quiz donne accès à ce même passage ; sans passage, elle ouvre le lecteur avec l'indication du brief. `FunEcoute` montre deux questions via le moteur du quiz. Pendant les réponses, le tafsir continue. Le coup de pouce « Réécouter le verset N en wolof » prend un bail court du `AudioCoordinator`, joue le verset de quiz puis rend le tafsir **en pause** ; « Retirer une réponse » suit le contrat de progression habituel.

`FunEcouteFin` affiche le score, les versets retrouvés et « Reprendre l'écoute au verset N ». Cette dernière action seule cherche `next_ayah` dans la playlist de tafsir encore chargée et relance la lecture ; si le média a changé, elle ouvre la bonne sourate dans le lecteur puis demande une reprise explicite. Les panneaux de résultat et `FunQVerset` proposent « Écouter l'explication en wolof » uniquement quand la sourate de tafsir est déjà téléchargée (Q10), via le lecteur existant.

Fichiers hors `quiz/` envisagés : `lib/core/services/audio_player_service.dart` pour le flux et la recherche de reprise ; `lib/presentation/widgets/audio/surah_fullscreen_player.dart` pour la carte ; `lib/service_locator.dart` pour l'abonnement ; `lib/core/navigation/app_routes.dart` pour les écrans. Leur liste exacte sera notée dans le journal. Aucun changement de `DatabaseHelper`, du schéma, des notifications, du manifeste source ni des maquettes.

## 4. Vérifications et ordre

1. Tests du signal avec lecteur contrôlé : auto-avance, dernier verset, playlist multi-sourates, recherche/saut/pause sans émission, répétition dédupliquée par le tracker.
2. Tests de passage : cinq versets, fin de sourate, délai de 30 minutes, absence de question, A/B sur des versets distincts, exclusion des sept derniers jours, « Plus tard » puis reprise après redémarrage.
3. Mesure du pack `epreuve` ; écrans et navigation ; tests de reprise au bon verset avec faux lecteur, sans pause du tafsir pendant une réponse.
4. `fvm flutter analyze`, `fvm flutter test`, puis recette sur une copie temporaire du dépôt. Point d'arrêt C du brief après le parcours sur simulateur ou, si son interface reste inaccessible, avec la limite explicitement notée.

## Validation demandée

Merci de valider ou corriger : **(1)** le signal de fin de verset fondé sur les transitions natives et indépendant du quiz ; **(2)** la carte dans le lecteur plein écran, avec passage `pending` conservé après « Plus tard » ; **(3)** la règle de reprise : le tafsir continue pendant les questions, le coup de pouce le rend en pause, le bouton final seul le relance au verset suivant. Aucun code E1 touchant `AudioPlayerService` ou l'écran du lecteur ne commence avant cet accord.
