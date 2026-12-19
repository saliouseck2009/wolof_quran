# Revue de R1 et R3 à R6 (phase 4)

Revue faite le 18/12/2026 par Claude Code (Opus 5.5), à la demande de Saliou, sur les commits `1f9c82a` à `c85a698` (Codex). **Verdict : pas validé.** La base est là (table v8, dépôt, entrée de l'accueil, fil, onglets, favoris, tafsir), mais deux bugs cassent les fonctions centrales, un test est rouge, et plusieurs règles du brief manquent. Les points B et A ne sont pas atteints tant que les corrections ci-dessous ne sont pas faites.

Vérifications faites :
- `fvm flutter analyze` : propre.
- `fvm flutter test` : **deux échecs**. L'échec connu `AyahPlayButton`, et `quiz_content_installer_test.dart` « installs the prototype packs from the manifest, verified » (8 packs installés, 6 attendus). Il échoue aussi lancé seul.
- Un test temporaire, supprimé ensuite, a confirmé les bugs 1 et 2 sur le vrai dépôt.

## Bloquant

1. **Vues et favoris ne s'enregistrent que pour le rappel du jour.** `markViewed` et `setKept` (`reminder_repository_impl.dart`) font un `UPDATE` ; or une ligne n'existe dans `reminder_cards` que pour le rappel du jour. Pour toute autre carte, l'`UPDATE` ne touche aucune ligne. Mesuré : `setKept('b')` puis `favorites()` donnent 0 ligne et 0 favori. Il faut un upsert (`INSERT … ON CONFLICT(id) DO UPDATE`), avec la bonne `kind` (`rappel` ou `invocation`). Le test actuel ne le voit pas, parce qu'il n'utilise que le rappel du jour.
2. **Le rappel du jour se répète et change dans la journée.** Mesuré sur 6 jours : `b, a, a, a, a, a`, puis un second appel le 15 rend `b` au lieu de `a`. Deux causes :
   - un rappel du jour non ouvert n'est pas « vu », donc il reste tirable les jours suivants ;
   - quand il est retiré, l'`INSERT … ignore` bute sur la clé `id` déjà présente : `daily_date` n'est pas écrit, et chaque appel retire une nouvelle carte.

   Attendu (Q5) :
   - exclure les rappels du jour passés ;
   - prendre les thèmes des 3 jours précédents (lignes `daily_date`), pas des 3 dernières cartes vues ;
   - écrire `daily_date` par upsert ;
   - tous vus : les plus anciennement vus ;
   - si le filtre des thèmes vide la liste des jamais vues, revenir aux jamais vues de tout thème avant les anciennes.
3. **Test rouge** : `quiz_content_installer_test.dart`, attentes des packs à mettre à jour (`rappels`, `invocations`).

## Écarts au brief à corriger

4. **Mises en garde retirées du fil.** Q5 : exclues du rappel du jour seulement, « gardées dans le fil ». `feed()` les retire.
5. **Ordre du fil** : les jamais vues sont triées par thème, donc tout un thème d'abord. Q6 demande de les mélanger en variant les thèmes, par exemple un tour de rôle entre thèmes à partir d'un mélange stable pour la journée.
6. **Texte coupé** : la carte du fil est une `Column` fixe. Un passage long (jusqu'à 63 mots arabes) déborde. Le brief (section 6) demande que le texte défile dans la carte et ne soit jamais coupé. Test à 320 de large et police ×2 avec le passage le plus long.
7. **Textes en dur et identifiants affichés** :
   - `'Toutes'` et `'—'` sont écrits en dur dans `reminder_feed_page.dart` ;
   - les thèmes s'affichent sous leur identifiant (`esperance_et_reconfort`).

   Il faut des clés ARB pour chaque thème (16 pour les rappels, 12 pour les invocations), « Toutes · N » et l'état vide.
8. **Cœur faux à l'ouverture** : `_kept` part toujours de `false`. Une carte gardée s'affiche non gardée, et la toucher la retire. L'état doit venir du dépôt.
9. **Référence** : « 94:5-6 » au lieu de « Al-Inshirah 94:5-6 » (nom de la sourate, comme dans l'entrée de l'accueil).
10. **Écoute (R4)** :
    - verset indisponible : rien ne s'affiche, il faut un message court ;
    - quitter le fil n'arrête pas la récitation (section 6 : « quitter le fil arrête la récitation et rend la main au tafsir ») ;
    - vérifier que `QuizRecitationPlayer` passe bien par `AudioCoordinator` pour ce cas.
11. **Tafsir (Q8)** : sourate non téléchargée, la fenêtre de téléchargement habituelle de l'app doit s'ouvrir, pas un message « indisponible ». Ajouter aussi la durée par verset (« Verset 5 · 1:04 ») si `TafsirVersePlayer` la donne, et « Ouvrir dans le Coran ».
12. **Invocations (R6)** : il manque, par rapport au brief :
    - « qui » (le champ `qui` n'est pas lu, `who` reste vide) ;
    - « Voir le verset complet » quand l'invocation n'est qu'une partie du verset (59 cas) ;
    - `autres_references` ;
    - le compteur « 1 / 16 · Pardon » ;
    - la liste groupée par thème (FunDuaList).
13. **Mes rappels (R5)** :
    - le titre est « Marque-pages » (`l.bookmarks`) au lieu de « Mes rappels » ;
    - pas de compteur « N versets gardés » ;
    - toucher une carte ne fait rien, alors qu'elle doit ouvrir le fil sur elle ;
    - pas de quoi retirer un favori depuis la liste.
14. **Tests manquants** : aucun test du fil, de Mes rappels, du tafsir ni des invocations, alors que le journal dit « tests ciblés verts ». Le test « after reopening the database » ne rouvre pas la base. Le cas Ramadan à deux cartes n'a pas de test.

## Plus tard (R9, ne pas faire maintenant)

- `_parse` lit `row[key]` avant `row['${key}_$locale']` : une langue ne sera jamais prise. En anglais, la traduction cherche un champ `en` qui n'existe pas ; le brief prévoit celle du package `quran`. À reprendre dans R9 avec le format par langue.
- Le dépôt est dans `data/repositories/` et non dans un sous-dossier `reminders/` comme le dit le brief (section 5). À déplacer si c'est simple, sinon à noter.

## Pour la suite

Le dessin du fil reste loin de FunRappelFeed : actions latérales, gros boutons Écouter et Tafsir wolof, aperçu de la carte suivante. Ce n'est pas bloquant pour la logique ; à reprendre après les corrections, avant la recette R8. La recette visuelle sur simulateur reste à faire. Si l'agent ne peut pas lancer de simulateur, Claude Code la fera après les corrections.

## Deuxième passage (18/12/2026, Claude Code)

Commits relus : `ec5973b` et `fb705bc`. **Toujours pas validé.** L'agent s'est arrêté après les points 1 et 2 ; les points 3 à 14 ne sont pas commencés, et sa passation dit « corrections en cours ».

- **Point 1, à moitié corrigé.** Les upserts marchent dans le dépôt. Mais `reminder_feed_page.dart` appelle `setKept` et `markViewed` sans `kind` : une invocation gardée depuis l'écran est enregistrée comme `rappel`. `favorites()` la cherche alors dans le pack `rappels` et ne la trouve pas. Il faut passer `card.kind` partout, avec un test de widget : garder une invocation, ouvrir Mes rappels, la voir.
- **Point 2, encore faux.** `recentThemes` prend les thèmes de **tous** les jours passés, pas des 3 précédents. Une fois chaque thème sorti une fois, la liste des jamais vues est vide et on tombe dans le repli. Le repli prend une seule carte, dans l'ordre alphabétique des id, sans tirage. Mesuré avec 40 cartes et 4 thèmes sur 12 jours : `k13/t1, k14/t2, k20/t0, k31/t3, k0/t0, k1/t1, k10/t2, k11/t3, k12/t0…`. Au jour 5, le thème `t0` revient deux jours après le jour 3, et l'ordre devient alphabétique. Attendu :
  - thèmes des 3 dernières dates de `reminder_daily` seulement (`orderBy local_date DESC, limit 3`) ;
  - jamais vues et jamais tirées, hors de ces thèmes ;
  - sinon jamais vues de tout thème ;
  - sinon les plus anciennes, en évitant les 3 thèmes récents quand c'est possible ;
  - tirage au hasard à chaque étape.

  Le test des 30 jours demandé n'existe pas : il doit vérifier qu'aucun thème ne revient dans les 3 jours suivants tant qu'il reste des cartes d'autres thèmes.
- **Schéma** : `reminder_daily` a été ajoutée à `createVersion8` sans changer de version. Une base déjà passée en v8 (simulateur, téléphone de test) n'aura jamais cette table, et le rappel du jour plantera. Rien n'est sorti, donc la solution simple est de créer la table au démarrage (`CREATE TABLE IF NOT EXISTS` dans `onOpen`, ou une v9). À noter dans « Décisions à valider ».
- **Point 3** : toujours rouge, d'après l'agent lui-même.
- **Points 4 à 14** : rien de fait.

## Troisième passage (18/12/2026, Claude Code)

Commits relus : `8b0fab7` à `ef40924`. Suite complète : seul l'échec connu `AyahPlayButton` reste (point 3 corrigé), `analyze` propre.

- Corrigés et vérifiés :
  - point 1 : `kind` passé depuis le fil et Mes rappels ;
  - schéma : `reminder_daily` recréée à l'ouverture ;
  - point 3 ;
  - point 4 : mises en garde gardées dans le fil ;
  - `qui` des invocations ;
  - retrait depuis Mes rappels ;
  - carte défilable.
- **Point 2 toujours pas corrigé**, alors que la passation dit « points 1 à 4 faits » : `recentThemes` prend encore les thèmes de tous les jours passés (`reminder_repository_impl.dart`, ligne 64).
- Points 5 à 14 : à faire, d'après la passation de l'agent.
- **Tests d'acceptation du relecteur** : `test/data/repositories/reminder_acceptance_test.dart` (9 tests, écrits par Claude Code). 7 passent ; 2 échouent sur les règles encore fausses :
  - Q5 : un thème revient dans les 3 jours ;
  - Q6 : le fil n'alterne pas les thèmes.

  On fait passer ces tests en corrigeant le code, **jamais en modifiant le test**. Un désaccord sur un test va dans « Décisions à valider », sans toucher au fichier.

## Quatrième passage (19/12/2026, Claude Code)

Commits relus : `590239d` à `41ed69f`. `analyze` propre. Suite complète : 1048 réussis, seul l'échec connu `AyahPlayButton`. **Les 9 tests d'acceptation passent**, et le fichier n'a pas été modifié.

- Corrigés et vérifiés :
  - point 2 : thèmes des 3 dernières dates ;
  - point 5 : le fil alterne les thèmes, à partir d'un ordre de thèmes tiré au hasard ;
  - point 8 : l'état « gardé » est relu à l'ouverture d'une carte.

  Avec les passages précédents, les points 1 à 5 et 8 sont faits.
- Pas faits :
  - points 7, 9, 10, 11, 12 et 13 en partie ;
  - point 14 : tests du fil, des invocations, de Mes rappels et du tafsir, petits écrans ;
  - R7, R9 et R8.

  La passation de l'agent le reconnaît (« En cours : R7, R9, R8 et les points de revue 5 à 14 restants »), même s'il a annoncé avoir fini.
- Recette sur simulateur : reportée. L'interface n'a pas changé depuis la première revue (thèmes affichés sous leur identifiant, référence sans nom de sourate, invocations incomplètes) ; la recette ne ferait que constater ces points connus.

## Cinquième passage : reprise par Claude Code (19/12/2026)

À la demande de Saliou, Claude Code a fini les corrections et la phase 4 lui-même. Commits `bde5955`, `22a990a`, `61398ab`, `c56db21`.

| Point | État | Preuve |
| --- | --- | --- |
| 1 Vues et favoris | Corrigé (Codex, `8b0fab7`, `bde8bbc`) | Acceptation « kept invocation… reopened database » ; écran « keeping it stores an invocation » |
| 2 Rappel du jour | Corrigé (Codex, `590239d`) | Acceptation « 30 days… » |
| 3 Test rouge | Corrigé (Codex) | Suite complète |
| 4 Mises en garde dans le fil | Corrigé (Codex, `67666f2`) | Acceptation « keeps warnings » |
| 5 Alternance des thèmes | Corrigé (Codex, `590239d`) | Acceptation « unseen cards alternate themes » |
| 6 Texte jamais coupé | Corrigé : `61398ab` | « small screens… feed with the longest passage » (fr, en, ar) |
| 7 Textes en dur, thèmes | Corrigé : `61398ab` | « theme label, surah name » ; textes dans les ARB |
| 8 Cœur à l'ouverture | Corrigé (Codex, `41ed69f`) puis repris dans `ReminderKeepAction` | « the heart starts from the saved state » |
| 9 Nom de la sourate | Corrigé : `61398ab` | « …surah name and the next card announced » |
| 10 Écoute | Corrigé : `22a990a`, `61398ab` | « a recitation that cannot be had says so; leaving the feed stops the sound » ; simulateur |
| 11 Tafsir | Corrigé : `61398ab` | « tafsir of a surah not downloaded offers the download first », « …with their duration » ; simulateur |
| 12 Invocations | Corrigé : `61398ab` | « card: who, counter, other references, full verse » ; « list: filters by theme » |
| 13 Mes rappels | Corrigé : `61398ab` | « lists the kept cards with their count, removes one », « opens the feed on it » |
| 14 Tests manquants | Corrigé : `61398ab`, `c56db21` | `test/presentation/reminders/reminder_screens_test.dart` (33 tests) |

En plus, trouvés pendant la recette sur simulateur et corrigés dans `c56db21` :
- l'accueil plantait au lancement (langue lue dans le `create` du fournisseur) ;
- la carte « Verset du jour » clignotait avant le rappel ;
- la barre d'état était sombre sur le vert ;
- les couleurs cyan du thème s'affichaient sur les écrans clairs ;
- « 32:16-17 » était inversé en arabe.

**Verdict : validé.**
