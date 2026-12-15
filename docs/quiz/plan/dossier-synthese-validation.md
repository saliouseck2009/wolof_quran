> Export de l'onglet « Synthèse et validation » du dossier de validation (https://claude.ai/artifact/8HWQAgLaCfZsb2nKEBYwKK). Contexte et historique des décisions ; ne fait pas foi face au brief et au plan.

# Quiz Coran Wolof : dossier de validation avant le code

Nov 29, 2026 · @Saliou Seck

## Comment lire ce dossier

Le design et le contenu du quiz sont terminés : ce dossier rassemble tout ce qui a été décidé, pour une dernière relecture avant le code. Chaque partie se termine par ce qu'il te reste à valider.

| Support | À quoi il sert |
| --- | --- |
| [Maquettes](https://claude.ai/artifact/DduSX5mvKEzbJJMdJegg9F) | Page « Version fun », lignes 1 à 14 : tous les écrans |
| [Contenu à produire](https://claude.ai/artifact/WA4rrRi36HBYDogeJECCgb) | Suivi des chantiers de contenu (onglets À faire, Récits, Sourates, Invocations) |
| [Ce que nous préparons](https://claude.ai/artifact/5iTZnH1Vww3RwA7zgxvgFg) | Version courte à partager avec des amis |
| `wolof_quran/docs/quiz/` | Tous les fichiers de contenu (questions, extraits, rappels, audio, textes) |

Les numéros de ligne cités ci-dessous sont ceux du canvas. Rien n'a encore été relu par une personne compétente en sciences islamiques : tous les fichiers portent `verifie=false`.

Le détail de l'implémentation, flow par flow, est dans l'onglet Implémentation détaillée.

## Vue d'ensemble

Le quiz est une « salle de jeux » dans l'app : 8 jeux, une progression commune, et deux rubriques hors quiz (rappels et invocations). Hudhud, la huppe du récit de Sulayman, sert de guide ; aucun humain ni prophète n'est dessiné.

| Jeu ou rubrique | Principe | Lancement |
| --- | --- | --- |
| Question du jour | 1 question par jour, sans chrono, même ratée le jour compte | Vague 1 |
| Récits du Coran (manches) | 18 récits, 33 manches de 3 à 5 questions, étoiles et médaille par récit | Vague 1 |
| Après l'écoute | Questions sur les versets dont on vient d'écouter le tafsir wolof | Vague 1 |
| Révision | Les erreurs reviennent à 1, 3, 7 et 21 jours, formulées autrement | Vague 1 |
| Devine la sourate | Écouter un extrait récité, trouver la sourate | Vague 2 |
| Collection des 114 | Savoirs par sourate + épreuve, médaille de sourate | Vague 3 |
| Défi 3 vies | Enchaîner les questions jusqu'à 3 erreurs, avec points | Vague 3 |
| Duel | Face à face sur un téléphone posé à plat | Vague 3 |
| Mémorisation | Zone au choix (sourates, juz, hizb, quart), « De quelle sourate ? » et « Verset suivant » | Vague 3 |
| Rappels et invocations | Cartes de versets à l'ouverture de l'app, fil continu, 71 invocations | À décider |

Une seule mesure de régularité : les **jours de pratique** (lire ou finir un quiz). Les points n'existent que dans le Défi et le Duel.

- [ ] Valider l'ordre des vagues, et dater les Rappels et invocations (indépendants du quiz)

## Parcours et écrans, ligne par ligne

Les 15 lignes du canvas couvrent chaque jeu de bout en bout, y compris les états vides, les erreurs et les sorties. La colonne de droite liste ce qui mérite un dernier coup d'œil.

| Ligne | Ce qui est dessiné | À valider |
| --- | --- | --- |
| 1 · Accueil Quiz | Salle de jeux : question du jour dorée, semaine, « 2 à revoir », tuiles par jeu, tuile Mémorisation ; états « tout est fait » et première visite | Textes des tuiles et des badges (une ligne, sans icône) |
| 2 · Question du jour | Question, bonne réponse, ratée (jour validé quand même, question en révision) | La question ratée qui valide le jour |
| 3 · Manche (récits) | Liste des 18 récits, fiche récit (manches en frise, accroches), question, coups de pouce, bilan, quitter | Récits tous ouverts, manches débloquées dans l'ordre |
| 4 · Devine la sourate | Écouter / Lire en silence, bonne et mauvaise réponse, bilan de série | Récitation seule, sans tafsir |
| 5 · Duel | Écran partagé tête-bêche, +5 au plus rapide, pause | Jouable sans son ? (questions texte seulement) |
| 6 · Après l'écoute | Carte dans le lecteur après le tafsir, questions de l'épreuve sur les versets écoutés | Moment où la carte apparaît |
| 7 · Révision | Questions dues, variante « formulée autrement », rien à revoir | Paliers 1/3/7/21 jours |
| 8 · Rappel et réglages | Notification, choix de l'heure, réglages du quiz (son, vibrations, chrono, coups de pouce, récitateur, hors connexion, recommencer à zéro) | « Recommencer à zéro » n'efface que le quiz |
| 9 · Défi 3 vies | Partie, vie perdue, arrêter, fin | Chrono désactivé par défaut |
| 10 · Collection des 114 | Grille, fiche sourate, entraînement, épreuve en parties (Al-Baqara = 5 parties), médaille, collection vide | Seuil de l'épreuve (80 %) |
| 11 · Mes performances | Jours, réussites, médailles, première visite | Ce qui est montré à un débutant |
| 11 bis · Médaille | Bilan de la dernière manche, nouvelle médaille, détail, image de partage 9:16 | Texte du message de partage |
| 12 · Mémorisation | Choix de la zone et du niveau, « De quelle sourate ? », « Verset suivant » (pièges), bilan des confusions | Niveau Pièges |
| 13 · Rappels et invocations | Accueil de l'app, carte à l'ouverture, fil continu, tafsir, favoris, partage, liste et carte d'invocation | Remplacement du « verset du jour » |
| 14 · Audio et hors connexion | Préparation de la première partie (environ 1 Mo), lecture silencieuse, erreur audio, réglages hors connexion, juz à télécharger | Tailles affichées, texte de Hudhud |

- [ ] Parcourir les 15 lignes du canvas et noter toute correction en commentaire

## Règles de jeu et de progression

La progression repose sur peu de règles : une erreur n'est jamais punie, elle part en révision.

**Dans toutes les questions**

- Trois réponses, boutons en relief. Mauvaise réponse : panneau rose « Presque ! » avec la bonne réponse, l'explication et l'envoi en révision.
- Deux coups de pouce : « Retirer une réponse » et « Voir le verset ». Une bonne réponse après un coup de pouce compte « avec un indice ».
- « Voir le verset » montre le verset voisin quand le verset exact contient la réponse mot pour mot (champ `verset_indice`).

**Progression**

- Jours de pratique : un jour compte dès qu'on lit ou qu'on finit un quiz, même avec une erreur. Un jour de grâce automatique évite de tout perdre.
- Révision : paliers de 1, 3, 7 et 21 jours. En révision, on montre la variante 2 de la question. Une réussite avec indice laisse la question au même palier.
- Étoiles pour les manches des récits ; points seulement dans le Défi et le Duel (+5 pour la bonne réponse la plus rapide).
- Rappel : l'heure est demandée après la première session, une notification par jour au plus.

**Médailles**

- Récit : gagnée à la fin de la dernière manche, pas avant.
- Sourate : les savoirs de la sourate (3, ou 2 pour les 51 sourates sans sens clair) plus l'épreuve de la sourate.
- Épreuve : verset arabe vers traduction Hamidullah, et l'inverse. Toutes les questions jusqu'à 11 versets, 8 questions de 12 à 60 versets, puis des parties de 60 versets. Seuil de 80 % arrondi au-dessus, sans coup de pouce ; en cas d'échec on repasse toute l'épreuve, les erreurs partent en révision.
- Partage : image 9:16 générée par le code (icône, médaille, « Coran Wolof », stores), liens Play Store et App Store dans le message.

* [ ] Confirmer le jour de grâce et le seuil de 80 %
* [ ] Étoiles d'une manche : 3 si tout est trouvé seul, 2 avec un coup de pouce sans erreur, 1 avec au moins une erreur (décidé le 30/11)

## Contenu

Tout le contenu du lancement existe et a été vérifié par l'IA (Quran.ai, Hamidullah, Ibn Kathir) puis par Claude ; la relecture humaine est faite (Saliou, 1er décembre : 1 question retirée, 1 corrigée, tout le reste validé). Chemins relatifs à `docs/quiz/`.

| Contenu | Fichier | Volume | Points faibles connus |
| --- | --- | --- | --- |
| Questions des récits (+ variantes de révision) | `variantes/questions-personnages_v4.json` | 280 (140 × 2) | 11 variantes faibles à relire ; 3 bonnes réponses mal cochées corrigées (Nuh N07, Yunus U04, Musa MS04) |
| Accroches de manche | `verification/manches_v2.json` | 33 | Hud, Shu‘ayb et Dhoul-Qarnayn n'ont qu'une manche de 3 questions |
| Savoirs des sourates | `verification/questions-theme1-sourates_v2.json`, `questions-sourates-sens-numeros_v2.json` | 78 + 354 | 51 sourates à 2 savoirs |
| Épreuve de sourate | `juz-amma/`, `juz-01-29/`, `sourates-longues/` (`epreuve_s{N}.json`) | 11 284 | 43 questions hors ±30 % de longueur ; 152 mauvaises réponses sans mot commun ; 99:4 utilisé 91 fois |
| Extraits de Devine | `devine/devine-extraits.json` | 335 (582 versets) | 7 sourates courtes à 2 extraits |
| Index des versets (mémorisation) | `devine/index-versets.json` | 6 236 | Refrains répétés à gérer dans l'app |
| Rappels | `rappels/rappels_v2.json` | 499 cartes | Quelques titres à relire (41:49, 36:82) |
| Invocations | `rappels/duaas_v2.json` | 71 | Al-Falaq et An-Nas gardées en exception |
| Textes de l'interface | `textes/textes-quiz.json` | ≈ 150 | Tout est à relire (Hudhud, notifications, partage) |
| Audio | `audio/` (tailles, lots, récitateurs, rapport) | 6 236 versets | Écoute de contrôle à faire |

Dans l'app, les textes arabes et français s'affichent depuis la base de l'app à partir des références : il faudra vérifier que l'arabe des fichiers correspond bien à celui de l'app.

- [x] Trouver une personne compétente pour la relecture religieuse (605 questions des récits et des sourates en priorité)
- [ ] Relire `textes-quiz.json`
- [ ] Décider si on étoffe les 3 récits courts

## Audio et hors connexion

Aucun jeu n'est bloqué par le son : l'audio rend le jeu meilleur, mais on peut toujours jouer en lisant. Devine, Mémorisation et l'Épreuve jouent uniquement la récitation, verset par verset, jamais le tafsir.

**Source et récitateurs**

- Abdallah Basfar par défaut, en 32 kbps : `https://everyayah.com/data/Abdullah_Basfar_32kbps/SSSAAA.mp3`.
- Secours si EveryAyah ne répond pas : `https://cdn.islamic.network/quran/audio/32/ar.abdullahbasfar/N.mp3`, avec N la position du verset de 1 à 6 236. L'audio est identique.
- Au lancement, Basfar seul : c'est le seul récitateur dont le secours est vérifié sur les 6 236 versets. Les 7 autres (Al-Husary, Alafasy, Abdul Basit, Al-Muaiqly, As-Sudais, Ash-Shuraim, Al-Hudhaify) arrivent ensuite, avec un statut de secours explicite dans recitateurs.json ; ceux dont debit\_quiz est vide restent masqués.
- L'app télécharge elle-même les fichiers : pas de zip, pas d'hébergement, car la redistribution n'est pas clairement autorisée. Un mail à Islamic Network signale l'usage.

**Téléchargements**

| Lot | Versets | Taille (32 kbps) | Quand |
| --- | --- | --- | --- |
| Première partie de Devine | 10 extraits faciles | environ 0,8 Mo (95 % des tirages sous 1 Mo) | À l'ouverture de Devine, sans demander, même sur données mobiles ; la taille exacte des fichiers absents du cache s'affiche |
| Reste du niveau facile | jusqu'à 216 | jusqu'à 9,4 Mo | Ensuite, en arrière-plan, en Wi-Fi |
| Devine moyen | 190 | 9,9 Mo | En arrière-plan, en Wi-Fi |
| Devine difficile | 176 | 9,2 Mo | En arrière-plan, en Wi-Fi |
| Un juz (mémorisation) | 111 à 564 | 13 à 17 Mo | À la demande |
| Coran entier | 6 236 | 455 Mo | Jamais d'un bloc |

**Comportement**

- L'app choisit d'abord les extraits de la partie, télécharge seulement ceux qui manquent, puis le reste en arrière-plan ; les questions suivantes sont tirées parmi les versets disponibles.
- Sans réseau ou son coupé : bascule automatique en « Lire en silence » (texte arabe).
- Erreur de chargement : « Réessayer » ou « Lire le verset », la question ne compte pas, le chrono du Défi est en pause.
- Réglages « Hors connexion » : lots téléchargés, juz, « Seulement en Wi-Fi », « Garder les versets écoutés », vider le cache.

**Tests avant la sortie** (revue de l'agent, 29/11)

- Simuler sur un téléphone : délai dépassé, fichier tronqué, coupure réseau, réseau lent, mode avion.
- Contrôle d'un fichier avant de l'enregistrer en cache : taille du catalogue pour EveryAyah, taille annoncée par le serveur pour Islamic Network ; rien n'entre dans le cache sans cette validation.
- Recette à l'écoute : 1:1, 9:1 et quelques débuts de sourate ; une basmala inattendue ou un extrait mal découpé change la difficulté de Devine.

* [ ] Écouter 1:1, 2:1, 9:1 et 18:10 (basmala ; 9:1 et 18:10 ont exactement la même taille)
* [ ] Envoyer le mail à Islamic Network
* [ ] Lancer avec Basfar seul ; faire vérifier ensuite le secours des 7 autres récitateurs

## Règles délicates à coder

Ces pièges ont été repérés pendant la conception ; aucun n'apparaît dans les maquettes, ils vivent dans la logique de tirage et de lecture.

| Sujet | Règle |
| --- | --- |
| Verset suivant (mémorisation) | Ne jamais partir d'un refrain répété dans la même sourate (55:13, 77:15…) : la suite serait ambiguë |
| De quelle sourate ? | Les 170 versets identiques ailleurs (`identique_ailleurs`) et les lettres isolées (`lettres_isolees`, ex. 2:1 « Alif Lam Mim ») sont exclus, ou toutes les sourates possibles sont acceptées |
| Devine en lecture silencieuse | Exclure les extraits qui contiennent le nom de la sourate (ex. 55:1 « Ar-Rahman », 36:1 « Ya-Sin ») |
| Basmala | Jamais jouée avant un extrait de Devine ; 9:1 n'en a pas |
| Cache audio | Clé = récitateur + débit : Basfar 32 et 64 kbps sont deux enregistrements différents. La taille attendue (`basfar-32-tailles.json`) détecte un fichier incomplet, pas un fichier échangé |
| Bascule de CDN | En cas d'échec sur EveryAyah, URL Islamic Network avec N = position globale (1:1 → 1, 2:1 → 8, 114:6 → 6 236) |
| Épreuve | Nouveau tirage à chaque passage ; plafonner la réutilisation d'un même verset en mauvaise réponse (99:4) |
| Textes affichés | Toujours depuis la base de l'app à partir des références, pas depuis le texte des fichiers |
| Coup de pouce | Jamais Hudhud pour donner un indice (il serait la réponse aux questions sur la huppe) : une ampoule |
| Recommencer à zéro | Efface jours, médailles, collection et révisions du quiz, rien d'autre dans l'app |
| Question du jour ratée | Le jour est validé quand même |

## Plan d'implémentation proposé

Je propose de commencer par un socle commun (contenu, moteur de question, progression), puis de livrer les jeux dans l'ordre des vagues. Tous les jeux partagent le même moteur de question, ce qui rend chaque nouveau jeu rapide à ajouter.

**Modèle de données**

| Bloc | Contenu (lecture seule) | État de l'utilisateur |
| --- | --- | --- |
| Questions | Récits, savoirs, épreuve : référence, 3 choix, bonne réponse, explication, variante, `verset_indice` | Réponses (seul, avec indice, ratée, date) |
| Récits et sourates | 18 récits, 33 manches, accroches ; 114 sourates et leurs savoirs | Étoiles par manche, savoirs acquis, épreuve réussie, médailles |
| Révision | — | Question, palier (1/3/7/21), prochaine date |
| Régularité | — | Jours de pratique, jour de grâce |
| Devine et mémorisation | Extraits, index des 6 236 versets | Confusions, zones travaillées |
| Rappels et invocations | 499 cartes, 71 invocations | Favoris, cartes déjà vues |
| Audio | Modèles d'URL, tailles, lots, récitateurs | Fichiers en cache (récitateur, débit, verset), téléchargements en cours |
| Réglages | — | Heure du rappel, son, vibrations, chrono, coups de pouce, récitateur, Wi-Fi seulement |

**Ordre des chantiers**

1. Socle : import des fichiers JSON dans la base locale, modèle de données, moteur de question commun (3 réponses, coups de pouce, panneau d'erreur, envoi en révision).
2. Vague 1 : accueil Quiz, question du jour et rappel, manches des récits, révision, Après l'écoute, jours de pratique.
3. Service audio : téléchargement par lots, cache, bascule de CDN, lecture silencieuse, réglages hors connexion.
4. Vague 2 : Devine la sourate.
5. Vague 3 : collection, épreuve, médailles et image de partage, Défi, Duel.
6. Mémorisation (vague 3), puis Rappels et invocations à la date choisie.

- [ ] Contenu téléchargé et modifiable à distance (décidé le 30/11) : 10 packs, 0,43 Mo compressés, construits par build\_content.py ; reste à choisir l'hébergement

## Avant de coder : la liste complète

Neuf points restent ouverts ; seuls les quatre premiers bloquent le début du code, les autres peuvent avancer en parallèle.

**Bloquant pour commencer**

- [ ] Parcourir les 15 lignes du canvas et valider les écrans (les 20 écarts sont tranchés dans l'onglet Implémentation détaillée)
- [ ] Valider l'ordre des vagues (et la date des Rappels et invocations)
- [ ] Confirmer le jour de grâce et le seuil de 80 % (la règle des étoiles est fixée)
- [ ] Choisir l'hébergement du contenu (décidé le 30/11 : contenu téléchargé et modifiable à distance, voir le Flow 0)

**En parallèle du code**

- [x] Relecture religieuse des questions par une personne compétente
- [ ] Relire les textes de l'interface (`textes-quiz.json`)
- [ ] Étoffer ou non Hud, Shu‘ayb et Dhoul-Qarnayn
- [ ] Écouter 1:1, 2:1, 9:1, 18:10 et quelques débuts de sourate ; tester cache et bascule de CDN en réseau lent et en mode avion
- [ ] Envoyer le mail à Islamic Network
