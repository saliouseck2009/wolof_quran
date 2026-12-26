# Remplacer les anciens audios déjà téléchargés

Proposition du 26/12/2026, **validée par Saliou et codée le même jour**. Ce qui a été essayé, et ce qui reste : partie 8.

## 1. Le problème

Une archive audio corrigée en ligne n'arrive jamais chez quelqu'un qui avait déjà la sourate. Il garde les mauvais versets, sauf s'il supprime la sourate et la télécharge à nouveau. Vu dans le code d'avant ce travail (les lignes citées sont celles de cette version) :

- `audio_download_queue_service.dart`, lignes 74 à 80 : la demande s'arrête dès que la sourate est marquée comme téléchargée ;
- `database_helper.dart`, ligne 236 : cette marque dit seulement « complète », sans version ni taille ;
- `audio_local_data_source.dart` : rien n'est comparé avec l'archive en ligne ;
- `audio_availability_repository_impl.dart`, ligne 83 : le catalogue en ligne ne signale que les sourates **ajoutées**, jamais les sourates corrigées.

**Douze sourates sont concernées, pas dix.** L'historique d'`algo-practice` en montre deux de plus, corrigées au printemps : la 9 (décalée à partir du verset 119, en ligne du 20 au 22 avril) et la 11 (décalée et incomplète, en ligne du 20 avril au 10 juin).

Les sourates 1 et 108 ont changé aussi, mais avant le premier catalogue de l'app (21 février) : elles ne sont pas dans la liste.

## 2. Reconnaître un ancien audio

J'ai comparé, verset par verset, toutes les versions des 114 archives mises en ligne avec les fichiers actuels. À chaque fois que le contenu d'un verset a changé, sa taille a changé aussi. **La taille suffit donc, sans réseau.**

Mais comparer avec `octets` (« si la taille n'est pas la bonne, c'est un ancien ») a deux défauts :

- la sourate 2 a été compressée à nouveau le 24 décembre : même audio, autres tailles. L'app ferait retélécharger 102 Mo pour rien ;
- si une archive est encore corrigée après la sortie, les téléphones à jour seraient vus comme anciens, sans fin.

**Je recommande l'inverse : reconnaître les anciens fichiers.** L'app contient une petite liste, un verset repère par sourate. L'audio est ancien si le fichier de ce verset manque, ou s'il a une ancienne taille connue.

| Sourate | Verset repère | Ancienne taille (octets) | Taille actuelle | À télécharger |
|---|---|---|---|---|
| 9 | 119 | 72 370 | 122 027 | 52 Mo |
| 11 | 1 | 88 663 | 274 610 | 35 Mo |
| 17 | 52 | 454 180 | 176 479 | 31 Mo |
| 19 | 87 | 220 063 | 161 474 | 19 Mo |
| 26 | 106 | 51 291 | 92 467 | 27 Mo |
| 28 | 27 | 268 396 | 665 600 | 31 Mo |
| 29 | 39 | 272 286 | 263 281 | 17 Mo |
| 35 | 18 | 63 291 | 700 159 | 14 Mo |
| 46 | 11 | 357 427 | 299 898 | 11 Mo |
| 55 | 42 | 306 758 | 108 754 | 9 Mo |
| 83 | 27 | 186 875 ou 175 456 | 95 677 | 8 Mo |
| 85 | 20 | 719 004 | 272 924 | 6 Mo |

Total si quelqu'un a les douze : environ 260 Mo. Le 26 décembre, la taille des douze archives en ligne est bien celle des nouvelles.

Pour la 83, le fichier repère peut aussi manquer : avant le 21 novembre, ses fichiers portaient un autre nom, que l'app ne sait pas lire.

## 3. Ce que la personne voit

**Aucun téléchargement ne part tout seul.** Pas de fenêtre au lancement, pas de notification.

- En haut de la page des audios, seulement si une de ses sourates est ancienne (texte et endroit choisis par Saliou le 26/12) :
  > **Audio corrigé**
  > L'audio des sourates Al Isra', Maryam et Fatir a été corrigé : certains versets n'étaient pas à leur place.
  > **Mettre à jour (64 Mo)** · Plus tard
- Une seule sourate : « L'audio de la sourate Al Isra' a été corrigé : … »
- Plus de trois : les trois premières, puis le nombre. « L'audio des sourates Al Isra', Maryam, As Su'ara et de 4 autres a été corrigé : … »
- Le message dit toujours « l'audio a été corrigé », jamais « la sourate a été corrigée » : le texte du Coran n'a pas changé.
- Les noms sont les noms arabes en lettres latines (`quran.getSurahName`), pas leur sens en français (« Marie », « Le créateur »), qui prêterait à confusion dans cette phrase. En arabe, les noms arabes.
- Le message ne cite que les sourates présentes sur le téléphone.
- « Plus tard » ferme ce message pour de bon, pour ces sourates. Chacune garde une marque « Audio corrigé · Mettre à jour (31 Mo) », pour une mise à jour une par une.
- À la fin : « Audio de la sourate Al Isra' mis à jour ».

Textes en français, anglais et arabe, comme le reste de l'app.

## 4. Données et hors ligne

- **Sans Wi-Fi** : la question qui existe déjà s'ouvre (« Télécharger sans Wi-Fi »).
- **Le Wi-Fi se coupe pendant une série acceptée en Wi-Fi** : les sourates suivantes ne partent pas sur le forfait. Le message revient plus tard.
- **L'ancien audio reste lisible** jusqu'au bout. Le nouveau se prépare dans un dossier à côté. L'app vérifie que tous les versets sont là et que le verset repère est le nouveau, puis échange les deux dossiers.
- **Échec, coupure, manque de place** : l'ancien audio reste, et la mise à jour est proposée à nouveau.
- **Sourate en cours d'écoute** : l'échange attend la fin de l'écoute.
- **App fermée pendant l'échange** : au lancement suivant, l'app termine l'échange ou remet l'ancien audio.
- **App fermée pendant le téléchargement** : il reprend au lancement suivant, seulement en Wi-Fi.

Autoriser simplement un nouveau téléchargement ne suffit pas. Avant ce travail, il aurait masqué la sourate pendant ce temps, l'aurait effacée de la liste en cas d'échec (`audio_download_queue_service.dart`, lignes 177 et 229), et laissé d'anciens fichiers en trop, comme `028-089.mp3`.

## 5. Durées des versets

Le cache des durées (`durations_v1.json`) ne compare que les noms des fichiers, qui ne changent pas : il pourrait garder les anciennes durées. Il est dans le dossier de la sourate, donc l'échange le remplace. Les durées gardées en mémoire par le lecteur sont relues après l'échange.

## 6. Ce qui a changé dans le code

- un nouveau contrôle avec la liste des douze sourates (`corrected_audio_data_source.dart`) ;
- `audio_local_data_source.dart` : préparer à côté, vérifier, échanger ;
- `audio_download_queue_service.dart` : accepter la mise à jour d'une sourate déjà là, sans la masquer ni l'effacer ;
- la page des audios et les textes ;
- des tests : ancien et nouvel audio, sourate 2 jamais proposée, échec, coupure au milieu de l'échange, Wi-Fi perdu, durées.

Un changement touche aussi un premier téléchargement : une archive sans aucun verset est maintenant refusée, au lieu de marquer la sourate comme téléchargée.

Aucun changement de la base, aucune nouvelle dépendance, rien à changer dans `algo-practice`.

## 7. Pas inclus

- **Une correction faite après la sortie** demandera d'ajouter une ligne à la liste, dans une nouvelle version. La même liste pourra être lue en ligne plus tard, dans `availability.json`, si le besoin se confirme.
- **Le jeu en wolof** devra quand même comparer la taille avec `octets` avant d'utiliser une coupe. Pour l'ancienne sourate 2, à décider avec le jeu.
- **Télécharger tout seul en Wi-Fi** : écarté, car 260 Mo sans prévenir, c'est trop, et un Wi-Fi peut être un partage de forfait.

## 8. Essais et reste à faire

Essayé le 26/12 sur un téléphone Android virtuel, avec les vraies archives en ligne :

- message et marques, en clair et en sombre, en français et en arabe ;
- la 19 mise à jour depuis sa ligne ;
- la 85, vrais anciens fichiers, mise à jour pendant l'écoute : l'échange s'est fait à la fermeture du lecteur, et le fichier en trop a disparu ;
- la 17 sans Wi-Fi (la question s'ouvre), puis app coupée en plein téléchargement : l'ancien audio est resté, et la mise à jour s'est terminée au lancement suivant.

Reste à faire :

- **essayer sur un vrai téléphone, et sur iPhone** ;
- **faire relire l'arabe** : les huit textes ont été écrits par Claude.
