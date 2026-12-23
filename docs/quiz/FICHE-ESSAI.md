# Fiche d'essai sur téléphone

App « Quiz TEST », construite le 22/12/2026 à partir de `feat/quiz`. Elle s'installe **à côté** de Coran Wolof et ne touche pas à ses données. Tous les jeux sont ouverts, rappels et invocations compris (français, anglais, arabe). Le contenu du quiz est dans l'app ; les récitations se téléchargent.

Fichiers (non suivis par git) : `build/quiz-test/quiz-test-android.apk` et `build/quiz-test/quiz-test-iphone.ipa` (iPhone 13 seulement : l'autre iPhone n'est pas dans le profil de signature).

Ne pas faire de don ni d'achat dans cette app. Compte environ 45 minutes par téléphone. Note ce qui ne va pas avec une capture d'écran.

## 1. Premier lancement (5 min)

- [ ] Ouvrir Quiz depuis l'accueil, répondre à la question du jour.
- [ ] Réglages du quiz : activer le rappel, choisir un moment proche, fermer l'app. La notification arrive (Android peut la décaler jusqu'à une heure) et ouvre la question du jour.
- [ ] Les vibrations se sentent sur une bonne et une mauvaise réponse, et s'arrêtent si on les coupe dans les réglages.

## 2. Récits et médaille (10 min)

- [ ] Finir le récit d'Adam (6 questions).
- [ ] Partager la médaille vers WhatsApp : l'image arrive entière.

## 3. Duel à deux (10 min)

- [ ] Jouer 10 questions en « Tout mélanger », téléphone à plat.
- [ ] Répondre en même temps : les deux réponses sont prises.
- [ ] 20 secondes suffisent pour lire un verset. La moitié haute se lit bien.
- [ ] Recevoir un appel ou quitter l'app : le duel se met en pause.

## 4. Récitation (10 min, au casque puis sans)

- [ ] Devine la sourate, « Écouter » : pas de basmala avant l'extrait, pas de blanc entre deux versets.
- [ ] Débrancher le casque ou recevoir un appel : la récitation s'arrête.
- [ ] Mémorisation : télécharger un juz, passer en mode avion, jouer une partie.
- [ ] Devine en mode avion, extraits non téléchargés : « Continuer en lecture ? » est proposé.
- [ ] Épreuve d'une sourate courte (Les 114 sourates) : écouter le verset et le tafsir après une réponse.
- [ ] Rappels et invocations : en écouter un, puis le réécouter en mode avion.

## 5. Le reste (10 min)

- [ ] Défi avec et sans chrono ; le record reste après avoir fermé l'app.
- [ ] Mes performances : la journée est comptée.
- [ ] TalkBack ou VoiceOver : choisir une réponse, ouvrir une case des 114 sourates.
- [ ] Thème sombre (réglages de l'app) : ouvrir chaque jeu, tous les textes se lisent bien.
- [ ] Taille de texte du téléphone au maximum : rien n'est coupé dans l'accueil du quiz, une question, un duel.
- [ ] Tout recommencer (réglages du quiz) : la progression s'efface.

## Déjà vérifié sur émulateur Android avec ce même fichier

Lancement, tous les jeux affichés, téléchargement et lecture d'un extrait de Devine, notification reçue et ouverture de la question du jour. Le fichier iPhone est construit et signé, mais n'a encore été lancé sur aucun iPhone.
