# Récitation du quiz Coran Wolof

## Sources

| Source | Disponibilité de Basfar | Adressage |
| --- | --- | --- |
| [EveryAyah](https://everyayah.com/data/) | 20 réponses HTTP 200 avec `audio/mpeg` à chacun des débits 32, 64 et 192 kbit/s. Les catalogues 32 et 64 contiennent les 6 236 références. | `Abdullah_Basfar_64kbps/SSSAAA.mp3` |
| [AlQuran.cloud / Islamic Network](https://alquran.cloud/cdn) | 20 réponses HTTP 200 avec `audio/mpeg` à chacun des débits 32, 64 et 192 kbit/s. Couverture globale des URL audio à confirmer. | `audio/64/ar.abdullahbasfar/N.mp3`, avec `N` de 1 à 6236 dans l’ordre du Mushaf |
| [Quran.com API v4](https://api.quran.com/api/v4/resources/recitations) | Basfar absent de la liste publique des récitations par verset consultée. | Sans objet pour Basfar |
| Quran.ai | Les outils disponibles dans cette session ne proposent pas de récupération d’audio. | Sans objet |

**Source principale proposée pour les tests et la préparation locale** — EveryAyah, dont les deux catalogues utiles couvrent intégralement l’index et donnent les tailles individuelles.  
**Source de secours proposée** — Islamic Network, avec les trois débits disponibles sur l’échantillon. Les deux choix restent à valider pour la publication de packs.

- **EveryAyah** — Le [catalogue](https://everyayah.com/data/) expose les enregistrements. Aucune autorisation explicite de redistribution en packs n’a été trouvée dans les pages consultées.
- **AlQuran.cloud** — Les [conditions d’utilisation](https://alquran.cloud/terms-and-conditions) précisent « You may stream, embed and download the recitations for personal and educational use. » Elles invitent à prendre contact pour un miroir ou un usage à grande échelle. Elles ne confirment pas l’autorisation de publier des archives personnalisées.
- **Quran.com** — Les [conditions développeurs](https://api-docs.quran.foundation/legal/developer-terms/) interdisent de réhéberger les récitations fournies.

Références de l’échantillon HEAD : 1:1, 1:7, 2:1, 2:255, 2:282, 3:1, 4:135, 9:1, 12:4, 18:10, 19:1, 36:1, 55:13, 67:2, 78:1, 94:5, 103:1, 112:1, 113:1 et 114:6.

## Vérification audio

| Référence | Durée sur les deux CDN |
| --- | ---: |
| 1:1 | 11,23 s |
| 2:1 | 6,97 s |
| 2:282 | 179,20 s |
| 9:1 | 13,79 s |
| 114:6 | 6,35 s |

Dix MP3 ont été téléchargés à titre d’échantillon dans un dossier temporaire. Les dix ont été lus par `ffprobe`, sont à 64 kbit/s et dépassent 0,5 seconde. Les durées sont identiques entre les deux sources pour les cinq références ci-dessus. L’audio décodé de 1:1, 2:1 et 9:1 a également la même empreinte entre les deux CDN.

1:1 est bien adressé par la référence de la basmala. La lecture de 2:1 est plus courte que l’enregistrement de 1:1. Il reste à confirmer à l’écoute le contenu de 1:1 et l’absence de basmala en tête de 2:1 et 9:1. Il reste également à mesurer les durées moyennes sur le corpus et sur les 335 extraits Devine et à rechercher systématiquement les durées anormales.

**Téléchargement intégral bloqué.** La création de `~/coran-wolof-audio/basfar/64/` a été refusée par les permissions de l’environnement. Aucun manifeste individuel ni ZIP n’a été produit. Chaque référence figure dans les catalogues EveryAyah à 32 et 64 kbit/s. La récupération et la lisibilité de chaque fichier restent à contrôler.

## Composition et tailles des packs

Les 335 extraits de Devine utilisent 582 versets distincts. Les 30 juz couvrent les 6 236 versets de l’index. Les valeurs ci-dessous additionnent les tailles exactes des MP3 affichées par EveryAyah. Pour les 40 échantillons testés par HEAD à 32 et 64 kbit/s, ces tailles correspondent aux en-têtes HTTP. Les tailles ZIP, empreintes et durées cumulées restent à calculer après téléchargement. Un Mo vaut 1 000 000 octets.

| Pack | Versets | MP3 à 64 kbit/s (Mo) | MP3 à 32 kbit/s (Mo) |
| --- | ---: | ---: | ---: |
| pack-devine | 582 | 54.10 | 28.49 |
| juz-01 | 148 | 28.84 | 15.32 |
| juz-02 | 111 | 27.89 | 15.11 |
| juz-03 | 126 | 28.57 | 15.94 |
| juz-04 | 131 | 27.19 | 14.99 |
| juz-05 | 124 | 27.72 | 14.10 |
| juz-06 | 110 | 26.46 | 14.13 |
| juz-07 | 149 | 31.89 | 16.38 |
| juz-08 | 142 | 28.89 | 15.09 |
| juz-09 | 159 | 27.38 | 14.39 |
| juz-10 | 127 | 27.15 | 13.45 |
| juz-11 | 151 | 31.19 | 15.49 |
| juz-12 | 170 | 30.92 | 15.68 |
| juz-13 | 154 | 28.54 | 14.96 |
| juz-14 | 227 | 28.35 | 14.68 |
| juz-15 | 185 | 31.13 | 14.20 |
| juz-16 | 269 | 30.00 | 14.90 |
| juz-17 | 190 | 26.16 | 14.16 |
| juz-18 | 202 | 29.72 | 15.07 |
| juz-19 | 339 | 29.64 | 15.96 |
| juz-20 | 171 | 28.57 | 14.39 |
| juz-21 | 178 | 27.31 | 14.97 |
| juz-22 | 169 | 28.39 | 15.18 |
| juz-23 | 357 | 29.19 | 17.26 |
| juz-24 | 175 | 27.36 | 15.75 |
| juz-25 | 246 | 28.34 | 15.73 |
| juz-26 | 195 | 27.26 | 14.69 |
| juz-27 | 399 | 29.39 | 17.06 |
| juz-28 | 137 | 28.32 | 15.15 |
| juz-29 | 431 | 30.40 | 15.79 |
| juz-30 | 564 | 28.22 | 14.95 |
| Coran entier (juz 01 à 30) | 6 236 | 860,39 | 454,90 |

## Autres récitateurs

| Récitateur | Résultat EveryAyah |
| --- | --- |
| Mahmoud Khalil Al-Husary (murattal) | Catalogue 64 kbit/s complet, 20/20 HEAD |
| Mohamed Siddiq Al-Minshawi (murattal) | Catalogue murattal à 128 kbit/s. L’édition à 64 kbit/s est en style mujawwad. |
| Mishary Rashid Alafasy | Catalogue 64 kbit/s complet, 20/20 HEAD |
| Abdul Basit Abdus-Samad (murattal) | Catalogue 64 kbit/s complet, 20/20 HEAD |
| Saad Al-Ghamdi | Catalogue à 40 kbit/s. Édition 64 kbit/s non trouvée. |
| Maher Al-Muaiqly | Catalogue 64 kbit/s complet, 20/20 HEAD |
| Abdur-Rahman As-Sudais | Catalogue 64 kbit/s complet, 20/20 HEAD |
| Saud Ash-Shuraim | Catalogue 64 kbit/s complet, 20/20 HEAD |
| Ali Al-Hudhaify | Catalogue 64 kbit/s complet, 20/20 HEAD |

Les huit délais dépassés au premier passage des HEAD ont été résolus à la reprise. Aucun MP3 des autres récitateurs n’a été téléchargé. Dans `recitateurs.json`, `complet` indique la présence des 6 236 références à 64 kbit/s dans le catalogue vérifié.

## Suite du 29/11

### Tailles et listes de téléchargement

Le catalogue EveryAyah donne les tailles exactes des 6 236 fichiers Basfar à 32 kbit/s  soit **454 900 336 octets** au total. Le fichier `basfar-32-tailles.json` reprend ces tailles par référence. Par exemple  1:1 pèse 24 320 octets d’après le catalogue.

| Lot Devine | Versets distincts | Octets MP3 | Durée estimée |
| --- | ---: | ---: | ---: |
| devine-facile | 216 | 9 381 600 | 2345.4 s |
| devine-moyen | 190 | 9 911 648 | 2477.9 s |
| devine-difficile | 176 | 9 199 216 | 2299.8 s |

Les trois lots couvrent les 582 versets de Devine sans doublon. Les 30 listes de juz couvrent les 6 236 versets. Les durées affichées sont estimées à partir des octets, à raison de 4 000 octets par seconde.

### Cas atypiques dans le catalogue EveryAyah

La médiane est de 5 978,83 octets par mot. La plage retenue va de 1 992,94 à 17 936,50 octets par mot. Le plus petit MP3 du catalogue pèse 9 056 octets. Les 22 fichiers hors plage, dont 19 versets de lettres isolées, ont été téléchargés temporairement pour les examiner avec ffprobe, puis effacés.

| Référence | Mots | Octets | Octets par mot | Durée | Conclusion |
| --- | ---: | ---: | ---: | ---: | --- |
| 2:1 | 1 | 33968 | 33968.0 | 8.49 s | MP3 lisible, taille conforme |
| 3:1 | 1 | 40160 | 40160.0 | 10.04 s | MP3 lisible, taille conforme |
| 7:1 | 1 | 50816 | 50816.0 | 12.70 s | MP3 lisible, taille conforme |
| 19:1 | 1 | 53120 | 53120.0 | 13.28 s | MP3 lisible, taille conforme |
| 26:1 | 1 | 35120 | 35120.0 | 8.78 s | MP3 lisible, taille conforme |
| 28:1 | 1 | 35552 | 35552.0 | 8.89 s | MP3 lisible, taille conforme |
| 29:1 | 1 | 35552 | 35552.0 | 8.89 s | MP3 lisible, taille conforme |
| 30:1 | 1 | 42464 | 42464.0 | 10.62 s | MP3 lisible, taille conforme |
| 31:1 | 1 | 39728 | 39728.0 | 9.93 s | MP3 lisible, taille conforme |
| 32:1 | 1 | 38144 | 38144.0 | 9.54 s | MP3 lisible, taille conforme |
| 36:1 | 1 | 22880 | 22880.0 | 5.72 s | MP3 lisible, taille conforme |
| 40:1 | 1 | 20864 | 20864.0 | 5.22 s | MP3 lisible, taille conforme |
| 41:1 | 1 | 21728 | 21728.0 | 5.43 s | MP3 lisible, taille conforme |
| 42:1 | 1 | 20864 | 20864.0 | 5.22 s | MP3 lisible, taille conforme |
| 42:2 | 1 | 48512 | 48512.0 | 12.13 s | MP3 lisible, taille conforme |
| 43:1 | 1 | 23600 | 23600.0 | 5.90 s | MP3 lisible, taille conforme |
| 44:1 | 1 | 20576 | 20576.0 | 5.14 s | MP3 lisible, taille conforme |
| 45:1 | 1 | 21728 | 21728.0 | 5.43 s | MP3 lisible, taille conforme |
| 46:1 | 1 | 20576 | 20576.0 | 5.14 s | MP3 lisible, taille conforme |
| 55:1 | 1 | 19712 | 19712.0 | 4.93 s | MP3 lisible, taille conforme |
| 55:64 | 1 | 34400 | 34400.0 | 8.60 s | MP3 lisible, taille conforme |
| 69:1 | 1 | 22448 | 22448.0 | 5.61 s | MP3 lisible, taille conforme |

22/22 fichiers atypiques passent le contrôle technique. La conformité de la récitation et la présence éventuelle d’une basmala demandent un contrôle à l’écoute.

### Secours Islamic Network à 32 kbit/s

**6236/6 236** URL renvoient HTTP 200 avec le type `audio/mpeg` dès le premier passage.

`N = nombre de versets des sourates précédentes + numéro du verset dans sa sourate`. Dans l’index ordonné du Mushaf, on utilise donc la position à partir de 1. Exemples : 1:1 → 1, 2:1 → 8 et 114:6 → 6 236.

| Référence | N | EveryAyah | Islamic Network | Comparaison de l’audio décodé |
| --- | ---: | ---: | ---: | --- |
| 1:1 | 1 | 6.080 s | 6.080 s | SHA-256 identique |
| 2:1 | 8 | 8.492 s | 8.492 s | SHA-256 identique |
| 2:255 | 262 | 65.696 s | 65.696 s | SHA-256 identique |
| 2:282 | 289 | 192.344 s | 192.344 s | SHA-256 identique |
| 9:1 | 1236 | 16.160 s | 16.160 s | SHA-256 identique |
| 18:10 | 2150 | 16.160 s | 16.160 s | SHA-256 identique |
| 36:1 | 3706 | 5.720 s | 5.720 s | SHA-256 identique |
| 55:13 | 4914 | 9.536 s | 9.536 s | SHA-256 identique |
| 78:1 | 5673 | 8.024 s | 8.024 s | SHA-256 identique |
| 114:6 | 6236 | 6.944 s | 6.944 s | SHA-256 identique |

### Récitateurs et intégration

| Récitateur | Débit quiz (kbit/s) | Taille (Mo) | Secours Islamic Network |
| --- | ---: | ---: | --- |
| Abdallah Basfar | 32 | 454.9 | Oui |
| Mahmoud Khalil Al-Husary | 64 | 1229.66 | Oui |
| Mohamed Siddiq Al-Minshawi | — | — | Non confirmé |
| Mishary Rashid Alafasy | 64 | 858.36 | Oui |
| Abdul Basit Abdus-Samad | 64 | 903.57 | Oui |
| Saad Al-Ghamdi | — | — | Non confirmé |
| Maher Al-Muaiqly | 64 | 613.93 | Oui |
| Abdur-Rahman As-Sudais | 64 | 607.27 | Oui |
| Saud Ash-Shuraim | 64 | 529.94 | Oui |
| Ali Al-Hudhaify | 32 | 330.05 | Non confirmé |

Basfar et Ali Al-Hudhaify utilisent les catalogues EveryAyah à 32 kbit/s lorsque les 6 236 références sont présentes. Al-Minshawi en murattal et Al-Ghamdi restent sans débit quiz renseigné, faute d’édition 32 ou 64 kbit/s confirmée. Pour les autres récitateurs, les URL de secours ajoutées ont été testées sur trois références, sans contrôle exhaustif ni comparaison audio. Pour Ali Al-Hudhaify à 32 kbit/s, deux réponses sur trois déclarent un type générique `application/octet-stream`. Le format audio de ces réponses reste à confirmer.

Il reste à intégrer ces listes et le cache dans l’app, vérifier les basmala à l’écoute, tester le basculement réel entre CDN et confirmer les conditions applicables aux téléchargements de l’app. La table des tailles correspond au CDN EveryAyah. Pour un fichier servi par le secours, vérifier la taille annoncée par ce serveur avant d’enregistrer le fichier dans le cache.

Les listes de références remplacent les archives ZIP dans le plan du 29/11. Aucun audio ni pack n’a été publié.
