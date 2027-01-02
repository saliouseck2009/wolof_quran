# Le programme de communication

> **Dates prévisionnelles.** Le programme est compté en jours : le jour 1 est le lancement. Quand Saliou dit que tout est fini, une commande fixe toutes les dates. En attendant, on suppose un départ le vendredi 5 février 2027.

Tout est préparé : [les publications prêtes](a-publier/index.html). Ce que Saliou doit faire : [A-FAIRE.md](A-FAIRE.md). Le ton : [CHARTE.md](CHARTE.md).

## Cinq semaines

Une vidéo par jour, du vendredi au mercredi. Le jeudi, une question sur Facebook.

| | Le fil de la semaine | Vidéos |
| --- | --- | --- |
| Avant | Trois textes sur Facebook, pour que la page ne soit pas vide | |
| **1** | **Découvrir** | Lancement, première sourate, votre date du Ramadan, Khatm, recherche, « Comprendre ma prière » |
| **2** | **Lire et jouer** | Dix versets d'Al-Kahf, Mushaf, ouverture du quiz, signets, verset du jour, partage en vidéo |
| **3** | **Comprendre et tenir** | « Wolof seul », tajwid, récits, rappel, « Ma lecture », question du jour |
| **4** | **Partout, avec les autres** | Envoyer l'app, sans connexion, manche rapide, sans Wi-Fi, taille du texte, partage en image |
| **5** | **Garder l'habitude** | Répéter une sourate, révision, changer de téléphone, « J'ai lu jusqu'ici », lecteur, « Après l'écoute » |

En plus, du jour 7 au jour 16, **une sourate courte chaque matin** sur WhatsApp et TikTok.

Neuf vidéos viennent après, une par semaine, le mercredi. Huit montrent des jeux et des récitateurs ouverts dès la nouvelle version : l'une d'elles peut prendre la place d'une autre à tout moment. La neuvième, les rappels, attend son ouverture.

## Le départ

Il faut quatre choses : la version en ligne sur les deux stores, le quiz ouvert, les deux vidéos de Saliou montées, les comptes créés. Alors :

```text
python3 -B docs/communication/tools/comm.py programme 2027-02-05 --confirme
```

- **Toujours un vendredi** : les questions tombent le jeudi, et Al-Kahf un vendredi.
- **Deux publications suivent leur événement**, pas le compte : « Votre date », la veille du Ramadan, et le merci de la Korité.
- **Claude refilme la vidéo 20**, où la date se voit, et celles dont l'écran a changé.
- **Le bon moment** : un départ vers le 5 février fait tenir les cinq semaines dans le Ramadan, attendu vers le 8 février. Parti plus tard, l'outil montre ce qui parle du Ramadan et sortirait après.

## Ce que ton TikTok nous apprend

[@quran.wolof](https://www.tiktok.com/@quran.wolof), 1 766 abonnés, relevé le 29/12/2026.

| Vidéo | Vues |
| --- | --- |
| « Ragal Yalla », parole en wolof | 43 300 |
| « Qui sont réellement nos amis », parole en wolof | 10 100 |
| Présentations de l'app, la meilleure | 1 789 |
| Présentations de l'app, les autres | 126 à 1 580 |

**Ce qui marche, c'est entendre du wolof, pas voir une application.** Deux vidéos ne font pas une règle, mais l'écart est grand. J'en tire trois choses :

1. Les dix sourates du matin, en arabe puis en wolof, passent aussi sur TikTok. Elles n'étaient prévues que sur WhatsApp.
2. La vidéo de lancement, où Saliou parle, est la plus importante du programme.
3. Une voix en wolof sur les tutoriels peut tout changer. À essayer sur les vidéos 1, 2 et 30, puis comparer.

## Les réseaux

| Priorité | Réseau | Rôle |
| --- | --- | --- |
| 1 | **TikTok** | Notre seul public déjà là |
| 1 | WhatsApp (chaîne et statuts) | Le partage en famille, les dix matins |
| 2 | Facebook | La discussion, les réponses |
| 3 | Instagram, YouTube Shorts | La même vidéo, programmée en même temps |
| 4 | X et LinkedIn, comptes personnels de Saliou | Saliou parle en son nom, deux fois par réseau (décidé le 01/01/2027) |

**Leurs règles** (vérifiées le 29/12/2026)

- Facebook : 8 publications avec lien par mois sans abonnement. Le programme en compte 8 en tout.
- TikTok : le lien du profil s'ouvrirait à partir de 1 000 abonnés, selon plusieurs sources. À vérifier sur le compte.
- YouTube : un lien sous un Short n'est pas cliquable. Il est sur la chaîne.
- WhatsApp : pas de réponse écrite sur une chaîne. On fait réagir ou voter.

## Le rythme de Saliou

- **Le dimanche** : programmer la semaine depuis le Mac, six vidéos sur trois outils. C'est le plus gros effort du programme.
- **Le jour même** : WhatsApp à la main, puis répondre aux commentaires.
- **Trop chargé ?** Sauter des vidéos, dans l'ordre : 12, 14, 15, 18, 24. Le programme tient sans elles.

## La vidéo de lancement

[Scripts, textes, fiche de tournage et diffusion](contenus/2027-01-video-lancement.md). 63 secondes : « Al-Fatiha, on la récite à chaque prière. Mais l'avez-vous déjà entendue... expliquée en wolof ? » Puis un verset, l'app en action, et une seule demande : l'envoyer à un proche.

Le quiz y apparaît : elle sort donc avec la nouvelle version. Le hadith du partage (Sahih Muslim 1893) n'est plus dans la vidéo : il accompagne le message WhatsApp, dès que l'imam l'a relu.

## Mesurer, le dimanche

| Mesure | Départ | Cible après cinq semaines |
| --- | --- | --- |
| **Partages de la vidéo de lancement** | 0 | À fixer après la première semaine |
| Abonnés TikTok | 1 766 | 3 000 |
| Installations par semaine (Play Console) | à relever avant le départ | le double |
| Avis Google Play | 50 | 100 |
| Notes App Store | 12 | 30 |

Ces cibles sont des paris. **On regarde les partages avant les vues.** Après deux semaines, on garde les sujets qui marchent et on retire les autres.

## Publicité

Rien avant une semaine de chiffres. Ensuite, la vidéo qui a le mieux marché sans payer, avec un petit test de 20 000 FCFA. Ciblage par pays, âge et langue, jamais par religion. Il faut l'accord de l'imam pour cet usage.

## Ce que je conteste

1. **« Viral » ne se décide pas.** On peut tester le début et organiser les cent premiers envois.
2. **Attendre que tout soit fini a un prix.** Après le Ramadan, la vidéo sur la date, le Khatm et les dix matins perdent leur moment. Si la fin approche sans être là, mieux vaut partir avec ce qui est prêt.
3. **Pas de promesse de récompense avec nos mots.** Le hadith, tel quel, avec sa source.

## Sources

- Stores : [Google Play](https://play.google.com/store/apps/details?id=com.saliouseck.wolofquran&hl=fr), [App Store](https://apps.apple.com/sn/app/coran-wolof/id6761394820)
- Git LFS : [quota et blocage](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-storage-and-bandwidth-usage) ; tailles relevées sur les fichiers en ligne le 24/12/2026
- Hadith : [HadeethEnc, Sahih Muslim 1893](https://hadeethenc.com/fr/browse/hadith/5354)
- Durée des vidéos : [Bizcommunity](https://www.bizcommunity.com/article/the-30-second-rule-what-goes-viral-decided-by-algorithms-172566a), [TT Calculator](https://ttcalculator.net/learn/completion-rate-by-video-length/) (estimations, lues dans les résultats de recherche)
- Statut WhatsApp, 90 secondes : [aide WhatsApp](https://faq.whatsapp.com/823886715479103/)
- Audience au Sénégal : [DataReportal, Digital 2027](https://datareportal.com/reports/digital-2027-senegal)
- Ramadan 2027 : [Senego](https://senego.com/ramadan-2027-le-8-fevrier-reste-une-date-previsionnelle_2022502.html)
- Tabaski 2027 : [Office Holidays](https://www.officeholidays.com/holidays/senegal/eid-al-adha). Tamkharit, Magal et Gamou : calcul du calendrier hégirien
- Facebook, limite de liens : [aide Facebook](https://www.facebook.com/help/1929252614431792)
- YouTube, liens des Shorts : [aide YouTube](https://support.google.com/youtube/answer/13748639?hl=en)
- Chaîne WhatsApp : [création](https://faq.whatsapp.com/794229125227200/?cms_platform=web), [confidentialité](https://faq.whatsapp.com/265055289421317/?locale=en_US)
- TikTok, lien en bio (les sources se contredisent) : [Sprout Social](https://sproutsocial.com/insights/tiktok-link-in-bio-guide/), [UniLink](https://unil.ink/blog/tiktok-link-in-bio-requirements-2026)
