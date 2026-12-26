# Proposition : les mots du Coran (I5)

Écrite le 24/12/2026, après une recherche de sources (web, corpus, code de l'app) dont chaque constat a été revérifié. **Rien n'est codé. Rien ne doit retarder la sortie d'avant le Ramadan** : ce jeu vient après.

## En bref

- **Aucune source française ne peut être copiée, raccourcie et corrigée librement aujourd'hui.** Il faut écrire nos propres sens, courts, et les faire relire.
- Ce qui manque n'est donc pas une source, c'est **une personne qui connaît l'arabe du Coran et écrit bien le français**.
- Il faut d'abord choisir **quels mots** : ceux de la prière, ou les plus fréquents. Ce sont deux listes différentes.
- **Conseil** : les mots de la prière, en commençant par Al-Fatiha seule (environ 23 mots), comme essai avant d'écrire la moindre ligne de code.

## 1. Quels mots ?

| | A. Les mots de ma prière (conseillé) | B. Les mots les plus fréquents |
| --- | --- | --- |
| Contenu | Tous les mots d'Al-Fatiha et des sourates 105 à 114 | Les 100 mots les plus fréquents, plus un petit tableau des particules collées aux mots |
| Taille | Environ 130 mots, dont une centaine rares ailleurs | Environ 100 mots |
| Ce qu'on gagne | Chaque mot récité dans ces onze sourates a un sens | Ces mots, sous toutes leurs formes, font un peu plus de la moitié des mots du Coran |
| Limite | Aide peu pour lire le reste du Coran | N'explique que 13 des 29 mots d'Al-Fatiha |
| Lien avec l'app | Suite directe de « Comprendre ma prière » | Nouveau sujet |

L'un n'empêche pas l'autre : B peut suivre A.

### Les chiffres, et ce qu'il ne faut pas promettre

Comptés sur le texte de l'app (77 429 mots) :

| Unité | 100 premiers | 300 premiers | 1 000 premiers |
| --- | --- | --- | --- |
| Formes écrites, sans les voyelles | 38 % | 52 % | 66 % |
| Mots du dictionnaire (toutes leurs formes réunies) | environ 53 % | environ 69 % | |

- Une forme sans voyelles ne peut pas être apprise seule : « من » veut dire « de » 2 366 fois et « qui » 393 fois. **L'unité est le mot du dictionnaire**, écrit avec ses voyelles.
- Ne jamais écrire « tu comprends la moitié du Coran ». La phrase juste : « ces mots, sous toutes leurs formes, font environ la moitié des mots du Coran ».
- Le pourcentage se recalcule sur la liste finale avant d'être affiché.

## 2. D'où viendrait le sens

| Source | Ce qu'elle contient | Droits | Usage conseillé |
| --- | --- | --- | --- |
| [MAQAM](https://github.com/CAMeL-Lab/MAQAM-Quranic-Corpus) (New York University Abu Dhabi, 2026) | Mot du dictionnaire, racine et sens court **en anglais** pour chaque mot | CC BY 4.0 : modification et traduction permises, en citant la source | **La base** : la liste des mots, et un point de départ pour écrire le français (et l'anglais) |
| [Traduction mot à mot du Dr Nonnenmacher](https://github.com/DrUsamaN/CoranMot) | Le seul mot à mot français complet trouvé | Projets islamiques, source citée, **sans modification**. Il a accepté l'usage hors ligne et en exercices pour une autre app | Lui écrire. Sans réponse, ne pas y toucher |
| Dictionnaires de Kazimirski (1860) et de Belot (1893) | Arabe vers français | Domaine public | Vérifier un sens à la main |
| Penrice (1873) | Vocabulaire du Coran, en anglais | Domaine public | Vérifier un sens à la main |
| Fahimtu, QuranicWords | Sens français par mot | GPL, et origine des textes douteuse | **Ne pas utiliser** |
| Quranic Arabic Corpus et ses dérivés | Mots et racines | Ses propres pages se contredisent | **Ne pas livrer dans l'app** |
| Quran.com (API) | Mot à mot | Interdit de l'embarquer dans une app | **Ne pas utiliser** |

À relire sur la page d'origine avant toute publication : les licences ont été lues avec un outil qui résume les pages. Le fichier MAQAM lui-même n'a pas été ouvert.

## 3. Ce que la personne relit

Une ligne par mot : le mot arabe avec ses voyelles, un sens français de 1 à 4 mots, un deuxième sens seulement s'il est fréquent et vraiment différent, un verset d'exemple avec sa traduction, « ne pas confondre avec » si besoin. Elle répond : juste, à corriger, ou pas sûr. **Un mot « pas sûr » n'est pas publié.**

Aucune source ne donne une durée de relecture fiable. D'où l'essai sur Al-Fatiha : il donnera le temps réel et la part de sens corrigés. **La feuille est prête** (26/12) : `python3 docs/quiz/tools/relecture.py`, puis `build/relecture/mots-al-fatiha.html`.

À savoir : **495 rappels et 63 sens de noms attendent déjà une relecture.** Il faut décider ce qui passe d'abord.

## 4. Le jeu, si l'essai est concluant

- Même principe que les numéros des sourates : apprendre quelques mots, s'exercer, confirmer un autre jour. Les règles, les séries et l'enregistrement existent déjà.
- **La base de données ne change pas** (clé `mot:…`, déjà prévue dans le plan).
- Un nouveau pack de contenu, un jeu fermé par défaut et ouvert à distance.
- Taille : comparable aux numéros des sourates (une cinquantaine de fichiers).
- Limite : l'app n'a ni son ni écriture phonétique pour un mot seul. Quelqu'un qui ne lit pas l'arabe ne verrait que des lettres.

## 5. À ne pas oublier en codant

- **Augmenter `_format`** dans `ProgressBackupRepositoryImpl` quand la sauvegarde contient des mots : sinon une app plus ancienne restaure un jeu qu'elle ne connaît pas, et son accueil du quiz peut ne plus s'ouvrir. Avec un format plus récent, elle refuse le fichier et demande de se mettre à jour. Ce contrôle existe déjà : **rien à ajouter avant la sortie**.
- Mettre le pack en ligne **avant** la version de l'app qui le demande.
- `build_content.py` : ajouter le pack dans `packs`, dans `VAGUE` et dans la liste qui signale l'anglais manquant.

## 6. À décider par Saliou

1. Quels mots d'abord : ceux de la prière (conseillé) ou les plus fréquents ?
2. Qui peut relire, en connaissant l'arabe du Coran et le français ? Avant ou après les 495 rappels ?
3. Le sens doit-il aussi exister **en wolof** ? C'est ce qui distingue cette app, et des apps gratuites apprennent déjà ces mots en français. Non étudié ici.
4. Tes utilisateurs lisent-ils l'arabe ? À demander aux 10 à 20 personnes de l'essai (I2).

Une fois la question 1 tranchée, Claude peut préparer la fiche de relecture d'Al-Fatiha.

## 7. Une question qui dépasse ce jeu

La traduction Hamidullah, déjà utilisée par l'app, est publiée par QuranEnc avec des conditions : citer la source et la version, ne rien modifier. Le détenteur des droits n'est nommé sur aucune des pages lues. L'app la prend sur Quran.ai ; je n'ai pas vérifié si elle respecte ces conditions. À regarder à part, avant la sortie si possible.
