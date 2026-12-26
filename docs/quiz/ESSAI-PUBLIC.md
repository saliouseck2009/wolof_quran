# Essai avec 10 à 20 personnes (I2)

Écrit le 26/12/2026. Calendrier proposé : **du 11 au 24 janvier 2027**, envoi aux stores le 25. Rien n'est lancé : chaque étape marquée « Saliou » attend sa décision.

## En bref

- Les testeurs reçoivent **exactement la version qui ira sur les stores**. Pas de version spéciale.
- On peut ouvrir tous les jeux pour eux sans rien changer pour les autres : la version publiée aujourd'hui (1.4.1) ne connaît ni l'interrupteur du quiz ni son contenu.
- Un groupe WhatsApp suffit pour les retours. Dix personnes qui répondent valent mieux que vingt qui se taisent.

## 1. Qui inviter

| Profil | Combien | Pourquoi |
| --- | --- | --- |
| Lit bien le français, joue sur son téléphone | 4 à 6 | Les jeux, les textes, le rythme |
| **Parle wolof et lit peu le français** | 4 à 6 | « À l'oreille » est fait pour ces personnes |
| Plus de 50 ans | 2 ou 3 | Taille des textes, boutons, compréhension |
| Connaît bien le Coran | 1 ou 2 | Les erreurs de contenu |

Au moins 4 iPhone, et 3 téléphones Android d'entrée de gamme.

## 2. Avant de commencer

| # | Étape | Qui |
| --- | --- | --- |
| 1 | Finir les corrections venues de `FICHE-ESSAI.md` | Claude |
| 2 | Choisir le numéro de version, construire et envoyer la version aux deux stores, en test seulement | Saliou |
| 3 | **Android** : test interne de Google Play, jusqu'à 100 personnes. Il faut l'adresse Gmail de chacune, puis leur envoyer le lien d'inscription | Saliou |
| 4 | **iPhone** : TestFlight, groupe externe avec un lien public. Apple examine la première version avant de l'ouvrir : l'envoyer quelques jours avant | Saliou |
| 5 | Publier le contenu avec les jeux de l'essai ouverts | Claude, à la demande de Saliou |
| 6 | Mettre `"quiz_enabled": true` dans le Gist | Saliou |
| 7 | Créer le groupe WhatsApp, envoyer le message ci-dessous | Saliou |

**Jeux à ouvrir pour l'essai** : ceux de la vague 1, `maitrise`, `oreille` et `ma_priere`. Les autres (Devine, Mémorisation, Défi, Duel, Collection, rappels) attendent encore une relecture ou un accord (`A-FAIRE-SALIOU.md`, section 3) : ne pas les montrer évite d'essayer dix choses à la fois.

**Après l'essai** : remettre les jeux comme prévu pour le jour de la sortie, avant l'envoi aux stores.

## 3. Le message d'invitation

> Salam ! Je prépare la prochaine version de Coran Wolof, et j'aimerais ton avis avant tout le monde.
>
> Il y a maintenant un quiz : une question par jour, les récits des prophètes, et un parcours pour apprendre le sens des sourates, en lisant ou en écoutant l'imam en wolof.
>
> Ce que je te demande : dix minutes par jour, pendant dix jours. Dis-moi ce qui te plaît, ce qui t'ennuie et ce que tu ne comprends pas. Il n'y a pas de mauvaise réponse.
>
> Android : envoie-moi ton adresse Gmail, je t'inscris et je t'envoie un lien.
> iPhone : installe TestFlight, puis touche ce lien : …
>
> Cette version remplace l'application que tu as déjà. Tes objectifs et tes signets restent.

## 4. Ce qu'on leur demande

Ne pas expliquer l'app : ce qu'ils ne trouvent pas seuls est justement ce qu'on cherche.

| Jour | Message dans le groupe |
| --- | --- |
| 1 | « Ouvre le quiz et fais ce que tu veux pendant dix minutes. Envoie-moi une capture de ce qui t'a surpris. » |
| 2 | « Choisis une petite sourate dans “Apprendre une sourate”. Essaie “En lisant”, puis “À l'oreille”. Laquelle préfères-tu ? » |
| 3 | « Reviens confirmer ta sourate. As-tu compris pourquoi il fallait attendre un jour ? » |
| 4 à 9 | Rien. **Qui revient sans qu'on le demande ?** C'est la vraie mesure. |
| 10 | Le questionnaire |

## 5. Le questionnaire du dixième jour

À envoyer en message vocal ou écrit, réponses comme ils veulent.

1. Qu'est-ce que tu as fait le plus souvent dans l'app ces dix jours ?
2. Raconte la dernière fois où tu t'es arrêté au milieu. Pourquoi ?
3. As-tu gagné la médaille d'une sourate ? Si oui, est-ce que tu connais vraiment ses versets ? Récite-m'en un avec son sens.
4. En lisant ou à l'oreille : qu'est-ce que tu as gardé, et pourquoi ?
5. Y a-t-il un mot ou une phrase que tu n'as pas compris ?
6. As-tu vu une erreur dans une question ou une traduction ?
7. L'audio : trop long à télécharger, trop lourd, un problème de son ?
8. Si l'app disparaissait demain, qu'est-ce qui te manquerait ?

## 6. Ce qui décide

| On observe | On fait |
| --- | --- |
| Une erreur de contenu religieux | Retirer la question à distance le jour même (`config/retraits.json`) |
| L'app se ferme, ou une progression est perdue | Corriger avant l'envoi, même si cela le retarde |
| Moins d'une personne sur deux revient entre les jours 4 et 9 | Regarder où elles se sont arrêtées avant d'ouvrir d'autres jeux |
| Trois personnes butent au même endroit | Changer cet écran |
| Une seule personne le demande | Le noter pour plus tard |

## Sources

Règles des stores lues le 26/12/2026 : [tests de Google Play](https://support.google.com/googleplay/android-developer/answer/9845334?hl=fr), [testeurs externes de TestFlight](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/). Pas trouvé dans l'aide de Google : ce que voit une personne qui quitte le test.
