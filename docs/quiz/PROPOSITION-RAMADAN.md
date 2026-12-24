# Un quiz pour le Ramadan

Demande de Saliou (24/12/2026) : « réfléchir à un quiz spécifique au Ramadan, lié au quiz ou à autre chose ». Décision du même jour : **le quiz sort avant le Ramadan**, attendu vers le lundi 8 février 2027. **Choix de Saliou le 24/12 : B, « Comprendre ma prière ».** Codé le jour même (PR1 du journal), fermé à distance comme les autres jeux. A, C et D ne sont pas prévus.

## Ce que l'app a déjà

- 30 versets, un par jour du mois, validés par Saliou (`RamadanVerses.byDay`), affichés sur l'accueil.
- Le jour du mois de chacun, selon la date de début de sa communauté (réglable de 0 à 3 jours).
- L'habillage de nuit, la vraie lune, les dix dernières nuits, la Korité.
- Les jeux du quiz, la révision, les médailles, le parcours de maîtrise.

Ce qui manque : aucune question ne porte sur le Ramadan. Le jeûne n'apparaît que comme mauvaise réponse, dans le récit de Maryam et dans une note de « Devine ».

## A. « 30 soirs » (non retenue)

Un rendez-vous de trois minutes chaque soir, le même pour tous.

1. **Écouter** le verset du jour : l'arabe, puis la traduction en wolof de l'imam.
2. **Trois questions** : le sens du verset, un verset proche sur le même thème, puis une question d'un soir passé, pour ne pas oublier.
3. **La lune du soir s'allume.** Le mois est un calendrier de 30 lunes, du croissant à la pleine lune, puis au dernier croissant.

Règles :
- La lune s'allume quand le rendez-vous est fait, **quel que soit le score**. Pas de série à perdre.
- Un soir manqué se rattrape jusqu'à la Korité.
- Jamais de promesse de récompense religieuse, pas de classement, pas de comparaison entre personnes.
- Un rappel le soir, seulement si la personne l'active (il existe déjà).
- À la Korité : une carte à partager, « 30 versets du Ramadan ».

Exemple, soir 27 (97:3, « La nuit d'Al-Qadr est meilleure que mille mois ») :
- « À quoi cette nuit est-elle comparée ? » **Mille mois** / Cent nuits / Une année entière
- « Selon la même sourate, qu'est-ce qui est descendu pendant cette nuit ? » **Le Coran** (97:1) / La pluie / Une table servie
- Une question d'un soir déjà joué.

| | |
| --- | --- |
| À écrire | 60 questions, chacune tirée d'un verset, en français et en anglais |
| À relire par Saliou | ces 60 questions, **c'est ce qui décide du délai** |
| Audio | 30 fichiers, **10,8 Mo en tout** (mesuré) ; aujourd'hui il faudrait télécharger Al-Baqara entière, 102 Mo. Un petit paquet à part, à héberger |
| Code | un pack « saison », une page calendrier, une page du soir ; les questions, la révision et le partage existent |
| Le reste de l'année | rien n'apparaît. Le même pack peut servir pour les dix jours avant la Tabaski (vers le 16 mai) |

## B. « Comprendre ma prière » (choisie, codée)

Objectif d'ici la Korité : connaître le sens d'Al-Fatiha et des dix dernières sourates, celles qu'on récite chaque jour. C'est le parcours de maîtrise, déjà codé, présenté comme un but du mois, une sourate tous les trois jours.

- Pour : aucune question à écrire ni à relire, peu de code, très utile, et il suit le défi des dix sourates prévu par la communication.
- Contre : pas propre au Ramadan, et le parcours doit d'abord être essayé sur de vrais téléphones.

Ce qui est codé :

| | |
| --- | --- |
| Les sourates | Al-Fatiha, puis d'An-Nas à Al-Fil : 11 sourates, 55 versets dont 54 à savoir (un verset d'Al-Kafirun revient) |
| Une sourate est acquise | quand sa médaille est gagnée : tous ses versets sus, puis confirmés un autre jour. Rien de nouveau à enregistrer, la base ne change pas |
| Déjà apprises | une sourate gagnée avant l'objectif compte |
| Le rythme, pendant le mois | « D'ici la Korité, 2 versets par jour suffisent », recalculé chaque jour selon ce qui reste et la date de début de chacun. Deux jours sont gardés pour confirmer. Au-delà de 7 versets par jour, plus de chiffre : « Prends ton temps » |
| Sur l'accueil de l'app | une carte sous la question du jour, **seulement pendant le Ramadan**, et tant que l'objectif n'est pas atteint |
| Dans l'accueil du quiz | une grande tuile : en tête pendant le Ramadan, sous les Récits le reste de l'année |
| À la fin | la médaille « Ma prière » et son image à partager. Aucune promesse de récompense religieuse, aucun classement, aucune série à perdre |
| Après la Korité | l'objectif reste ouvert, sans parler du mois |
| Ouverture à distance | vague 3, `maitrise` **et** `ma_priere` dans `regles.json` |

Pas dans cet objectif : les paroles de la prière elles-mêmes (inclinaison, prosternation, tachahhoud). Il faudrait une source, une traduction et une relecture par une personne qui connaît le sujet.

## C. « Veillée en famille »

Après le ndogou, un seul téléphone au milieu, deux équipes. Une personne lit la question à voix haute, chaque équipe répond à son tour. Questions des récits et des 30 soirs.

- Pour : ce qui se partage le mieux, et ceux qui n'ont pas l'app jouent aussi.
- Contre : un nouvel écran et de nouvelles règles. Le Duel existe, mais il est fait pour deux personnes face à face.

## D. « Mon juz du jour »

Après la lecture du juz, cinq questions tirées de ce juz.

- Pour : va avec le Khatm du Ramadan ; les questions viennent de textes déjà dans l'app.
- Contre : difficile pour qui lit l'arabe sans connaître la traduction. Les soirs d'échec décourageraient au pire moment.

## Conseil donné avant le choix

**A cette année, avec B comme objectif simple à côté** : une carte vers le parcours, presque sans code. C est la meilleure idée pour l'année prochaine, ou pour cette année si A est fini tôt. D est à écarter.

Sans relecture possible des 60 questions, prendre **B seul** : il ne demande aucun contenu.

## Calendrier (8 février)

| Dates | Travail |
| --- | --- |
| 24 décembre | Choix et code de « Comprendre ma prière » |
| jusqu'au 10 janvier | Saliou essaie « Quiz TEST » sur ses téléphones, corrections |
| 11 au 24 janvier | Essai avec 10 à 20 personnes, corrections |
| **25 janvier** | **Envoi aux stores.** Après cette date, plus rien de nouveau |
| 1er février | Version en ligne, contenu publié, ouverture du quiz à distance |
| 7 février | Veille : l'habillage s'ouvre, et la carte « Comprendre ma prière » avec lui |

Pour connaître les onze sourates à la Korité au rythme de deux versets par jour, il faut commencer dans les premiers jours : le parcours doit être ouvert **avant** le 8 février.
