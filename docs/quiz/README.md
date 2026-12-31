# Quiz Coran Wolof : contenu

Ce dossier contient tout le contenu du quiz (questions, extraits, rappels, invocations, textes, données audio) et l'outil qui le publie. **Rien de ce contenu n'est livré avec l'app** : elle le télécharge au premier lancement du quiz, puis le met à jour seule. On peut donc corriger une question ou changer une règle sans publier de nouvelle version sur les stores.

Design et décisions :

- Maquettes : https://claude.ai/artifact/DduSX5mvKEzbJJMdJegg9F (page « Version fun », lignes 1 à 14)
- Copies locales pour le code : `maquettes/` (84 écrans en HTML et PNG, `maquettes/INDEX.md`), `plan/` (plan d'implémentation et dossier de validation en Markdown)
- Brief de démarrage pour Claude Code : `BRIEF-CLAUDE-CODE.md` ; suivi de l'implémentation : `JOURNAL-IMPLEMENTATION.md`
- Dossier de validation et implémentation détaillée : https://claude.ai/artifact/8HWQAgLaCfZsb2nKEBYwKK
- Suivi du contenu : https://claude.ai/artifact/WA4rrRi36HBYDogeJECCgb

## Modifier le contenu

1. Corriger ou ajouter dans les fichiers source (voir la carte ci-dessous).
2. Construire :

   ```bash
   python3 docs/quiz/tools/build_content.py
   ```

   Le script vérifie tout et **refuse de construire** s'il trouve une erreur : identifiant en double, question sans exactement 3 choix dont 1 seul juste, référence de verset inexistante. Il signale aussi les incohérences entre manches et questions.
3. Mettre en ligne : copier les nouveaux packs de `dist/packs/` et `dist/manifest.json` dans le repo public https://github.com/saliouseck2009/wolof_quran_content (URL de base de l'app : `https://raw.githubusercontent.com/saliouseck2009/wolof_quran_content/main/`). Les packs d'abord (ou dans le même commit), le manifeste jamais avant ; ne jamais supprimer les anciens packs. Les téléphones récupèrent les changements au lancement suivant (au plus une vérification par jour).

### Retirer une question tout de suite

Ajouter son identifiant dans `config/retraits.json`, reconstruire, publier. L'app la retire des tirages et de la révision ; les étoiles, savoirs et médailles déjà gagnés restent acquis.

### Changer une règle

`config/regles.json` contient les règles lues par l'app : vagues actives et jeux activés, paliers de révision (1, 3, 7, 21 jours), seuil de l'épreuve (80 %), étoiles, badges, heures du rappel, réglages audio. Exemple : passer `devine.active` à `true` fait apparaître Devine la sourate sans nouvelle version de l'app.

### Identifiants

- Un identifiant n'est **jamais réutilisé**. La progression des joueurs ne pointe que vers des identifiants.
- Corriger une faute ou une formulation : garder l'identifiant.
- Changer le sens d'une question : nouvel identifiant, et l'ancien va dans `retraits.json`.
- Identifiants calculés par le script : manches `m-{personnage}-{n}`, extraits de Devine `dv-{sourate}-{niveau}`.

### Faire relire le contenu

```bash
python3 docs/quiz/tools/relecture.py
```

Crée des pages dans `build/relecture/`, à ouvrir sur un téléphone ou un ordinateur, même sans connexion : sens des noms de sourates, rappels, et brouillon des mots d'Al-Fatiha. La personne marque chaque ligne, puis envoie ses remarques en texte. Le contenu, lui, se corrige à la main dans les fichiers source.

### Traduire en anglais

- Les textes anglais sont à côté du français : `textes/traductions/`, `variantes/traductions/`, `verification/traductions/`, `rappels/traductions/`. Le script les fusionne dans les mêmes packs.
- Le script signale un texte sans traduction, ou dont le français a changé depuis. Après avoir corrigé la traduction : `python3 docs/quiz/tools/build_content.py --traductions-a-jour`, qui enregistre l'état du français (`sources_en.json`).
- `langues` dans `config/regles.json` ouvre une langue pour tout le quiz. **`en` seulement après une relecture humaine** (`textes/traductions/A-RELIRE-EN.md`). Une fois la langue ouverte, une traduction manquante ou périmée bloque la construction. Les rappels ont leur propre réglage (`jeux.rappels.langues`).

## Les packs publiés

| Pack | Source | Contenu |
| --- | --- | --- |
| `regles` | `config/regles.json` | Règles modifiables à distance |
| `textes` | `textes/textes-quiz.json` | Textes de l'interface (messages, accueil, bilans, notifications, partage…) |
| `recits` | `variantes/questions-personnages_v6.json`, `verification/manches_v2.json`, `config/recits.json` | Liste des 18 récits (ordre, nom arabe, manches, sourates), 280 questions (140 faits × 2 formulations, 5 formulations de révision retirées), 33 manches et la traduction française des versets affichés (`textes_fr`) |
| `sourates` | `verification/questions-theme1-sourates_v2.json`, `verification/questions-sourates-sens-numeros_v2.json` | 432 questions de savoirs |
| `epreuve` | `juz-amma/`, `juz-01-29/`, `sourates-longues/` (114 fichiers `epreuve_s{N}.json`), `textes/hamidullah-fr-app.json` | 11 284 questions en références, avec la traduction française des versets cités (`textes_fr`) ; l'arabe vient du package `quran` de l'app |
| `devine` | `devine/devine-extraits.json` | 335 extraits (facile, moyen, difficile) |
| `memorisation` | `devine/index-versets.json` | Index des 6 236 versets (juz, hizb, quart, page, versets semblables) |
| `rappels` | `rappels/rappels_v2.json` | 490 cartes de rappels, avec leur texte arabe et français |
| `invocations` | `rappels/duaas_v2.json` | 55 invocations du Coran, avec leur texte arabe et français |
| `audio` | `audio/lots.json`, `audio/husary-tailles.json` | Lots à télécharger, taille de chaque MP3 |

Le tout fait environ 0,87 Mo compressé (dont 0,45 Mo pour l'épreuve, à cause de sa traduction française) ; la première version publique (récits, sourates, règles, textes) en demande environ 0,14 Mo. Le nom d'un pack contient son empreinte (`recits-<hash>.json.gz`) : un pack inchangé n'est pas retéléchargé. `manifest.json` donne la version du contenu, la version minimale de l'app, la liste des packs (fichier, SHA-256, taille) et les retraits.

L'arabe des versets du quiz n'est pas publié : l'app le lit dans le package `quran` à partir de la référence (`sourate:verset`). Seules les cartes des packs `rappels` et `invocations` contiennent leur texte arabe, repris de Quran.ai (voir [`provenance-textes-sacres.md`](../provenance-textes-sacres.md)). Le français, le même que dans la lecture du Coran, est publié dans `textes_fr` des packs `recits` et `epreuve`, et dans les cartes elles-mêmes. Le `sha256_json` du manifeste est l'empreinte du JSON décompressé, pas du fichier `.gz`.

## Carte du dossier

| Dossier | Contenu |
| --- | --- |
| `config/` | `regles.json`, `retraits.json`, `recits.json` (ordre et nom arabe des récits) |
| `tools/` | `build_content.py` |
| `*/traductions/` | Textes anglais ; `GLOSSAIRE-EN.md`, `A-RELIRE-EN.md` et `sources_en.json` dans `textes/traductions/` |
| `dist/` | Sortie du script, à mettre en ligne (ne pas modifier à la main) |
| `variantes/` | Questions des récits, fichier de référence `questions-personnages_v6.json` (v5 + revue finale du 14/12 : 63 questions corrigées, champ `revue_finale` avec l’état avant ; v5 = v4 + 79 formulations de révision clarifiées le 01/12) |
| `verification/` | Manches, questions de sourates ; `questions-personnages_v2/v3.json` = anciennes versions, ne plus les utiliser |
| `juz-amma/`, `juz-01-29/`, `sourates-longues/` | Épreuve de sourate (37 + 41 + 36 fichiers) |
| `corrections-epreuve/` | Historique des corrections de l'épreuve |
| `devine/` | Extraits de Devine, index des versets |
| `rappels/` | Rappels et invocations ; `rappels.json` et `duaas.json` = anciennes versions |
| `textes/` | Textes de l'interface ; `hamidullah-fr-app.json` = traduction Hamidullah de la lecture du Coran dans l'app (package `quran`, 6 236 versets), copiée par `tools/traduction_app.py` et affichée aussi par le quiz et les rappels depuis le 31/12/2026 |
| `audio/` | Récitateurs, lots, tailles, rapport sur les sources audio |

Les fichiers `PROMPT-*.md` sont les consignes données à l'agent (connecté à Quran.ai) pour produire chaque fichier ; les `rapport-*.md` décrivent ce qui a été produit et vérifié.

## Règles de contenu

- Une question claire, compréhensible seule, en français simple ; une seule réponse défendable ; une idée par réponse.
- Explications fidèles au verset, complétées par « Selon le tafsir d'Ibn Kathir, … » quand le verset seul ne suffit pas.
- Mauvaises réponses de l'épreuve : toujours de vrais versets, jamais de texte inventé.
- Traduction de référence : Muhammad Hamidullah.
- Relecture humaine faite par Saliou le 1er décembre 2026 sur tout ce qui la demandait : les 280 questions des récits (une retirée : `nuh-N09-v2`, une corrigée : `adam-AD02-v2`), les 33 accroches, les 71 invocations et les 4 explications de rappels (`verifie=true` et champ `relecture` dans les fichiers). Fichier de relecture : https://claude.ai/artifact/VHabDVogr9Tw8QVadmn2N4. Le reste (épreuve, numéros, noms et sens des sourates, faits chiffrés) est contrôlé automatiquement et garde `verifie=false`.
- Revue finale des récits le 14 décembre 2026 (Quran.ai : Hamidullah, Ibn Kathir, Al-Jalalayn, At-Tabari), appliquée dans `questions-personnages_v6.json` : citations remaniées passées au discours indirect, références élargies au passage qui établit le fait, accords grammaticaux des réponses, explications tirées du tafsir attribuées à Ibn Kathir, coups de pouce qui donnaient la réponse remplacés (celui de `luqman-L09-v2` est retiré : `verset_indice` à null = pas de « Voir le verset »). Retirées : `adam-AD04-v2`, `musa-MS13-v2`, `luqman-L03-v2`, `luqman-L10-v2` (en plus de `nuh-N09-v2`) ; pour ces faits, la révision reprend la question de la manche, réponses mélangées. Annotations ligne par ligne : `verification/recits-revue-finale-2026-12-14.csv`. Textes nouveaux à relire : onglet « Revue finale (14/12) » du fichier de relecture.
- Règle d’affichage : en révision, ne jamais montrer le nom du prophète ni le titre de la manche avant la réponse (31 questions ont pour réponse le personnage du récit).

## Audio

La récitation ne passe pas par ce dossier : l'app télécharge chaque verset directement (récitation seule, jamais le tafsir).

- Mahmoud Khalil Al-Husary, 64 kbps, chez Quran Foundation : `https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/SSSAAA.mp3`. Aucun autre site en secours.
- Un fichier n'entre dans le cache que s'il a la taille annoncée par le site. `audio/husary-tailles.json` ne sert qu'à afficher les Mo.
- Les règles de Quran Foundation valent ici aussi (`PROPOSITION-QURAN-FOUNDATION.md`) : un verset écouté est effacé au bout de sept jours, sauf un juz téléchargé exprès ou « Garder ». `QuizRecitations` les applique.
- Les MP3 ne sont ni hébergés ni redistribués par Coran Wolof. `audio/rapport-audio.md` et les `PROMPT-*` racontent l'ancien choix (Basfar, EveryAyah), abandonné le 28/12.

## Reste à faire

- Relecture des textes de l'interface (style).
- Écoute de contrôle de l'audio (1:1, 2:1, 9:1, 18:10, quelques débuts de sourate).
