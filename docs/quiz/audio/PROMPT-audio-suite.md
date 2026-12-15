# Prompt (suite) : audio de récitation, vérifications finales

Contexte : ton rapport `docs/quiz/audio/rapport-audio.md` a été vérifié (comptes par juz et 582 versets de Devine corrects). Décisions de Saliou du 29/11 :
- **Pas de packs zip ni d'hébergement** : l'app télécharge elle-même chaque MP3 depuis EveryAyah (source principale) et, en cas d'échec, depuis Islamic Network (secours), puis les garde en cache. Un « pack » est donc seulement une liste de références.
- **Qualité 32 kbps** pour Basfar (`https://everyayah.com/data/Abdullah_Basfar_32kbps/SSSAAA.mp3`). Les récitateurs sans édition 32 kbps utiliseront leur 64 kbps.
- Le téléchargement intégral n'est plus nécessaire. N'écris rien en dehors de `docs/quiz/audio/`.

## 1. Tailles verset par verset (Basfar 32 kbps)
À partir du catalogue EveryAyah (tailles affichées) ou de requêtes HEAD, écris `audio/basfar-32-tailles.json` : `{"1:1": 44928, "1:2": …}` pour les 6 236 versets (l'app s'en sert pour la barre de progression et pour contrôler qu'un fichier est complet).

## 2. Repérer les fichiers anormaux sans tout télécharger
Pour chaque verset, calcule `octets / nb_mots_arabes` (nb_mots_arabes dans `devine/index-versets.json`). Signale les versets dont ce rapport est hors de [médiane / 3 ; médiane × 3], et tout fichier de moins de 4 000 octets. Télécharge seulement ces cas (dans un dossier temporaire, puis efface-les) et vérifie-les avec `ffprobe`. Liste-les dans le rapport avec ta conclusion.

## 3. Secours Islamic Network en 32 kbps
Vérifie que `https://cdn.islamic.network/quran/audio/32/ar.abdullahbasfar/{N}.mp3` existe pour les 6 236 versets (HEAD, 4 requêtes en parallèle au plus, reprise sur erreur). Pour 10 versets variés, compare l'audio décodé avec EveryAyah 32 kbps (même empreinte ou même durée à 0,1 s près). Donne la table de passage `N` ↔ `sourate:verset` utilisée (ou la formule).

## 4. Découpage du téléchargement de Devine
L'app télécharge d'abord le strict nécessaire, puis le reste en arrière-plan. Mets à jour `audio/packs-basfar.json` en remplaçant `pack-devine` par trois packs, avec les tailles en 32 kbps :
- `devine-facile` : versets des extraits « facile » ;
- `devine-moyen` : versets des extraits « moyen » non déjà inclus ;
- `devine-difficile` : versets des extraits « difficile » non déjà inclus.
Pour chaque pack : `{"id", "refs": ["1:1", …], "versets", "octets_mp3_32", "duree_estimee_s"}` (durée estimée = octets / 4 000). Ajoute aussi `refs` aux 30 packs de juz. Supprime les champs `octets`, `sha256` et `duree_totale_s` (plus de zip).

## 5. Récitateurs en 32 kbps
Dans `audio/recitateurs.json`, ajoute pour chaque récitateur `debit_quiz` (32 si une édition 32 kbps complète existe sur EveryAyah, sinon 64), `modele_url_quiz` et `taille_quiz_mo`. Ajoute `modele_url_secours` (Islamic Network) quand l'édition existe.

## 6. Rapport
Ajoute une section « Suite du 29/11 » à `rapport-audio.md` : résultats des points 1 à 5, cas anormaux, couverture du secours, tailles des 3 packs Devine, et ce qui reste à faire.

## Règles
- Ne modifie aucun fichier hors de `docs/quiz/audio/`.
- Sois poli avec les serveurs (4 requêtes en parallèle au plus).
- Ne mets rien en ligne.
