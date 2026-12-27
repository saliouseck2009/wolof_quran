# Écouter le Coran en « Wolof seul »

Demande de Saliou du 26/12/2026 : l'app doit montrer clairement que l'on peut écouter n'importe quel verset uniquement en wolof. **Version 3 : ses pistes du même jour, puis l'essai de précision (W1), fait et concluant. La préparation des fichiers et le réglage (W2) sont codés le 26 décembre, sans rien de visible : aucun écran ne propose encore le mode.**

## 1. Ce que la personne voit

**Un seul réglage, valable partout.** Il est rangé avec le récitateur : « Wolof seul » ou « Arabe et wolof ». Toute lecture le suit : une sourate, un verset, un passage, un rappel, « Réécouter en wolof » dans le quiz.

| Endroit | Ce qu'on y trouve |
|---|---|
| **Liste des récitateurs** | Sous Imam Sarr, un interrupteur « Wolof seul », avec une ligne d'explication : « Écouter la traduction sans la récitation en arabe » |
| **Lecteur plein écran** | Un petit bouton « Wolof seul » ou « Arabe et wolof », sur la ligne du bouton de répétition. Cette ligne existe déjà et ne contient qu'une icône : aucune place en plus |
| **Partage en vidéo** | Le choix entre les deux, pour ce partage seulement. Au départ, c'est celui du réglage |

Détails :

- **Le bouton du lecteur change le réglage lui-même.** Un choix « juste pour cette fois » créerait deux vérités : la liste dirait une chose, et le lecteur une autre.
- Si l'on change pendant l'écoute, le verset en cours reprend à son début, dans le nouveau mode.
- Au départ, c'est « Arabe et wolof » : rien ne change pour personne sans l'avoir demandé.
- Le petit lecteur et la notification affichent « Wolof seul » quand ce mode est actif, sans bouton.
- La feuille d'un verset ne demande pas la langue. Son bouton l'annonce : « Lire 1 verset en wolof ». J'y ajoute « Ce verset », car il faut aujourd'hui passer par « Personnalisée » pour un seul verset.
- La barre de progression et la durée sont celles du wolof.
- Textes en français, anglais et arabe. L'arabe est à faire relire.

**Pourquoi garder un bouton dans le lecteur** : la liste des récitateurs s'ouvre rarement. Avec elle seule, peu de gens découvriraient le wolof seul.

**Le partage y gagne aussi** : la vidéo est environ deux fois plus courte, donc plus de versets tiennent dans un statut WhatsApp de 90 secondes. Pour 36:12, 15 secondes au lieu de 32.

### Les futurs récitateurs

Chaque récitateur dit ce que contient son audio :

| Contenu | Dans la liste |
|---|---|
| Arabe et wolof, avec une découpe | l'interrupteur « Wolof seul » |
| Arabe et wolof, sans découpe | l'étiquette « Arabe et wolof » |
| Wolof seulement | l'étiquette « Wolof » |
| Arabe seulement | l'étiquette « Arabe » |

Le réglage est gardé pour chaque récitateur. Dans cette version, il n'y a qu'Imam Sarr : je prépare seulement cette information, pas les autres cas.

**À décider quand arrivera un récitateur en arabe seulement** : les rappels et le quiz proposent d'écouter « en wolof ». Il leur faudra garder un récitateur qui a le wolof, même si l'on en choisit un autre pour la lecture.

## 2. Comment ça marche

L'app garde les fichiers qu'elle a déjà, et **prépare elle-même sur le téléphone un petit fichier en wolof pour chaque verset**, à partir de la découpe (`assets/audio/wolof_cuts_imamsarr.json`, 31 Ko compressée, tirée de `decoupe-wolof/debuts-wolof.json`). **Rien à télécharger.**

- Elle recopie les morceaux du mp3 sans les réencoder : même son, à l'échantillon près.
- Elle le fait sourate par sourate, à la première écoute en wolof seul. La plus longue sourate prend 0,2 seconde sur un Mac. Le temps sur un téléphone reste à mesurer.
- Ces fichiers pèsent environ la moitié de l'audio d'origine : 59 Mo pour la sourate 2, 7 Mo pour Ya-Sin, 780 Mo pour qui écouterait les 114 sourates. Ils vont dans le dossier temporaire de l'app : le téléphone peut les effacer s'il manque de place, et l'app les refait.
- Pour le lecteur, rien ne change : **un verset reste un fichier**.

| Cas | Ce que fait l'app |
|---|---|
| 6 228 versets | recopie de l'instant de départ à la fin |
| 8 versets où l'arabe revient au milieu (20:64, 85:9, 85:11, 87:7, 89:23, 98:5, 98:6, 98:8) | met les passages en wolof à la suite dans un seul fichier. Vérifié sur le son des 8 |
| Introduction d'une sourate (`SSS-000.mp3`) | la passe : elle commence en arabe et n'a pas été découpée |
| Ancien audio, pas encore mis à jour | voir ci-dessous |

**Reconnaître un ancien audio.** Une coupe ne vaut que pour le fichier mesuré. L'app compare la durée du fichier avec celle du fichier mesuré, à 0,1 seconde près. Si elle diffère, elle joue le verset entier, comme aujourd'hui : jamais une coupe au mauvais endroit. Elle fait de même si un fichier est abîmé, ou si le téléphone n'a plus de place. La durée vaut mieux que la taille (`octets`) : la sourate 2 a été compressée à nouveau, et ceux qui ont l'ancienne version peuvent garder la leur. Vérifié sur 9 de ses versets, du 1 au 286 : même durée, et aucun décalage à l'instant de la coupe.

## 3. L'essai de précision (W1), fait le 26 décembre

Mesuré en comparant le son qui sort du lecteur avec le fichier d'origine, sur un émulateur Android et avec le moteur audio d'Apple sur Mac.

| Façon de faire | Android | Moteur d'Apple |
|---|---|---|
| Démarrer au milieu du fichier, sans réglage | jusqu'à 0,5 s d'arabe en trop environ | jusqu'à 0,36 s d'arabe en trop |
| Démarrer au milieu, avec le réglage de précision | bon endroit, mais le début reste muet : 0,07 s en général, 0,11 s au pire | bon endroit, mais jusqu'à 0,07 s muet |
| **Petit fichier recopié** | **0 milliseconde d'écart, 218 versets** | **0 milliseconde d'écart, 413 versets** |

- Avec le réglage de précision seul, un petit bout du premier mot se perdrait dans environ 4 % des versets sur Android, et 1 % sur Apple. Cause : dans un mp3, un morceau a besoin d'octets rangés dans les morceaux d'avant.
- Douze versets lus à la suite s'enchaînent sans trou ni reste, des deux côtés.
- La recopie donne le même son que l'original sur les 6 236 versets, au premier passage en wolof pour les 8 versets qui en ont plusieurs.

La méthode a été essayée avec `decoupe-wolof/recopier.py`, puis réécrite en Dart pour l'app (`mp3_cutter.dart`). Les 6 236 fichiers des deux versions sont identiques octet pour octet, sauf 2:56 et 2:264, qui commencent un échantillon plus loin (0,05 milliseconde), et les 8 versets en plusieurs passages, contrôlés à part.

**Pas encore vérifié** : un vrai iPhone et un vrai Android.

## 4. Les étapes

| Étape | Contenu |
|---|---|
| W1 | L'essai de précision. **Fait.** |
| W2 | La découpe dans l'app, la recopie des fichiers, les versets en plusieurs passages, l'ancien audio, le contenu et le réglage du récitateur. **Codé** (`5565a67`). |
| W3 | **Codé le 26 décembre.** La liste des récitateurs, le bouton du lecteur, « Ce verset », petit lecteur, notification, rappels, textes. Changer de mode pendant l'écoute reprend le verset en cours au début. Aussi un défaut déjà présent, corrigé : quand une sourate jouait avec son introduction, le bouton du verset en cours était décalé d'un verset. Textes arabes à faire relire (liste au point 8) |
| W4 | **Codé le 27 décembre.** Le partage en vidéo. Une vidéo suivait déjà le réglage ; la feuille de partage a maintenant un choix « Son de la vidéo », qui part du réglage et ne le change pas. Pour les autres récitateurs : « Coran et wolof » ou « Coran seul » |
| W5 | Recette sur émulateur, puis sur les téléphones de Saliou. Sur l'émulateur Android, la sourate 1 est faite : interrupteur, changement de mode en écoute, en pause et cinq fois de suite, « Ce verset », notification, réglage gardé après un redémarrage |

## 5. Ce qui change dans le code

Fait en W2 :

- `assets/audio/wolof_cuts_imamsarr.json`, écrit par `decoupe-wolof/exporter.py` avec la durée de chaque verset. **À relancer si une coupe change** : l'app refait alors les fichiers toute seule ;
- `reciter.dart` : le contenu de l'audio. Le réglage est gardé par récitateur, et rangé dans la sauvegarde automatique comme les autres ;
- la recopie, dans `core/utils/mp3_cutter.dart`, et les fichiers, dans `wolof_only_audio_data_source.dart`, hors du fil principal pour ne pas bloquer l'écran ;
- `audio_repository_impl.dart` : `getAyahAudios`, le seul endroit qui donne les fichiers à jouer, rend les petits fichiers quand « Wolof seul » est actif.

Fait en W3 :

- `quran_settings_cubit.dart` : le réglage, connu de tous les écrans ;
- `audio_player_service.dart` : `reloadFiles` reprend le verset en cours avec les autres fichiers, pour un verset seul, une sourate et sa suite, ou une plage. En pause, il reste en pause. `main.dart` l'appelle dès que le réglage change ;
- `reciter_list_item.dart`, `surah_fullscreen_player.dart`, `surah_mini_player_overlay.dart`, `ayah_range_play_sheet.dart`, `quran_audio_handler.dart`, `reminder_tafsir_sheet.dart` et les textes ;
- la fenêtre d'un verset s'appelle maintenant « Écouter » : « Lire plusieurs versets » ne convenait plus avec « Ce verset ».

Fait en W4 :

- `daily_inspiration_share_modal.dart` : le choix du son, et la durée de la vidéo qui le suit. Si un verset garde son arabe (audio différent de celui qui a été mesuré), la feuille le dit ;
- `audio_management_cubit.dart` : `readAyahAudios` lit les fichiers d'une vidéo sans toucher à ceux des lecteurs.

Vérifié sur Mac avec le vrai audio et les commandes de l'app (15 versets : 1:1 à 1:7, 112, 85:9 à 85:11, 2:255) : le premier et le dernier mot de chaque verset sont dans la vidéo. Pas encore essayé sur un téléphone.

Aucun changement de la base, aucune nouvelle dépendance. « Après l'écoute » (quiz) compte un verset écouté en wolof seul comme écouté, puisque le quiz porte sur le sens.

## 6. Pas inclus

- L'arabe seul pour Imam Sarr. La même découpe le permettra plus tard.
- L'ajout d'autres récitateurs.
- Le jeu à l'oreille (I4), qui se servira du même lecteur.
- La mise en ligne de la version coupée : un chantier à part. L'imam a donné son accord, et elle se partage librement (Saliou, 26 décembre).

## 7. Choix pris tels quels

Saliou a demandé la suite le 26 décembre sans revenir sur ces quatre points. Ils se voient en W3 et se changent facilement.

1. Le bouton du lecteur change le réglage, pas seulement l'écoute en cours.
2. « Arabe et wolof » au départ.
3. L'introduction de la sourate passée en wolof seul.
4. L'ajout de « Ce verset ».

## 8. Textes arabes à faire relire

| Où | Français | Arabe |
|---|---|---|
| Récitateur, lecteurs | Wolof seul | الولوفية فقط |
| Grand lecteur | Arabe et wolof | العربية والولوفية |
| Récitateur | Écouter la traduction sans la récitation en arabe | الاستماع إلى الترجمة دون التلاوة بالعربية |
| Grand lecteur, appui long | Changer entre « Wolof seul » et « Arabe et wolof » | التبديل بين «الولوفية فقط» و«العربية والولوفية» |
| Fenêtre d'un verset | Ce verset | هذه الآية |
| Fenêtre d'un verset | Lire 1 verset en wolof | تشغيل آية واحدة بالولوفية |
| Partage | Son de la vidéo | صوت الفيديو |
| Partage | L'arabe n'a pas pu être retiré de tous ces versets : il restera dans la vidéo. | تعذّر حذف العربية من بعض هذه الآيات، وستبقى في الفيديو. |
| Rappels | Le verset est expliqué en wolof, sans la récitation en arabe. | شرح الآية بالولوفية دون التلاوة بالعربية. |
