> Export du doc « Quiz Coran Wolof : plan d'implémentation » (https://claude.ai/artifact/5bGH6B1Bi8SSQ6jF7BbuS3), état du 15/12/2026. **Source de vérité pour le découpage et les décisions du 15/12.** En cas de conflit : `BRIEF-CLAUDE-CODE.md` > ce plan > le dossier de validation. Le diagramme n'est pas exporté.

# Quiz Coran Wolof : plan d’implémentation

Dec 14, 2026 · @Saliou Seck

## Vue d’ensemble

Un prototype d’un seul récit d’abord, puis cinq sorties : la première version publique arrive après environ 44 jours de travail, le quiz complet après environ 103,5, en comptant 3 jours de sortie par version. Ces chiffres seront refaits après le prototype.

*Diagram: La première version sort après ≈ 44 jours, à réestimer après le prototype (plan · 7 phases, 5 sorties (mis à jour le 15/12))*

Le prototype (phase 1) construit les briques les plus risquées : base locale, carte de révision par fait, moteur de question. Le coordinateur et le service audio (phase 3) bloquent les rappels, l’épreuve et la mémorisation. Chaque sortie passe par la recette, puis la vague s’active à distance dans `regles.json`.

## Où le quiz se branche dans l’app

Le quiz suit l’architecture déjà en place dans `lib/` : couches data, domain et presentation, Cubits (flutter\_bloc) enregistrés dans get\_it, routes nommées dans `AppRoutes`. Je propose un sous-dossier `quiz/` dans chaque couche plutôt qu’un module à part, pour rester cohérent avec le reste du code.

| Besoin | Où dans le code | Ce qu’on réutilise |
| --- | --- | --- |
| Contenu (packs) | `data/datasources/quiz/`, `data/repositories/quiz_content_repository_impl.dart` | dio, path\_provider, archive (gzip), le modèle de `RemoteConfigService` (cache local, valeurs par défaut hors ligne) |
| Progression de l’utilisateur | nouvelles tables dans `DatabaseHelper` (version 4 → 5), une carte de révision par `fait_id` | sqflite et ses migrations `_onUpgrade` |
| Textes du Coran | service « texte d’un verset » dans `core/helpers/` | package `quran` ou textes embarqués dans les packs, selon la comparaison P0-5 ; police Hafs de l’app |
| Moteur, progression, révision | `domain/entities/quiz/`, `domain/usecases/quiz/` | equatable, `core/reading/local_date.dart` pour le jour local |
| Écrans | `presentation/views/quiz/`, `presentation/widgets/quiz/`, `presentation/cubits/quiz/` | thème Poppins existant, `route_observers.dart` |
| Activité quotidienne | nouvelle table, alimentée par le Mushaf (avec ou sans objectif) et par le quiz | rien : les sessions de lecture actuelles n’existent qu’avec un objectif actif |
| Notifications | planificateur commun dans `core/services/`, identifiants et annulation par fonctionnalité | flutter\_local\_notifications, timezone ; `ReadingReminderService` à adapter, il appelle `cancelAll()` |
| Audio du quiz | `core/services/quiz_audio_service.dart` et un coordinateur audio commun | just\_audio, connectivity\_plus ; le coordinateur décide qui joue (lecteur principal `audio_service` ou quiz) et garde la position du tafsir |
| Partage | générateur d’images 9:16 dans `core/services/` | share\_plus, image, qr\_flutter |
| Rappels | carte sur l’accueil à la place de `DailyInspirationCubit` | la carte Verset du jour |

Deux choix techniques, pris pour simplifier :

- **Contenu en fichiers, progression en base.** Les packs (0,42 Mo compressés, environ 3 Mo ouverts) restent des fichiers JSON dans le dossier de l’app, chargés en mémoire à la demande. Changer de version revient à changer de dossier, sans migration. Seule la progression va dans sqflite. Le dossier de validation parlait de tables de contenu : cette version est plus simple.
- **Polices.** Poppins est embarquée en Regular et Bold seulement, alors que les maquettes utilisent aussi 500 et 600 : ajouter Medium et SemiBold. L’arabe des maquettes (Amiri) devient la police Hafs de l’app.

## Phase 0 · Préparation (2,5 jours)

Une branche, une copie locale du contenu pour travailler sans serveur, les polices, et la vérification des textes du Coran avant d’écrire le moindre écran.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| P0-1 | Créer la branche `feature/quiz` et les dossiers `quiz/` dans chaque couche | — | — | 0,5 | À faire |
| P0-2 | Lire les packs depuis une copie locale de `docs/quiz/dist/` en développement (interrupteur local / serveur) | 1 | P0-1 | 0,5 | À faire |
| P0-3 | Ajouter Poppins Medium et SemiBold, reprendre les couleurs du quiz dans le thème | toutes | P0-1 | 0,5 | À faire |
| P0-4 | Tests unitaires avec une horloge simulée (minuit, changement de jour, fuseau) | — | P0-1 | 0,5 | À faire |
| P0-5 | Comparer tous les textes utilisés (arabe et Hamidullah) entre le package `quran` et les textes validés. Fait le 15/12 : l’arabe du package ne diffère que par l’encodage ; sa traduction Hamidullah est une autre édition (mots différents sur 26 % des versets), donc le français validé est embarqué dans les packs. Rapport : `verification/comparaison-textes-package-quran.md` | 3, 6, 10 | — | 0,5 | Fait |

Terminé quand l’app lance une page vide « Quiz » qui lit le manifeste local, et que la source des textes du Coran est tranchée.

## Phase 1 · Prototype de bout en bout (14 jours)

Un seul récit jouable avec le contenu local : une manche, la sauvegarde, l’explication et la révision. Ce prototype construit les briques les plus risquées (base, contrat de progression, moteur), puis sert à réestimer tout le reste.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| T1 | Chargement des packs locaux en mémoire (un dépôt par pack) | — | P0-2 | 1 | À faire |
| T2 | Service « texte d’un verset » : arabe par `quran.getVerse`, français par `textes_fr` du pack (édition Quran.ai de Hamidullah) | 3 | P0-5 | 0,5 | À faire |
| T3 | Base locale v4 → v5 : réponses, cartes de révision par connaissance, étoiles, activité quotidienne, parties sauvegardées ; écritures groupées en transactions | — | P0-1 | 1,5 | À faire |
| T4 | Contrat de progression extensible : une carte par connaissance (`fait_id` pour les récits ; plus tard référence + format A/B pour l’épreuve, sourate + écoute/lecture pour Devine), les variantes ne sont que des présentations ; erreur = nouvelle tentative quelques questions plus loin, puis palier 1 ; réussite avec aide ≠ réussite seul ; variante retirée remplacée par une variante valide | 7 | T3 | 1,5 | À faire |
| T5 | Kit d’interface : emblème, bouton de réponse en relief, panneaux, barre, pastille, carte, feuille du bas | 1 à 3 | P0-3 | 3 | À faire |
| T6 | Moteur de question : 3 réponses, coups de pouce (« Voir le verset » caché sans indice), panneaux Bravo / Presque ! ; une seule transaction enregistre la réponse, la position dans la partie, la révision et l’activité du jour, et une tentative n’est comptée qu’une fois | 3 | T2, T4, T5 | 3 | À faire |
| T7 | Un récit : fiche, une manche (accroche, boucle, pause), sauvegarde qui fige la version du contenu, les règles de notation, les questions et l’ordre des choix, bilan et étoiles | 3 | T1, T6 | 2 | À faire |
| T8 | Révision de ce récit : FunRev, FunRevQ (bandeau neutre), FunRevFin | 7 | T4, T6 | 1 | À faire |
| T9 | Bilan du prototype et réestimation des phases suivantes | — | T7, T8 | 0,5 | À faire |

Terminé quand on joue une manche, qu’on la quitte et la reprend au même endroit, qu’une erreur revient en révision le lendemain (horloge simulée), que les deux formulations d’un fait partagent la même carte, et qu’un double appui ou une fermeture juste après la réponse ne compte la tentative qu’une fois.

## Phase 2 · Première version publique, 1.5.0 (23 jours + sortie)

Récits, question du jour, révision, progression simple, contenu distant avec retraits, et médailles de récit partageables. Les badges, le calendrier détaillé et Après l’écoute attendent les premiers retours.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| V1 | Packs distants : manifeste (ETag, une fois par jour), téléchargement dans un dossier temporaire, SHA-256, activation d’un coup des seuls packs requis par les fonctionnalités disponibles ; anciens fichiers gardés tant qu’une partie sauvegardée les utilise, puis nettoyés ; `app_version_min` fixé aux capacités réelles de l’app | 1 | T1 | 2,5 | À faire |
| V2 | Retraits : une partie en cours garde sa version et ses règles de notation ; une question retirée n’est jamais comptée comme une erreur, le résultat est recalculé sur les questions encore valides, une récompense déjà obtenue n’est pas reprise, une partie sans question valide se termine sans note ; en révision, la carte passe à une autre variante du fait, sinon elle est supprimée | — | V1, T4 | 1 | À faire |
| V3 | Écrans FunContenuPrep et FunContenuHorsLigne | 1 | V1 | 1 | À faire |
| V4 | Règles et textes : `regles.json` et `textes-quiz.json` partout, drapeaux de vague | 1 | T1 | 1 | À faire |
| V5 | Planificateur de notifications commun : identifiants par fonctionnalité, annulation par fonctionnalité (plus de `cancelAll()` global dans `ReadingReminderService`) | 8 | — | 1 | À faire |
| V6 | Activité quotidienne indépendante des objectifs (lecture du Mushaf avec ou sans objectif, quiz) : jours de pratique, jour de grâce, série | 1, 11 | T3 | 1,5 | À faire |
| V7 | Accueil Quiz (sans badges) et entrée dans l’accueil de l’app | 1 | V4, V6 | 2 | À faire |
| V8 | Question du jour : règle de choix, FunQdj, FunQdjFin, FunQdjOups, relecture | 2 | T6 | 2 | À faire |
| V9 | Tous les récits : liste, fiche, frise, verrouillage des manches, manche rapide, lien vers le lecteur | 3 | T7 | 2,5 | À faire |
| V10 | Révision complète : compteur « N à revoir » partagé, FunRevVide | 7 | T8 | 1 | À faire |
| V11 | Rappel quotidien : proposition après la première manche, permission, heures fixes, texte selon l’état, annulation si déjà joué | 8 | V5, V9 | 1,5 | À faire |
| V12 | Réglages du quiz et remise à zéro (garde les jours de pratique) | 8 | T3 | 1 | À faire |
| V13 | Médaille de récit et partage : nouvelle médaille, détail, image 9:16 avec liens des stores ou QR code | 11 bis | V9 | 2 | À faire |
| V14 | Navigation : routes du quiz dans `AppRoutes`, liens profonds (notification, récit → lecteur) | — | T7 | 1 | À faire |
| V15 | Sons et vibrations | 3 | T6 | 0,5 | À faire |
| V16 | Recette de la version (temps et dates, cycle de vie, affichage, contenu) | toutes | V1 à V15 | 1,5 | À faire |

Terminé quand un nouvel utilisateur fait la question du jour, une manche, une révision le lendemain, reçoit le rappel sans que les rappels de lecture disparaissent, et qu’un retrait publié sur le serveur sort la question de sa révision.

## Phase 3 · Deuxième version, 1.6.0 : audio, Après l’écoute, Devine (17,5 jours + recette)

Après l’écoute passe en premier dans cette version : c’est le lien entre le quiz et l’écoute du tafsir. Le service audio sert ensuite à Devine, aux rappels, à l’épreuve et à la mémorisation.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| M4 | Mettre à jour les maquettes : Devine sans son (« Continuer en lecture » proposé, plus de bascule automatique) et progression séparée écoute / lecture | 4, 14 | — | 1 | À faire |
| A0 | Coordinateur audio commun : quel lecteur a la main, interruptions, commandes du casque, position du tafsir gardée et rendue à la sortie du quiz | 6, 14 | — | 1,5 | À faire |
| A1 | Client de téléchargement : délais, 4 téléchargements en parallèle au plus | 14 | V1 | 1 | À faire |
| A2 | Validation : taille du catalogue pour EveryAyah, taille annoncée par le serveur pour Islamic Network, fichier décodable, rejet des réponses HTML ou vides ; écriture atomique ; cache invalide supprimé avant une nouvelle tentative ; clé de cache récitateur + débit + verset ; un échec audio ne pénalise jamais le joueur | 14 | A1 | 1 | À faire |
| A3 | Bascule EveryAyah → Islamic Network (N = position globale), enchaînement des versets vérifié sur les fichiers réels | 14 | A0, A2 | 1,5 | À faire |
| A4 | File de téléchargement avec reprise au prochain lancement ; Wi-Fi, données ou aucun réseau ; réglage « Wi-Fi uniquement » respecté, première partie comprise | 14 | A1 | 1,5 | À faire |
| A5 | Écrans FunAudioPrep, FunAudioErreur, FunAudioStockage, FunAudioJuz | 14 | M4, A4 | 2 | À faire |
| A6 | Réglages : récitateur (Basfar seul), hors connexion | 8 | A5 | 0,5 | À faire |
| E1 | Après l’écoute : écoute qualifiante (temps réellement écouté, versets couverts, sans doublon, délai minimal entre deux propositions), carte, 2 questions de la banque de l’épreuve, bilan, passages en attente | 6 | A0, T6 | 3 | À faire |
| D1 | Devine : série de 10, passage au niveau suivant calculé sur plusieurs séries et des extraits variés, mauvaises réponses de longueur proche ou du même juz | 4 | T6, A3 | 2 | À faire |
| D2 | Devine sans son : proposer « Continuer en lecture » ; progression comptée à part pour l’écoute et pour la lecture ; écrans FunDevine, Ok, Oups, Fin | 4 | D1, A5 | 1,5 | À faire |
| D3 | Écoute de contrôle (1:1, 2:1, 9:1, 18:10, débuts de sourate) et tests réseau (lent, avion, fichier tronqué, coupure) | 14 | A5 | 1 | À faire |

Terminé quand une série de Devine se joue en ligne et en mode avion après téléchargement, propose de continuer en lecture quand les deux serveurs sont injoignables, et que le tafsir reprend au bon endroit après le quiz.

## Phase 4 · Rappels et invocations, évolution à part (8,5 jours)

Une évolution distincte du quiz, publiée seule après la 1.6.0. Le rappel du jour devient une carte sur l’accueil de l’app : il ne s’ouvre plus tout seul, pour ne pas interrompre quelqu’un venu lire.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| R0 | Mettre à jour la maquette : carte du rappel du jour sur l’accueil au lieu de FunRappelModal | 13 | — | 0,5 | À faire |
| R1 | Carte du rappel du jour sur l’accueil, à la place de la carte Verset du jour (`DailyInspirationCubit`) | 13 | R0, T1 | 1 | À faire |
| R3 | Fil plein écran à défilement vertical, onglets Rappels et Invocations, actions | 13 | R1, T5 | 2 | À faire |
| R4 | Écouter la récitation (Basfar) et le tafsir d’un verset | 13 | R3, A3 | 1 | À faire |
| R5 | Favoris (rappels et invocations) et écran Mes rappels | 13 | R3, T3 | 1 | À faire |
| R6 | Liste et carte d’invocation, filtres par thème | 13 | R3 | 1 | À faire |
| R7 | Image de partage d’un rappel ou d’une invocation | 13 | R3, V13 | 1 | À faire |
| R8 | Recette de l’évolution | 13 | R1 à R7 | 1 | À faire |

Terminé quand la carte du rappel change chaque jour sans jamais s’ouvrir d’elle-même, s’écoute hors connexion une fois téléchargée, et se retrouve dans Mes rappels.

## Phase 5 · 1.7.0 : collection, épreuve, mémorisation (13 jours + recette)

Les jeux sur les sourates elles-mêmes, avec les règles revues le 15/12 : épreuve ratée = révision ciblée puis nouvel échantillon, récitation de l’épreuve B après la réponse, refrains gardés quand le contexte rend la suite unique.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| M5 | Mettre à jour les maquettes : épreuve ratée (FunEpreuveRate), récitation de l’épreuve B après la réponse, zones trop petites et refrains en mémorisation | 10, 12 | — | 1 | À faire |
| C1 | Collection des 114 : grille, fiche sourate, savoirs (3, ou 2 pour les 51 sourates sans sens clair) | 10 | T6 | 2 | À faire |
| C2 | Épreuve : formats A et B (récitation après la réponse, ou aide comptée à part), jamais A et B du même verset dans une épreuve ; taille (11 versets ou moins : tous ; 12 à 60 : 8 ; plus de 60 : parties), seuil 80 % ; échec = révision ciblée des erreurs, puis nouvelle épreuve avec d’autres questions, ou, pour une petite sourate, les mêmes versets avec ordre et mauvaises réponses renouvelés quand c’est possible ; progression par verset et par format | 10 | M5, C1, A3 | 3 | À faire |
| C3 | Médaille de sourate : bilan, nouvelle médaille, détail, partage | 10, 11 bis | C2, V13 | 1 | À faire |
| M1 | Mémorisation : zone, Normal ou Pièges, longueur ; zone trop petite pour la série = série réduite ou proposition d’élargir, jamais de question répétée | 12 | M5, T1 | 1,5 | À faire |
| M2 | Génération : pas de « De quelle sourate ? » quand la zone ne compte qu’une sourate (la suite du passage à la place) ; refrains exclus des questions ambiguës, gardés quand le contexte affiché rend la suite unique | 12 | M1 | 2 | À faire |
| M3 | Écrans avec récitation, bilan avec confusions, mesure nommée « réussite aux exercices » | 12 | M2, A3 | 1,5 | À faire |
| Q5 | Recette, dont une épreuve en parties sur une sourate de plus de 60 versets (par exemple Ya-Sin, 83 versets) | 10, 12 | C1 à M3 | 1 | À faire |

Terminé quand Ya-Sin se débloque de bout en bout (savoirs, épreuve en 2 parties, échec puis nouvel échantillon, médaille partagée) et qu’une série sur une seule courte sourate se réduit au lieu de se répéter.

## Phase 6 · 1.8.0 : Défi, Duel, badges et performances (8,5 jours + recette)

Ce qui a été reporté pour attendre les premiers retours.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| F1 | Défi 3 vies : chrono (temps écoulé = une vie), record par mode, écrans, sortie | 9 | T6 | 2 | À faire |
| U1 | Duel : écran partagé (moitié haute retournée), +10 juste et +5 au plus rapide, prêt, pause, fin, revanche ; pas d’envoi en révision | 5 | T6 | 2,5 | À faire |
| P1 | Mes performances complètes : calendrier, réussites, chiffres | 11 | V6 | 1,5 | À faire |
| P2 | Badges (7 jours, plus de 10 au Défi, 20 réussies en mémorisation, 15 jours sur 30, 57 sourates, 5 duels gagnés) | 11 | P1, F1, U1 | 1 | À faire |
| P3 | Entretien après le dernier palier de révision (facultatif) | 7 | T4 | 0,5 | À faire |
| Q6 | Recette de la version | 5, 9, 11 | F1 à P3 | 1 | À faire |

Terminé quand deux joueurs finissent un duel sur un même téléphone et que chaque badge se débloque dans son cas de test.

## Sortie, à chaque version (4,5 jours la première fois)

Cinq sorties : 1.5.0 après la phase 2, 1.6.0 après la phase 3, les rappels seuls après la phase 4, 1.7.0 après la phase 5, 1.8.0 après la phase 6 (l’app est en 1.4.1). L1 à L3 se font une seule fois ; L5 à L7 à chaque sortie, environ 3 jours.

| ID | Tâche | Ligne du canvas | Dépend de | Jours | Statut |
| --- | --- | --- | --- | --- | --- |
| L1 | Choisir et mettre en place l’hébergement de `dist/` (par exemple GitHub Pages ou jsDelivr, dans l’esprit du Gist déjà lu par `RemoteConfigService`), avant la 1.5.0 | — | V1 | 0,5 | À faire |
| L2 | Script de publication : packs d’abord, manifeste en dernier ; anciens packs gardés en ligne pour les clients qui lisent encore un ancien manifeste (`build_content.py` les retire aujourd’hui du dossier local) | — | L1 | 0,5 | À faire |
| L3 | Conditions d’utilisation d’Islamic Network clarifiées et source de secours autorisée pour l’usage prévu (le mail est rédigé), avant la 1.6.0 | 14 | — | 0 | À faire |
| L4 | Relire les 27 textes « Écrit par Claude » et les textes de l’interface, reconstruire le contenu | — | — | 0,5 | À faire |
| L5 | Recette sur Android et iOS, petit et grand écran (liste du dossier : temps et dates, réseau et son, cycle de vie, affichage, contenu) | toutes | la phase livrée | 2 | À faire |
| L6 | Fiches des stores (captures, nouveautés), numéro de version, envoi en revue | — | L5 | 1 | À faire |
| L7 | Activer la vague à distance (`vagues_actives` dans `regles.json`) une fois la version acceptée par les stores | — | L2, L6 | 0 | À faire |

Terminé quand la version est en ligne sur les deux stores et que la vague s’active sans nouvelle mise à jour.

## Décisions du 15 décembre et points ouverts

La revue du plan a été appliquée le 15/12. Sur ces points, le plan remplace les règles du dossier de validation ; les maquettes concernées sont mises à jour par les tâches M4, R0 et M5.

- **Devine sans son** : plus de bascule automatique ; l’app propose « Continuer en lecture », et la progression compte à part l’écoute et la lecture.
- **Épreuve ratée** : révision ciblée des erreurs, puis nouvelle épreuve sur un autre échantillon. La récitation de l’épreuve B vient après la réponse.
- **Refrains en mémorisation** : exclus des questions ambiguës, gardés quand le contexte rend la suite unique.
- **Rappel du jour** : une carte sur l’accueil, plus d’ouverture automatique.
- **Périmètre** : prototype d’un récit d’abord ; 1.5.0 avec récits, question du jour, révision, progression simple, contenu distant et médailles de récit ; Après l’écoute en tête de la 1.6.0 ; badges et calendrier dans la 1.8.0.
- **Progression** : une carte de révision par fait, une partie qui garde sa version de contenu, une activité quotidienne indépendante des objectifs, un planificateur de notifications et un coordinateur audio communs.

**Deuxième revue, 15/12** : plan validé comme base d’exécution. Précisions ajoutées aux tâches T3, T4, T6, T7 (transaction unique, connaissance par jeu, règles de notation figées), V1, V2 (packs requis seulement, résultat après retrait), A2 (fichier décodable), C2 (petites sourates, jamais A et B du même verset), L2 et L3 ; convention de 3 jours de sortie pour chaque version.

Points encore ouverts, aucun ne bloque le prototype :

- **Estimations** : jours de travail effectif pour une personne, tests compris. Ce sont des ordres de grandeur, à refaire après le prototype (T9).
- **Hébergement de `dist/`** (L1) : GitHub Pages ou jsDelivr suffisent pour 0,42 Mo ; à choisir avant la 1.5.0.
- **Jour de grâce et seuil de 80 %** : déjà dans `regles.json`, à confirmer.
- **Récits courts** (Hud, Shu‘ayb, Dhoul-Qarnayn) : jouables avec 3 questions ; les étoffer est du contenu, pas du code.
- **Numéros de version** 1.5.0 à 1.8.0 : une proposition, à adapter.
