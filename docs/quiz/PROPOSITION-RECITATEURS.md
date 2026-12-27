# Plusieurs récitateurs, avec ou sans la traduction en wolof (version 3)

Version 3 : la version 2, dont l'ordre est accepté pour lancer le pilote Basfar, plus quatre précisions vérifiées dans le code : partage vidéo par voix, contrôle de la fin des versets, demande en une seule écriture, tailles et versions par sourate.

## Contexte

Dans l'audio d'Imam Sarr, le ton change d'un passage à l'autre pendant la partie en arabe ; le wolof, lui, est clair et stable. Saliou veut donc une vraie liste de récitateurs. Chacun s'écoute de deux façons :

| Récitateur | Choix |
|---|---|
| Les neuf nouveaux | **Coran et wolof** (récitateur, puis Imam Sarr, verset par verset) ou **Coran seul** |
| Imam Sarr | **Arabe et wolof** ou **Wolof seul**, comme aujourd'hui |

Décisions de Saliou (27/12) :
- audio copié sur son GitHub ;
- neuf récitateurs à terme : Basfar, Al-Husary, Al-Minshawi, Abdul Basit, Alafasy, Al-Hudhaify, As-Sudais, Ash-Shuraym, Yasser Ad-Dussary ;
- Imam Sarr reste le choix de départ, et ce choix se change depuis le Gist.

> Corrigé le 27/12, après l'accord : l'archive de Basfar cite une licence, dont le texte est introuvable. Voir le journal, « La licence ».

**Risque accepté** : EveryAyah ne dit rien du droit de republier, et AlQuran.cloud écrit que les récitations restent la propriété des récitateurs. Retirer une voix du catalogue la cache dans l'app, mais ne reprend ni les fichiers déjà téléchargés, ni les vidéos déjà partagées. D'où un feu vert de Saliou **avant la première publication de chaque voix**.

## Ordre de livraison

| Étape | Contenu | Arrêt |
|---|---|---|
| 0 | Commiter l'existant | |
| 1 | Pilote Basfar, sur l'ordinateur et l'émulateur | **A** : Saliou écoute, puis autorise ou non la publication de Basfar, et dit si le partage vidéo est permis |
| 2 | Le code complet, avec Basfar entier | **B** : essai sur l'iPhone 13 et le Galaxy A16, avec Al-Baqara |
| 3 | Deuxième voix : Al-Husary | **C** : feu vert pour les sept autres |
| 4 | Les sept autres voix | Ouverture dans le catalogue |

Le catalogue ferme tout par défaut : l'app peut partir sur les stores avant que les neuf voix soient prêtes. Elles s'ouvrent ensuite sans nouvelle version.

## Étape 0. Ranger l'existant

« Wolof seul » (W2, W3) et la maîtrise à l'oreille (I4) ne sont pas commités, et ce travail repose dessus. Deux commits sur `feat/quiz`, sans les fichiers exclus par `REPRISE.md`, sans push. Copier ce plan dans `docs/quiz/PROPOSITION-RECITATEURS.md`.

## Étape 1. Pilote

**Principe gardé : un verset reste un seul fichier.** Le téléphone télécharge deux archives, le Coran du récitateur et le wolof de l'imam, puis colle les deux morceaux de chaque verset. Le lecteur, les plages et le partage vidéo ne changent pas de logique.

Script `docs/quiz/recitateurs/preparer.py` :
- source : Basfar 192 kbit/s (6 236 versets présents dans l'index de l'archive, vérifié le 27/12) ;
- format unique : mp3 44,1 kHz mono, 64 kbit/s constant, sans réservoir de bits ;
- **aucun en-tête** : ni ID3, ni Xing/Info (`-write_xing 0 -id3v2_version 0`). Sinon `mp3_duration_parser.dart` lit la durée du premier morceau seulement. Sans en-tête, il calcule d'après la taille du fichier, donc sur les deux voix ;
- un réglage de volume par sourate, basmala en `SSS-000.mp3` sauf sourates 1 et 9, courte pause entre l'arabe et le wolof.

Versets du pilote : sourates 1, 36, 67 et 112, plus 2:1, 2:282 et 9:1. Le fichier produit doit passer ces contrôles, sur l'émulateur Android et le moteur d'Apple :
- la durée affichée couvre les deux voix ;
- on peut avancer directement dans le wolof ;
- la première syllabe du wolof est intacte ;
- la vidéo exportée va jusqu'au dernier mot ;
- pas de clic au collage.

Déjà mesuré sur des fichiers de silence faits avec ces réglages : l'app lit 2,037 s et 3,030 s, puis 5,067 s après collage. Le reste se juge ici, sur de la vraie parole.

**Preuve du contrôle de fin** (voir « Contrôle des voix ») : sur des copies de test, retirer la fin de 2:282, puis le dernier mot seul de 2:282 et d'un verset court. Les trois doivent être signalées.

Si le collage échoue, repli : coller avec `ffmpeg_kit`, déjà dans l'app.

## Étape 2. Le code

**Archives.** Releases de `saliouseck2009/wolof_quran_content` : une par voix (`recitation-basfar-v1`) et une pour le wolof (`wolof-imamsarr-v1`), avec `NNN.zip`, en brouillon jusqu'au feu vert. `audio-wolof-seul-v1` reste « Latest ». Un brouillon ne se télécharge pas sans compte : avant le feu vert, les essais passent par un serveur local.

**Catalogue** (`availability.json`, dépôt `algo-practice`) : nom, nom arabe, adresse, contenu, et **taille et version de chaque sourate**, pour chaque voix et pour le wolof. Écrit par `preparer.py`, jamais à la main. L'app 1.4.1 ne lit que `imamsarr`.
- `allowVideoExport` par voix, **faux si le champ manque**. Vérifié au lancement de l'export, pas seulement à l'affichage du bouton. Faux : l'app le dit et propose l'image ou l'audio d'Imam Sarr. Imam Sarr garde son partage actuel, même hors ligne.
- La taille sert à afficher « Télécharger le wolof · X Mo » avant de télécharger.
- La version reçue est notée à côté des fichiers, dans `download_status.json`, sans toucher à la base. Si celle du catalogue est plus récente, l'app **propose** la mise à jour, comme « Audio corrigé » : rien ne se télécharge tout seul, et l'ancien fichier sert jusque-là.
- Panne réseau : la dernière liste valide est gardée.
- Récitateur retiré d'une liste valide : il n'est plus proposé. S'il était choisi, retour à Imam Sarr avec un message. Ses fichiers restent visibles pour être supprimés. Aujourd'hui, `AudioAvailabilityRepositoryImpl` garderait l'ancienne liste.
- Seules les adresses de `github.com/saliouseck2009/` sont acceptées.

**Téléchargement : le wolof est une tâche à part dans la file**, sous son propre identifiant. La file est déjà unique par identifiant et par sourate, donc sans changer la base :
- changer de mode pendant l'attente ne change pas ce qui a été demandé ;
- après une fermeture, seule l'archive manquante reprend ;
- un échec du wolof n'efface pas l'arabe ;
- deux récitateurs ne téléchargent le wolof qu'une fois.

**Les deux tâches s'inscrivent dans une même transaction**, puis la file démarre. Aujourd'hui, `enqueue` écrit une tâche et lance aussitôt le traitement : une fermeture entre les deux inscriptions perdrait le wolof. Nouvelle méthode dans `DownloadQueueRepository` et `DatabaseHelper`, qui n'inscrit que les archives manquantes.

L'écran montre une seule progression pour les deux tâches. « Téléchargée » dépend du mode : en « Coran et wolof », il faut les deux archives.

**Wolof manquant.** Le dépôt audio ne rend jamais l'arabe à la place sans le dire. Partout où l'on lance une lecture (sourate, verset, plage, mini-lecteur, partage), deux choix : **« Télécharger le wolof · X Mo »** et **« Écouter en arabe cette fois »**. Le second ne change pas le réglage. La suite automatique passe aux sourates complètes, car on ne peut rien demander écran éteint.

**Mode réellement joué.** Il est porté par `PlayingAudioInfo` et `VerseCompletedEvent`, et lu par le lecteur, la notification et les statistiques. L'événement part toujours : `audio_analytics.dart` compte avec lui les sourates terminées. C'est « Après l'écoute » qui ignore le Coran seul.

**Fichiers collés** : nouveau `joined_audio_data_source.dart`, sur le modèle de `wolof_only_audio_data_source.dart`.
- Dossier temporaire, avec une limite : les dernières sourates écoutées seulement, jamais celles que le lecteur tient. Sans limite, ils prendraient autant de place que les deux archives réunies.
- Chaque fichier garde la version et la taille de ses deux sources : un wolof corrigé périme les collages de **toutes** les voix.

**Réglages.**
- Un mode par récitateur remplace « wolof seul oui/non » dans `ReciterRepository` et `QuranSettingsCubit`. Rien n'est publié, donc pas de migration. Clé ajoutée à `BackupContents`. « Coran et wolof » au départ.
- Clé du Gist `default_reciter`, par exemple `{"id": "basfar", "mode": "arabic_wolof"}`. Absente, inconnue ou voix fermée : Imam Sarr.
- **Lire le réglage ne l'écrit plus**, dans `quran_settings_cubit.dart` (trois endroits) et dans `ReciterRepositoryImpl.getSelectedReciter()`. Il s'enregistre au premier choix ou au premier téléchargement. Une installation existante garde le sien.

**Écrans.** Imam Sarr en haut, puis « Récitateurs » ; le mode s'affiche sous celui qui est choisi ; EveryAyah cité en bas. Le bouton du grand lecteur bascule entre les deux modes. Noms en dur à remplacer dans `quran_audio_handler.dart` et `surah_fullscreen_player.dart`. « Auteur de tafsir par défaut » devient « Récitateur par défaut ». Textes en français, anglais et arabe ; l'arabe est à faire relire.

**Ce qui reste en wolof.** « Réécouter en wolof » et l'explication des rappels prennent toujours la voix d'Imam Sarr (`service_locator.dart`, `findFile`). La maîtrise à l'oreille ne change pas.

## Contrôle des voix

Pour **chaque** voix, tout le corpus et pas un tirage :
- 6 236 fichiers lisibles, au bon format ;
- **chaque fichier comparé au texte de son verset** (`decoupe-wolof/reconnaitre.py`), car des durées plausibles peuvent cacher un décalage, comme aux fichiers 53 à 103 de la sourate 17 ;
- **la fin de chaque fichier comparée aux derniers mots du verset** : le mode `files` n'écoute que les 14 premières secondes ;
- durées comparées entre récitateurs. Ce contrôle reste nécessaire : le modèle connaît le Coran par cœur et pourrait écrire de lui-même un mot absent du son ;
- cas douteux écoutés par une personne.

Ces contrôles vont dans `docs/quiz/recitateurs/verifier.py`, qui réutilise les fonctions de `reconnaitre.py` sans modifier `decoupe-wolof/`.

Le temps du contrôle complet se mesure sur Basfar. Une voix à la fois, quatre encodages en parallèle au plus. Pour les neuf : environ 17 Go à télécharger et 8 Go à envoyer.

## Essai sur les téléphones (arrêt B)

Al-Baqara sur le Galaxy A16, puis l'iPhone 13. Trois mesures séparées :
1. Mo téléchargés, l'arabe et le wolof à part ;
2. place maximale occupée pendant la préparation ;
3. délai avant d'entendre le premier verset.

Puis : fermer l'app entre les deux archives, écouter en mode avion et écran éteint, changer de mode en pleine lecture, exporter une vidéo.

Repère : le wolof seul pèse environ **0,7 Go pour les 114 sourates**, 60 Mo pour Al-Baqara, 7 Mo pour Ya-Sin. Ce chiffre ne compte ni l'arabe, ni les fichiers collés. Une personne qui a déjà l'audio d'Imam Sarr télécharge aussi ce wolof pour l'entendre après une autre voix.

**Passer à la deuxième voix demande que cet essai soit réussi sur les deux téléphones**, en particulier le délai avant le premier verset d'Al-Baqara et la reprise hors ligne. Saliou juge si le délai mesuré est acceptable.

**Arrêt C**, avec Al-Husary, le plus long à 64 kbit/s, donc le cas le plus lourd : le wolof ne se télécharge pas une deuxième fois, et supprimer Basfar laisse Al-Husary utilisable avec son wolof.

## Pas inclus

- L'arabe seul d'Imam Sarr.
- La récitation du quiz : elle reste sur EveryAyah, avec Islamic Network en secours, et ses adresses se changent déjà à distance.
- La lecture warsh : ses versets sont numérotés autrement.
- Réutiliser le wolof des archives d'Imam Sarr déjà téléchargées : elles mélangent cinq formats, impossibles à coller tels quels.

## Vérification automatique

- `fvm flutter analyze` sans nouvel avertissement et `fvm flutter test -j 8` vert, en une seule exécution : deux dans le même dossier se gênent.
- Collage : la **durée lue par l'app**, pas seulement les octets ; après correction du wolof de la sourate 67 et accord de la personne, l'app télécharge cette seule archive et refait les collages de Basfar et d'Al-Husary pour cette sourate.
- File : app fermée juste après la demande (les deux tâches sont là), mode changé pendant l'attente, app fermée entre les deux archives, échec du wolof seul, suppression d'une voix sur deux.
- Wolof manquant : les deux choix, réglage conservé, Coran seul compté dans les statistiques mais pas dans « Après l'écoute ».
- Départ : installation neuve hors ligne puis reconnectée avec Basfar dans le Gist ; installation existante avec Imam Sarr ; clé fausse.
- Catalogue : `allowVideoExport` absent, faux et vrai ; taille affichée ; voix retirée alors qu'elle est choisie, panne réseau, adresse refusée.
- Fichiers à étendre : `wolof_only_mode_test.dart`, `audio_local_data_source_test.dart`, `audio_download_queue_service_test.dart`, `audio_availability_repository_impl_test.dart`, `remote_config_service_test.dart`.

À chaque arrêt, mettre à jour `JOURNAL-IMPLEMENTATION.md` et `REPRISE.md` ; à la fin, `A-FAIRE-SALIOU.md` et `FICHE-ESSAI.md`.
