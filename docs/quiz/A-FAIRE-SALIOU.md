# Ce que Saliou doit faire (Claude Code ne peut pas le faire)

Tenu par Claude Code pendant l'implémentation. Une ligne cochée = fait. Les actions **bloquantes** sont aussi signalées dans la conversation au moment où elles bloquent.

## Avant la sortie de la 1.5.0

- [x] **Publier le contenu** (`20261217-e99c68fa` publié par Claude Code le 17/12 ; à refaire si le contenu change encore) construit dans `docs/quiz/dist/` (dernière version : voir `dist/manifest.json`) dans `wolof_quran_content`. Claude Code peut le faire si tu le demandes (il l'a fait le 16/12 pour `20261215-b5f96e4e`). Sans publication, l'app téléchargée affiche les nouveaux textes sous la forme `section.clé`.
- [ ] **Relire les textes ajoutés** par Claude Code (tableau « Clés de textes ajoutées » du journal) et les décisions de la section « Décisions à valider ».
- [ ] **Mettre à jour les maquettes** des écarts listés dans le journal (FunRev et FunRevVide sans texte de question, ligne 7).

## Au moment de la sortie (L5 à L7)

- [ ] **Recette sur appareils réels** (Android et iOS) : ce que le simulateur n'a pas permis de vérifier : Android en entier, notification du rappel reçue à l'heure et toucher qui ouvre la question du jour, partage de la médaille vers WhatsApp, vibrations, lecteur d'écran (VoiceOver, TalkBack). Liste complète : journal, « Recette de la 1.5.0 (V16) ».
- [ ] **Numéro de version** et fiches des stores, envoi en revue.
- [ ] **Activer le quiz** une fois la version acceptée : ajouter `"quiz_enabled": true` dans le Gist lu par `RemoteConfigService` (`support_config.json`). Avant, la tuile « Quiz » n'apparaît qu'en debug.
- [ ] `app_version_min` : ne pas y toucher pour l'instant (décision Q9) ; le relever quand un contenu publié demandera une version récente de l'app.

## Décisions à relire (non bloquantes)

- [ ] Section « Décisions à valider » du journal (V1 à V16) et la question de fin de phase 2.
- [ ] Refus de la permission des notifications : la feuille explique quoi faire, sans bouton vers les réglages du téléphone (il faudrait une nouvelle dépendance). À décider.

## Phase 3 (1.6.0)

- [x] **Bloc A** : proposition `PROPOSITION-BLOC-A-PHASE-3.md` validée le 17/12 ; coordinateur, cinq tables v7, reprise du tafsir et commandes du casque.
- [x] **Valider ou corriger la proposition E1** dans `PROPOSITION-E1-PHASE-3.md` : validée le 18/12, E1 codé et recetté au point C.
- [ ] **Relire les 52 extraits exclus en lecture** de `verification/devine-exclus-lecture.md` (Q4). Non bloquant pour poursuivre D1 ; à confirmer avant la recette.
- [ ] **Avant la sortie de la 1.6.0** : relire les clés `question.devine_question`, `audio.*`, `devine.*` et `epreuve.*` dans le journal et publier le contenu local reconstruit (`20261218-1f468c6d` pour l'instant) si les textes de la phase 3 sont finalisés et si tu demandes sa mise en ligne.
- [ ] **Avant la sortie de la 1.6.0** : envoyer le mail sur les conditions d'Islamic Network (L3, déjà rédigé) et vérifier qu'EveryAyah accepte l'usage prévu (téléchargement direct par l'app, rien de republié). Dans le même mail, demander à EveryAyah si l'app peut proposer des paquets par niveau hébergés chez nous (moins de requêtes ; facultatif).
- [ ] **Maquettes M4** : Devine sans son (« Continuer en lecture » proposé, plus de bascule automatique) et progression séparée écoute / lecture (lignes 4 et 14). Non bloquant : le plan fait foi.
- [x] **Point B** : série Devine en écoute jouée sur simulateur au point D (18/12), extrait lu, lot téléchargé en arrière-plan.
- [ ] **Écouter sur appareil** (Claude Code ne peut pas entendre) : aucune basmala avant 2:1 ni avant un extrait ; pas de blanc entre deux versets d'un extrait ; casque et interruption par un appel pendant une récitation ; vrai mode avion (« Continuer en lecture ? » proposé tout de suite) ; Android en entier.
- [ ] **Relire les décisions A6 et D3** du journal et les 27 clés ajoutées en A6 (`reglages.*`, `audio.stockage_*`, `audio.vider_*`, `audio.mo`).
- [ ] **Relire la règle de repli de la révision Devine** : si un extrait n'est pas déjà en cache, FunRevQ propose « Lire le verset » et attend ce choix avant d'autoriser la réponse, même pour une carte créée en écoute ; à confirmer pour les extraits exclus du mode lecture.
- [ ] **Après acceptation de la 1.6.0** : activer la vague 2 dans `regles.json` (`vagues_actives` : `[1, 2]`, `jeux.devine.active` : `true`), reconstruire et publier le contenu.
- [ ] Décider s'il faut des sons d'interface une fois le coordinateur audio en place (Q6 de la phase 2).

## Phase 4 (rappels et invocations)

- [x] Questions Q2, Q4, Q5 et Q9 validées, Q3 changée (anglais et arabe à prévoir) le 18/12.
- [x] `PROPOSITION-BLOC-R.md` validée ; phase 4 finie le 19/12 (journal : « Point d'arrêt C et fin de la phase 4 »).
- [ ] **Relire les décisions de la phase 4** dans « Décisions à valider » (traductions dans les packs, Saheeh en anglais, noms de sourates du package, Q3 bis, Q6 à Q10).
- [ ] **Relire les textes de l'interface des rappels** : clés `reminder*` dans `lib/l10n/app_fr.arb`, `app_en.arb` et `app_ar.arb` (37 textes, 27 thèmes ; l'arabe est de Claude).
- [ ] **Faire relire les traductions** de `docs/quiz/rappels/traductions/` : anglais (499 titres, 71 invocations) et arabe (par un arabophone). Les traducteurs signalent quelques graphies à trancher (Youssouf / Yusuf, Talout, Ismaïl) et trois titres arabes paraphrasés (r-022-046, r-031-018, d-005-083). Ensuite ajouter `en` et `ar` à `jeux.rappels.langues`.
- [ ] **Recette sur appareil** : écoute d'un rappel et d'une invocation au casque, Android, mode avion réel (rappel déjà écouté = joué depuis le cache).
- [ ] **Avant la sortie des rappels** : relire les 495 rappels marqués `verifie: false` dans `rappels/rappels_v2.json` (les 71 invocations sont relues).
- [ ] **Après acceptation de la version** : passer `jeux.rappels.active` et `jeux.invocations.active` à `true`, reconstruire et publier le contenu.

## Phase 5 (1.7.0)

- [x] Questions Q1 à Q13 de `BRIEF-PHASE-5.md` validées le 21/12.
- [x] `PROPOSITION-BLOC-C-PHASE-5.md` validée le 21/12 ; collection (C1) codée.
- [ ] **Relire les décisions C1** du journal et les 49 clés `collection.*`.
- [ ] **Relire les décisions C2 et C3** du journal et les 79 clés de l'épreuve (`epreuve.*`, `partage.*`, `bilans.*`, `dialogues.reset_*`).
- [ ] **Traduction de 36:70** : « pour qu'ils avertisse » (faute dans le texte source). La corriger dans le pack `epreuve` ?
- [ ] **Recette de l'épreuve sur appareil** : récitation et tafsir après une réponse, partage de la médaille vers WhatsApp, Android.
- [ ] **Relire les décisions M1 à M3 et A7** du journal (22/12) et les clés `memorisation.*` et `audio.*juz*`.
- [ ] **Recette de la mémorisation sur appareil** : récitation d'un verset, juz téléchargé puis écouté en vrai mode avion, Android.
- [ ] **Après acceptation de la 1.7.0** : activer la vague 3 et `jeux.collection`, `jeux.epreuve`, `jeux.memorisation` dans `regles.json`, reconstruire et publier le contenu.
- [ ] **Avant la sortie de la 1.7.0** : relire les 63 sens de noms du pack `sourates` (les 114 numéros et noms sont contrôlés par script, 21/12).

## Phase 6 (1.8.0)

- [x] Questions Q1 à Q13 de `BRIEF-PHASE-6.md` validées le 22/12.
- [x] `PROPOSITION-PHASE-6.md` validée le 22/12.
- [x] Point A · Défi validé le 22/12.
- [x] Point B · Duel validé le 22/12.
- [ ] **Essayer le Duel à deux sur un vrai téléphone** (réponses simultanées, confort de la moitié haute).
- [x] Point C · Mes performances et badges validé le 22/12.
- [ ] **Point D · fin du plan** : lire « Point d'arrêt D · fin de la phase 6 » dans le journal, et décider : une seule version sur les stores avec tout le quiz (jeux ouverts à distance un par un), ou quatre versions comme prévu.
- [ ] **TalkBack et VoiceOver sur appareil** : choisir une réponse, une case des 114 sourates.
- [ ] **Avant d'ouvrir le Défi et le Duel** : relire les 63 sens de noms (déjà listés pour la 1.7.0), ces jeux les utilisent aussi.
- [ ] **Après acceptation de la version** : activer la vague 3, `jeux.defi` et `jeux.duel` dans `regles.json`, reconstruire et publier le contenu.

## Plus tard

- [ ] Vérifier les 432 questions du pack `sourates` (toutes `verifie: false`) avant de les mettre dans la question du jour (Q1).
- [ ] Décider s'il faut des avant-goûts propres aux notifications (aujourd'hui : le texte de la question s'il est court, Q8).
