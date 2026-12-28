# Les récitateurs depuis Quran Foundation

**Validé par Saliou le 28/12/2026.** Q0, Q2, Q3 et Q4 faites le jour même, rien n'est publié : ni le wolof, ni le catalogue, ni le contenu du quiz. Prochaine étape : Q5.

## Décisions de Saliou (28/12)

- Six récitateurs : Al-Husary, Al-Minshawi, Abdul Basit, Alafasy, As-Sudais, Ash-Shuraym. Basfar, Al-Hudhaify et Ad-Dussary sont abandonnés.
- Leurs voix se lisent chez Quran Foundation, plus depuis notre GitHub.
- **Al-Husary est la voix par défaut**, et on suit les règles de Quran Foundation à la lettre.
- Saliou cherche une voix que l'app aurait le droit d'héberger, disponible à tout moment. Le chemin « archive sur GitHub » reste donc dans l'app.
- Le wolof d'Imam Sarr reste sur notre GitHub : l'imam est d'accord.

## Leurs règles, et ce que fait l'app

Sources : `api-docs.quran.foundation/legal/developer-terms/` (20/11/2026, section 3.1) et `/docs/tutorials/faq/` (partie audio), lues le 28/12. EveryAyah leur appartient : les mêmes règles valent pour ses fichiers.

| Règle | Dans l'app |
| --- | --- |
| Ne pas recopier les fichiers ailleurs | Le téléphone les prend chez eux ; rien sur GitHub ni sur un serveur |
| Plus d'une semaine sur le téléphone : seulement si la personne le demande ou l'active | « Télécharger », ou « Garder les sourates que tu écoutes ? », demandé une fois, jamais coché d'office. Sinon, effacé sept jours après l'arrivée du fichier |
| Vérifier la voix au moins tous les sept jours ; effacer un fichier retiré, remplacer un fichier changé | Le petit serveur (ci-dessous). Vaut aussi pour les fichiers collés avec le wolof |
| Fichiers dans l'espace privé de l'app, pas d'export | Déjà le cas |
| Courts extraits partagés par la personne : permis | Partage d'un verset en vidéo gardé, avec le crédit ; la vidéo est effacée de l'app après le partage |
| Citer Quran Foundation et le récitateur | « Quran data provided by Quran Foundation. » et le nom du récitateur : page des récitateurs, À propos, vidéos |
| Tout effacer si la personne, ou eux, le demandent | Une voix retirée est aussi **effacée** ; aujourd'hui elle est seulement cachée |
| Politique de confidentialité et conditions d'utilisation en ligne | Les compléter avant la sortie |

## Le petit serveur

Leur service refuse une app sans serveur : la clé secrète ne doit jamais être dans l'app. Il faut donc un très petit serveur, qui ne contient **aucun fichier audio** :

1. une fois par jour, il demande à Quran Foundation ce qui a changé ;
2. il donne à l'app, pour chaque voix : date du contrôle, versets retirés, versets changés. Quran Foundation ne donne pas la taille des fichiers : l'app la demande au site audio lui-même. Contrat détaillé : `PROPOSITION-SERVEUR-CLOUDFLARE.md`, à valider.

Si l'app n'arrive pas à se renseigner :
- **pas de connexion** : elle garde tout, comme leurs règles le permettent, et vérifie dès le retour d'internet ;
- **notre serveur est en panne plus de sept jours alors qu'internet marche** : les fichiers s'effacent, l'écoute directe continue.

Hébergement : une offre gratuite de type « fonction planifiée », à choisir et à vérifier en Q1. Le compte Quran Foundation et celui de l'hébergeur sont à créer par Saliou.

**Sans serveur**, la seule version conforme efface tout après sept jours, même ce qui vient du bouton « Télécharger ».

## Coran et wolof

Mesuré le 28/12, 2:3 : en préparant **notre** wolof au format de la voix, les deux sons se collent encore bout à bout, sans FFmpeg et sans changer le lecteur. Le fichier collé se décode sans erreur, avec la durée exacte.

| Voix | Format (versets mesurés) | Wolof à préparer |
| --- | --- | --- |
| Al-Husary | 22 kHz stéréo, 64 kbit/s, sauf quatre versets en 44 kHz, 128 kbit/s : 6:134, 6:158, 26:227 et 52:49 (les 6 236 regardés) | une série à ce format |
| Les cinq autres | 44 kHz stéréo, 128 ou 192 kbit/s, sauf trois versets d'Ash-Shuraym en 22 kHz : 78:40, 91:14 et 91:15 (les 31 180 regardés) | aucun : l'app adapte la série déjà en ligne |

- L'app retire l'en-tête et les étiquettes de leurs fichiers avant de coller, sinon la durée est fausse.
- Le wolof est donc publié en **une** série de plus, pour Al-Husary (`wolof-imamsarr-22k-v1`, en ligne depuis le 28 décembre). L'actuelle sert aux cinq autres et à « Wolof seul ».
- Changé en Q6 (28/12) : une série pour les cinq n'aurait pas suffi, leurs débits diffèrent. L'app réécrit donc le début de chaque trame du wolof pour le mettre en stéréo, sans toucher au son, et ajoute l'en-tête qui donne la durée.
- Al-Husary : 6 236 versets dans leur liste, 240 essayés et présents, environ 1,2 Go pour tout le Coran. Un verset arrive en 0,6 s environ depuis le Mac.
- Leur liste n'a pas de basmala à part : l'app joue 1:1 avant chaque sourate, sauf 1 et 9.

## Le quiz

Il lit Basfar chez EveryAyah, avec Islamic Network en secours, et propose des juz à télécharger. Basfar n'est pas dans la liste des voix qu'on peut garder. Le quiz passe donc à **Al-Husary**, avec les mêmes règles que le reste, et sans secours chez un autre site. Il faudra republier le contenu du quiz.

## Ce qui ne change pas

- Tant que `audio_separate` est fermé, tout le monde garde l'audio d'Imam Sarr, comme aujourd'hui.
- À l'ouverture, les nouveaux utilisateurs ont Al-Husary avec le wolof ; ceux qui écoutent déjà Imam Sarr gardent leur voix.
- Écouter télécharge toujours toute la sourate, avec la même question sur les données mobiles, et la limite de 300 Mo reste.
- La base de données.

## Les étapes

| Étape | Contenu |
| --- | --- |
| **Q0** | Retirer Basfar : du catalogue (`availability.json`), puis de GitHub (`recitation-basfar-v1`), puis les copies du Mac (`docs/quiz/recitateurs/sources` et `fichiers`), que les règles limitent aussi à une semaine. **Définitif : accord demandé juste avant** |
| **Q1** | Saliou envoie le message ci-dessous et crée le compte. Claude Code écrit le serveur et l'essaie sur leur environnement de test |
| **Q2** | Les deux séries de wolof, contrôlées. **Arrêt : Saliou écoute dix versets avant la publication** |
| **Q3** | L'app : Al-Husary seul, sept jours, question unique, contrôle des versets, effacement, crédits. Un test par règle du tableau |
| **Q4** | Le quiz avec Al-Husary |
| **Q5** | « Quiz TEST » sur l'iPhone 13 et le Galaxy A16, avec Al-Baqara. **Arrêt : essai de Saliou** |
| **Q6** | Les cinq autres voix. Demandées par Saliou avant l'essai (28/12) : Q5 les essaie avec Al-Husary |

Gist, catalogue, publication et envoi de la branche : toujours demandés avant. Sortie visée : envoi aux stores le 25 janvier. Q6 peut venir après, à distance.

## Message pour Quran Foundation (Saliou l'envoie)

> Assalamu alaikum,
>
> I make a free Quran app with an explanation in Wolof, recorded by our imam. I would like to use your ayah-by-ayah recitations, starting with Al-Husary, and follow your Developer Terms. May I check three points?
>
> 1. My app has no backend. I plan a very small one that runs Content Sync every day and only tells the app which recitation files changed or were removed. It would store no audio. Does this meet the 7-day requirement for downloaded recitations?
> 2. On the device, may the app play each ayah followed by our own Wolof recording, joined in one private file? Your recording is not altered.
> 3. May users share a video of one ayah with this audio, crediting Quran Foundation and the reciter?
>
> I also wrote to EveryAyah on 27 December about hosting copies of recitations. I have since read your terms, and I am removing the copy I had put online.
>
> Jazakum Allahu khayran.
