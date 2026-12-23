# Séparer la récitation arabe de la traduction wolof

Dossier de travail pour un agent qui ne connaît pas le projet. Tout est ici : ce document, un script de départ testé, le texte des versets, une référence validée à l'oreille. Écrit le 23/12/2026.

## 1. Le but

**Coran Wolof** est une app gratuite de lecture du Coran, avec un audio en wolof. Chaque fichier audio contient un verset : l'imam le **récite en arabe**, puis donne sa **traduction en wolof**.

On veut un jeu où l'on entend la traduction en wolof et où l'on retrouve le verset. Quelqu'un qui ne lit pas le français pourra ainsi prouver qu'il connaît le sens des versets. Si l'on entend aussi la récitation, la réponse est donnée. Il faut donc savoir, **pour chaque verset, à quel instant le wolof commence et finit**.

**À livrer** : un seul fichier d'instants, `debuts-wolof.json`. Les fichiers audio ne sont ni modifiés ni republiés ; l'app jouera seulement le bon passage.

## 2. Ce que l'on sait

| | |
| --- | --- |
| Audio | 114 archives, `https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/imamsarr/<sourate sur 3 chiffres>.zip`, 1,65 Go en tout, environ 50 h (estimé) |
| Fichiers | `SSS-VVV.mp3`, mono, 44,1 kHz, 75 kb/s environ. `SSS-000.mp3` est l'ouverture de la sourate : à ignorer. Ignorer aussi `__MACOSX` |
| Texte des versets | `versets.tsv` : sourate, verset, texte arabe (6 236 lignes) |
| Durée d'un verset | 9 s en moyenne dans An-Nas, 24 s dans An-Naba, 71 s dans Al-Baqara (jusqu'à 6 min 44) |

**Premier essai, Al-Fatiha** : coupés à la fin de la première pause, les 7 versets ne laissent entendre que le wolof (écouté par Saliou). C'est `reference.json`.

**Pourquoi cela ne suffira pas partout** : dans un long verset, l'imam reprend son souffle en récitant, donc la première pause tombe au milieu de l'arabe. Il peut aussi réciter et traduire par morceaux : il y a alors **plusieurs passages en wolof** dans le même fichier.

**Trois sourates à éclaircir** : les fichiers ne correspondent pas aux versets.
- Sourate 35 : pas de fichier pour les versets 43, 44 et 45.
- Sourate 28 : un fichier 89, alors qu'elle a 88 versets.
- Sourate 83 : un fichier 37, alors qu'elle a 36 versets.

Il peut manquer des fichiers, ou la numérotation peut être décalée à partir d'un verset. Dans ce cas l'app joue déjà le mauvais audio : **le signaler tout de suite à Saliou**, avec le premier verset décalé.

## 3. Le script de départ

Python 3 et `ffmpeg`, rien d'autre. Testé sur Al-Fatiha seulement.

```bash
python3 couper.py fetch 1
```

```bash
python3 couper.py analyse 1
```

```bash
python3 couper.py check
```

```bash
python3 couper.py extract 1 --verses 1-7
```

- `fetch` télécharge une sourate une seule fois, dans `audio/`.
- `analyse` écrit dans `work/` les pauses de chaque verset, une première proposition (`guess`) et les raisons de douter (`doubt`).
- `check` compare avec la référence. **Il doit toujours dire « 7 of 7 »**, quelle que soit la méthode ajoutée.
- `extract` fabrique dans `extraits/` un fichier à écouter : le wolof seul, un bip entre les versets, 20 versets au plus.

## 4. Méthode conseillée

1. **Pauses seules** sur Al-Fatiha et le Juz Amma (sourates 1 et 78 à 114 : 571 versets, 100 Mo). Voir combien sont en doute.
2. **Reconnaître la récitation** quand la pause ne suffit pas. Découper le fichier aux pauses, transcrire chaque morceau avec un modèle entraîné sur la récitation du Coran, comparer au texte de `versets.tsv`. Les morceaux qui ressemblent au verset sont de l'arabe, les autres du wolof. Modèle possible, à essayer : [`tarteel-ai/whisper-base-ar-quran`](https://huggingface.co/tarteel-ai/whisper-base-ar-quran), licence Apache 2.0 d'après sa fiche. Il transcrira quand même quelque chose sur du wolof : c'est la ressemblance avec le verset qui décide, pas la présence d'un texte.
3. **Croiser les deux.** Garder la coupe si la reconnaissance et une pause tombent d'accord. Sinon, mettre le verset en doute.
4. **Avancer par lots** : Juz Amma, puis les sourates 50 à 77, puis 19 à 49, puis 2 à 18.

Des mots arabes restent dans le wolof (Allah, noms de prophètes) : c'est normal. Seule la récitation du verset doit disparaître.

## 5. Vérifier

Un agent n'entend pas : **c'est Saliou qui juge**, avec des extraits courts.

- Pour chaque lot : 100 versets tirés au hasard, plus tous les cas douteux que l'on voudrait garder, en fichiers de 2 à 3 minutes, avec la liste des versets dans l'ordre.
- Sur 100 versets tirés au hasard, **aucun** ne doit laisser entendre la récitation, ni couper le début du wolof. À zéro erreur sur 100, le lot a très probablement moins de 3 % d'erreurs. Une seule erreur : corriger la méthode, puis tirer un nouvel échantillon.
- **Dans le doute, pas de coupe.** Un verset sans coupe ne sera pas demandé, ce n'est pas grave. Une récitation laissée donne la réponse, une coupe trop tardive rend la question incompréhensible.
- Ajouter à `reference.json` chaque verset écouté et validé.

## 6. Le fichier à livrer

`debuts-wolof.json`, à côté de ce document :

```json
{
  "schema": 1,
  "recitateur": "imamsarr",
  "unite": "ms",
  "sourates": {
    "1": {
      "versets": {
        "1": {"octets": 205848, "wolof": [[8400, 19270]]},
        "2": {"octets": 120441, "wolof": [[4500, 11210]]},
        "3": {"octets": 150734, "wolof": null, "raison": "pas de pause nette"}
      }
    }
  }
}
```

- `wolof` : un ou plusieurs passages `[début, fin]`, ou `null` avec une `raison`.
- `octets` : la taille du mp3 mesuré. Si l'audio est remplacé un jour, l'app saura que l'instant n'est plus valable.
- Le verset 3 ci-dessus illustre le format : sa vraie coupe est dans la référence.
- Un contrôle final : chaque verset de `versets.tsv` est présent, `0 <= début < fin <= durée`, passages dans l'ordre et sans chevauchement.

Joindre `RESULTAT.md`, une page : versets coupés et versets sans coupe par lot, méthode retenue, erreurs trouvées à l'écoute, réponse sur les sourates 28, 35 et 83.

## 7. Règles

- **Ne toucher qu'à ce dossier.** Pas de code de l'app, pas de base, pas d'autre document : un autre travail est en cours dans le même dépôt.
- **Ne rien pousser, ne rien publier.** Un commit seulement si Saliou le demande, avec `git add` sur les fichiers de ce dossier, jamais `git add -A`.
- `audio/`, `work/`, `extraits/` et `modeles/` sont ignorés par git : les y laisser.
- **L'audio reste sur l'ordinateur.** Aucun envoi à un service en ligne (transcription, stockage) sans l'accord de Saliou.
- Télécharger chaque archive **une seule fois**. Onze sourates (2, 9 à 17 et 83) passent par Git LFS, dont le débit mensuel est limité : l'épuiser bloquerait les utilisateurs de l'app. Si Saliou a les fichiers d'origine, partir de ceux-là.
- Demander avant d'installer un modèle ou une bibliothèque, en donnant la taille.
- Code et commentaires en anglais, échanges avec Saliou en français.

## 8. Message à donner à l'autre agent

> Lis `docs/quiz/decoupe-wolof/BRIEF.md` en entier avant de commencer. Ta mission est décrite dedans : trouver, pour chaque verset, où commence la traduction en wolof. Ne travaille que dans ce dossier. Commence par lancer le script sur Al-Fatiha, puis fais le Juz Amma, et arrête-toi pour me donner des extraits à écouter avant d'aller plus loin.
