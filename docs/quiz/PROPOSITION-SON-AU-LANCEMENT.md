# Ne plus couper la musique à l'ouverture de l'app

Proposition du 24/12/2026, **validée par Saliou et codée le même jour**. Reste l'essai sur iPhone (`FICHE-ESSAI.md`, « L'audio des autres apps »).

## 1. Avant le changement

Quelqu'un écoute de la musique ou un podcast et ouvre Coran Wolof : **son audio s'arrête, sans qu'il ait rien lancé**, et ne reprend pas tout seul.

Au lancement, l'app réclame le son du téléphone, à deux endroits, depuis mai 2026 (commit `104b11a`) :

- **Android et iOS** : `session.setActive(true)` dans `_configureAudioSession()` (`lib/core/services/audio_player_service.dart`), appelé par `initializeBackgroundAudio()` juste après `runApp`, à chaque démarrage complet ;
- **iOS, en plus** : `setActive(true)` dans `ios/Runner/AppDelegate.swift`, avant même Flutter.

Ces appels ne servent à rien à ce moment : `just_audio` réclame déjà le son à chaque lecture (`play()`), pour le tafsir comme pour la récitation du quiz.

**Un second défaut vient de là.** Si l'app est ouverte pendant un appel, Android lui refuse le son, mais la bibliothèque `audio_session` croit l'avoir obtenu. Jusqu'au redémarrage de l'app, le tafsir joue alors par-dessus la musique et ne se met plus en pause quand on débranche le casque.

## 2. Le changement

Préparer le son au lancement, ne le prendre qu'à la lecture :

1. `audio_player_service.dart` : retirer `await session.setActive(true)`. La configuration et l'écoute des interruptions et du casque restent.
2. `AppDelegate.swift` : retirer `setActive(true)`. La catégorie `.playback` reste.

Deux lignes. L'ordre du démarrage ne bouge pas (`initialize()`, puis `AudioService.init`), et il y a un appel natif de moins : rien qui rappelle les blocages (ANR) de la 1.4.1.

## 3. Mesuré sur Android

Émulateur Android 16 créé pour l'essai, une petite app de musique qui respecte les règles d'Android, et deux versions de l'app construites dans une copie jetable : l'ancien code, et le même sans l'activation au lancement.

| Situation | Avant | Après |
| --- | --- | --- |
| Musique en cours, on ouvre l'app | **la musique s'arrête** | la musique continue |
| On lance le tafsir | la musique s'arrête | pareil |
| Pause et lecture par les touches média, app en arrière-plan | marche | pareil |
| Appel pendant le tafsir | pause, puis reprise | pareil |
| Une autre app prend le son, puis on relance le tafsir depuis l'arrière-plan | marche | pareil |
| App ouverte pendant un appel, puis musique, puis tafsir | **les deux jouent ensemble** | la musique s'arrête |
| Casque débranché après ce cas | **le tafsir continue** | le tafsir se met en pause |
| Tafsir lancé **pendant** un appel | joue par-dessus l'appel | **premier appui sans effet**, le second joue |
| Récitation du quiz, musique en fond | non essayé | la musique s'arrête à la récitation, pas avant |
| Récitation du quiz pendant un tafsir | non essayé | le tafsir se met en pause, et peut reprendre |

## 4. Risques

- **Tafsir** : faible. Après la première lecture, l'app est dans le même état qu'avant ce changement.
- **Commandes de la notification** : faible. Elles n'apparaissent qu'après une première lecture, lancée dans l'app ; le son est donc déjà pris. C'est important, car depuis Android 15 une app en arrière-plan ne peut pas toujours le réclamer.
- **Appel téléphonique** : une seule différence, lancer le tafsir pendant l'appel (tableau). Le second appui garde le défaut du paragraphe 1 jusqu'au redémarrage. Je propose de l'accepter : c'est rare, et le corriger demande de toucher à la lecture elle-même.
- **Récitation du quiz** : faible. `QuizRecitationPlayer` réclame le son tout seul. Aucun changement dans ce fichier, ni dans les sons courts du quiz.
- **iPhone : pas vérifié.** Le simulateur ne gère pas le partage du son entre apps. La documentation d'Apple dit que c'est l'activation, et non la catégorie, qui coupe les autres apps. À essayer sur l'iPhone 13 : musique puis ouverture de l'app, tafsir écran verrouillé avec passage à la sourate suivante, appel, casque, et un éventuel petit retard à la toute première lecture.

Ne change pas : quand le tafsir se termine, la musique de l'autre app ne reprend pas toute seule.

## 5. Vérifications

- `test/core/services/audio_player_service_session_test.dart` : au lancement, le son est configuré mais jamais réclamé ; une interruption et le débranchement du casque mettent toujours en pause. Le premier test échoue avec l'ancien code. `AudioPlayerService.openAudioSession` permet d'y donner une fausse session.
- La ligne retirée de `AppDelegate.swift` n'est couverte par aucun test automatique : ne pas remettre d'activation à cet endroit.
- Le tableau du paragraphe 3 a été rejoué sur l'émulateur avec le vrai code : mêmes résultats. Seul « tafsir lancé pendant un appel » n'a été essayé que sur la copie d'essai. La récitation du quiz a été lancée par un déclencheur ajouté dans une copie, pas depuis un jeu.
- Reste à faire par Saliou, avant la sortie : l'essai sur iPhone.

## 6. Décision

L'activation au lancement est retirée, sur Android et sur iPhone, en acceptant le premier appui sans effet pendant un appel (Saliou, 24/12).

Sources : [Apple, catégories de session audio](https://developer.apple.com/library/ios/documentation/Audio/Conceptual/AudioSessionProgrammingGuide/AudioSessionBasics/AudioSessionBasics.html), [Android 15, changements du focus audio](https://developer.android.com/about/versions/15/behavior-changes-15).
