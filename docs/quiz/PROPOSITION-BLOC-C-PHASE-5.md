# Proposition du bloc C · Phase 5

Statut : **à valider par Saliou avant tout code**. Rédigée le 21/12/2026 à partir de `BRIEF-PHASE-5.md` (Q1 à Q13 validées le 21/12), du code actuel et du contenu `20261219-79142780`. Aucune dépendance nouvelle. Trois points diffèrent du brief ; ils sont repris à la fin.

## 1. Clés de connaissance

Une clé identifie ce que le joueur sait. Elle relie une réponse à sa carte de révision.

| Jeu | Clé | Exemple |
| --- | --- | --- |
| Collection, numéro | `sourate:num-NNN:numero` | `num-067-v1` « Quel est le numéro de la sourate Al-Mulk ? » |
| Collection, nom | `sourate:num-NNN:nom` | `num-067-v2` « Quelle est la sourate numéro 67 ? » |
| Collection, sens | `sourate:sens-NNN` | `sens-067-v1` ou `v2`, le même savoir |
| Épreuve | `epreuve:<s>:<v>:<A\|B>` | inchangée |
| Mémorisation | `memo:<s>:<v>:<sourate\|suite>` | `memo:67:3:suite` : le verset 67:3 est affiché, on cherche 67:4 |

Aucune clé `sourate:` n'est encore enregistrée sur un téléphone : rien à migrer.

**Un savoir est acquis** dès qu'une bonne réponse existe pour sa clé dans `quiz_answers`, avec ou sans aide, en jeu ou en révision. Il n'y a pas de table pour cela, et une erreur plus tard ne retire rien (Q8).

**En révision**
- Numéro et nom : la même question, choix remélangés. Sens : l'autre variante que la dernière posée.
- Mémorisation : la question n'existe dans aucun pack, elle est fabriquée. Son identifiant contient donc ses trois propositions (`memo:67:3:suite:67.4,71.15,87.2`), ce qui permet de reposer exactement la même (écart 7).

## 2. Base version 9

Migration additive `QuizSchema.createVersion9()`, appelée par `create` et par `if (oldVersion < 9)`. Pas d'UPSERT : `INSERT OR IGNORE` puis `UPDATE` (le SQLite d'Android 10 et moins ne connaît pas l'UPSERT ; un test l'interdit depuis le 21/12).

| Table | Colonnes | Usage |
| --- | --- | --- |
| `quiz_surah_tests` | clé (`surah`, `start_ayah`, `end_ayah`) ; `attempts`, `last_score`, `best_score`, `question_count`, `first_passed_at`, `review_pending`, `updated_at` | Une ligne par partie jouée. `review_pending` vaut 1 après un échec, 0 quand les erreurs ont été revues (Q6) |
| `quiz_surah_medals` | `surah` (clé), `earned_at` | Médaille gagnée, pour toujours |
| `quiz_discovered_verses` | clé (`surah`, `ayah`) ; `first_seen_at` | « +14 versets découverts », étiquette « Nouveau » |
| `quiz_sessions` | nouvelle colonne `context_json`, vide pour les anciennes parties | Ce qui est figé au départ : parties de la sourate, score à atteindre, zone, niveau |

**Pourquoi repérer une partie par ses versets et non par son numéro ?** La taille des parties est réglable à distance (`regles.epreuve.taille_partie_versets`). Si elle changeait, « partie 2 » ne désignerait plus les mêmes versets.

**Pourquoi une table pour les médailles ?** Pour la même raison : sans elle, un nouveau découpage retirerait une médaille déjà gagnée.

**Remise à zéro du quiz** : elle vide les trois tables. Les rappels ne sont pas touchés.

## 3. Enregistrement d'une réponse

`recordAnswer` reste la seule écriture, en une transaction. Deux ajouts :

1. **À chaque réponse d'épreuve** (jeu, révision, Après l'écoute) : les trois versets affichés entrent dans `quiz_discovered_verses`. Leurs références sont figées dans la question. « Nouveau » se calcule avant l'écriture.
2. **À la dernière réponse d'une épreuve** : la ligne de la partie est mise à jour ; si toutes les parties figées au départ sont réussies, la médaille est créée. Fermer l'app juste après la dernière réponse ne fait donc rien perdre.

Une question retirée à distance pendant une épreuve sort de la partie, comme pour les récits. Le score à atteindre est recalculé sur les questions restantes.

## 4. Épreuve : découpage et tirage

Mesuré sur les 114 sourates : **160 épreuves** en tout, aucune à moins de 8 versets jouables pour les sourates de plus de 11 versets.

- **Découpage** : 60 versets par partie, dernière partie de moins de 12 versets jointe à la précédente (Q4). Ya-Sin : 1-60 et 61-83. An-Najm : 1-62, donc sans parties.
- **Nouveau passage** : d'abord les versets absents du passage précédent. 12 épreuves n'ont pas 16 versets jouables, donc pas deux tirages entièrement différents (dont la dernière partie d'Ar-Rahman et At-Talaq, 8 chacune). Les versets repris passent alors dans l'autre format, A ou B.
- Le passage précédent se lit dans la dernière partie terminée de `quiz_sessions` : aucune donnée de plus.
- **Reprise** : référence `36:1-60`, une seule partie en cours à la fois, comme les manches.

## 5. Mémorisation

- **Suite sans ambiguïté**, mesuré sur les 6 122 versets qui ont une suite : 238 ont plusieurs suites possibles dans le Coran. Avec le verset précédent affiché, il en reste 53, qui sont écartés comme départ. Ces listes se calculent à l'ouverture du jeu, hors du fil d'affichage.
- **Une seule partie de mémorisation en cours** : si on en lance une autre, l'app propose « Reprendre » ou « Nouvelle partie ».
- **Réussite aux exercices** : la dernière réponse à chaque verset de la zone, lue dans `quiz_answers`. L'écart affiché (« +5 ») compare avec la mesure prise au départ et figée dans la partie.
- **Zone déjà travaillée** : au moins un de ses versets a reçu une réponse.

## 6. Médailles

`LoadMedalsUseCase` garde les récits. `LoadSurahMedalsUseCase` lit les médailles de sourate. Les écrans et l'image de partage reçoivent un modèle commun (titre, pièce, date, chiffres, message) au lieu de `RecitMedal`. « Nouvelle médaille » utilise le réglage existant `medalsSeen`, avec l'identifiant `sourate-67`.

Les tests actuels des médailles de récit restent verts sans changer leurs attentes.

## 7. Fichiers touchés hors `quiz/`

`DatabaseHelper` (version 9), `service_locator.dart`, `AppRoutes`. Rien d'autre.

## 8. Tests écrits avant le code

- Les cas « Savoirs », « Taille », « Tirage », « Médaille » et « Base » de la section 8 du brief, sur le vrai contenu.
- Création neuve en v9 ; passage de v8 à v9 avec une partie en cours, des favoris et des records.
- Changement de découpage à distance : la médaille gagnée reste.
- App fermée après la dernière réponse : la médaille est là au retour.
- Après un échec, quitter puis revenir : l'épreuve demande toujours de revoir les erreurs.

## 9. Relecture du pack `sourates` (Q2) : première partie faite

Contrôle par script contre le package `quran` : **les 114 numéros sont justes**, et les 114 noms désignent la bonne sourate (45 diffèrent seulement par l'orthographe, par exemple « At-Tawba » et « At Tawbah »). Il reste à Saliou les 63 sens de noms.

## 10. Risques

- Trois écrans d'épreuve affichent des versets arabes très longs dans les réponses : à tester à 320 de large et police ×2 dès C2, pas à la recette.
- Une série de 40 questions peut envoyer beaucoup d'erreurs en révision. La révision en montre 20 au plus par jour ; à surveiller à l'usage.

## Validation demandée

Ce qui diffère du brief ou n'y était pas :

1. **Trois tables et une colonne** au lieu de deux tables (Q13) : `quiz_surah_medals` et `context_json` en plus, pour qu'un réglage à distance ne retire jamais une médaille.
2. **« Revoir mes erreurs » est retenu en base** : quitter l'écran ne permet pas de sauter cette étape.
3. **Une seule partie de mémorisation en cours** à la fois.

Et, comme prévu : les clés de la section 1 et la migration version 9.
