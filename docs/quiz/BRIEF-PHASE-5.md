# Brief Claude Code : collection, épreuve et mémorisation, phase 5 (version 1.7.0)

Rédigé le 21/12/2026, après la phase 4 (journal : « Point d'arrêt C et fin de la phase 4 »). Les règles de travail de `BRIEF-CLAUDE-CODE.md` (section 3), `BRIEF-PHASE-2.md` (section 5) et `BRIEF-PHASE-3.md` (section 5) restent valables, sauf ce qui est écrit ici. Ce brief couvre les tâches C1 à C3, M1 à M3 et Q5 du plan, plus A7 (téléchargement par juz, reporté de la phase 3).

## 0. Comment travailler avec ce brief

1. Lis `REPRISE.md`, ce brief, les décisions des phases 3 et 4 dans le journal, puis les flows 10, 11 bis, 12 et 14 de `plan/dossier-implementation-detaillee.md` et les écarts 7, 10 et 14.
2. Vérifie les réponses aux questions (section 3) dans le journal. Une question sans réponse quand une tâche en dépend : applique la recommandation et note-la dans « Décisions à valider ».
3. Une tâche à la fois, dans l'ordre de la section 7 : maquettes (PNG puis HTML), code, tests, `fvm flutter analyze`, suite complète, journal, commit.
4. **À faire valider avant de coder** : `PROPOSITION-BLOC-C-PHASE-5.md` (base version 9, clés de connaissance des savoirs et de la mémorisation).
5. Arrête-toi aux points d'arrêt (section 9), sauf si Saliou demande d'enchaîner.

**Ordre de priorité des sources** : ce brief > les briefs précédents > les décisions du journal > `plan/plan-implementation.md` (décisions du 15/12) > le dossier > les maquettes.

**Leçons de la phase 4**, si un autre agent code cette phase :
- « Fait » veut dire : un test le prouve et la suite complète a tourné. Sinon la tâche reste « En cours », avec la liste exacte de ce qui manque.
- Les tests d'acceptation de la section 8 s'écrivent **avant** le code du bloc, sur le vrai contenu de `dist/`. Ils ne se modifient pas pour passer.
- Chaque point d'arrêt demande une recette sur simulateur. En phase 4, l'accueil plantait au lancement alors que tous les tests passaient.
- Un changement de schéma change le numéro de version de la base.

## 1. Objectif de la 1.7.0

Trois jeux sur les sourates elles-mêmes. **La collection** : trouver les savoirs de chacune des 114 sourates. **L'épreuve** : reconnaître ses versets pour gagner sa médaille. **La mémorisation** : s'évaluer sur une zone du Coran que l'on connaît par cœur.

**Phase 5 terminée quand** :
1. Ya-Sin se débloque de bout en bout : savoirs, épreuve en 2 parties, un échec suivi d'une révision ciblée et d'un nouvel échantillon, médaille partagée.
2. Al-Baqara affiche 5 parties, et sa médaille arrive à la dernière.
3. Al-Ikhlas se joue avec ses 3 versets jouables.
4. Une série de mémorisation sur une seule courte sourate se réduit au lieu de se répéter.
5. Aucune question « Quel verset vient après ? » n'a deux bonnes réponses possibles.
6. Un juz se télécharge, puis se joue en mode avion.
7. Une erreur d'épreuve, de collection ou de mémorisation revient en révision le lendemain.

## 2. Prérequis

- **Phases 3 et 4 sur `feat/quiz`** (commit `e55b03f` ou plus récent).
- **Contenu déjà construit** : packs `sourates` (14 Ko), `epreuve` (423 Ko, déjà installé pour Après l'écoute), `memorisation` (49 Ko), et 30 lots `juz-NN` dans `audio`. L'app ne télécharge pas encore `sourates` et `memorisation` : ils arrivent avec les capacités `collection` et `memorisation`.
- **Bloquant pour la sortie, pas pour coder** : la relecture des 432 questions du pack `sourates`, toutes `verifie: false` (Q2).
- **Fichiers hors quiz** modifiés ou non suivis : toujours laissés tels quels.

## 3. Questions à trancher (réponses dans le journal)

| # | Question | Recommandation |
| --- | --- | --- |
| Q1 | M5 : faut-il refaire les maquettes (épreuve ratée, récitation après la réponse, petites zones) ? | Non, comme en phase 4 : les maquettes existantes servent de référence, et ce brief l'emporte sur les points de la section 6. M5 est abandonnée. |
| Q2 | Les 432 questions de savoirs ne sont pas relues. | On code avec toutes. Relecture par Saliou avant la sortie : 114 numéros et noms, faciles à contrôler par un script contre le package `quran`, et 63 sens de noms, à lire vraiment. |
| Q3 | **594 versets n'ont pas de question d'épreuve** (2 mots en arabe, quasi-doublons : exclusions voulues). Le dossier annonce 4 questions pour Al-Ikhlas ; il n'y en a que 3 possibles. | « Tous les versets » veut dire tous les versets **jouables**. Al-Ikhlas pose 3 questions, Al-Asr 2. L'écran de règle annonce le vrai nombre. |
| Q4 | Parties de 60 versets : 7 sourates finissent par une partie minuscule (9, 11, 16, 24, 29, 37 et 53 ; An-Najm : 2 versets, 1 seul jouable). | Une dernière partie de moins de 12 versets est jointe à la précédente. Al-Baqara garde 5 parties et Ya-Sin 2. An-Najm n'a plus de parties : une épreuve de 8 questions. |
| Q5 | Seuil de 80 % arrondi au-dessus sur les très petites épreuves : 2 sur 2, 3 sur 3, 4 sur 4 (aucune erreur permise). | On le garde : une épreuve de 3 questions se repasse en une minute. |
| Q6 | Épreuve ratée : que veut dire « révision ciblée » avant de repasser ? | FunEpreuveRate propose « Revoir mes erreurs » : les versets ratés, un par un (arabe, traduction, récitation, tafsir), sans question. « Repasser l'épreuve » est actif après cette lecture. Les erreurs partent aussi en révision pour le lendemain. |
| Q7 | Récitation dans le format B (la maquette met un bouton ▶ sur chaque réponse avant de choisir). | Décision du 15/12 : la récitation vient **après** la réponse. Pas d'aide sonore avant, donc rien à compter à part. |
| Q8 | Une sourate est-elle acquise pour toujours si une carte de savoir est ratée plus tard en révision ? | Oui : savoirs et médailles gagnés restent acquis. La révision entretient, elle ne retire rien. |
| Q9 | Noms des sourates : le pack écrit « Al-Mulk », le package `quran` écrit « Al Mulk » (repris par Devine et les rappels), les maquettes « Al-Mulk ». | Dans la collection, l'épreuve et la mémorisation : les noms du pack `sourates` (réponse juste de `num-NNN-v2`), pour que la fiche et la question disent la même chose. Aligner Devine et les rappels est une petite tâche à part, si tu le veux. |
| Q10 | Accès à l'épreuve : faut-il tous les savoirs de la sourate ? | Oui, comme dans la maquette (médaille verrouillée). Une sourate a 3 savoirs, ou 2 pour les 51 sans sens clair. |
| Q11 | Mémorisation : taille minimale d'une série, et que faire d'une petite zone ? | Moins de questions possibles que demandé : la série se réduit et l'annonce (« 6 questions possibles sur cette zone »). Moins de 5 : l'app propose d'élargir (le juz, ou les sourates voisines). Un verset n'est jamais interrogé deux fois dans une série. |
| Q12 | Son en mémorisation. | L'exercice se joue sans attendre le son : l'arabe est toujours affiché. Le bouton d'écoute télécharge le verset à la demande. FunAudioJuz est proposé, jamais imposé. |
| Q13 | Où ranger les parties réussies, les versets découverts et les médailles de sourate ? | Base version 9 : `quiz_surah_tests` (sourate, partie, meilleur score, date de réussite) et `quiz_discovered_verses` (verset, date). Les savoirs et la réussite par zone se calculent depuis `quiz_answers`. La remise à zéro du quiz efface les deux tables. |

## 4. Ce qui existe

**Moteur et progression** :
- `QuizGameCubit`, `QuizQuestionView`, `QuizGameParams` (coups de pouce, révision), parties figées et reprises, transaction unique `recordAnswer` ;
- `QuizSessionKind` : ajouter `collection`, `epreuve` et `memorisation` ;
- `KnowledgeKey` : `epreuve:<s>:<v>:<A|B>` est déjà joué en révision ; `sourate:<fait>` existe mais n'a pas de question en révision ; rien pour la mémorisation ;
- `EpreuveRepository` et `epreuveItem()` : pack lu en 16 à 36 ms, question A ou B prête à jouer (Après l'écoute, révision).

**Médailles** : `MedalCoin`, `MedalUnlockPage`, `MedalPage`, `MedalsPage`, `MedalSharePage` et l'image 9:16, écrites pour `RecitMedal`. À généraliser, pas à copier.

**Audio** : `QuizAudioVerseSource`, `QuizRecitationPlayer`, `AudioCoordinator`, `TafsirVersePlayer`, `QuizAudioDownloadQueue` (groupes, Wi-Fi, reprise), `QuizAudioStorageRepository` et la page « Hors connexion ». `ReminderAudio` (phase 4) sait déjà jouer un passage avec un état « en lecture ».

**Contenu, mesuré le 21/12** :

| Pack | Ce qu'il contient |
| --- | --- |
| `sourates` | 216 faits en 2 variantes. `num-NNN` (114) : v1 « Quel est le numéro de… », v2 « Quelle est la sourate numéro… ». `sens-NNN` (63) : v1 « Que signifie… », v2 « Quelle sourate porte le nom suivant… ». Plus 39 faits généraux ou doublons de sens (`sourates-*`), hors collection |
| `epreuve` | 11 284 questions `{id, s, v, f, c, ok, p}` : 5 642 versets jouables, chacun en A et en B. 24 sourates de 11 versets ou moins, 36 de plus de 60 |
| `memorisation` | 6 236 versets : `juz`, `hizb`, `rub`, `page`, `similaires` (234 versets), `identique_ailleurs` (170), `lettres_isolees` (20) |
| `audio` | 30 lots `juz-NN` : environ 15 Mo chacun, 455 Mo en tout |

**Attention** : `num-067-v1` et `num-067-v2` ont le même `fait_id`, mais ce sont **deux savoirs** (le numéro, et le nom à partir du numéro). Une clé `sourate:num-067` les confondrait.

## 5. Règles de travail : ce qui change

- **Code** : `quiz/` de chaque couche. Hors `quiz/`, seulement `DatabaseHelper` (version 9), `service_locator.dart` et `AppRoutes`.
- **Base** : version 9, avec sa migration depuis la version 8 testée. Pas de table ajoutée à une version déjà commitée.
- **Textes** : pack `textes` (sections `collection`, `epreuve`, `memorisation`), méthode habituelle. En français, comme tout le quiz.
- **Activation** : `collection`, `epreuve` et `memorisation` sont en vague 3 et `active: false`. Le code ajoute les capacités ; Saliou active après acceptation de la version. Défi et Duel, dans la même vague, restent coupés par leur propre `active`.
- **Contenu** : aucune modification des sources. Une erreur trouvée va dans le journal.

## 6. Règles métier nouvelles

### Collection (C1)

- **Savoirs d'une sourate** : son numéro (`num` v1), son nom à partir du numéro (`num` v2), le sens de son nom (`sens`, v1 ou v2) quand il existe. Clés proposées : `sourate:num-067:numero`, `sourate:num-067:nom`, `sourate:sens-067`.
- Un savoir est acquis à la première bonne réponse, avec ou sans coup de pouce. Il reste acquis.
- **États** : à découvrir (aucun savoir), en cours, complétée (tous les savoirs), médaille.
- **Entraînement** : 10 questions (`regles.jeux.collection.entrainement_questions`), d'abord les sourates en cours, puis des nouvelles ; jamais deux questions sur la même sourate dans une série. Depuis une fiche, l'entraînement commence par le savoir manquant de cette sourate.
- **Fiche** : numéro, nom, versets, révélation (package `quran`), savoirs, médaille, « Lire » et « Tafsir ». Le texte de l'épreuve est calculé (écart 10), jamais « 8 questions » en dur.
- FunCollFin quand le dernier savoir tombe, au milieu de la série : on continue ou on passe l'épreuve.

### Épreuve (C2)

- **Taille**, sur les versets jouables : sourate de 11 versets ou moins, tous ; de 12 à 60, 8 questions ; au-delà, 8 par partie (Q3, Q4). Les seuils viennent de `regles.epreuve`, le découpage du code. Le champ `p` du pack ne sert pas : il ne connaît pas la règle Q4.
- **Tirage** : A et B mélangés à parts à peu près égales, **jamais A et B du même verset** dans une épreuve.
- **Nouveau passage** : d'abord des versets non tirés au passage précédent. Quand la sourate n'en a pas assez, les mêmes versets avec **l'autre format**, dans un autre ordre.
- Pas de coup de pouce. Seuil 80 % arrondi au-dessus (8 → 7).
- **Après chaque réponse** : le verset complet, « Écouter » (Basfar), « Écouter le tafsir », puis « Découvre aussi les autres versets » avec leur référence, « Nouveau » s'ils n'ont jamais été vus, « Ton choix » sur le mauvais.
- **Parties** : dans n'importe quel ordre, chacune gardée une fois réussie ; la médaille tombe quand toutes le sont.
- **Quitter** : l'épreuve reprend où on l'a laissée, comme une manche.
- **Ratée** : FunEpreuveRate avec la révision ciblée (Q6).

### Médaille de sourate (C3)

- Pièce dorée et pastille verte avec le numéro (MedShareImage), « Mes médailles » avec deux groupes (récits, sourates), partage avec `partage.message_sourate`.

### Mémorisation (M1 à M3)

- **Zones** : Sourates (une ou plusieurs), Juz, Hizb, Quart, Tout. Plusieurs cases du même onglet peuvent être choisies.
- **« De quelle sourate vient ce verset ? »** : jamais quand la zone n'a qu'une sourate. Ce n'est pas un cas rare : 189 quarts sur 240, 19 hizb sur 60, 2 juz, et toute sourate seule. Zone de 2 sourates : la troisième proposition est une sourate voisine. Versets `identique_ailleurs` et `lettres_isolees` exclus.
- **« Quel verset vient après ? »** : le verset affiché doit avoir **une seule suite possible dans tout le Coran**. 27 textes se répètent dans une même sourate (121 versets : 31 fois en 55, 10 fois en 77, plusieurs en 26 et 37). Pour un refrain, on affiche aussi le verset qui précède ; si la suite reste ambiguë, le verset est écarté. Le dernier verset d'une sourate n'est jamais le départ. Deux propositions n'ont jamais le même texte.
- **Normal** : mauvaises réponses de la zone, de longueur proche. **Pièges** : versets semblables ou même début ; quand il n'y en a pas (234 versets seulement en ont), on complète comme en Normal.
- **Bilan** : score, par sourate, « Confusion à travailler » (deux versets proches côte à côte), erreurs envoyées en révision. La mesure s'appelle « **réussite aux exercices** », pas « maîtrise » : la part des versets de la zone réussis à leur dernière apparition (écart 14), avec le nombre de versets déjà vus (« 85 % sur 120 versets vus, zone de 564 »).
- **Révision** : même verset et même format, propositions remélangées (écart 7). Clé proposée : `memo:<s>:<v>:<sourate|suite>`.

### Téléchargement par juz (A7)

- Section juz de FunAudioStockage et FunAudioJuz, sur la file existante (`purpose: juz`, un groupe par juz).
- À la demande seulement, jamais automatique : un juz pèse 15 Mo et compte de 110 à 564 fichiers. Le réglage « Seulement en Wi-Fi » s'applique, et la taille est annoncée avant.
- Les règles de la phase 3 pour ménager les CDN restent valables. Un verset déjà en cache pour Devine n'est pas redemandé.
- « Garder les versets écoutés » coupé : les versets d'un juz téléchargé exprès sont gardés.

## 7. Les tâches

Estimations en jours, tests compris. Total : 11 j (réestimation de la phase 3 confirmée), M5 non comprise (Q1).

### Bloc C · Collection et épreuve (proposition à faire valider avant de coder)

#### C1 · Collection (2 j)

- Pack `sourates` (`SurahFactsRepository`), savoirs, FunCollVide, FunColl, FunCollFiche, FunCollQ, FunCollFin, tuile de l'accueil, cartes `sourate:` en révision.
- La grille de `FunColl.png` est mal rendue (`{{ c.n }}`) : lire `FunColl.dc.html`.

→ **Point d'arrêt A** : une sourate complétée sur simulateur, la grille à 114.

#### C2 · Épreuve (2,5 j)

- Découpage, tirage, nouveau passage, parties, FunEpreuve, FunEpreuveParts, FunEpreuveQ1 et Q2 avec leurs résultats, FunEpreuveFin, FunEpreuveRate et la révision ciblée, versets découverts.

#### C3 · Médaille de sourate (0,5 j)

- Médailles généralisées aux sourates, partage.

→ **Point d'arrêt B** : Ya-Sin de bout en bout sur simulateur, avec un échec.

### Bloc M · Mémorisation

#### M1 · Zones (1,5 j)

- Pack `memorisation`, FunMemoZone (5 onglets, sélection, résumé, niveau, nombre), petites zones (Q11).

#### M2 · Générateur (1,5 j)

- Les deux formats, exclusions, contexte des refrains, Normal et Pièges. Fonction pure, avec un tirage injecté : c'est elle que visent la plupart des tests de la section 8.

#### M3 · Écrans et bilan (1 j)

- FunMemoSourate, FunMemoSuite avec récitation, FunMemoBilan, cartes `memo:` en révision, tuile de l'accueil.

#### A7 · Téléchargement par juz (1 j)

- Section 6.

→ **Point d'arrêt C** : une série sur le juz 30, une sur un seul quart, une sur Al-Ikhlas ; un juz téléchargé puis joué sans réseau.

### Recette

#### Q5 · Recette (1 j)

- Écrans nouveaux à 320 de large, police ×2 ; versets les plus longs dans les réponses (2:282) ; reprise d'une épreuve après fermeture ; remise à zéro ; mise à jour depuis une base version 8.

→ **Point d'arrêt D** : bilan, captures, réestimation de la phase 6.

## 8. Tests d'acceptation (à écrire avant le code du bloc)

Sur le vrai contenu de `dist/`, pas sur des données inventées.

| Domaine | Cas |
| --- | --- |
| Savoirs | 63 sourates à 3 savoirs, 51 à 2 ; répondre à `num-067-v1` n'acquiert pas le savoir « nom » ; un savoir raté plus tard reste acquis |
| Taille | Al-Mulk 8 questions, seuil 7 ; Al-Ikhlas 3 ; Al-Asr 2 ; Al-Baqara 5 parties ; Ya-Sin 2 ; An-Najm sans parties ; pour les 114 sourates, chaque épreuve a assez de versets jouables |
| Tirage | 1 000 tirages : jamais A et B du même verset, jamais deux fois un verset ; second passage de Ya-Sin sans verset commun ; second passage d'Al-Ikhlas dans l'autre format |
| Médaille | Seulement quand toutes les parties sont réussies ; une partie réussie le reste après un échec sur une autre |
| « De quelle sourate » | Jamais sur les 189 quarts à une sourate ; en Normal, propositions de la zone |
| « Verset suivant » | Pour les 6 236 versets : suite unique avec le contexte affiché, aucune proposition de même texte que la bonne, jamais le dernier verset d'une sourate |
| Petites zones | Al-Kawthar, Al-Ikhlas, le plus petit quart (9 versets) : série réduite ou proposition d'élargir, aucune répétition |
| Révision | Cartes `sourate:` et `memo:` jouables |
| Audio | Juz mis en file, repris après redémarrage, en Wi-Fi seulement ; versets déjà en cache non redemandés ; lecture en mode avion |
| Base | Migration 8 vers 9 avec des données ; remise à zéro du quiz sans effet sur les rappels |

## 9. Points d'arrêt

- **A**, après C1 (proposition validée avant de coder).
- **B**, après C2 et C3 : Ya-Sin de bout en bout.
- **C**, après M1 à M3 et A7.
- **D**, après Q5 : bilan et réestimation.

Chaque point : suite complète, recette sur simulateur, captures.

## 10. Hors périmètre de la phase 5

Défi, Duel, badges, calendrier et Mes performances (phase 6), anglais et arabe pour le quiz, autres récitateurs que Basfar, téléchargement de tout le Coran d'un coup, enregistrement dans la galerie, questions de savoirs dans la question du jour, sons d'interface, sortie sur les stores.
