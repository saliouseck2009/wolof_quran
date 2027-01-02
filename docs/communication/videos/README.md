# Les vidéos des tutoriels

La liste des vidéos et leur état : [VIDEOS.md](../VIDEOS.md).

Un dossier par vidéo : `scenario.txt` (l'histoire, écrite à la main), `montage.json` (fait à partir du scénario), `prise.mp4` (l'écran filmé au ralenti), `prise.json` (le téléphone, et la place et l'instant de chaque geste), parfois une récitation ou une vidéo faite par l'app, et la vidéo finie, 1080 × 1920, 60 images par seconde. Le dossier `1.4.1` garde l'ancienne vidéo, celle de la version des stores au 29/12/2026.

**Le style, validé par Saliou le 24/12/2026, pour toutes les vidéos** : un vrai téléphone, **toujours entier à l'écran**, jamais une fenêtre découpée. Le bouton à toucher se détache et grandit, le doigt arrive, appuie, l'app répond.

**Deux téléphones, en alternance** : un iPhone avec Dynamic Island et un Android. Chaque vidéo est filmée sur le vrai système ; le cadre suit tout seul.

## Fabriquer une vidéo

```bash
docs/communication/tools/app_de_tournage.sh <commit ou ici> <dossier vide> iphone
```

Construit une copie de l'app plus lente, muette, avec une petite télécommande (`scene/film_driver.dart.txt`) : `iphone` ou `android`. Elle sert seulement à filmer. Le commit est celui que les gens ont le jour de la publication ; `ici` prend le dossier tel qu'il est, avec ce qui n'est pas encore enregistré. Dans cette copie, tout est ouvert : récitateurs, jeux, contenu du quiz, habillage du Ramadan. Rien n'est changé chez les utilisateurs.

```bash
docs/communication/tools/telephones.sh android <dossier> <application>
```

Prépare un téléphone simulé à part (`iphone` ou `android`), en français, avec l'app. `telephones.sh fin <dossier>` les arrête et les supprime.

```bash
python3 docs/communication/tools/filmer.py emulator-5590 ecran
```

Donne les noms et la place de ce qui est à l'écran : ce sont les `cible` de `montage.json`. Le premier mot est le téléphone : l'identifiant du simulateur iPhone (`xcrun simctl list`), ou `emulator-5590`. Pour Android, une fois l'app ouverte : `adb -s emulator-5590 forward tcp:8786 tcp:8787`. Pour répéter : `ouvrir /surahs`, `toucher "Lire la Sourate"`, `glisser`, `ecrire`, `retour`, `photo image.png`.

```bash
python3 docs/communication/tools/filmer.py <iPhone> prise docs/communication/videos/tutoriel-03-recherche
```

Prépare l'app (`depart`), rejoue les gestes et filme. **Une seule prise à la fois par téléphone.** Il annonce combien de gestes il a retrouvés dans l'image : un écran qui bouge tout seul, comme une lecture audio, en fait manquer, et ce n'est pas une erreur. Les images, elles, se vérifient toujours.

```bash
node docs/communication/tools/tutoriel.mjs docs/communication/videos/tutoriel-03-recherche
```

Monte la vidéo, en une minute environ. Avec `--image 2.5,6,14`, dessine seulement ces instants dans `essais/`, en quelques secondes : à faire avant chaque montage complet.

## `scenario.txt`

On écrit l'histoire, l'outil calcule les secondes.

```text
depart: relancer ; ouvrir /surahs ; attendre 2
> Et si vous compreniez|[ce que vous écoutez] ?
1 Choisissez|[votre sourate]
  toucher "Al-Fatiha" loupe=1.2 puis=1.6
fin: Par quelle sourate|[commencez-vous] ?
```

`>` : une phrase. `1`, `2` : une étape. `|` : à la ligne. Entre crochets : en doré. Dessous, avec deux espaces : les gestes (`toucher`, `montrer`, `attendre`, `glisser`, `avion oui`). Puis :

```bash
python3 -B docs/communication/tools/scenario.py docs/communication/videos/tutoriel-03-recherche/scenario.txt
```

Après le montage, `python3 -B docs/communication/tools/textes.py` refait la page [ta voix sur les vidéos](../contenus/voix-des-videos.md).

## `montage.json`

Les secondes sont celles de la vidéo finie, les positions sont en pixels de l'écran filmé (1206 × 2622 sur iPhone, 1080 × 2280 sur Android). Ce qui est écrit ici l'emporte sur `prise.json`.

- `depart` : ce qu'on fait avant de filmer, avec les mots ci-dessus, plus `relancer`, `attendre 2`, `si Fermer` (toucher seulement si c'est là), `reseau` (le rétablir sur Android), `wifi non` (données mobiles seulement), `voix oui` ou `non` (les récitateurs), `jeux tous` ou `publics`, `jour 2027-02-08` (la date du téléphone Android), `jouer 3` ou `rater 3` (répondre à des questions du quiz). Dans le quiz, `bonne` et `fausse` désignent une réponse.
- `gestes` : `a` (l'instant de l'appui), `cible` (le nom à l'écran, ou `["nom", 2]` pour le deuxième), `loupe` (agrandissement), `puis` (temps laissé à l'app). Au besoin : `x`, `y` (le doigt), `touche` (le point touché, s'il est ailleurs), `zone` (ce qui se détache : gauche, haut, droite, bas), `marge`, `rayon`, `vers` (où va le bouton agrandi), `appui` (secondes d'un appui long), `glisse`, `frappe` et `rythme` (texte tapé), `ouvre` (une page, sans doigt), `avion` (couper le réseau), `vitesse` (1 : temps réel).
- `montre` : `de`, `a`, `cible` ou `zone`, `loupe`, `vers`. Un passage à lire se détache, sans doigt.
- `textes` : `de`, `a`, `texte`, et `etape` pour un numéro. Entre crochets : en doré.
- `sons` : `fichier`, `a`. Une récitation, toujours entière. `resultat` : une vidéo faite par l'app, jouée en plein écran dans le téléphone, avec son audio. `fin` : la phrase de fin.

Changer un texte, un rythme ou un cadrage ne demande pas de refilmer.

## La vidéo de lancement

`lancement/film.json` donne la suite : Saliou, les cinq passages de l'app, le carton de fin. Les passages se montent comme les autres vidéos (un `montage.json` avec `duree` et sans `fin`), puis :

```bash
python3 -B docs/communication/tools/film.py docs/communication/videos/lancement/film.json
```

- **Une prise manque** : un carton garde sa place. Les fichiers attendus sont écrits dans `film.json` (`brut/1.mov`, `brut/voix-1.m4a`…).
- **Le quiz** se monte pareil, avec `film-quiz.json` : aucune prise de Saliou.
- **Ce que l'outil fait seul** : les couleurs HDR de l'iPhone (converties une fois dans `brut/pret/`), le bruit de fond, et le niveau des voix, ramené à celui des récitations.
- **Une prise arrive** : régler `debut` (où elle commence dans le fichier), `duree` et les instants des sous-titres. Pour un passage plus long, changer `duree` dans son `montage.json` et dans `film.json`.
- **Le deuxième début** : ajouter `b` à la fin de la commande.
- `lancement.mp4` est l'aperçu. La vidéo finie, relue, s'appelle `lancement/video-lancement.mp4` : c'est elle que prend la page des publications.
- Les passages ont été filmés le 31/12/2026 : les comparer avec l'app avant le lancement.

## Les dix matins

`matins/114.mp4` à `105.mp4` ne sont pas montées ici : ce sont des sourates entières, partagées en vidéo par l'app elle-même (bouton « Partager », fond « Vert profond »). Pour en refaire une, partager la sourate depuis l'app.

## Préparer les téléphones simulés

Des téléphones à part, **jamais ceux de Saliou**, arrêtés à la fin.

- **iPhone** : `xcrun simctl create tuto-iphone "iPhone 17 Pro"`, en français. Ne jamais construire l'app iPhone dans le dossier du projet : seulement dans la copie.
- **Android** : image `android-36/google_apis`, 1080 × 2280, densité 420, dossier `ANDROID_AVD_HOME` temporaire, `emulator -port 5590 -no-window -no-audio -no-snapshot -gpu host`, en français (`setprop persist.sys.locale fr-FR`, puis redémarrer).
- Statistiques refusées. La barre d'état affiche 20:30, batterie pleine.
- **Le quiz** : son contenu est mis dans la copie de l'app, rien n'est publié.
- **« Ma lecture »** : `scene/lectures.py` écrit un mois de lecture d'exemple. **« Après l'écoute »** : `scene/ecoute.sh` fait d'Al-Kawthar la dernière sourate écoutée. App fermée dans les deux cas.
- **Un téléphone neuf prépare d'abord le quiz** : toucher « Quiz » sur l'accueil, attendre, puis « Commencer ». Sans cela, `ouvrir /quiz-accueil` affiche « Quelque chose n'a pas marché ».
- **Relire les questions tirées au hasard** (manche rapide, Défi, Duel) : si le sujet est sensible sur les réseaux, refaire la prise.
- **La médaille (31) et la révision (24)** se préparent un jour à l'avance : `jour 2026-12-29`, apprendre Al-Kawthar en entier et rater une manche rapide, puis filmer « le lendemain ».
- **Remettre la date** à la fin : `adb -s emulator-5590 shell settings put global auto_time 1`.
- L'app se souvient des réglages d'une prise à l'autre (mode de lecture, sourate téléchargée, objectif créé) : les remettre dans `depart`, ou réinstaller l'app.

## Vérifier avant de montrer

- Le téléphone est entier, du début à la fin.
- Le doigt ne cache pas le nom du bouton, et le bouton agrandi ne passe sur aucun verset.
- Aucun verset ni basmala coupé, aucun verset interrompu.
- La bonne ligne a répondu : comparer le bouton touché et ce que l'app montre ensuite.
- Relire la vidéo finie du début à la fin, pas seulement les instants dessinés.
- Pas de « Quiz TEST », de date qui trahit un vieux tournage, ni d'information personnelle à l'écran.
- La référence du verset est visible quand on donne une réponse.
