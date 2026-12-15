# Prompt : audio de récitation pour le quiz Coran Wolof

Tu travailles sur le quiz de l'application « Coran Wolof » (Flutter). Les jeux Devine la sourate, Mémorisation et l'Épreuve de sourate jouent **uniquement la récitation du Coran, verset par verset** (jamais le tafsir). Récitateur par défaut : **Abdallah (Abdullah) Basfar**. L'utilisateur pourra en choisir un autre dans les réglages.

L'app ne doit pas grossir : rien n'est embarqué. Les audios sont téléchargés au premier lancement (pack de démarrage) ou à l'ouverture du jeu si ce n'est pas fait, puis gardés en cache. Ta mission : trouver la meilleure source, récupérer les fichiers de Basfar, les vérifier et préparer des packs.

## Fichiers à lire (dans `docs/quiz/`)
- `devine/devine-extraits.json` : 335 extraits (sourate + versets) de Devine la sourate.
- `devine/index-versets.json` : 6 236 versets avec juz, hizb, quart, page.

## Étape 1 : comparer les sources (pas de téléchargement massif)
Pour chaque source, teste 20 versets variés (dont 1:1, 2:282, 9:1, 2:1, 114:6) et note : disponibilité, débits proposés, format des noms de fichiers, présence ou non de la basmala au verset 1, versets manquants, conditions d'utilisation (copie le texte exact et l'URL de la licence).
1. EveryAyah : `https://everyayah.com/data/Abdullah_Basfar_{32|64|192}kbps/SSSAAA.mp3` (SSS = sourate, AAA = verset sur 3 chiffres).
2. Islamic Network / AlQuran.cloud : édition `ar.abdullahbasfar`, `https://cdn.islamic.network/quran/audio/{bitrate}/ar.abdullahbasfar/{N}.mp3` (N = numéro global du verset, 1 à 6236). Vérifie les débits existants via `https://api.alquran.cloud/v1/edition/format/audio`.
3. Quran.com API v4 (`/resources/recitations`) : Basfar est-il disponible verset par verset ?
4. Le serveur Quran.ai auquel tu es connecté : propose-t-il de l'audio ? Si oui, lequel.

Choisis la source principale (complète, stable, licence compatible avec une app gratuite) et une source de secours. Explique ton choix en 5 lignes au plus.

## Étape 2 : télécharger Basfar
- Télécharge les 6 236 versets en **64 kbps** depuis la source principale (et mesure seulement la taille du 32 kbps par requêtes HEAD, sans tout télécharger).
- Range-les **hors du dépôt git** : `~/coran-wolof-audio/basfar/64/SSSAAA.mp3`.
- Sois poli avec le serveur : 4 téléchargements en parallèle au plus, reprise sur erreur, 3 essais par fichier.
- Vérifie chaque fichier avec `ffprobe` : fichier lisible, durée > 0,5 s, durée cohérente avec la longueur du verset (signale les durées anormales : verset long très court ou l'inverse). Vérifie que 9:1 n'a pas de basmala et que 1:1 est bien la basmala.

## Étape 3 : manifeste et packs
- `~/coran-wolof-audio/basfar/manifest.json` : un objet par verset `{"ref":"2:255","fichier":"002255.mp3","octets":…,"duree_ms":…,"sha256":"…"}`.
- Packs zip dans `~/coran-wolof-audio/basfar/packs/` :
  - `pack-devine.zip` : tous les versets utilisés par les 335 extraits (sans doublon).
  - `juz-01.zip` … `juz-30.zip` : les versets de chaque juz (d'après index-versets.json).
  - chaque pack a son propre `manifest.json` (même format) à l'intérieur.
- `docs/quiz/audio/packs-basfar.json` : liste des packs `{"id":"juz-30","versets":…,"octets":…,"duree_totale_s":…,"sha256":…}`, plus les tailles estimées en 32 kbps.

## Étape 4 : autres récitateurs (vérification seulement)
Pour une liste de récitateurs à proposer dans les réglages, vérifie (par HEAD sur 20 versets et la liste de la source) qu'ils existent verset par verset en 64 kbps, sans rien télécharger : Mahmoud Khalil Al-Husary (murattal), Mohamed Siddiq Al-Minshawi (murattal), Mishary Rashid Alafasy, Abdul Basit Abdus-Samad (murattal), Saad Al-Ghamdi, Maher Al-Muaiqly, Abdur-Rahman As-Sudais, Saud Ash-Shuraim, Ali Al-Hudhaify.
Écris `docs/quiz/audio/recitateurs.json` : `{"id":"basfar","nom_fr":"Abdallah Basfar","nom_ar":"عبد الله بصفر","source":"…","modele_url":"…","debits":[32,64,192],"complet":true,"taille_64_mo":…,"par_defaut":true}`.

## Étape 5 : rapport
`docs/quiz/audio/rapport-audio.md` :
- source choisie, source de secours, licence (texte + lien) ;
- nombre de fichiers téléchargés, manquants, anormaux (liste) ;
- tailles : pack-devine, chaque juz, total, en 64 et en 32 kbps ;
- durée moyenne d'un verset et d'un extrait de Devine ;
- récitateurs vérifiés (complets ou non) ;
- tout point qui pose question.

## Règles
- Ne modifie aucun autre fichier de `docs/quiz/`.
- Ne mets rien en ligne : Saliou choisira l'hébergement.
- Ne mets pas les mp3 dans le dépôt git.
- Si une source refuse l'accès ou si sa licence interdit l'usage dans une app, arrête-toi sur cette source et signale-le.
