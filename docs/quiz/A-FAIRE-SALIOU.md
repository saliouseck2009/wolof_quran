# Ce que Saliou doit faire (Claude Code ne peut pas le faire)

Tenu par Claude Code pendant l'implémentation. Une ligne cochée = fait. Les actions **bloquantes** sont aussi signalées dans la conversation au moment où elles bloquent.

**Décision du 22/12/2026 : une seule version sur les stores contient tout le quiz** (au lieu de 1.5.0, 1.6.0, 1.7.0 et 1.8.0). Les jeux s'ouvrent ensuite à distance, un par un (**changé le 30/12 : tous les jeux sont ouverts dès la sortie**, demande de Saliou). Numéro proposé : **1.5.0**, à confirmer. Les anciennes listes par version sont dans l'historique git de ce fichier.

**Décision du 24/12/2026 : la sortie a lieu avant le Ramadan**, attendu vers le 8 février 2027. Envoi aux stores proposé : le 25 janvier.

## 1. Avant d'envoyer la version (bloquant)

- [x] **Quiz du Ramadan choisi** le 24/12 : « Comprendre ma prière » (`PROPOSITION-RAMADAN.md`, B).
- [x] **Ouvrir le parcours avant le 8 février** : vague 3, `maitrise` et `ma_priere` ouverts dans le contenu mis en ligne le 30/12.
- [x] **Contenu publié** : `20261231-9f90e910` (tous les jeux ouverts, traduction française de l'app, noms de sourates relus), mis en ligne le 31/12 par Claude Code à la demande de Saliou. À refaire seulement si le contenu change encore.
- [ ] **Recette sur un Android et un iPhone réels**, tous les jeux ouverts, avec l'app « Quiz TEST » et `FICHE-ESSAI.md` :
  - rappel reçu à l'heure, et toucher qui ouvre la question du jour ;
  - partage d'une médaille vers WhatsApp ;
  - vibrations ;
  - thème sombre de l'app : chaque jeu, au soleil et le soir, textes bien lisibles ;
  - TalkBack et VoiceOver : choisir une réponse, une case des 114 sourates ;
  - Duel à deux : réponses simultanées, confort de la moitié haute, 20 secondes suffisantes pour lire un verset ;
  - épreuve : récitation et tafsir après une réponse ;
  - mémorisation : récitation d'un verset, juz téléchargé puis écouté en vrai mode avion ;
  - Devine : pas de basmala avant 2:1 ni avant un extrait, pas de blanc entre deux versets, casque, appel pendant une récitation, « Continuer en lecture ? » en mode avion ;
  - rappels et invocations : écoute au casque, puis en mode avion.
- [ ] **Parcours de maîtrise** (sourates et numéros), codé le 24/12 : l'essayer sur tes téléphones, sur deux jours (la médaille demande une confirmation le lendemain). Commencer par An-Nas, puis une sourate longue.
- [ ] **Maîtrise à l'oreille, en wolof**, codée le 26/12 : écouter une courte sourate en entier et vérifier que chaque voix est bien celle du verset affiché. Puis une longue, pour juger le téléchargement (`FICHE-ESSAI.md`).
- [x] **Message envoyé à EveryAyah** par Saliou le 27/12 : licence, copie sur GitHub, vidéos, téléchargement direct (quiz), pour les neuf voix.
- [x] ~~Envoyer le message à Quran Foundation~~ : décidé le 28/12, il n'est pas envoyé (`PROPOSITION-SERVEUR-CLOUDFLARE.md`).
- [x] ~~Créer le compte développeur Quran Foundation et le compte Cloudflare~~ : fait le 28/12, le serveur est en ligne.
- [x] **Al-Husary et le wolof** : choisi et publié le 28 décembre.
- [x] (écoutées par Saliou le 31/12 : elles marchent bien) **Écouter dix versets de chacune des cinq autres voix, avant le 4 janvier** : `ecoute-minshawi.html`, `ecoute-abdulbasit.html`, `ecoute-alafasy.html`, `ecoute-sudais.html`, `ecoute-shuraym.html`, au même endroit.
- [x] **Politique de confidentialité complétée** le 29/12, dans l'app et en ligne : serveurs contactés, notifications, durée de conservation, messages reçus.
- [x] **Essayer les six voix sur l'iPhone 13 et le Galaxy A16** (`p1` à `p11` réussis sur les deux), dont Al-Baqara avec Al-Husary, dans une nouvelle « Quiz TEST ».
- [x] **Récitateurs ouverts dès la sortie** (décidé le 30/12, fait le même jour). Deux gestes, dans cet ordre :
  1. ✅ **Les six voix sont dans la liste en ligne** depuis le 30/12 (`availability.json`, `algo-practice` PR 16). L'entrée `imamsarr`, que lit la 1.4.1, n'a pas changé. Pour une prochaine modification : partir de la liste en ligne (`preparer.py catalogue --en-ligne`), jamais de celle de « Quiz TEST », où `imamsarr` manque.
  2. ✅ **Dans le Gist** depuis le 30/12, à laisser ouvert pendant l'essai et la revue : `"audio_separate": true` et `"default_reciter": {"id": "husary", "mode": "arabic_wolof"}`. `false` referme ; chacun garde ce qu'il a. Détails : `docs/CONFIG-GIST.md`.
- [ ] **Faire relire l'arabe des nouveaux textes** de la liste des récitateurs et de l'écoute sans télécharger : `preparingAudio`, `mobileData*`, `listening*`, `keptAudio*`, `voiceClosed*`, `listenWithImamSarr`, `keptRecitations*`, `recitationSourceTitle`, `fullScreen`, `quizProblem`, `downloadedSurahsCount`, `bookmarksCount`, et ceux du nouveau lecteur : `verseOfCount`, `surahIntroduction`, `playbackMode*Short`, et ceux du choix des versets à partager : `shareChooseVerses`, `shareWholeSurah`, `shareStatusLimit`, `shareTapToAdd`, `shareTapToRemove`, `shareImageOfVerse`, `shareLengthUnknown`, et ceux de la page d'une sourate : `surahList`, `resumedAtVerse`, `displayAndSettings`, `followVerses`, `stopFollowingVerses` (`lib/l10n/app_ar.arb`).
- [ ] **Sauvegarde de la progression** (décision du 23/12) : codée le 24/12. À essayer : créer un fichier sur un Android et le restaurer sur un iPhone, puis l'inverse ; et, sur Android, la vraie sauvegarde Google (la nuit, en Wi-Fi), en désinstallant puis réinstallant l'app de test. Détails : `PROPOSITION-SAUVEGARDE-PROGRESSION.md`.
- [ ] **Animations du quiz** (demande du 23/12), codées le 24/12, sauf les sons : les essayer sur tes téléphones, style et fluidité (`FICHE-ESSAI.md`).
- [x] **Sons du quiz** : la goutte d'eau, choisie par Saliou le 24/12, éteinte par défaut.
- [ ] **Écouter les sons dans l'app**, sur les deux téléphones (`FICHE-ESSAI.md`).
- [ ] **Essai avec 10 à 20 personnes**, du 11 au 24 janvier : tout est dans `ESSAI-PUBLIC.md` (qui inviter, étapes, message, questionnaire). Tu peux déjà chercher des volontaires, dont 4 à 6 qui parlent wolof et lisent peu le français.
- [x] **Republier le contenu avant la sortie** (fait le 30/12, `20261230-086ab6f5`) : le parcours de maîtrise a besoin des 6 236 traductions, ajoutées le 23/12. Et Hudhud est retiré et la section de textes `hudhud` s'appelle maintenant `messages`. Sans cela, l'app affiche `messages.bienvenue` au lieu du texte.
- [x] **Version 1.5.0 (20) fabriquée** le 30/12 : fichiers dans `build/store-1.5.0/` (hors de git, un `flutter clean` les efface), captures dans `store_screenshots/1.5.0/`.
- [x] **Envoyer les deux fichiers** : fait le 30/12 (Google Play, test fermé ; App Store Connect).
- [x] **Fiches des stores remplies** le 30/12 (textes, images, confidentialité, âge) ; rien d'envoyé ni publié. État exact : `release_notes/store-1.5.0.md`, partie 1.
- [x] **Google Play, deux clics** faits par Saliou le 30/12 : la version 20 est chez les testeurs ; confidentialité, sécurité des données et service de premier plan sont en examen.
- [ ] **Google Play, après l'accord de Google** : cliquer « Publier » dans « Vue d'ensemble de la publication » (rien n'est publié tout seul).
- [x] **Envoyer la version 22**, fabriquée le 2 janvier : envoyée (dit par Saliou le 2 janvier). Essayée avant d'être fabriquée (Android : installation neuve et mise à jour depuis la 1.4.1 ; simulateur iPhone).
- [ ] **Envoyer la version 23**, fabriquée le 2 janvier, avant l'essai du 11 janvier. Elle ajoute à la 22 les corrections de l'anglais du quiz (« 0 duel won », une phrase de préparation) et la phrase en arabe qui disait que le quiz n'existe qu'en français. Dans `build/store-1.5.0/` : `coran-wolof-1.5.0-23.aab` pour Google Play, `coran-wolof-1.5.0-23.xcarchive` pour l'iPhone. Essayée sur un Android simulé (installation neuve, en anglais et en arabe), pas encore sur un iPhone. Si l'essai demande des corrections, la suivante sera la 24.
- [ ] **Recoller les textes des stores** : le quiz est maintenant « en français et en anglais ». Liste exacte : `release_notes/store-1.5.0.md`, partie 1.
- [ ] **Avant l'envoi iPhone : reconnecter le compte Apple dans Xcode** (Settings, Accounts). Le 2 janvier, Xcode n'en avait plus ; il n'y a donc pas de fichier `.ipa`, et il n'en faut pas : on ouvre le `.xcarchive`.
- [x] **Ce que la version 22 ajoute** aux versions 20 et 21 : l'icône de la notification (c'était un carré vide), le verset du jour ouvert dans la traduction choisie, les corrections de la revue du code du 31/12, l'arabe des rappels, la basmala en haut des sourates, des statistiques plus fiables, et les quatre défauts trouvés en l'essayant (journal, « Quatre défauts trouvés en essayant la version 22 »), dont la tuile « Quiz » absente au premier lancement.
- [x] **Version iPhone 21 envoyée** le 30/12, sans avertissement d'Apple, rattachée à la fiche 1.5.0. L'arabe du texte « position » est à relire.
- [ ] **Essai iPhone** : quand Apple a accepté la 21 dans TestFlight, partager le lien du groupe « Essai 1.5.0 » (30 personnes au plus).
- [x] **Corrigé dans la 20** : quand l'app est en arabe, le point final des traductions en français ou en anglais s'affichait au début de la ligne. Ne pas envoyer la 19.
- [ ] **Notes pour la revue d'Apple** : dire que le quiz existe et comment l'ouvrir. Apple refuse les fonctions cachées ou non signalées, et la tuile « Quiz » est invisible tant que `quiz_enabled` est absent.

### Statistiques d'utilisation (détails : `docs/analytics.md`)

- [x] **Google Analytics activé** par Saliou le 22/12, projet `coran-wolof-app`. Les fichiers de configuration n'ont pas changé.
- [x] **Événements vus dans DebugView** par Saliou le 22/12 (Android).
- [x] **Plantages de test vus dans Crashlytics** par Saliou le 22/12 (Android et simulateur iPhone).
- [ ] À la première archive iOS : vérifier dans Crashlytics qu'aucun symbole (dSYM) ne manque.
- [ ] **Déclarations des stores** : Google remplie le 30/12, à envoyer. Apple : à remplir **le jour de l'envoi**, car elle est publiée aussitôt (pas de brouillon). Réponses : `release_notes/store-1.5.0.md`, tâche C6.
- [ ] **Politique en ligne** : nouvelle page en ligne depuis le 29/12, en trois langues, qui remplace celle de privacypolicies.com : https://saliouseck2009.github.io/wolof_quran/confidentialite/. L'app l'ouvre depuis le 29/12 (prochaine version). Reste à mettre son adresse dans les stores, et à faire relire l'arabe.
- [ ] **Relire les textes arabes** de l'accord, du réglage, de la politique et de la sauvegarde (`backup*`, `prayerGoal*`, et ceux de la lecture libre : `freeReadingDescription`, `autoTrackingDescription`, `freePagesToday`, `stat*`, `noStatsYet`, dans `lib/l10n/app_ar.arb`, écrits par Claude), et le mot « الصلاة » sur la médaille « Ma prière ».
- [ ] Limiter les deux clés API Firebase à l'app Android et à l'app iOS (Google Cloud > Identifiants). Conseillé, non bloquant.

## 2. Une fois la version acceptée

- [x] **Ouvrir le quiz** (fait le 30/12, à laisser ouvert pendant la revue) : ajouter `"quiz_enabled": true` dans le Gist lu par `RemoteConfigService` (`support_config.json`). S'ouvrent alors les jeux de la vague 1 : question du jour, récits, manche rapide, Après l'écoute, révision, et Mes performances.
- [ ] `app_version_min` : ne pas y toucher pour l'instant (décision Q9) ; le relever quand un contenu publié demandera une version récente de l'app.

## 3. Ouvrir les autres jeux, un par un

**Le 30/12, Saliou a décidé d'ouvrir tous les jeux dès la sortie : c'est fait dans le contenu en ligne.** Les rappels et les invocations en français sont ouverts depuis le 2 janvier. Ceux en anglais et en arabe aussi, le même jour (contenu `20270102-def46f66`). Le quiz en anglais est ouvert depuis le même jour (contenu `20270102-3bc1246c`). Les relectures du tableau restent utiles, avant la sortie si possible. Pour Devine et Mémorisation, l'accord n'est plus à attendre : la récitation vient d'Al-Husary, chez Quran Foundation (`PROPOSITION-QURAN-FOUNDATION.md`).

**Pages de relecture** : `python3 docs/quiz/tools/relecture.py` les crée dans `build/relecture/`. Elles se remplissent sur un téléphone, et la personne t'envoie ses remarques en texte ; donne-les à Claude Code.

**Première relecture par un agent** : `python3 docs/quiz/tools/dossier_agent.py` crée deux dossiers complets (rappels, quiz en anglais) dans `build/relecture-agent/`, avec leurs consignes. L'agent rend un fichier `A-VALIDER-….md` : une personne décide ensuite, puis Claude Code corrige.

**Rendu par l'agent le 30/12** (`build/relecture-agent/`, rien n'est encore repris dans l'app) : 495 rappels et 2022 textes anglais lus. Rappels : 46 remarques sur le titre ou le genre, 139 sur la phrase de contexte (dont 4 cas délicats sans proposition : 4:36-37, 6:151, 22:78, 86:5-7), à faire décider par une personne qui connaît le sens du Coran. Les 68 remarques sur le français portent sur la traduction publiée : **on n'y touche pas**. Contrôle de Claude Code : l'arabe et le français des 495 rappels sont identiques à ceux de quran.com. Anglais : 167 des corrections ne concernent que la place du point près des guillemets.

**Page courte pour décider** : `build/relecture/decisions-rappels.html` (197 décisions : 9 délicates, 51 sur les titres, 129 sur les phrases, 8 sur la traduction), fabriquée par `python3 docs/quiz/tools/relecture_decisions.py`. La personne envoie ses réponses en texte ; Claude Code les applique ensuite. **Reçu le 31/12 : 27 décisions, appliquées et publiées (les rappels restent fermés) ; il en reste 166** (4 portaient sur des fautes de l'ancienne traduction) (`docs/quiz/rappels/decisions-rappels.md`). Les pages `rappels-1` à `5` restent utiles pour relire les rappels sans remarque. **Le soir du 31/12 : les réponses du second agent et les 40 décisions de Saliou sont appliquées (490 rappels, 55 invocations) et publiées (`20261231-08296fcb`). Il ne reste aucune décision en attente.**

**Traduction française du quiz et des rappels (31/12, décision de Saliou)** : c'est maintenant celle de la lecture du Coran dans l'app (package `quran`), copiée lettre pour lettre. Les 279 fautes de frappe de l'ancienne copie (Quran.ai) disparaissent avec elle. **Publié le 31/12.** L'édition de l'app a elle aussi environ 25 versets avec une faute de frappe, déjà visibles dans la lecture : liste dans `verification/comparaison-textes-package-quran.md`. Les 71 invocations avaient été relues avec l'ancien texte français : les revoir avant de les ouvrir.

**Défaut trouvé le 30/12, corrigé dans l'app le 31/12** : la police dessinait un gros rond pour la lettre muette dans l'arabe des rappels et des invocations, et confondait deux autres signes. L'arabe s'affiche maintenant comme dans le Coran de l'app ; le texte enregistré n'a pas changé. Ouverts le 2 janvier, après l'envoi de la 22 : les versions 20 et 21 ont encore le défaut, jusqu'à leur mise à jour.

Chaque ouverture : modifier `regles.json`, reconstruire et publier le contenu (Claude Code peut le faire). Pas de nouvelle version de l'app. L'ordre est une proposition.

| Jeu | À faire avant | Dans `regles.json` |
| --- | --- | --- |
| Collection, Défi, Duel | Relu le 31/12 (63 sens de noms, 12 questions générales) : voir `verification/relecture-noms-sourates.md` | vague 3 dans `vagues_actives`, puis `collection`, `defi`, `duel` |
| Parcours de maîtrise (remplace l'épreuve, à ne plus ouvrir) | Recette sur appareil | vague 3, `maitrise`, et `ma_priere` pour l'objectif du Ramadan |
| Maîtrise à l'oreille, en wolof | L'avoir écoutée sur téléphone | `oreille`, avec `maitrise` ouverte |
| Devine, Mémorisation | Mail sur les conditions d'Islamic Network (L3, déjà rédigé) et accord d'EveryAyah pour le téléchargement direct ; écoute sur appareil | vagues 2 (`devine`) et 3 (`memorisation`) |
| Rappels et invocations | Relus et décidés le 31/12 (490 rappels, 55 invocations). **Ouverts en français le 2 janvier**, avec ton accord, la 22 étant envoyée | `rappels`, `invocations` (sans vague) |
| Rappels en anglais et en arabe | Relus par deux agents le 2 janvier (545 cartes par langue), 98 textes anglais et 198 arabes corrigés : `verification/relecture-rappels-en-ar.md`. **Ouverts le 2 janvier** avec ton accord. Une lecture de l'arabe par une personne qui parle arabe reste utile | `en` et `ar` dans `jeux.rappels.langues` |
| Quiz en anglais | Relu par deux agents, corrigé le 2 janvier avec ton accord. Contenu publié le 2 janvier (`20270102-ba8df82d`). **Ouvert le 2 janvier** à ta demande. Un coup d'œil d'une personne qui lit bien l'anglais reste utile. | `langues` à la racine : `["fr", "en"]` |

- [x] Collection, Défi, Duel
- [x] Parcours de maîtrise
- [x] Maîtrise à l'oreille
- [x] Devine, Mémorisation
- [x] Rappels et invocations en français (2 janvier)
- [x] Rappels en anglais et en arabe (2 janvier)
- [ ] Faire lire l'arabe des rappels par une personne qui parle arabe
- [x] Quiz en anglais (2 janvier)

Le Duel utilise les extraits de Devine en lecture seulement, sans récitation : il n'attend pas le mail.

## 4. À relire quand tu peux (non bloquant)

- [ ] **Les mots du Coran** (après la sortie) : répondre aux quatre questions de `PROPOSITION-MOTS-DU-CORAN.md`, section 6. La feuille d'essai est prête : `mots-al-fatiha.html`, à donner à une personne qui connaît l'arabe du Coran.
- [ ] **Textes ajoutés** par Claude Code (tableau « Clés de textes ajoutées » du journal), et 37 textes des rappels (`reminder*` dans `lib/l10n/app_fr.arb`, `app_en.arb`, `app_ar.arb` ; l'arabe est de Claude).
- [ ] **« Décisions à valider »** du journal, phases 2 à 6.
- [ ] **Règle de repli de la révision Devine** : si un extrait n'est pas en cache, la révision propose « Lire le verset » et attend ce choix ; à confirmer pour les extraits exclus du mode lecture.
- [ ] **52 extraits exclus en lecture** : `verification/devine-exclus-lecture.md`.
- [ ] **Maquettes** : FunRev et FunRevVide sans texte de question (ligne 7) ; Devine sans son et progression séparée écoute / lecture (M4, lignes 4 et 14).

## 5. À décider plus tard

- [ ] Refus de la permission des notifications : la feuille explique quoi faire, sans bouton vers les réglages du téléphone (il faudrait une nouvelle dépendance).
- [x] Sons d'interface (Q6 de la phase 2) : codés le 24/12 (`PROPOSITION-ANIMATIONS.md`, A2).
- [ ] Demander à EveryAyah si l'app peut proposer des paquets par niveau hébergés chez nous (moins de requêtes).
- [ ] Mettre les questions du pack `sourates` dans la question du jour, une fois les 432 vérifiées (Q1).
- [ ] Avant-goûts propres aux notifications (aujourd'hui : le texte de la question s'il est court, Q8).
