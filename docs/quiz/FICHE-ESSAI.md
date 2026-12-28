# Fiche d'essai sur téléphone

**Le cahier de test complet, à cocher par téléphone : `cahier-de-test/index.html`**, aussi en ligne, visible de Saliou seul : https://claude.ai/artifact/RAv4HjfzymjNXLVU3boHAt. Il reprend cette fiche, test par test, avec les étapes et des images des boutons. Les résultats y sont notés, et Claude Code peut les lire (collection `resultats`).

App « Quiz TEST », reconstruite le 28/12/2026 à 1 h 07 (cinq défauts du cahier corrigés) à partir de `feat/quiz`, avec l'écoute sans télécharger et la bascule des récitateurs **ouverte dans cette app seulement**, et installée le jour même sur l'iPhone 13 et le Galaxy A16. Elle s'installe **à côté** de Coran Wolof et ne touche pas à ses données. Tous les jeux sont ouverts, rappels et invocations compris (français, anglais, arabe), le quiz en français et en anglais, sauf l'ancienne épreuve : le parcours « Apprendre une sourate » la remplace. Le contenu du quiz est dans l'app ; les récitations se téléchargent.

Fichiers (non suivis par git) : `build/quiz-test/quiz-test-android.apk` et `build/quiz-test/quiz-test-iphone.ipa` (iPhone 13 seulement : l'autre iPhone n'est pas dans le profil de signature).

Ne pas faire de don ni d'achat dans cette app. Compte environ 45 minutes par téléphone pour les parties 1 à 5 ; les nouveautés demandent d'y revenir le lendemain. Note ce qui ne va pas avec une capture d'écran.

## Écouter sans télécharger, à essayer en premier (20 min par téléphone)

Prendre des sourates jamais téléchargées. Le détail est dans le cahier de test, première partie.

- [ ] **Temps avant le premier son**, en Wi-Fi puis en 4G : trois secondes au plus. Le noter.
- [ ] Données mobiles : la question vient la première fois, puis seulement au-dessus de 20 Mo.
- [ ] Mode avion pendant l'écoute : ce qui est là se lit, l'app dit qu'il faut une connexion, puis reprend toute seule.
- [ ] « Pause » pendant l'attente : le son ne repart pas tout seul.
- [ ] Al-Baqara, écran éteint cinq minutes.
- [ ] « Télécharger » après l'écoute est immédiat ; « Vider » ne touche pas aux sourates téléchargées exprès.
- [ ] **En dernier, comme un nouvel utilisateur** : désinstaller Quiz TEST (sa progression s'efface), la faire réinstaller par Claude Code, puis toucher « Écouter ». Basfar, puis le wolof d'Imam Sarr. Sans désinstaller, ces téléphones gardent les anciens enregistrements d'Imam Sarr : c'est voulu.

## Nouveautés du 26/12


**La maîtrise à l'oreille, en wolof (10 min, puis 5 min le lendemain)**

- [ ] Accueil du quiz, « Apprendre une sourate », une courte sourate, puis « À l'oreille » : l'audio se télécharge, et la page s'ouvre toute seule.
- [ ] Découvrir : chaque verset se lit tout seul. « Traduction seule » : **aucun mot en arabe**, et le début du wolof n'est pas coupé.
- [ ] **Écouter toute la sourate : chaque voix est bien celle du verset affiché.** C'est le point le plus important, personne ne l'a encore vérifié dans l'app.
- [ ] « Quel verset est traduit ici ? » puis « Quelle est sa traduction en wolof ? » : écouter les trois, choisir. Le bouton « Choisir la traduction B » est-il clair ?
- [ ] Répondre, passer à la suite ou fermer la page pendant que la voix parle : elle s'arrête.
- [ ] Une longue sourate (Ya-Sin, 14 Mo) : le téléchargement est supportable, l'ouverture est rapide.
- [ ] Mode avion, sourate déjà téléchargée : tout marche.
- [ ] Un appel pendant une question : la voix s'arrête, on peut la relancer.
- [ ] Le lendemain, confirmer à l'oreille : la médaille dit « Apprise à l'oreille, en wolof ».
- [ ] La question qui compte : est-ce que tu préfères ainsi, ou en lisant ?

**Le mode « Wolof seul » (5 min)**

- [ ] Liste des récitateurs : toucher « Wolof seul » sous Imam Sarr, puis écouter une sourate. Plus de récitation en arabe.
- [ ] Grand lecteur : le petit bouton change de mode, et le verset en cours reprend à son début.

## Plusieurs récitateurs (25 min par téléphone)

En Wi-Fi, avec 300 Mo libres. La deuxième voix attend cet essai.

- [ ] Paramètres du Coran, « Audio et récitateurs » : choisir Abdullah Basfar, en « Coran et wolof ».
- [ ] Télécharger Al-Baqara (125 Mo). **Fermer l'app quand le cercle a dépassé la moitié**, puis la rouvrir : le téléchargement reprend sans tout refaire.
- [ ] Lire Al-Baqara : noter le temps avant d'entendre le premier verset. Est-ce acceptable ?
- [ ] Chaque verset : Basfar, puis Imam Sarr en wolof, **sans mot coupé ni clic entre les deux**.
- [ ] Mode avion, écran éteint, cinq minutes : la lecture continue.
- [ ] Grand lecteur : passer en « Coran seul » pendant la lecture. Le verset en cours reprend.
- [ ] Le volume des deux voix est confortable, au casque et sur le haut-parleur.
- [ ] Partager un verset en vidéo : on entend tout, jusqu'au dernier mot.
- [ ] Dans la feuille de partage, changer « Son de la vidéo » : la durée change, la vidéo a le son choisi, et le réglage du lecteur reste le même.
- [ ] Revenir à Imam Sarr : ses sourates déjà téléchargées sont toujours là.

## Nouveautés du 24/12 (sur deux jours)

**Les animations (10 min, sur les deux téléphones)**

- [ ] Jouer un récit : une bonne réponse, puis une mauvaise. Le style est-il trop vif, trop calme ? Le suspense de 0,3 s est-il trop long ?
- [ ] Accueil du quiz : les tuiles arrivent en cascade, chaque page s'ouvre depuis la tuile touchée et s'y referme au retour.
- [ ] Finir une manche ou un Défi : le bilan arrive bloc par bloc, le score monte.
- [ ] Gagner une médaille : la pièce tourne, les confettis tombent. Est-ce trop, ou pas assez ?
- [ ] Défi : le cœur perdu se brise. Duel : le point file vers le bon joueur.
- [ ] Confirmer des numéros de sourates : leurs cases se retournent.
- [ ] Toucher l'écran pendant une animation : elle passe à la suite.
- [ ] Apprendre une sourate : le verset ne bouge jamais, il apparaît en fondu.
- [ ] Le Galaxy A16 reste fluide.
- [ ] « Réduire les animations » (Android : supprimer les animations ; iPhone : réduire les animations) : tout devient un simple fondu.

**Les sons (5 min, sur les deux téléphones)**

- [ ] Jouer une question sans rien régler : aucun son.
- [ ] Réglages du quiz, « Sons » : l'allumer fait entendre une goutte. Jouer une bonne réponse, une mauvaise, et gagner une médaille. Sont-ils agréables ? Trop forts, trop faibles ?
- [ ] Téléphone en silencieux : plus aucun son. L'éteindre dans les réglages : plus aucun son non plus.
- [ ] Devine à l'écoute, ou un tafsir lancé dans l'app : aucun son par-dessus la récitation, et elle ne baisse pas.

**L'audio des autres apps (10 min, surtout sur l'iPhone, jamais essayé là)**

- [ ] Musique ou podcast en cours, fermer complètement l'app puis l'ouvrir : l'autre audio continue.
- [ ] Lancer un tafsir : l'autre audio s'arrête, le tafsir démarre sans retard gênant, la toute première fois aussi.
- [ ] Écran verrouillé : pause et lecture marchent, et la sourate suivante s'enchaîne toute seule.
- [ ] Recevoir un appel pendant le tafsir : il se met en pause. Raccrocher : il reprend, comme avant.
- [ ] Débrancher le casque pendant le tafsir : il se met en pause.
- [ ] Musique en cours, écouter une récitation dans le quiz : la musique s'arrête à ce moment-là, pas avant.

**Partager l'application (2 min, sur les deux téléphones)**

- [ ] Réglages de l'app, « Partager l'application » : la feuille de partage s'ouvre. L'envoyer à toi-même sur WhatsApp : l'aperçu apparaît et le lien mène au bon store.

**Le quiz en anglais**

- [ ] Passer Quiz TEST en anglais (réglages de l'app) : le quiz suit. Il est ouvert dans cette app d'essai seulement, sa traduction n'est pas encore relue.

**La lecture libre (5 min)**

- [ ] Sans objectif suivi, rester une minute sur une page du Mushaf, puis tourner : « 1 page aujourd'hui » apparaît en bas, et la page porte une coche.
- [ ] Tourner vite quelques pages : elles ne comptent pas, et rien ne le signale.
- [ ] Bouton « Lecture » du Mushaf, « Ma lecture » : la carte « Aujourd'hui » et les barres montrent ces pages, dans une autre couleur que celles d'un objectif.
- [ ] Reprendre un objectif et lire une page : elle avance dans l'objectif, comme avant.

**Premier jour**

- [ ] Accueil du quiz, « Comprendre ma prière », puis An-Nas (« Apprendre une sourate » commence par Al-Humaza). Lire les versets, « Je suis prêt », répondre jusqu'à « Étape 1 apprise ! ».
- [ ] Donner une mauvaise réponse exprès : le verset revient un peu plus tard.
- [ ] La sourate affiche « Reviens demain » : aucune médaille le jour même.
- [ ] Accueil du quiz, « Comprendre ma prière » : la page montre onze sourates, « Commencer · Al-Fatiha » ouvre son parcours. Au retour, la barre a avancé. La carte de l'accueil de l'app et le rythme par jour n'apparaissent que pendant le Ramadan.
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

## Déjà vérifié sur émulateur Android

Le 26/12, à l'oreille avec le vrai audio d'Al-Humaza : téléchargement, découverte, questions dans les deux sens, départ de la page qui coupe la voix. Vérifié par la mesure (un son joue, ou non), pas en écoutant.

**Le 24/12**


Sons, avec la version d'avant (`14dfaa6`) : éteints à l'installation, ils partent une fois allumés, et se taisent en vibreur, en silencieux et pendant une récitation. Personne ne les a encore écoutés dans l'app.

Avec la version de midi (`df83fbc`) : installation par-dessus la version précédente, progression gardée, ouverture et fermeture d'une page depuis sa tuile, une question du Duel, la fin d'une manche rapide, et une page ouverte avec les animations d'Android supprimées (seulement un fondu). Une vie perdue, la fin du Défi et six sourates gagnées ont été filmées sur la version construite juste avant. **Pas vu en vrai** : l'arrivée d'une médaille et d'un badge, l'iPhone, la fluidité sur un vrai téléphone.

Avec la version du matin (`c92addb`) : découverte d'An-Nas, « Signaler une erreur » qui ouvre la messagerie, création d'un fichier de sauvegarde, restauration d'un autre fichier.
