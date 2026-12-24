# Fiche d'essai sur téléphone

App « Quiz TEST », reconstruite le 24/12/2026 à partir de `feat/quiz` (commit `3312f4e`). Elle s'installe **à côté** de Coran Wolof et ne touche pas à ses données. Tous les jeux sont ouverts, rappels et invocations compris (français, anglais, arabe), sauf l'ancienne épreuve : le parcours « Apprendre une sourate » la remplace. Le contenu du quiz est dans l'app ; les récitations se téléchargent.

Fichiers (non suivis par git) : `build/quiz-test/quiz-test-android.apk` et `build/quiz-test/quiz-test-iphone.ipa` (iPhone 13 seulement : l'autre iPhone n'est pas dans le profil de signature).

Ne pas faire de don ni d'achat dans cette app. Compte environ 45 minutes par téléphone pour les parties 1 à 5 ; les nouveautés demandent d'y revenir le lendemain. Note ce qui ne va pas avec une capture d'écran.

## Nouveautés du 24/12, à essayer d'abord (sur deux jours)

**Premier jour**

- [ ] Accueil du quiz, « Apprendre une sourate » : An-Nas est proposée. Lire les versets, « Je suis prêt », répondre jusqu'à « Étape 1 apprise ! ».
- [ ] Donner une mauvaise réponse exprès : le verset revient un peu plus tard.
- [ ] La sourate affiche « Reviens demain » : aucune médaille le jour même.
- [ ] Choisir une sourate longue (Ya-Sin ou Al-Baqara) : la liste des étapes s'ouvre vite, l'étape 1 a une bonne longueur.
- [ ] « Les 114 sourates » : apprendre les numéros des sourates 1 à 6.
- [ ] « Signaler une erreur » sous un résultat : l'e-mail s'ouvre, déjà rempli. Ne pas l'envoyer, ou l'envoyer une fois pour voir.
- [ ] Réglages de l'app, « Sauvegarde de ma progression » : créer un fichier sur l'Android, l'envoyer sur l'iPhone, le restaurer. L'app se rouvre avec la même progression. Puis l'inverse.
- [ ] Nouvelle page d'accueil de l'app, en clair et en sombre.

**Le lendemain**

- [ ] « Confirmer mes versets » : An-Nas donne sa médaille. Le rythme de deux jours te convient ?
- [ ] « Confirmer mes numéros » : écrire les numéros au clavier de l'app ; les sourates rejoignent la collection.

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
- [ ] Apprendre une sourate : écouter le verset pendant la découverte, puis après une réponse.
- [ ] Rappels et invocations : en écouter un, puis le réécouter en mode avion.

## 5. Le reste (10 min)

- [ ] Défi avec et sans chrono ; le record reste après avoir fermé l'app.
- [ ] Mes performances : la journée est comptée.
- [ ] TalkBack ou VoiceOver : choisir une réponse, ouvrir une case des 114 sourates.
- [ ] Thème sombre (réglages de l'app) : ouvrir chaque jeu, tous les textes se lisent bien.
- [ ] Taille de texte du téléphone au maximum : rien n'est coupé dans l'accueil du quiz, une question, un duel.
- [ ] Tout recommencer (réglages du quiz) : la progression s'efface.

## Déjà vérifié sur émulateur Android avec ce même fichier (24/12)

Lancement, accueil de l'app et du quiz, découverte d'An-Nas, une mauvaise réponse, « Signaler une erreur » qui ouvre la messagerie, création d'un fichier de sauvegarde, restauration d'un autre fichier. Installée le 24/12 sur l'iPhone 13 et le Galaxy A16, où elle s'ouvre ; sur le Galaxy A16, la progression de l'ancienne version est gardée (pas regardé sur l'iPhone).
