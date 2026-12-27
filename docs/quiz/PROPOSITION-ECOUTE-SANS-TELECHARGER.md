# Écouter sans appuyer sur « Télécharger », et Coran et wolof en fichiers séparés (version 3)

**Validée par Saliou le 27/12/2026**, version 3, après deux relectures. Elle remplace la première proposition du même jour. L'avancement est dans `JOURNAL-IMPLEMENTATION.md`, « Écouter sans télécharger ». Arrêts prévus : après E1, puis à E6.

## Contexte

Aujourd'hui, pour écouter un verset, il faut d'abord accepter de télécharger toute sa sourate. Et l'audio de départ mélange le Coran et le wolof dans chaque fichier, ce qui empêche de changer de récitateur.

Ce qu'on veut :
1. toucher « Écouter » suffit : l'app télécharge toute seule, sans appeler cela « téléchargé » ;
2. pour les nouveaux utilisateurs, le Coran (un récitateur) et le wolof (Imam Sarr) sont deux fichiers séparés ;
3. une bascule en config : tant que l'accord n'est pas là, tout reste sur l'ancien audio ;
4. pouvoir prendre le Coran sur une autre plateforme sans refaire l'app.

Décisions de Saliou (27/12) : après la bascule, Imam Sarr ne garde que son wolof ; lancer une sourate la télécharge en entier ; cache de 300 Mo, ce qui n'a pas été écouté depuis le plus longtemps part d'abord ; données mobiles : prévenir la première fois, puis redemander au-dessus de 20 Mo ; bascule refermée : chacun garde ce qu'il a déjà sur son téléphone ; l'écoute automatique en premier ; tout avant la sortie.

## Les règles qui ne cassent jamais

1. Une sourate incomplète n'est jamais marquée ni lue comme complète.
2. Un téléchargement choisi n'est jamais supprimé par le cache.
3. Un fichier en cours d'écriture n'est jamais joué : écrit sous un autre nom, contrôlé, puis renommé.
4. La fin des versets reçus n'est jamais la fin de la sourate.
5. Tout fichier reçu est contrôlé avant d'être gardé.
6. Toute lecture a un comportement défini hors ligne.
7. On ne change jamais la voix de quelqu'un sans qu'il le demande. Seule exception : une voix retirée du catalogue (contrat 6).

Chacune a son test.

## Contrat 1. Ce que fait « Écouter »

**Une seule règle : lancer une sourate la télécharge en entier.** Les versets arrivent trois à la fois, dans l'ordre de l'écoute. Arrêter le son n'arrête pas le téléchargement tant que l'app est ouverte.

| Geste | Téléchargé |
|---|---|
| Lancer une sourate | toute la sourate |
| Un verset, une plage, un rappel, une vidéo | ces versets seulement |
| Répétition, suite automatique | rien : seulement les sourates déjà complètes sur le téléphone |
| « Télécharger » | ce qui manque, puis la sourate est à garder |

**Hors ligne** : ce qui est là se joue. Au premier verset absent, le son s'arrête et l'app dit qu'il faut une connexion.

**Données mobiles**
- La première fois, un message avec le poids de ce qui manque. La réponse est retenue et se change dans les réglages.
- **Au-dessus de 20 Mo, l'app redemande à chaque fois** (décidé par Saliou). Le poids compté est celui qui sera vraiment transféré : les versets manquants des deux voix, ou l'archive entière si le site ne sait pas donner un seul verset.
- **Quitter le Wi-Fi en pleine sourate** : la connexion est regardée avant chaque verset. Avec l'accord général et moins de 20 Mo restants, tout continue. Au-dessus de 20 Mo, le son continue avec seulement cinq versets d'avance, et le reste attend le Wi-Fi ou la réponse de la personne. Sans accord général, l'app joue ce qui est là, puis demande.

**Reprise du téléchargement**

| Situation | Promesse |
|---|---|
| App ouverte | reprend toute seule quand la connexion revient |
| Écran éteint, son en cours | continue : le son garde l'app active |
| Écran éteint, son arrêté (pause, plus de versets) | peut s'arrêter ; reprend quand on rouvre l'app |
| App fermée de force, téléphone redémarré | reprend à la prochaine écoute de la sourate, sans rien perdre |

Aucun service de téléchargement en arrière-plan : je ne le promets pas.

## Contrat 2. L'état des fichiers

Un manifeste par voix et par sourate, `quran_audio/<voix>/<sourate>/manifest.json`, écrit d'un bloc (autre nom, puis renommé) :

| Champ | Rôle |
|---|---|
| `source`, `version` | d'où viennent les fichiers ; une nouvelle version n'est jamais mélangée à l'ancienne |
| `verses` | pour chaque verset présent : taille et CRC |
| `expected` | les fichiers attendus, d'après le sommaire de l'archive, **introduction `000` comprise** quand elle existe. Complet = tous présents : calculé, jamais écrit |
| `keepFor` | les récitateurs pour qui la personne a choisi « Télécharger ». Vide = gardé automatiquement ; sinon, protégé du cache |

La date de dernière écoute n'est pas dans le manifeste, que le téléchargement est en train d'écrire. Elle va dans un petit fichier à part, `quran_audio/last_heard.json`, un seul pour toutes les sourates.

- « Télécharger » sur une sourate complète remplit seulement `keepFor` : aucune requête, aucun fichier déplacé, même pendant l'écoute.
- **Le wolof est partagé.** Télécharger Basfar et le wolof inscrit `basfar` dans les deux manifestes. Vider le cache ou supprimer une autre voix ne touche donc ni l'un ni l'autre. Supprimer Basfar retire son nom ; le wolof ne part que si personne d'autre ne s'en sert. Cela remplace `_deleteUnusedWolof`, qui ne verrait pas les sourates automatiques.
- **Une écriture à la fois par voix et par sourate** : arrivée d'un verset, « Télécharger », suppression. Chacune relit le dernier manifeste avant d'écrire, pour que deux versets arrivés ensemble ne s'effacent pas l'un l'autre.
- **Le manifeste est créé avant le premier verset.** Un dossier avec des versets automatiques en a donc toujours un.
- **Anciens téléchargements** : reconnus par `download_status.json`, jamais par la seule absence de manifeste. L'app compte leurs versets avant de les dire complets ; s'il en manque, elle garde ce qui est là et prend le reste à la prochaine écoute.
- `download_status.json` et la table `downloaded_surahs` ne disent toujours que « téléchargé exprès ». **La base ne change pas.** L'ancien code ne voit donc pas les sourates automatiques comme téléchargées.
- `getAyahAudios` ne rend que des sourates complètes. Le lecteur utilise une méthode à part pour les autres.
- Nettoyage au lancement, **seulement dans les dossiers qui ont un manifeste** : un fichier sans ligne est effacé, une ligne sans fichier est retirée. Un dossier sans manifeste n'est jamais nettoyé.
- Deux demandes du même verset partagent le même téléchargement.
- **Fichiers collés** : `JoinedAudioDataSource` les refait déjà si la version, la taille ou la date d'une des deux voix change. Il colle aujourd'hui une sourate entière ; il devra coller verset par verset, dès que les deux moitiés sont là.

## Contrat 3. Le lecteur

`AudioPlayerService` connaît la liste entière des versets attendus, et joue ceux qui sont arrivés.

- **Départ** : dès le premier verset demandé.
- **Arrivée** : un verset s'ajoute à la file seulement s'il suit le dernier ajouté ; les autres attendent leur tour.
- **Verset absent** : état « chargement », jamais « terminé ». Le verset qui vient de finir compte **une fois exactement**, mais la sourate n'est pas finie : pas de répétition, pas de sourate suivante. Aujourd'hui, le même signal déclenche les deux (`audio_player_service.dart:376`), et ce qui évite de compter deux fois est remis à zéro au passage suivant : le verset 3 pourrait compter de nouveau à l'arrivée du 4.
- **La dernière action de la personne gagne** : après « Pause » pendant l'attente, le verset qui arrive se range sans démarrer.
- **Aller au verset 200** : il passe en priorité, la file repart de 200, puis 201 jusqu'à la fin. Les versets 1 à 199 se téléchargent après ; la lecture n'y revient pas toute seule.
- **Nouvelle lecture, arrêt, changement de mode** : les versets de l'ancienne demande qui arrivent en retard sont ignorés (`_playbackRevision` existe déjà).
- **Ajouter des versets seulement pendant un verset**, jamais au passage de l'un à l'autre (trouvé en E1) : l'iPhone reviendrait au verset d'avant. Cinq versets d'avance au moins, ajoutés par groupes.
- **Durée totale** : affichée quand elle est connue pour tous les versets.

## Contrat 4. Le réseau

Vérifié le 27/12 sur huit archives, anciennes et séparées : lecture par morceaux acceptée, redirections suivies, compression 0 ou 8, sommaire lisible. À compléter en E2 par un contrôle du sommaire des 342 archives en ligne.

- **CRC** : le zip donne celui de chaque verset ; il est contrôlé avant d'écrire.
- **Le nom écrit sur le téléphone vient du numéro du verset**, jamais du zip. Un chemin piégé n'a donc aucun effet.
- **Serveur qui ignore la demande par morceaux, sommaire illisible, format inconnu** : l'app coupe la réponse dès le début, applique la règle des données mobiles au poids de l'archive entière, puis la télécharge. Tous ses versets sont gardés, puisqu'ils sont payés.
- Taille maximale par verset et par archive ; seul le mp3 est accepté.
- **Sites permis : une liste fixée dans l'app**. Un site hors de la liste demande une nouvelle version de l'app.

## Contrat 5. Le cache

- **300 Mo pour tout le téléphone**, toutes voix comprises. Réglage : 100 Mo, 300 Mo, 1 Go, et « Vider ».
- Comptent : les sourates gardées automatiquement **et** les fichiers collés, à leur taille réelle. Les téléchargements choisis ne comptent pas.
- Ordre : d'abord les fichiers collés qui ne servent pas (ils se refont sans connexion), puis la sourate écoutée il y a le plus longtemps.
- « Écoutée » : au moins un verset entendu jusqu'au bout. La date est écrite **une seule fois par écoute**, à la fin du premier verset, et non à chaque verset : la sourate en cours est déjà protégée, une date plus précise ne sert à rien.
- **Le lecteur n'attend jamais cette écriture.** `audio_cache_keeper.dart` écoute les événements du lecteur et écrit à part ; si l'écriture échoue, le son continue et seul l'ordre du cache est moins juste.
- Jamais effacé : ce que le lecteur tient (`holdsSurah`, la sourate en cours et celle déjà placée derrière elle) et ce qui se télécharge.
- Sourate plus grande que le seuil : elle se lit, seule dans le cache, et part à l'écoute suivante.
- La place se fait **avant** le téléchargement, d'après la taille annoncée. Un seul travail à la fois : jamais une suppression pendant une écriture.

## Contrat 6. La bascule

Clé du Gist `audio_separate`. Absente ou fausse : ancien audio. Hors ligne : la dernière valeur reçue ; jamais reçue : fermée.

| Personne | Bascule fermée | Bascule ouverte |
|---|---|---|
| Nouvelle installation, rien écouté | Imam Sarr, ancien audio | récitateur de départ (`default_reciter`) et wolof séparé |
| 1.4.1, avec ou sans fichiers | Imam Sarr, ancien audio | **rien ne change**, y compris pour ses prochaines sourates ; les récitateurs lui sont proposés |
| Installée avant la bascule, a déjà écouté | Imam Sarr, ancien audio | **rien ne change**, même chose |
| Écoute déjà un récitateur | **son récitateur reste**, avec les sourates déjà sur son téléphone, même hors ligne. Une sourate absente : l'app dit que cette voix n'est plus proposée et offre Imam Sarr pour cette sourate, sans changer son réglage | son récitateur, avec toutes les sourates ; rien à refaire à la réouverture |
| Hors ligne | dernière valeur reçue | dernière valeur reçue |

- **Deux gestes différents, à distance.** Fermer la bascule arrête les nouveaux téléchargements, et chacun garde ce qu'il a. Retirer une voix du catalogue l'arrête partout, avec retour à Imam Sarr et un message : c'est déjà codé (`takeWithdrawnSelection`), et cela sert si quelqu'un exige l'arrêt complet.
- Bascule fermée, le wolof manquant peut encore se télécharger : il est à Imam Sarr.
- Écouter ou télécharger compte comme un choix, et il est enregistré. La 1.4.1 enregistre déjà Imam Sarr.
- Une bascule reçue pendant une lecture attend la fin de cette lecture.
- « Wolof seul » pour un nouvel utilisateur : archive `wolof-imamsarr`, jamais l'ancien audio. Même chose pour les rappels, « Réécouter en wolof » et la maîtrise à l'oreille.
- Les anciennes archives restent en ligne.

## Les étapes

| Étape | Contenu | Fichiers principaux |
|---|---|---|
| **E1** | Prototype du contrat 3, avec des fichiers locaux : trois versets, un qui manque, un qui arrive tard, un saut au verset 200, deux demandes en même temps. Puis Al-Baqara avec des arrivées simulées, écran éteint, sur l'émulateur Android et le simulateur iOS. **Arrêt : je te montre le résultat** | `audio_player_service.dart` |
| E2 | Contrats 1, 2 et 4 : manifeste, lecture dans les archives, reprise, écrans sans la feuille « Télécharger d'abord ». Se ferme à distance (`auto_download`) | nouveau `verse_archive_data_source.dart`, `audio_local_data_source.dart`, `surah_mini_player_cubit.dart`, `ayah_playback_cubit.dart`, `audio_download_to_play_modal.dart` |
| E3 | Contrat 5 : cache et réglages | nouveau `audio_cache_keeper.dart`, `joined_audio_data_source.dart` |
| E4 | Contrat 6 : bascule et migration | `remote_config_service.dart`, `reciter_local_data_source.dart`, `surah_sound_repository_impl.dart` |
| E5 | Autre plateforme (ci-dessous) | `audio_catalog.dart`, `audio_catalog_json.dart` |
| E6 | « Quiz TEST » sur l'iPhone 13 et le Galaxy A16. **Arrêt : ton essai** | cahier de test, `FICHE-ESSAI.md` |

**La démonstration de E1.** Le verset 3 finit, le 4 manque. On vérifie que le 3 compte une fois, que la sourate attend, et que le 4 part à son arrivée. Puis deux variantes : « Pause » pendant l'attente (le 4 arrive et ne démarre pas), et saut au verset 200 (le 4 arrive et ne ramène pas la lecture en arrière). E1 prouve l'ordre, l'attente et la reprise. **E1 ne prouve pas la vitesse.**

**Le délai du premier son : 3 secondes au plus**, du toucher au son entendu, cache vide, sur l'iPhone 13 et le Galaxy A16, en Wi-Fi puis en 4G, débit noté. Première mesure à la fin de E2 sur l'émulateur, la vraie en E6. Au-delà, je te le dis avant de continuer.

## E5. Une autre plateforme pour le Coran

**Préparé maintenant** : le catalogue dit comment une voix est rangée, `"layout": "zip"` (par défaut) ou `"files"` avec une adresse par verset. Le lecteur, le cache et les écrans ne voient pas la différence.

**Pour `files`, une liste de contrôle est obligatoire** : taille, CRC et durée des 6 236 versets, faite par nos scripts pendant le contrôle de la voix et gardée sur ton GitHub. Si la plateforme change un fichier, l'app le refuse au lieu de jouer autre chose.

**Coller les deux voix.** Avec nos archives, l'app met les octets bout à bout, sans FFmpeg : déjà mesuré, premier verset d'Al-Baqara en 1,1 à 1,4 s. EveryAyah, Quran.com et Islamic Network donnent un autre format (stéréo, 128 ou 192 kbit/s) : là, il faudrait `ffmpeg_kit`. **Avant de choisir une telle plateforme**, mesure sur le Galaxy A16 : délai, processeur et batterie, taille, volume, écran éteint. Si c'est trop lent, on garde des copies à notre format.

**Rien n'est ouvert** sans la plateforme choisie, le droit d'utiliser la voix et cette mesure. Les huit autres voix attendent ce choix.

## Ce que je ne fais pas sans te demander

Modifier le Gist ou le catalogue en ligne, publier une voix, pousser la branche, ouvrir une PR. La bascule s'essaie dans « Quiz TEST », pas dans le vrai Gist.

## Vérification

- Un commit par étape, `fvm flutter analyze` sans avertissement, toute la suite de tests.
- **Règles** : un test pour chacune des sept.
- **Lecteur** : tous les cas du contrat 3, dans `audio_player_service_logic_test.dart` et `audio_player_service_reload_test.dart`.
- **Fichiers et réseau** : petit serveur local dans les tests ; app tuée pendant une écriture, CRC faux, morceaux ignorés, adresse expirée, chemin piégé, version changée en route ; deux versets qui arrivent pendant « Télécharger », tous deux présents et protégés après redémarrage ; ancien téléchargement incomplet ; Wi-Fi quitté en pleine sourate ; archive entière proposée pour un seul verset.
- **Wolof partagé** : Basfar et wolof gardés, autre voix essayée puis supprimée, cache vidé : Basfar et son wolof jouent encore en mode avion.
- **Cache** : chaque ligne du contrat 5, dont suppression et téléchargement en même temps ; une seule écriture de la date pour une sourate entière, et une écriture lente ou en échec qui ne retarde pas le verset suivant.
- **Bascule** : chaque case de la matrice, et une bascule reçue pendant une lecture.
- **En vrai**, avec les archives en ligne : Al-Baqara arrêtée au verset 10, avion, app tuée, seuil atteint ; octets comparés aux fichiers d'origine.
- **Mesures** : délai du premier son, place totale, batterie sur 30 minutes, sur les deux téléphones.
- Documents : `PROPOSITION-ECOUTE-SANS-TELECHARGER.md` remplacé par ce plan, puis journal, `REPRISE.md`, `A-FAIRE-SALIOU.md` ; textes arabes ajoutés à la liste à relire.
