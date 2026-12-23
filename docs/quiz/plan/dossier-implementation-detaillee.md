> Export de l'onglet « Implémentation détaillée » du dossier de validation (https://claude.ai/artifact/8HWQAgLaCfZsb2nKEBYwKK), écrit le 29-30/11/2026. **Référence pour le comportement détaillé de chaque écran.** Plusieurs règles ont été remplacées depuis par le plan (décisions du 15/12 : contenu en fichiers et non en tables, textes du Coran, Devine sans son, épreuve ratée, rappel du jour, périmètre des versions) : en cas de conflit, `BRIEF-CLAUDE-CODE.md` puis `plan-implementation.md` l'emportent. Les diagrammes ne sont pas exportés.

# Implémentation détaillée : tous les flows

Cet onglet décrit tout ce qu'il faut coder, flow par flow, à partir des 80 écrans du canvas. Chaque flow donne son déclencheur, ses étapes et ses branches, les règles, les données lues et écrites, les tâches à cocher et les critères d'acceptation. Les noms d'écrans (FunQdj, FunRecit…) sont ceux des maquettes.

## Socle technique

Huit briques servent à tous les jeux ; elles se codent avant le premier écran et ne dépendent d'aucun jeu en particulier.

| Brique | Rôle | Lit | Écrit |
| --- | --- | --- | --- |
| 1. Contenu | Télécharger les packs de contenu au premier lancement, les mettre à jour à distance et les charger dans la base locale (Flow 0) | Fichiers JSON | Tables de contenu en lecture seule |
| 2. Textes du Coran | Donner l'arabe, Hamidullah et la référence d'un verset à partir de `sourate:verset`, depuis la base existante de l'app | Base de l'app | — |
| 3. Moteur de question | Afficher une question à 3 choix, gérer coups de pouce, réponse, panneau résultat, envoi en révision (voir le diagramme plus bas) | Question, réglages | Réponse |
| 4. Progression | Jours de pratique, jour de grâce, série, révision espacée, étoiles, savoirs, médailles, badges, records | Réponses, lecture | État de l'utilisateur |
| 5. Audio | Télécharger, valider, mettre en cache et lire la récitation ; bascule de CDN ; lecture silencieuse | Catalogue audio, réglages | Cache audio |
| 6. Notifications | Programmer le rappel quotidien à l'heure choisie, ouvrir la question du jour au toucher | Réglages, révision | Notifications locales |
| 7. Partage | Générer les images 9:16 (médaille, rappel) et le message avec les liens des stores | Médaille ou carte, textes | Fichier image temporaire |
| 8. Navigation | Routes de tous les écrans, retour, liens profonds (notification → question du jour, lecteur → Après l'écoute, « Lire le récit dans les sourates » → lecteur) | — | — |

**Modèle de données de l'utilisateur**

| Entité | Champs principaux |
| --- | --- |
| Réponse | id question, jeu, date, résultat (seul, avec indice, ratée), coups de pouce utilisés, temps |
| Carte de révision | id question, palier (1, 3, 7, 21), prochaine date, variante à montrer, maîtrisée |
| Jour de pratique | date, lecture (oui/non), quiz (oui/non), nombre de questions, grâce utilisée |
| Progression de récit | récit, manche, étoiles, question en cours (pour reprendre), terminée |
| Sourate | numéro, savoirs acquis (1 à 3), épreuve réussie, parties réussies, médaille |
| Médaille | type (récit ou sourate), id, date d'obtention |
| Badge | id, progression, date d'obtention |
| Records | défi, meilleure série Devine, record Devine, duels gagnés |
| Mémorisation | zones travaillées, maîtrise par zone, confusions (paire de versets, nombre) |
| Rappels | cartes vues, favoris (rappels et invocations), rappel du jour déjà montré |
| Audio | fichier en cache (récitateur, débit, verset, taille, date), lots terminés, téléchargements en cours |
| Réglages | rappel actif, heure, son, vibrations, chrono Défi, coups de pouce, récitateur, Wi-Fi seulement, garder les versets écoutés |

**Tâches**

- [ ] Import des packs téléchargés (contrôle de structure, version de contenu, mise à jour sans perdre l'état de l'utilisateur) : voir le Flow 0
- [ ] Schéma de la base locale et migrations
- [ ] Service « texte d'un verset » branché sur la base existante, avec vérification que l'arabe des fichiers correspond
- [ ] Thème du quiz (couleurs, Poppins, police arabe de l'app), composants : bouton de réponse en relief, panneau résultat, barre de progression, pastille, carte, feuille du bas, médaille
- [ ] Emblème en composant (une icône dans un rond, aucun être vivant)
- [ ] Service de progression (calcul du jour, grâce, paliers)
- [ ] Service audio et cache
- [ ] Service de notifications locales
- [ ] Générateur d'images de partage
- [ ] Routes et liens profonds
- [ ] Textes de `textes-quiz.json` branchés partout (aucun texte en dur)

## Flow 0 · Contenu téléchargé et modifiable à distance (ligne 1)

Rien du contenu n'est embarqué dans l'app : elle télécharge des packs au premier lancement du quiz, puis les met à jour seule quand on corrige ou ajoute quelque chose, sans nouvelle version sur les stores (décision du 30/11). Tout le contenu tient en 0,43 Mo compressé ; la vague 1 en demande environ 0,2 Mo.

**Les packs** (générés par `docs/quiz/tools/build_content.py`)

| Pack | Contenu | Taille compressée | Requis dès |
| --- | --- | --- | --- |
| regles | Règles modifiables (vagues actives, paliers, seuils, étoiles, badges, heures du rappel, audio) | 0,7 Ko | Toujours |
| textes | Les textes de l'interface | 3,5 Ko | Toujours |
| recits | 280 questions + 33 manches | 48 Ko | Vague 1 |
| sourates | 432 questions de savoirs | 17 Ko | Vague 1 |
| epreuve | 11 284 questions, références seulement (les textes viennent de la base de l'app) | 130 Ko | Vague 1 (Après l'écoute) |
| audio | Récitateurs, lots, tailles des fichiers | 47 Ko | Vague 2 |
| devine | 335 extraits | 12 Ko | Vague 2 |
| memorisation | Index des 6 236 versets | 49 Ko | Vague 3 |
| rappels | 499 cartes | 101 Ko | À la sortie des rappels |
| invocations | 71 invocations | 19 Ko | À la sortie des rappels |

**Le manifeste** (`manifest.json`, quelques Ko, jamais mis en cache) donne la version du contenu, la version minimale de l'app, la liste des packs (fichier, empreinte SHA-256, taille) et les `retraits` : les identifiants de questions ou de cartes à retirer tout de suite.

**Étapes dans l'app**

1. Ouverture du quiz sans contenu local → **FunContenuPrep** (« Je prépare tes questions… », 0,2 Mo), puis l'accueil.
   1. Pas de connexion → **FunContenuHorsLigne** (« Il me faut une connexion, juste une fois »), « Réessayer » ou « Retour à la lecture ».
2. À chaque lancement de l'app (au plus une fois par jour) et en arrière-plan : lire le manifeste ; si un pack a changé, le télécharger.
3. Vérifier l'empreinte, décompresser, contrôler la structure, puis remplacer l'ancien pack d'un seul coup. En cas d'échec, garder l'ancien.
4. Appliquer les retraits : la question disparaît des tirages et des cartes de révision ; étoiles, savoirs et médailles déjà gagnés restent acquis.
5. Si `app_version_min` dépasse la version installée : garder le contenu actuel et proposer la mise à jour de l'app.

**Modifier le contenu** (côté Saliou)

1. Corriger ou ajouter dans les fichiers de `docs/quiz/` (ou ajouter un identifiant dans `config/retraits.json`, ou changer une règle dans `config/regles.json`).
2. Lancer `python3 docs/quiz/tools/build_content.py` : il vérifie tout (identifiants uniques, 3 choix dont 1 seul juste, références existantes, manches cohérentes) et refuse de construire s'il trouve une erreur.
3. Mettre en ligne le dossier `dist/` : d'abord les packs, puis le manifeste. Les noms de packs contiennent leur empreinte, donc un pack inchangé n'est pas retéléchargé.

**Règle des identifiants** : un identifiant n'est jamais réutilisé. Corriger une faute garde l'identifiant ; changer le sens d'une question demande un nouvel identifiant et le retrait de l'ancien. La progression de l'utilisateur ne pointe que vers des identifiants.

**Tâches**

- [ ] Choisir l'hébergement du dossier `dist/` (avec un CDN)
- [ ] Client du manifeste (ETag, une fois par jour, en arrière-plan)
- [ ] Téléchargement, vérification SHA-256, remplacement d'un seul coup, retour à l'ancien pack en cas d'échec
- [ ] Application des retraits et de `regles` (vagues actives, seuils) sans redémarrer
- [ ] Écrans FunContenuPrep et FunContenuHorsLigne
- [ ] Lecture des règles depuis le pack `regles` partout (aucun seuil en dur)

**Acceptation** : une question retirée dans `retraits.json` disparaît du téléphone au lancement suivant ; un pack corrompu ne casse rien ; activer la vague 2 dans `regles.json` fait apparaître Devine sans nouvelle version de l'app.

## Carte des écrans

Tout passe par l'accueil du quiz, sauf deux raccourcis : la notification ouvre directement la question du jour, et le lecteur ouvre directement Après l'écoute.

*Diagram: Trois portes mènent à l’accueil du quiz, d’où partent tous les jeux (carte du quiz · 3 entrées, 11 jeux et pages, 1 socle)*

Les tuiles d'une vague pas encore sortie sont masquées ; le socle se code en premier, car chaque jeu s'appuie dessus.

## Moteur de question

Un seul composant gère toutes les questions à 3 choix (récits, sourates, épreuve, Devine, mémorisation, Défi, Duel) ; chaque jeu ne fait que lui fournir les questions et récupérer le résultat.

*Diagram: Chaque réponse suit le même chemin, et toute erreur part en révision (moteur de question · 1 décision, 3 issues, 1 seul point d'enregistrement)*

L'enregistrement est le seul endroit qui écrit la progression : c'est là que se créent les cartes de révision, que le jour compte et que les badges se vérifient.

**Paramètres par jeu** : coups de pouce permis ou non, chrono, envoi en révision ou non (pas dans le Duel), panneau résultat complet ou court (Défi), son et vibrations selon les réglages.

**Tâches**

- [ ] Composant question (3 réponses en relief, états normal, choisie, juste, fausse, retirée)
- [ ] Coups de pouce : retirer une mauvaise réponse ; feuille « Voir le verset » (verset indice, arabe, traduction, écouter le tafsir)
- [ ] Panneaux résultat (Bravo, Presque !) avec explication, référence et « Écouter le tafsir »
- [ ] Point d'enregistrement unique (réponse, révision, jour, étoiles, savoirs, badges)
- [ ] Sons et vibrations

## Flow 1 · Accueil Quiz (ligne 1)

L'accueil a trois états calculés à l'ouverture : première visite, journée en cours, journée faite.

**Déclencheur** : entrée Quiz depuis l'app, retour depuis un jeu, notification (passe directement par la question du jour).

**Étapes**

1. Calculer l'état :
   1. Aucune réponse enregistrée → **FunHubNew** : pastille « Jour 1 », carte dorée « Ta première question », message de bienvenue, tuile Récits « Commence par Adam », pas de ligne semaine ni de révision, Performances et Collection en état vide.
   2. Question du jour pas encore jouée → **FunHub** : carte dorée avec un avant-goût de la question, ligne semaine (7 pastilles), bouton « N à revoir ».
   3. Question du jour jouée → **FunHubFait** : carte « Question du jour · faite », « Touche pour revoir ta réponse », compteur de révision à jour.
2. En-tête : retour vers l'app, titre, icône réglages (→ FunReglages), pastille « N jours » (→ FunPerf).
3. Ligne semaine : une pastille par jour (L à D) : faite, grâce, manquée, à venir, aujourd'hui.
4. Bouton « N à revoir » → FunRev (ou FunRevVide si 0).
5. « Choisis ton jeu » : grande tuile Récits (récit en cours en arabe, « Musa · manche 2 sur 3 », barre) puis tuiles Après l'écoute, Devine, Défi, Duel, 114 sourates, Manche rapide, Mémorisation.
6. Badges de tuile calculés : SIGNATURE, NOUVEAU (jeu jamais ouvert), RECORD N, 2 JOUEURS, 32 / 114, maîtrise du juz en mémorisation.
7. Tuiles d'une vague pas encore sortie : masquées.

**Règles** : les badges tiennent sur une ligne, sans icône ; l'état se recalcule au retour d'un jeu et au changement de jour (minuit local).

**Tâches**

- [ ] Calcul de l'état de l'accueil et de la ligne semaine
- [ ] Les trois variantes de la carte dorée
- [ ] Tuiles et leurs badges, avec masquage par vague (drapeau de fonctionnalité)
- [ ] Tuile Manche rapide : 3 questions au hasard parmi les récits et sourates déjà débloqués

**Acceptation** : une première ouverture montre FunHubNew ; après la question du jour, l'accueil passe à FunHubFait sans redémarrer ; à minuit, la carte redevient « question du jour ».

## Flow 2 · Question du jour (ligne 2)

Une question par jour, sans chrono ; la jouer valide le jour, qu'elle soit réussie ou non.

**Déclencheur** : carte dorée de l'accueil, notification du rappel, « Jouer ma première question » (FunPerfVide).

**Étapes**

1. Choisir la question du jour (une fois par jour, mémorisée pour que l'accueil et la notification montrent la même) et ouvrir **FunQdj** : date, pastille de jours, carte du récit (nom arabe), question, 3 réponses, coups de pouce.
2. Coups de pouce possibles : « Retirer une réponse », « Voir le verset » (feuille FunQVerset).
3. Bonne réponse → **FunQdjFin** : « Bravo ! », « Jour validé · N jours », une phrase d'encouragement, explication, référence (ex. An-Naml 27:20-22), « Écouter le tafsir », puis :
   1. « Encore 3 questions sur Sulayman » → manche rapide de 3 questions du même récit (FunQuestion).
   2. « Terminer » → FunHubFait.
4. Mauvaise réponse → **FunQdjOups** : « Pas cette fois ! », bonne réponse, explication, référence, « Jour validé quand même », « La question revient demain dans ta révision », puis « Rattrape-toi : 3 questions » ou « Terminer ».
5. Revenir sur la carte dorée une fois faite → réponse revue en lecture seule (pas de nouveau calcul).

**Règles** : pas de chrono (la mention « 30 s » de l'accueil est une durée estimée) ; jouable une seule fois par jour ; une erreur crée une carte de révision au palier 1 ; le jour compte dès la réponse ; « Écouter le tafsir » ouvre le segment wolof du verset de référence.

**Données** : lit la banque des récits et des sourates ; écrit une réponse, le jour de pratique, une carte de révision si erreur.

**Tâches**

- [ ] Règle de choix de la question du jour (voir les écarts à trancher)
- [ ] Écrans FunQdj, FunQdjFin, FunQdjOups et la relecture d'une question déjà faite
- [ ] Enchaînement vers la manche rapide du même récit
- [ ] Lien profond depuis la notification

**Acceptation** : la même question s'affiche toute la journée ; une erreur valide le jour et apparaît en révision le lendemain ; rejouer après réponse ne change rien au score.

## Flow 3 · Récits et manches (ligne 3)

18 récits, tous ouverts dès le départ ; à l'intérieur d'un récit, les manches se débloquent dans l'ordre.

**Déclencheur** : tuile Récits du Coran, « Continuer Musa » (FunRevVide), « Encore 3 questions » (question du jour), « Voir le récit des gens de la caverne » (Après l'écoute), médaille « Rejouer le récit ».

**Étapes**

1. **FunRecits** : « 18 récits · 33 manches », total d'étoiles (9 / 99), carte « En cours » (dernier récit joué et sa prochaine manche), puis la liste dans l'ordre des prophètes : nom arabe, nom, nombre de manches et de questions, étoiles gagnées.
2. Toucher un récit :
   1. Pas encore commencé → **FunRecitNew** : « Pas encore commencé · N étoiles à gagner », mention si le récit a déjà été vu dans la question du jour, « Commencer le récit ».
   2. Commencé → **FunRecit** : progression (« 1 manche sur 3 · 2 étoiles sur 9 »), frise des manches avec titre, accroche, nombre de questions, étoiles ; manche suivante avec « Jouer la manche N » ; manches suivantes verrouillées (« Après la manche 2 ») ; « Lire le récit dans les sourates » (puces de sourates → lecteur).
3. Manche : **FunQuestion** en boucle (« Récit de Musa · 2/4 », série « x2 »), moteur de question commun : FunBravo (« Trouvé seul · 3 d'affilée ») ou FunOups (« Presque ! », envoi en révision), coup de pouce FunQVerset.
4. Fermer en cours → **FunQuitManche** : « Faire une pause ? », bonnes réponses gardées, « Tu reprendras à la question 2 sur 4 », Continuer ou Arrêter.
5. Fin de manche → **FunBilan** : titre et phrase de bilan, trouvées seul / avec un indice / à revoir, étoiles, progression vers la médaille (« 1 manche sur 3 »), bouton vers la manche suivante ou « Retour au quiz ».
6. Dernière manche d'un récit → FunBilanFin puis Flow 11 bis (médaille).
7. Après la toute première manche jouée → proposer le rappel (FunRappel, Flow 8).

**Manche rapide** : 3 questions au hasard (tuile de l'accueil, ou 3 questions d'un récit après la question du jour) ; mêmes écrans, sans étoiles ni déblocage, bilan court.

**Règles** : une manche = ses questions dans l'ordre du fichier ; v1 de chaque question en manche, v2 en révision ; reprise à la question où l'on s'est arrêté ; rejouer une manche peut améliorer ses étoiles ; Hud, Shu‘ayb et Dhoul-Qarnayn ont une seule manche de 3 questions.

**Données** : lit récits, manches, accroches, questions ; écrit réponses, progression de récit, étoiles, cartes de révision.

**Tâches**

- [ ] Liste des récits avec carte « En cours » et total d'étoiles
- [ ] Fiche récit (deux états), frise et verrouillage des manches
- [ ] Boucle de manche, sauvegarde de la position, dialogue de pause
- [ ] Bilan de manche et calcul des étoiles
- [ ] Manche rapide (hasard et par récit)
- [ ] Lien « Lire le récit dans les sourates » vers le lecteur

**Acceptation** : quitter à la question 2 puis revenir reprend à la question 2 ; la manche 3 reste verrouillée tant que la 2 n'est pas finie ; une erreur apparaît dans la révision du lendemain.

## Flow 11 bis · Médaille de récit et partage

La médaille d'un récit tombe à la fin de sa dernière manche, jamais avant ; le même partage sert pour les médailles de sourate.

**Étapes**

1. **FunBilanFin** : « Récit de Nuh · manche 3 sur 3 », « Récit terminé ! », phrase de clôture, trouvées seul / avec indice / à revoir, médaille « 3 manches sur 3 », « Recevoir ma médaille » ou « Retour au quiz ».
2. **FunMedUnlock** : animation de la pièce (rotation, rayons, confettis), « Nouvelle médaille », nom, phrase, progression « 3 sur 18 », « Voir mes médailles » (FunMedailles) ou « Partager ».
3. **FunMedaille** (détail, aussi ouvert depuis Mes médailles) : « Obtenue le 11 novembre », résumé du récit, 3 chiffres (étoiles 9/9, trouvées seul 7/8, sourates du récit), « Partager ma médaille », « Rejouer le récit ».
4. **FunMedShare** : aperçu de l'image 9:16, « Partager l'image » (feuille de partage du système) et « Enregistrer dans la galerie ».

**L'image (MedShareImage)** : générée par le code à la volée : pièce dorée avec le nom arabe (ou numéro de sourate sur pastille verte), nom, date, icône de l'app, « Coran Wolof », mention des stores ou QR code. Le message joint vient de `textes-quiz.json` (`message_recit`, `message_sourate`) avec les liens Play Store et App Store.

**Tâches**

- [ ] Composant médaille (pièce, rubans, états obtenue / en cours / à gagner) et son animation
- [ ] Écrans FunBilanFin, FunMedUnlock, FunMedaille, FunMedShare
- [ ] Rendu de l'image 9:16 hors écran et export PNG
- [ ] Partage système (image + texte) et enregistrement dans la galerie (permission photo sur iOS et Android)

**Acceptation** : la médaille n'apparaît qu'après la dernière manche ; l'image partagée sur WhatsApp montre la médaille et le message contient les deux liens ; refuser la permission galerie n'empêche pas le partage.

## Flow 6 · Après l'écoute (ligne 6)

C'est la signature du quiz : après un passage de tafsir audio, l'app propose quelques questions sur les versets qu'on vient d'écouter, sans couper l'écoute.

**Déclencheur** : le lecteur de tafsir atteint la fin d'un passage écouté (seuil à fixer, voir les écarts) ; ou la tuile « Après l'écoute » de l'accueil, qui liste les passages en attente.

**Étapes**

1. **FunLecteur** : dans le lecteur, une carte « Après l'écoute · 2 questions », « Qu'as-tu retenu des versets 9 à 26 ? », nom arabe de la sourate, « L'écoute continue pendant que tu réponds », boutons « Répondre » et « Plus tard ».
   1. « Plus tard » → la carte se ferme, le passage reste en attente dans la tuile de l'accueil.
2. **FunEcoute** : « 1 / 2 », « Après l'écoute · versets 9 à 26 », question, 3 réponses ; coups de pouce : « Réécouter le verset 25 en wolof » (segment de tafsir du verset) et « Retirer une réponse ». Le lecteur continue en fond (ou se met en pause pendant la réécoute du verset).
3. Moteur de question commun pour le résultat et la révision.
4. **FunEcouteFin** : « 2 sur 2 ! », phrase de bilan, les points retenus avec leur référence, « Reprendre l'écoute au verset 27 », et un lien vers un récit lié quand il existe (« Voir le récit des gens de la caverne »).

**Règles** : questions tirées de la banque de l'épreuve (arabe → traduction, traduction → arabe) limitée aux versets écoutés ; 2 questions par passage ; un verset déjà interrogé récemment est évité ; pas de carte si aucune question n'existe pour ces versets.

**Données** : lit la position d'écoute du lecteur (sourate, versets écoutés), la banque de l'épreuve ; écrit réponses, révision, passages en attente.

**Tâches**

- [ ] Événement « passage écouté » côté lecteur (versets début et fin)
- [ ] Carte superposée dans le lecteur, sans arrêter l'audio
- [ ] Tirage des 2 questions dans la banque de l'épreuve
- [ ] Coup de pouce « Réécouter le verset en wolof » (lecture d'un seul segment)
- [ ] Bilan avec reprise de l'écoute au bon verset et lien vers le récit lié
- [ ] Liste des passages en attente dans la tuile

**Acceptation** : répondre n'interrompt pas l'écoute ; « Reprendre l'écoute au verset 27 » relance le lecteur au bon endroit ; « Plus tard » garde le passage dans la tuile.

## Flow 7 · Révision espacée (ligne 7)

Toute erreur, dans n'importe quel jeu, devient une carte de révision qui revient à 1, 3, 7 puis 21 jours.

**Déclencheur** : bouton « N à revoir » de l'accueil ; notification quand des cartes sont dues.

**Étapes**

1. 0 carte due → **FunRevVide** : « Rien à revoir aujourd'hui », date de la prochaine révision et nombre de questions (avec un exemple), puis « En attendant, tu peux… » : continuer le récit en cours, une manche rapide, retour au quiz.
2. Sinon **FunRev** : « N questions t'attendent », phrase de contexte (« Tu les avais manquées mardi »), liste des cartes dues (récit ou sourate, question), frise des paliers, « Commencer la révision ».
3. **FunRevQ** : « 1 / 2 », bandeau neutre (« مراجعة » et RÉVISION, jamais le nom du prophète ni le titre de la manche avant la réponse : 31 questions de révision ont pour réponse le personnage du récit), étiquette « Formulée autrement », la variante 2 de la question (variante 2 retirée : la question de la manche, réponses mélangées), coups de pouce (« Voir le verset » caché si la question n’a pas d’indice), moteur commun. Règle décidée le 14/12 après la revue finale.
4. **FunRevFin** : « Tu as retrouvé les 2 réponses ! », pour chaque carte : question, bonne réponse, palier atteint, « Prochaine révision dans 7 jours » ; « Terminer ».

**Règles des paliers**

| Ce qui se passe | Effet sur la carte |
| --- | --- |
| Erreur dans un jeu (ou question du jour ratée) | Carte créée au palier 1, due demain |
| Bonne réponse seul en révision | Palier suivant (1 → 3 → 7 → 21 jours) |
| Bonne réponse avec un coup de pouce | Même palier, nouvelle date au même intervalle |
| Erreur en révision | Retour au palier 1 |
| Réussite seul au palier 21 | Carte « maîtrisée », sort de la révision (compte dans les chiffres et le badge « Mémoire solide ») |
| Nouvelle erreur sur une carte déjà en révision | Pas de doublon : la carte existante repart au palier 1 |

**Variante montrée** : v2 pour les récits (280 questions = v1 + v2) ; pour les sourates et l'épreuve, il n'y a pas de v2 : même question avec les réponses mélangées, ou nouveau tirage sur le même verset (voir les écarts).

**Tâches**

- [ ] Création des cartes depuis tous les jeux (un point d'entrée unique dans le moteur)
- [ ] Calcul des cartes dues et de la prochaine date
- [ ] Écrans FunRev, FunRevQ, FunRevFin, FunRevVide
- [ ] Choix de la variante par type de question
- [ ] Compteur « N à revoir » partagé avec l'accueil et la notification

**Acceptation** : une erreur du lundi est due mardi ; réussie seul mardi, elle revient vendredi ; réussie avec indice, elle revient 1 jour plus tard ; une carte maîtrisée ne revient plus.

## Flow 8 · Rappel, notification, réglages et remise à zéro (ligne 8)

Le rappel est proposé une seule fois, après la première manche, puis se règle dans les réglages du quiz.

**Rappel et notification**

1. Après la première manche terminée → **FunRappel** : « Belle première manche ! Je te fais signe demain ? », trois moments (Après Fajr vers 6 h 30, Midi vers 13 h, Le soir vers 20 h 30), aperçu de la notification, « Activer le rappel » ou « Plus tard ».
2. « Activer » → demande de permission système (Android 13+, iOS) ; refus → le réglage reste désactivé, avec un lien vers les réglages du téléphone.
3. **FunNotif** : une notification par jour au plus, à l'heure choisie ; le texte s'adapte (révision due : « Tu avais hésité entre deux sourates » ; sinon un avant-goût de la question du jour) ; toucher → FunQdj.
4. Pas de notification si la question du jour est déjà jouée ce jour-là.

**Réglages du quiz (FunReglages)**

| Groupe | Réglage | Comportement |
| --- | --- | --- |
| Rappel | Rappel quotidien | Interrupteur ; désactivé = plus aucune notification du quiz |
| Rappel | Moment | « Changer » → FunRappel |
| Récitation | Récitateur | Basfar au lancement ; « Changer » masqué tant qu'il n'y a qu'un récitateur |
| Récitation | Hors connexion | « Gérer » → FunAudioStockage (Flow 14) |
| Pendant le jeu | Sons | Sons de bonne et mauvaise réponse |
| Pendant le jeu | Vibrations | Retour haptique sur réponse |
| Pendant le jeu | Chrono dans le Défi | Désactivé par défaut ; active le chrono de 15 s |
| Pendant le jeu | Coups de pouce | Désactivé = boutons masqués dans tous les jeux |
| Ma progression | Recommencer à zéro | → FunReset |

**Remise à zéro (FunReset)** : feuille « Tout recommencer ? », « Ta progression du quiz sera effacée. Ta lecture et tes favoris dans l'app ne changent pas », résumé de ce qui sera perdu (jours, médailles…), « Effacer » (rouge) ou annuler ; après effacement → FunHubNew.

**Tâches**

- [ ] Proposition du rappel après la première manche, permission, programmation quotidienne
- [ ] Texte de notification selon l'état (révision due ou question du jour)
- [ ] Annulation de la notification du jour si la question est déjà jouée
- [ ] Écran des réglages et persistance
- [ ] Effacement de la progression du quiz uniquement (réponses, révision, étoiles, médailles, collection, badges, records, mémorisation), avec confirmation

**Acceptation** : le rappel n'est proposé qu'une fois ; changer l'heure déplace la notification du lendemain ; après une remise à zéro, la lecture et les favoris de l'app sont intacts.

## Flow 4 · Devine la sourate (ligne 4, vague 2)

Une série de 10 extraits récités ; pour chacun, trouver la sourate parmi 3. Le son vient du service audio (Flow 14).

**Déclencheur** : tuile Devine la sourate ; « Nouvelle série ».

**Étapes**

1. Tirer les 10 extraits de la série, puis vérifier le cache :
   1. Tous en cache → FunDevine directement.
   2. Il en manque → **FunAudioPrep** (environ 0,8 Mo), puis FunDevine ; ou « Jouer en silence en attendant » → FunAudioSilence.
   3. Pas de réseau et rien en cache → série en lecture silencieuse.
2. **FunDevine** : « 4 / 10 », série « x3 », bascule « Écouter / Lire en silence », « Récitation : Abdallah Basfar · sans tafsir », lecteur (lecture/pause, onde, temps « 0:06 / 0:12 », « Rejouer »), « De quelle sourate vient cet extrait ? », 3 réponses (numéro, nom, nom arabe). L'extrait démarre seul.
3. Bonne réponse → **FunDevineOk** : « Bien reconnu ! », sourate et sens de son nom, l'extrait (verset, arabe, traduction) et sa note (ex. « Ce verset revient 31 fois dans la sourate »), « À toi de reconnaître la suivante ».
4. Mauvaise réponse → **FunDevineOups** : « Presque ! C'était Ar-Rahman, sourate 55 », l'extrait, une astuce, « Réécouter », puis la suite ; envoi en révision.
5. Après la 10e → **FunDevineFin** : score « 8 / 10 », message, meilleure série, record, grille des 10 sourates jouées (réussie ou non), « À réécouter tranquillement » (sourate ratée et sourate choisie à la place), « Nouvelle série » ou « Retour au quiz ».

**Règles**

- Lecture : les versets de l'extrait enchaînés sans blanc, jamais de basmala avant ; récitation seule.
- Silence : l'extrait s'affiche en arabe ; exclure les extraits qui contiennent le nom de la sourate (55:1, 36:1…) et ceux qui commencent par des lettres isolées partagées.
- Erreur de son : FunAudioErreur (Flow 14), la question ne compte pas.
- Les mauvaises réponses : 2 autres sourates (règle de choix à fixer, voir les écarts).
- Niveaux : facile d'abord, puis moyen et difficile au fil des réussites (règle à fixer).
- Records : meilleure série d'affilée et meilleur score sur 10.

**Données** : lit `devine-extraits.json`, le catalogue audio ; écrit réponses, révision (carte = l'extrait raté), records, confusions (sourate prise pour une autre).

**Tâches**

- [ ] Tirage de la série selon niveau et disponibilité du son
- [ ] Lecteur d'extrait (enchaînement des versets, rejouer, onde, temps)
- [ ] Bascule écouter / lire en silence et filtre des extraits en silence
- [ ] Écrans FunDevine, FunDevineOk, FunDevineOups, FunDevineFin
- [ ] Records et liste « à réécouter »

**Acceptation** : une série se joue en entier en mode avion (en silence) ; aucune basmala n'est entendue avant un extrait ; une erreur de chargement ne compte pas comme une mauvaise réponse.

## Flow 14 · Audio et hors connexion (ligne 14)

Le service audio sert Devine, la Mémorisation et l'épreuve (format traduction → arabe) ; aucun jeu n'attend le son pour être jouable.

*Diagram: Un fichier n’entre dans le cache qu’une fois vérifié ; sinon, on joue en lisant (service audio · récupération d'un verset, 4 contrôles)*

**Récupérer un verset**

1. Clé de cache = récitateur + débit + `sourate:verset`. En cache et valide → lecture locale.
2. Sinon, téléchargement depuis EveryAyah (`Abdullah_Basfar_32kbps/SSSAAA.mp3`).
3. Échec (délai dépassé, erreur HTTP, taille différente de `basfar-32-tailles.json`) → Islamic Network (`audio/32/ar.abdullahbasfar/N.mp3`, N = position globale), contrôlé avec la taille annoncée par le serveur.
4. Deuxième échec → le verset est marqué indisponible pour cette partie ; le jeu passe en lecture silencieuse ou affiche FunAudioErreur.
5. Un fichier n'est écrit dans le cache qu'une fois validé (fichier temporaire puis renommage).

**Téléchargements**

| Quoi | Quand | Condition réseau |
| --- | --- | --- |
| Extraits de la partie (≈ 0,8 Mo) | À l'ouverture de Devine, si absents | Tout réseau, sans demander |
| Versets suivants de la partie | Pendant le jeu (2 questions d'avance) | Tout réseau |
| Reste du niveau facile, puis moyen, puis difficile | En arrière-plan, après la première partie | Wi-Fi (sauf si « Seulement en Wi-Fi » est coupé) |
| Un juz | À la demande (FunAudioJuz, FunAudioStockage) | Wi-Fi par défaut |
| Versets écoutés ailleurs | Au moment de l'écoute | Gardés si « Garder les versets écoutés » |

**Écrans**

- **FunAudioPrep** : icône de casque, « Je prépare ta partie… », « Ta première partie · 10 extraits », progression en Mo, réseau et durée estimée, « Commencer · bientôt prêt » (actif à 100 %), « Jouer en silence en attendant ».
- **FunAudioSilence** : bascule sur « Lire en silence », bandeau « Pas de connexion : on joue en lisant », extrait en arabe. Retour automatique à « Écouter » quand le réseau revient et que le son est prêt (sans changer la question en cours).
- **FunAudioErreur** : « Le son ne charge pas », « Réessayer », « Lire le verset » ; réponses grisées ; question non comptée ; chrono du Défi en pause.
- **FunAudioStockage** : récitateur et place utilisée, lots Devine (fait, en cours avec progression, en attente du Wi-Fi), juz téléchargés ou à télécharger, « Les 30 juz », options (Seulement en Wi-Fi, Garder les versets écoutés), « Vider le cache audio » avec confirmation.
- **FunAudioJuz** : en Mémorisation, choisir un juz absent ouvre « Juz 28 pas encore téléchargé » : taille, versets, durée estimée, « Télécharger le juz 28 » ou « Jouer en ligne maintenant ».

**Tâches**

- [ ] Client de téléchargement (délais, reprise, 4 téléchargements en parallèle au plus)
- [ ] Validation de taille et écriture atomique dans le cache
- [ ] Bascule EveryAyah → Islamic Network et table N = position globale
- [ ] File de téléchargement en arrière-plan (lots, juz), avec reprise après fermeture de l'app
- [ ] Détection du réseau (Wi-Fi, données, aucun) et du son coupé
- [ ] Lecteur qui enchaîne plusieurs versets sans blanc
- [ ] Écrans FunAudioPrep, FunAudioSilence, FunAudioErreur, FunAudioStockage, FunAudioJuz
- [ ] Calcul de la place utilisée et vidage du cache

**Acceptation** : en mode avion, chaque jeu reste jouable ; un fichier tronqué n'entre jamais dans le cache ; couper EveryAyah fait passer sur Islamic Network sans que le joueur le voie.

## Flow 9 · Défi 3 vies (ligne 9, vague 3)

Répondre juste le plus longtemps possible ; trois erreurs et la partie s'arrête. Pas de coup de pouce, pas de pause.

**Étapes**

1. **FunDefi** : règle en une phrase, record actuel, choix du mode (3 vies, Sans faute = 1 vie), des questions (Tout mélanger, Récits, Sourates), chrono de 15 secondes (désactivé par défaut, repris du réglage), « Lancer le défi ».
2. **FunDefiQ** : « Question 10 », « 9 bonnes réponses », record et « Encore 4 pour battre ton record », vies restantes, question, « Pas d'indice dans le défi ».
3. Bonne réponse → retour rapide, question suivante.
4. Erreur (ou chrono écoulé, si actif) → **FunDefiVie** : « -1 », « Une vie en moins », bonne réponse et explication, « Plus qu'une vie », « Cette question ira dans ta révision », « Continuer ».
5. Fermer en cours → **FunQuitDefi** : « Arrêter le défi ? Le défi ne se met pas en pause », score, record inchangé, « Continuer à jouer » ou « Terminer la partie ».
6. Dernière vie perdue ou partie terminée → **FunDefiFin** : « Nouveau record » si battu, score, questions jouées, temps moyen par question, les erreurs ajoutées à la révision (question et bonne réponse), « Rejouer » ou « Retour au quiz ».

**Règles** : pas de répétition d'une question dans une même partie ; difficulté croissante si possible ; record par mode ; la partie quittée en arrière-plan plus de quelques minutes se termine ; chrono en pause pendant un écran d'erreur audio (sans objet ici, questions texte).

**Tâches**

- [ ] Écran de départ et ses options
- [ ] Boucle de jeu, vies, chrono optionnel
- [ ] Écrans vie perdue, arrêt, fin et nouveau record
- [ ] Records par mode et badge « Défi réussi » (plus de 10)

**Acceptation** : la troisième erreur mène à la fin ; le record ne change que s'il est battu ; les erreurs sont dans la révision du lendemain.

## Flow 5 · Duel face à face (ligne 5, vague 3)

Deux joueurs, un téléphone posé à plat entre eux : l'écran est coupé en deux, la moitié du haut est retournée, chacun répond en même temps sur sa moitié.

**Étapes**

1. **FunDuel** : prénoms du joueur 1 (en bas) et du joueur 2 (en haut), nombre de questions (5 ou 10), thème (Récits, Sourates), consigne « Posez le téléphone à plat », « C'est parti ».
2. **FunDuelPret** : chaque moitié affiche le prénom et « Je suis prêt » ; la partie démarre quand les deux ont touché.
3. **FunDuelVis** : la même question sur chaque moitié, score de chacun, chrono, « Q 3 / 5 » ; un joueur qui a répondu voit « Réponse envoyée · on attend Awa » ; rappel « Le plus rapide avec la bonne réponse gagne +5 ».
4. Les deux ont répondu (ou chrono écoulé) → **FunDuelVisRes** : sur chaque moitié, « Bonne réponse · +10 · +5 rapidité » ou « Raté · +0 » avec la bonne réponse, puis question suivante.
5. Pause (bouton central ou app en arrière-plan) → **FunDuelPause** sur les deux moitiés : « Le chrono est arrêté · question 3 sur 5 », « Reprendre » ou « Arrêter le duel ».
6. Fin → **FunDuelFin** : chaque moitié montre son résultat (« Victoire, Awa ! 75 pts · 4 / 5 justes », « Bien joué, Moussa ! »), score final « 75 – 50 », « Revanche » (mêmes joueurs, nouvelles questions) ou « Fin ».

**Règles** : +10 par bonne réponse, +5 au plus rapide des deux s'il a juste ; égalité possible ; questions de la banque v1, sans coup de pouce ; le multi-touch doit accepter deux touchers simultanés ; l'écran ne se met pas en veille pendant le duel ; les erreurs du duel ne vont pas en révision (deux joueurs sur un même appareil, voir les écarts) ; seul « duels gagnés » est compté pour le propriétaire du téléphone (joueur 1).

**Tâches**

- [ ] Mise en page écran partagé avec moitié retournée à 180°
- [ ] Gestion de deux touchers simultanés et verrouillage de la réponse par joueur
- [ ] Chrono, calcul des points et de la rapidité
- [ ] Écrans départ, prêts, en jeu, résultat, pause, fin, revanche
- [ ] Maintien de l'écran allumé

**Acceptation** : deux réponses touchées au même instant sont toutes deux prises ; le plus rapide juste reçoit +5 ; la pause fige le chrono des deux côtés.

## Flow 10 · Collection des 114, épreuve et médaille de sourate (ligne 10, vague 3)

Une sourate se gagne en deux temps : ses savoirs (numéro, nom à partir du numéro, sens du nom quand il est clair), puis son épreuve sur les versets, qui donne la médaille.

**Collection**

1. Collection vide → **FunCollVide** : « Ta collection est vide », les 3 savoirs expliqués, « Commencer la collection ».
2. **FunColl** : anneau « 32 sourates complétées », filtres (Toutes, En cours, Juz ‘Amma, À découvrir), légende, grille des 114 (numéro, points de savoirs, état), « M'entraîner sur 10 sourates ».
3. Toucher une case → **FunCollFiche** : numéro, nom, nombre de versets, révélation (mecquoise ou médinoise), nom arabe, « 2 savoirs sur 3 », une carte par savoir (acquis ou « Encore à découvrir »), carte médaille (verrouillée tant que les savoirs manquent), bouton vers le savoir manquant, « Lire » et « Tafsir » (lecteur de l'app).
4. **FunCollQ** (entraînement de 10 questions) : « 4 / 10 », « Sourate 67 · Le sens », question, « Dernier savoir pour Al-Mulk » quand c'est le cas ; moteur commun.
5. Dernier savoir trouvé → **FunCollFin** : « Nouvelle sourate dans ta collection », récapitulatif des savoirs, le verset 1 en découverte, « 33 sur 114 », « Gagner la médaille d'Al-Mulk » (→ épreuve) ou « Continuer l'entraînement · 5 / 10 ».

**Épreuve**

1. **FunEpreuve** : la règle (nombre de questions, seuil), « Commencer » ; pour une sourate de plus de 60 versets → **FunEpreuveParts** (ex. Al-Baqara : 5 parties de 60 versets, état de chaque partie, médaille à la dernière).
2. Format A, **FunEpreuveQ1** : « 3 / 8 », verset en arabe, « Quelle est sa traduction ? », 3 traductions Hamidullah.
3. Format B, **FunEpreuveQ2** : traduction, « Quel est ce verset en arabe ? », 3 versets arabes avec un bouton ▶ pour écouter chacun (service audio).
4. Après chaque réponse, **FunEpreuveQ1Res** / **FunEpreuveQ2Res** : bonne réponse ou « Pas cette fois », le verset complet (arabe, traduction, « Écouter le tafsir en wolof »), puis « Découvre aussi les autres versets » : les deux autres versets proposés avec leur référence, « Nouveau » s'ils n'ont jamais été vus, « Ton choix » sur celui choisi à tort ; « +2 versets ».
5. Fin réussie (80 % arrondi au-dessus, ex. 7 sur 8) → **FunEpreuveFin** : médaille de sourate (pièce dorée, pastille verte avec le numéro) → partage (Flow 11 bis).
6. Fin ratée → **FunEpreuveRate** : « 5 / 8 · Il en faut 7 », « +14 versets découverts », les versets ratés envoyés en révision, « Repasser l'épreuve » ou « Écouter le tafsir d'abord ».

**Règles** : 3 savoirs, ou 2 pour les 51 sourates sans sens clair ; épreuve = toutes les questions jusqu'à 11 versets, 8 de 12 à 60, 8 par partie de 60 au-delà ; nouveau tirage à chaque passage, formats A et B mélangés ; pas de coup de pouce ; on repasse toute l'épreuve (ou toute la partie) en cas d'échec ; textes affichés depuis la base de l'app.

**Tâches**

- [ ] Grille des 114, filtres, états et points de savoirs
- [ ] Fiche sourate (savoirs, médaille verrouillée, liens lecture et tafsir)
- [ ] Entraînement de 10 questions (choix des sourates et du savoir à travailler)
- [ ] Écran « sourate complétée »
- [ ] Moteur de l'épreuve (taille, tirage, seuil, parties)
- [ ] Questions formats A et B, écoute de chaque proposition arabe
- [ ] Découverte des versets et compteur « versets découverts »
- [ ] Écrans de fin (médaille, ratée) et écran des parties

**Acceptation** : Al-Mulk (30 versets) donne une épreuve de 8 questions et demande 7 bonnes réponses ; Al-Ikhlas (4 versets) en pose 4 ; Al-Baqara affiche 5 parties et sa médaille arrive à la 5e.

## Flow 11 · Mes performances et badges (ligne 11)

La page mesure la régularité d'abord (jours de pratique), puis les réussites ; elle mêle les chiffres du quiz et de la lecture.

**Étapes**

1. Aucune activité → **FunPerfVide** : « Ton premier jour t'attend », la règle (lire une page ou répondre à une question), ce qui attend (médailles 0 / 18, sourates 0 / 114, questions), « Jouer ma première question ».
2. **FunPerf** : anneau « 15 jours de pratique », semaine (7 pastilles), « 7 / 7 cette semaine », record ; « Ta semaine » (questions, trouvées du premier coup, réponses retrouvées en révision, récit de la semaine) ; « Explorer » : Mon calendrier, Mes réussites, Tous mes chiffres.
3. **FunPerfCal** : calendrier du mois (jours lecture et quiz, lecture seule, quiz seul), graphique des questions par jour (7, 14, 30 jours), message sur le jour de grâce de la semaine.
4. **FunPerfReussites** : médailles des récits (obtenues sur 18, prochaine médaille avec « Reprendre »), badges avec leur progression.
5. **FunMedailles** : toutes les médailles (obtenue, en cours, à gagner) → détail FunMedaille.
6. **FunPerfChiffres** : Quiz (questions répondues, % du premier coup, questions maîtrisées après révision, record du Défi, sourates de la collection, duels gagnés) et Lecture (pages lues, khatm terminés, heures de lecture active, pages par jour).

**Badges dessinés**

| Badge | Condition |
| --- | --- |
| Une semaine | 7 jours de pratique d'affilée |
| Défi réussi | Plus de 10 bonnes réponses dans le Défi 3 vies |
| Mémoire solide | 20 questions maîtrisées en révision |
| Un mois | 15 jours de pratique sur 30 |
| Demi-collection | 57 sourates dans la collection |
| Champion du duel | 5 duels gagnés |

**Règles** : un jour compte s'il y a une page lue ou une question répondue ; un jour de grâce par semaine comble automatiquement un jour manqué ; « premier coup » = trouvée seul sans coup de pouce.

**Tâches**

- [ ] Brancher les chiffres de lecture existants de l'app (pages, khatm, temps de lecture) sur le calcul des jours
- [ ] Calcul de la série, du record et du jour de grâce
- [ ] Écrans FunPerf, FunPerfCal (calendrier + graphique), FunPerfReussites, FunMedailles, FunPerfChiffres, FunPerfVide
- [ ] Moteur de badges (progression et déblocage)

**Acceptation** : un jour avec seulement de la lecture compte ; un jour manqué dans la semaine ne casse pas la série si la grâce est disponible ; les badges se débloquent au bon seuil.

## Flow 12 · Mémorisation (ligne 12, vague 3)

Le joueur choisit la zone où il veut être évalué ; l'app génère les questions à partir de l'index des 6 236 versets, sans banque écrite à l'avance.

**Étapes**

1. **FunMemoZone** : « Où veux-tu être évalué ? », onglets Sourates, Juz, Hizb, Quart, Tout ; grille de sélection (zones déjà travaillées teintées) ; résumé de la zone (« Juz 30 · 37 sourates · 564 versets ») ; ligne récitation et disponibilité hors connexion ; niveau Normal ou Pièges ; 10, 20 ou 40 questions ; « Commencer · Juz 30 · 20 questions ».
   1. Zone dont le son n'est pas téléchargé → **FunAudioJuz** (télécharger ou jouer en ligne).
2. **FunMemoSourate** : « 6 / 20 », étiquettes zone et niveau, un verset en arabe (écoutable), « De quelle sourate vient ce verset ? », 3 sourates ; en Normal, « Les propositions viennent toutes du juz 30 ».
3. **FunMemoSuite** : verset de départ (lecture audio + texte), « Quel verset vient après ? », 3 versets arabes ; en Pièges, « Deux réponses viennent d'une sourate qui commence de la même façon ».
4. Après chaque réponse : bonne réponse surlignée, écoute du bon verset ; erreur → révision.
5. **FunMemoBilan** : « 17 / 20 », « Maîtrise du juz 30 : 85 % (+5) », score par sourate, « Confusion à travailler » (deux versets proches côte à côte avec leurs références), « 3 versets ratés sont envoyés dans ta révision », « Recommencer le juz 30 » ou « Changer de zone ».

**Génération des questions**

| Format | Bonne réponse | Mauvaises réponses (Normal) | Mauvaises réponses (Pièges) | Exclusions |
| --- | --- | --- | --- | --- |
| De quelle sourate ? | Sourate du verset tiré dans la zone | 2 autres sourates de la zone | Sourates contenant un verset semblable (`similaires`) | Versets `identique_ailleurs` (170), lettres isolées |
| Verset suivant | Verset n+1 de la même sourate | 2 versets de la zone de longueur proche | Versets semblables ou débuts identiques | Dernier verset d'une sourate, refrains répétés dans la sourate (55:13, 77:15…) |

**Maîtrise d'une zone** : part de versets réussis dans la zone sur les dernières parties (formule à fixer), affichée sur la tuile de l'accueil et dans le bilan.

**Tâches**

- [ ] Import de `index-versets.json` (juz, hizb, quart, page, similaires, identique\_ailleurs, lettres\_isolees)
- [ ] Écran de choix de zone (5 onglets, grille, résumé, niveau, nombre)
- [ ] Générateur des deux formats avec exclusions
- [ ] Lecture audio du verset de départ et de la bonne réponse
- [ ] Bilan : score par sourate, confusions, maîtrise
- [ ] Badge de maîtrise sur la tuile Mémorisation

**Acceptation** : jamais de question « verset suivant » sur un refrain ; en Normal, toutes les propositions viennent de la zone ; une confusion répétée apparaît dans le bilan.

## Flow 13 · Rappels et invocations (ligne 13, hors quiz)

Les rappels remplacent la carte « Verset du jour » de l'accueil de l'app ; les invocations forment un onglet à côté dans le même fil.

**Rappels**

1. Première ouverture de l'app dans la journée → **FunRappelModal** : « Rappel du jour · vendredi 28 nov. », thème, titre, arabe, traduction, référence, actions Écouter, Tafsir, Garder, Partager, « Explorer d'autres rappels », fermer.
2. **FunAppHome** : l'ancienne carte « Verset du jour » devient une entrée compacte « Ton rappel du jour · Espérance · Al-Inshirah 94:5-6 · Ouvrir ».
3. **FunRappelFeed** : plein écran, onglets Rappels / Invocations, une carte par écran, glisser vers le haut pour la suivante (aperçu « Gratitude · Al-Baqara 2:152 »), actions latérales Gardé, Partager, Coran, boutons Écouter et Tafsir wolof, cœur en haut → favoris.
4. **FunRappelTafsir** : le tafsir wolof du passage, découpé par verset (« Verset 5 · 1:04 »), lecteur, « Ouvrir dans le Coran ».
5. **FunRappelFavoris** : « Mes rappels · 2 versets gardés », liste des cartes gardées.
6. **FunRappelShare** : image 9:16 « Un rappel du Coran » (arabe, traduction, référence, Coran Wolof, stores), « Partager l'image », « Enregistrer dans la galerie », liens des stores dans le message.
7. « Coran » / « Ouvrir dans le Coran » → lecteur de l'app au verset.

**Invocations**

1. **FunDuaList** : « Invocations du Coran », filtres par thème (Toutes · 71, Pardon, Parents, Famille, Épreuve, Protection, Savoir…), liste groupée par thème : titre, référence, début en arabe, qui l'a dite.
2. **FunDuaCard** : « 1 / 16 · Pardon », thème, qui, titre, l'invocation en arabe et en français, référence, « Voir le verset complet » quand l'invocation n'est qu'une partie du verset, actions Écouter, Tafsir, Garder, Partager ; glisser pour l'invocation suivante du thème.

**Règles** : un rappel du jour par jour, choisi parmi les cartes jamais vues, en variant les thèmes ; le fil évite les cartes déjà vues récemment ; le champ `contexte` s'affiche quand il existe (ex. 64:14) ; une invocation peut avoir des `autres_references` ; Al-Falaq et An-Nas gardées entières.

**Tâches**

- [ ] Import de `rappels_v2.json` (499) et `duaas_v2.json` (71)
- [ ] Choix du rappel du jour et ouverture automatique une fois par jour
- [ ] Remplacement de la carte « Verset du jour » par l'entrée compacte
- [ ] Fil plein écran à défilement vertical, onglets, actions
- [ ] Lecture de la récitation et du tafsir par verset
- [ ] Favoris (rappels et invocations) et écran Mes rappels
- [ ] Image de partage d'un rappel ou d'une invocation
- [ ] Liste et carte d'invocation avec filtres par thème

**Acceptation** : la modale ne s'ouvre qu'une fois par jour ; le rappel du jour est le même dans la modale et l'entrée de l'accueil ; un favori garde sa place après redémarrage.

## Décisions sur les 20 écarts

Les 20 points où la maquette contredisait une décision ou laissait une règle ouverte sont tranchés (le 30/11, Saliou m'a laissé choisir). Les maquettes concernées sont corrigées : lignes 3, 6, 8 et 14.

| # | Sujet | Ce qui était flou | Décision |
| --- | --- | --- | --- |
| 1 | Points dans les manches | FunBravo affichait « +10 », alors que les points sont réservés au Défi et au Duel | « +10 » retiré (ligne 3), « 3 d'affilée » gardé |
| 2 | Étoiles d'une manche | Aucune règle chiffrée | 3 étoiles : tout trouvé seul ; 2 : au moins un coup de pouce, aucune erreur ; 1 : au moins une erreur ; on garde la meilleure note |
| 3 | Choix de la question du jour | Non défini | Une question jamais répondue, d'abord des récits pas encore finis, en alternant récits et sourates ; la même toute la journée |
| 4 | Type de question d'Après l'écoute | La maquette posait une question de contenu, la décision du 28/11 dit banque de l'épreuve | Banque de l'épreuve ; FunEcoute refait avec un verset à traduire (18:25, ligne 6) |
| 5 | Déclenchement d'Après l'écoute | Seuil non fixé | Carte après 5 versets écoutés ou plus dans la session, ou en fin de sourate |
| 6 | Bilan d'Après l'écoute | Les points retenus décrivaient des faits (« Trois cent neuf ans »), alors que les questions portent sur la traduction | FunEcouteFin liste les versets retrouvés : référence et début de la traduction (ligne 6) |
| 7 | Révision des questions sans variante 2 | Sourates, épreuve, Devine, mémorisation n'ont pas de v2 | Même question, réponses mélangées ; pour l'épreuve, nouvelles mauvaises réponses sur le même verset |
| 8 | Erreurs du Duel | Deux joueurs sur un téléphone | Pas d'envoi en révision |
| 9 | Remise à zéro et jours de pratique | Les jours comptent aussi la lecture | Les jours de pratique sont gardés ; textes de FunReglages et FunReset corrigés (ligne 8) |
| 10 | Texte « une épreuve de 8 questions » | Figé dans FunCollFiche | Texte calculé selon la taille de la sourate (toutes, 8, ou parties) |
| 11 | Mauvaises réponses de Devine | Non défini | 2 sourates de longueur proche ou du même juz, jamais la même deux fois de suite |
| 12 | Niveaux de Devine | Non défini | Séries en facile jusqu'à 8 / 10, puis moyen, puis difficile |
| 13 | Chrono du Défi | Que se passe-t-il à 0 ? | Chrono écoulé = une vie perdue ; record séparé par mode |
| 14 | Maîtrise d'une zone | Formule non définie | Part des versets de la zone réussis à leur dernière apparition |
| 15 | « Écouter » dans les rappels | Quelle récitation ? | La même que le quiz (Basfar, service audio) |
| 16 | Récitateur au lancement | « Changer » affiché | « Changer » retiré tant que Basfar est seul (lignes 8 et 14) |
| 17 | Heure « Après Fajr » | Fixe ou heure de prière ? | Fixe en v1 (6 h 30, 13 h, 20 h 30) ; heures de prière si l'app les calcule déjà |
| 18 | Quitter la question du jour avant de répondre | Pas d'écran | Rien n'est enregistré, la question reste disponible |
| 19 | Tuile Après l'écoute sans passage en attente | Pas d'état dessiné | Ouvrir le lecteur avec « Écoute un passage, les questions arrivent ensuite » |
| 20 | Seuils des badges | À confirmer | Gardés : 7 jours, plus de 10 au Défi, 20 maîtrisées, 15 jours sur 30, 57 sourates, 5 duels gagnés |

Les règles des flows ci-dessus s'appliquent avec ces décisions ; quand un flow dit « voir les écarts », c'est ce tableau qui fait foi.

## Recette : tests transverses avant chaque vague

Ces contrôles valent pour toutes les vagues et se refont à chaque sortie, en plus des critères d'acceptation de chaque flow.

**Temps et dates**

- [ ] Passage de minuit pendant une partie : la partie se termine normalement, le jour compte pour la date de la réponse
- [ ] Changement de fuseau ou d'heure du téléphone : pas de jour gagné ni perdu par erreur
- [ ] Jour de grâce : un jour manqué dans la semaine, la série tient ; deux jours manqués, elle repart

**Réseau et son**

- [ ] Mode avion : chaque jeu se lance et se termine
- [ ] Réseau lent (3G) : la première partie de Devine démarre en moins de 10 s ou propose le silence
- [ ] Fichier tronqué, délai dépassé, EveryAyah coupé : bascule et cache sain
- [ ] Son du téléphone coupé : bascule en lecture silencieuse
- [ ] Écoute de contrôle : 1:1, 2:1, 9:1, 18:10 et quelques débuts de sourate

**Cycle de vie**

- [ ] App mise en arrière-plan en pleine question puis reprise : même question, même état
- [ ] App tuée en pleine manche : reprise à la bonne question
- [ ] Mise à jour du contenu (nouvelle version des JSON) : la progression est conservée
- [ ] Remise à zéro : seule la progression du quiz est effacée

**Affichage**

- [ ] Arabe : rendu correct de tous les versets (pas de caractère manquant), même texte que le lecteur
- [ ] Petits écrans (largeur 320) et grande taille de police système : pas de texte coupé dans les badges, boutons et réponses
- [x] Thème sombre de l'app (23/12, `quiz_dark_theme_test.dart`)
- [ ] Accessibilité : boutons d'au moins 44 points, lecteur d'écran sur les réponses et les résultats

**Contenu**

- [ ] Relecture religieuse faite sur les questions de la vague
- [ ] Tous les textes viennent de `textes-quiz.json`
- [ ] Partage testé sur WhatsApp (image + liens) depuis Android et iOS
