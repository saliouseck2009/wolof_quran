# Écouter sans télécharger, et séparer l'arabe du wolof

Trois idées de Saliou (27/12/2026), étudiées avant de coder. **Rien n'est codé. À valider.**

## En bref

| Idée | Avis |
|---|---|
| 1. Neuf récitateurs | Oui, le code est prêt pour neuf. Les huit autres peuvent être préparés maintenant, sans les publier |
| 2. Ne plus télécharger l'audio qui mélange arabe et wolof | Oui pour les nouveaux téléchargements, à une condition : garder l'arabe d'Imam Sarr, dans son propre fichier |
| 3. Écouter sans télécharger, avec un cache | Oui. C'est la plus utile, et la plus risquée : l'essayer en premier |
| Nettoyage du cache | Un seuil (option 1), mais en supprimant ce qui n'a pas été écouté depuis le plus longtemps. Pas de nettoyage à date fixe |

## 1. Les neuf récitateurs

Une seule voix est en ligne parce que le plan validé avance voix par voix : Basfar, l'essai sur deux téléphones, puis les autres. Ce n'est pas un mode de test. Au départ, l'app propose Imam Sarr, pas Basfar.

Deux choses retiennent les autres :
- l'essai sur l'iPhone 13 (le Galaxy A16 est réussi) ;
- la réponse d'EveryAyah, d'où viennent les neuf voix. Message envoyé le 27/12, relance le 10 janvier.

**Proposition** : préparer et contrôler les huit voix sur l'ordinateur dès maintenant, sans rien publier. Basfar a pris environ 1 h 15 de calcul, dont 50 minutes de téléchargement. Environ 4 Go par voix sur le Mac, à effacer au fur et à mesure (54 Go libres). Chaque voix garde son feu vert avant publication.

## 2. Séparer l'arabe et le wolof

**Ce qu'on y gagne**
- Une seule façon de ranger l'audio : un fichier arabe, un fichier wolof, réunis à l'écoute.
- Le wolof ne se télécharge qu'une fois, quel que soit le récitateur.
- Un format unique. Les anciens fichiers en mélangent cinq et ne se collent pas à une autre voix.
- L'idée 3 en a besoin.

**Le risque.** Si l'arabe d'Imam Sarr disparaît, tout l'arabe de l'app vient d'EveryAyah. S'ils refusent, une nouvelle installation n'aurait plus aucune récitation.

**Proposition** : couper aussi l'arabe d'Imam Sarr dans son propre fichier. La découpe des 6 236 versets existe déjà. Il reste un récitateur parmi les autres, sans dépendre de personne. Il pèserait environ 0,7 Go en ligne. Le choix de départ se change déjà à distance (`default_reciter`) : Basfar et le wolof si EveryAyah accepte, Imam Sarr sinon.

**Ce qui ne bouge pas**
- Celui qui a déjà téléchargé garde ses fichiers : ils se lisent comme avant, rien n'est retéléchargé ni effacé.
- Les anciennes archives restent en ligne : la 1.4.1 s'en sert.
- L'audio corrigé des 12 sourates reste proposé à ceux qui ont l'ancien.

## 3. Écouter sans télécharger

Aujourd'hui, pour écouter un verset, il faut télécharger toute sa sourate : 125 Mo pour Al-Baqara avec Basfar et le wolof.

**Vérifié le 27/12 sur les archives en ligne** : on peut demander à GitHub un seul verset à l'intérieur de l'archive. Aucun fichier de plus à publier.

| Mesure, depuis l'ordinateur | Résultat |
|---|---|
| Sommaire d'une sourate, une seule fois | 0,8 à 1,6 s |
| 2:255 | 0,5 Mo et 0,7 s par voix ; identique au fichier d'origine |
| 112:1 | 29 Ko, 0,3 s |
| Une heure d'écoute | environ 29 Mo |

**Ce que voit la personne**
- Elle touche « Écouter » : le son part, sans question. L'app prépare les versets suivants pendant l'écoute.
- La sourate n'apparaît pas comme téléchargée. « Télécharger » veut dire : « je veux l'avoir sans connexion, pour toujours ».
- Avec les données mobiles, l'app prévient la première fois (environ 0,5 Mo par minute) et retient la réponse.
- Si la connexion se coupe, la lecture va au bout de ce qui est prêt, puis l'app le dit.

**Un point à préciser dans l'idée de départ.** Le cache contient des versets, pas toujours une sourate entière. Au moment de « Télécharger » :
- tout est déjà là : on marque seulement, sans connexion ;
- il manque des versets : l'app ne télécharge que ceux-là.

## 4. Vider le cache

**Choix : un seuil, sans date fixe.**

| Façon | Avis |
|---|---|
| Les plus anciens d'abord | Presque bien. Mais une personne qui réécoute Ya-Sin chaque vendredi la perdrait, car elle l'a mise en cache en premier |
| **Ce qui n'a pas été écouté depuis le plus longtemps d'abord** | **Conseillé.** Ce qu'on réécoute reste, le reste part |
| Toutes les semaines ou tous les mois | Non. On efface alors qu'il y a de la place, et la personne repaie ses données pour la même sourate |

- Seuil au départ : **300 Mo**, environ 10 heures d'écoute. Réglable (100 Mo, 300 Mo, 1 Go), avec « Vider » et la place occupée.
- Le verset en cours et les suivants ne sont jamais effacés, ni ce qui est téléchargé exprès.
- Le téléphone peut aussi vider ce dossier s'il manque de place : l'app redemande alors le verset.

## 5. Les risques

1. **Le lecteur.** Il reçoit aujourd'hui tous les fichiers d'une sourate avant de commencer. Il devra commencer avec les premiers et recevoir les autres en route, écran éteint compris. C'est le cœur de l'app, et l'iPhone est le plus strict.
2. **GitHub.** Ce n'est pas un service d'écoute en direct. Avec beaucoup de monde, il pourrait ralentir ou limiter. L'adresse se change à distance, par le catalogue, et le téléchargement complet reste possible.
3. **Le calendrier.** Dernier ajout prévu le 10 janvier, envoi aux stores le 25.

## 6. L'ordre proposé

| Étape | Contenu | Arrêt |
|---|---|---|
| E1 | Essai du lecteur seul : une longue sourate verset par verset, écran éteint, connexion coupée puis rendue | Si ce n'est pas fiable, on s'arrête là et l'app reste comme elle est |
| E2 | L'arabe d'Imam Sarr séparé ; nouveaux téléchargements en deux fichiers | Feu vert de Saliou avant de publier l'archive |
| E3 | Écoute sans télécharger, cache, seuil, réglage | |
| E4 | « Quiz TEST » sur les deux téléphones | L'essai de l'iPhone 13 se fait ici, une seule fois, avec Basfar |
| Avec E1 à E3 | Les huit autres voix, préparées et contrôlées | Publication voix par voix, sur accord |

L'écoute sans télécharger se ferme à distance, comme les jeux. Si elle n'est pas solide sur les deux téléphones le 10 janvier, la version sort sans elle.

## 7. À décider par Saliou

1. Garder l'arabe d'Imam Sarr dans son propre fichier (conseillé), ou ne garder de l'imam que le wolof ?
2. Préparer les huit voix dès maintenant, sans les publier, avant l'essai sur l'iPhone ?
3. L'ordre E1 à E4 ?
