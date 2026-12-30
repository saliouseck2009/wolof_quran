# Assistant vocal du Coran : deux propositions

Document de travail du 17 novembre 2026. Rien n'est codé à ce stade.

Les chiffres marqués « estimation » sont des calculs faits pour ce document. Ceux marqués « à vérifier » viennent de sources non officielles ou qui se contredisent. Les sources sont listées à la fin.

## 1. L'objectif

L'utilisateur pose une question à voix haute, en wolof, en français, en anglais ou en arabe :

- « Que dit le Coran sur la paix ? »
- « Quels versets parlent du Ramadan ? »
- « Que dit le Coran sur la bonté envers ses parents ? »

L'application lui montre les versets qui en parlent. Rien de plus : pas d'avis religieux, pas d'explication inventée.

## 2. Le point de départ

**L'application aujourd'hui**

- La recherche existante trouve des mots exacts dans la traduction choisie (français, anglais, etc.). Elle ne comprend pas une question.
- Il n'y a pas de traduction écrite en wolof. Le wolof, dans l'app, c'est l'audio du tafsir.
- L'app n'utilise pas le micro. Sur iOS, elle déclare même qu'elle n'enregistre pas d'audio : cette déclaration et la politique de confidentialité devront changer.

**Les décisions déjà prises (17 novembre)**

- Le wolof passe en premier : le prototype doit d'abord montrer si une question dite en wolof est comprise.
- Envoyer la voix à un service en ligne comme Gemini est accepté, y compris en production.
- Pas de modèle installé sur le téléphone.
- Si le service devient payant, les coûts doivent pouvoir être portés par les utilisateurs.

## 3. Trois règles communes aux deux propositions

1. **Le modèle n'écrit jamais de texte coranique.** Le texte arabe et les traductions affichés viennent toujours des données de l'app.
2. **Le modèle ne peut répondre qu'avec des versets que l'app lui présente.** L'app cherche d'abord des versets candidats dans ses propres données, puis le modèle choisit parmi eux. Sa réponse est techniquement limitée à cette liste : une référence inventée est impossible.
3. **L'assistant montre des versets, il ne tranche pas.** Une question qui demande un avis (« est-ce permis de… ») reçoit les versets liés au sujet et un renvoi vers un savant.

---

## 4. Proposition A : la voie légère

Gratuite pour le prototype, très peu coûteuse ensuite. C'est la proposition discutée le 17 novembre.

### 4.1 Le parcours

1. L'utilisateur appuie sur le micro et pose sa question, 15 secondes au maximum, sans choisir la langue.
2. L'audio part vers un petit serveur gratuit (un Worker Cloudflare). Ce serveur cache la clé du service, compte les recherches de chaque appareil, applique un plafond global et peut être coupé à distance, comme le thème Ramadan.
3. Gemini écoute l'audio et renvoie le sujet compris, par exemple « la paix ».
4. L'app cherche les versets candidats sur le téléphone, avec deux sources : un index thématique du Coran (3 158 sujets reliés à leurs versets, publié par Tarteel) et la recherche par mots existante. Le modèle trie ensuite parmi ces candidats.
5. L'écran affiche « J'ai compris : la paix », puis les versets en arabe avec leur traduction et le bouton pour écouter le tafsir en wolof.

### 4.2 Le coût

| Étape | Coût | Remarque |
|---|---|---|
| Prototype | Gratuit | Le palier gratuit de Gemini suffit pour quelques appareils. |
| Production sur le palier gratuit | Gratuit mais intenable | Le quota est partagé entre tous les utilisateurs : environ 500 requêtes par jour (à vérifier). Il a déjà été réduit de 90 % fin 2025, et ce palier est interdit pour des utilisateurs en Europe. |
| Production sur le palier payant | Environ 0,001 $ par recherche, soit moins d'1 FCFA (estimation) | 1 000 recherches reviennent à environ 1 $. |

**Qui paie.** La recommandation est d'offrir 5 recherches par jour à chacun, financées par une cagnotte alimentée par les dons existants (Wave, PI-SPI). Des achats individuels obligeraient à passer par la facturation des stores, avec leur commission, et l'achat intégré d'Apple est encore bloqué.

### 4.3 Les limites

- **Le wolof est-il compris ?** Personne ne le sait. Les chiffres publiés vont de 3 % à 48 % de mots faux selon la source. Il faut mesurer sur de vrais enregistrements.
- **Les conditions de Gemini** interdisent, même en payant, les applications « susceptibles d'être utilisées par des moins de 18 ans ». Pour une application de Coran, c'est un point à trancher.
- **L'index thématique** a été construit par d'autres : sa licence et sa couverture restent à vérifier, et personne de confiance ne l'a relu pour cette app.
- **La qualité dépend d'un modèle généraliste** qui n'a pas été préparé pour le wolof religieux.

### 4.4 Le plan du prototype

1. Enregistrer une trentaine de questions, dont la moitié en wolof, dites comme les gens les poseraient.
2. Les passer dans deux ou trois services (Gemini en direct, ElevenLabs, éventuellement celui de Google Cloud) et juger si le sujet est bien compris.
3. Si le wolof est compris dans environ 8 cas sur 10, prototyper la recherche des versets, puis l'écran dans l'app, sur une branche partant de `feat/ramadan-theme`.

---

## 5. Proposition B : la meilleure solution, sans contrainte de coût

### 5.1 L'idée directrice

La proposition A branche des services existants. La proposition B construit ce qu'aucun service ne fournit aujourd'hui :

- une reconnaissance du wolof entraînée pour les questions religieuses ;
- des réponses relues par des savants ;
- une réponse que l'on peut écouter, pas seulement lire.

L'objectif : quelqu'un pose sa question en wolof comme il la poserait à un oustaz, et en moins de trois secondes il voit et entend les bons versets avec leur tafsir, en sachant s'il peut s'y fier.

L'application possède déjà l'atout central de cette proposition : des heures de tafsir en wolof, découpées verset par verset. C'est à la fois une matière pour apprendre le wolof religieux à un modèle et un contenu dans lequel chercher.

### 5.2 Comprendre le wolof parlé : un modèle entraîné pour ce domaine

**Pourquoi.** Les modèles généralistes connaissent mal le wolof, et encore moins son vocabulaire religieux, ses emprunts à l'arabe et le mélange avec le français.

**Comment.**

- **Collecter des questions réelles.** Faire enregistrer des questions sur le Coran par quelques centaines de personnes : hommes et femmes, jeunes et âgés, Dakar, Saint-Louis, Touba, Kaolack, la Casamance, la Gambie. Viser quelques dizaines d'heures.
- **Transcrire le tafsir de l'app.** Un premier jet automatique, corrigé par des transcripteurs formés, avec une orthographe wolof unique et un lexique des termes religieux. Cela demande l'accord des auteurs du tafsir.
- **Affiner deux ou trois modèles ouverts** sur ces données, par exemple Omnilingual ASR de Meta (licence libre, 1 600 langues ; sa couverture du wolof reste à confirmer) et Whisper large, dont des versions wolof existent déjà. Garder le meilleur sur un jeu de questions mis de côté.
- **Héberger ce modèle** sur un serveur dédié, avec un service commercial en secours (Google Chirp 3 ou ElevenLabs) en cas de panne.
- **L'améliorer avec l'usage.** Les utilisateurs qui le souhaitent offrent leurs enregistrements, le modèle est réentraîné régulièrement.

**Cible.** Le sujet de la question est compris dans au moins 95 cas sur 100 en wolof.

Publier ensuite ce modèle et ces données en accès libre servirait toute la communauté wolof, et ouvre la porte à des partenariats avec les équipes sénégalaises qui travaillent déjà sur le sujet.

### 5.3 Trouver les bons versets : une base relue par des savants

**Plusieurs sources croisées**, au lieu d'un seul index :

- les index thématiques existants ;
- les traductions en arabe, français et anglais ;
- les grands tafsirs classiques, qui relient un verset à un sujet même quand le mot n'y figure pas ;
- le tafsir en wolof de l'app, une fois transcrit : on peut alors chercher directement en wolof dans ce que dit le tafsir.

**Une recherche en deux temps.** L'app rassemble les versets candidats par les mots et par le sens. Un modèle de tout premier rang les trie ensuite et écarte ceux qui ne répondent pas à la question. Mon choix par défaut pour ce tri est Claude Opus 5.5, avec Gemini Pro comme alternative si un seul fournisseur est préféré ; le banc d'essai départage.

**La validation par des savants**, qui est le cœur de cette proposition :

- Un comité de deux ou trois savants relit à l'avance les réponses aux 500 à 1 000 sujets les plus demandés.
- Chaque réponse affiche son statut : « vérifié par le comité » ou « proposé automatiquement ».
- Les nouvelles questions fréquentes passent chaque semaine dans une file de relecture.
- Un bouton « ce verset ne correspond pas » remonte les erreurs.

**Un contrôle automatique.** Quelques centaines de questions avec leurs versets attendus, validés par le comité, sont rejouées à chaque changement de modèle ou de données. Aucune mise à jour ne sort si la qualité baisse.

Les réponses validées aux questions fréquentes sont gardées en mémoire : elles s'affichent instantanément et ne coûtent rien à resservir.

### 5.4 Répondre : une expérience entièrement vocale

- **L'assistant redit ce qu'il a compris**, et l'utilisateur peut corriger avant la recherche.
- **La réponse s'écoute.** Les versets trouvés s'enchaînent en lecture : la récitation, puis le tafsir en wolof déjà présent dans l'app. Une courte phrase d'introduction en wolof est enregistrée par une vraie voix. Les voix de synthèse wolof existent mais restent imparfaites.
- **La conversation continue.** « Et pour les orphelins ? », « donne-m'en d'autres ». Si la question est ambiguë, l'assistant demande une précision.
- **Les résultats se gardent** : les enregistrer comme une collection de signets, les partager.
- **L'attente reste sous trois secondes**, grâce à la transcription en continu pendant que l'utilisateur parle et aux réponses fréquentes déjà prêtes.

Cette version rend l'application utilisable sans lire, de la question à la réponse. Pour un public qui vient d'abord écouter le tafsir, c'est le bénéfice principal.

### 5.5 Le socle : confiance et conformité

- **Contrats « entreprise »** avec les fournisseurs : les enregistrements ne servent pas à entraîner leurs modèles et ne sont pas conservés.
- **Vie privée.** L'audio n'est pas gardé, sauf don explicite. Un écran de consentement précède la première utilisation. La voix est une donnée personnelle : la déclaration auprès de l'autorité sénégalaise de protection des données est à vérifier.
- **Mineurs.** Faire relire les conditions des fournisseurs par un juriste et retenir ceux qui acceptent une application tout public.
- **Fiabilité.** Deux fournisseurs pour chaque brique, avec bascule automatique. Un suivi de la qualité, des délais et des dépenses.
- **Garde-fous.** L'assistant reconnaît les demandes d'avis religieux et les questions hors sujet, et le comité relit chaque mois un échantillon de réponses.

### 5.6 Ce que cela demande

**L'équipe**

- un ingénieur en reconnaissance vocale ;
- un développeur pour l'app et le serveur ;
- un linguiste du wolof et une petite équipe de transcripteurs ;
- deux ou trois savants, à temps partiel ;
- quelqu'un pour coordonner.

**Le calendrier**

| Phase | Durée | Contenu |
|---|---|---|
| 0. Banc d'essai | 2 semaines | Les mêmes enregistrements passés dans tous les services candidats. Commun aux deux propositions. |
| 1. Première version | 6 à 8 semaines | Service commercial pour la voix, réponses relues pour les 200 premiers sujets, réponse à écouter. |
| 2. Modèle wolof | 3 à 4 mois, en parallèle | Collecte, transcription du tafsir, entraînement. |
| 3. Conversation | 2 mois | Questions de suivi, précisions, collections, amélioration continue. |

**L'ordre de grandeur du budget (estimation grossière)**

- De 50 000 à 150 000 $ la première année. L'essentiel est du travail humain : transcription, relecture par les savants, ingénierie.
- Ensuite quelques milliers de dollars par mois : hébergement du modèle, usage des modèles de tri, honoraires du comité.

Ces montants dépendent surtout des tarifs des personnes recrutées et du nombre d'heures à transcrire. Ils sont à affiner avant toute décision.

### 5.7 Les risques

- **Les droits sur le tafsir.** Sans l'accord de ses auteurs pour le transcrire, le pilier wolof s'affaiblit.
- **Le choix des savants.** Le comité doit être reconnu par les différentes sensibilités du public.
- **L'orthographe du wolof** varie d'une personne à l'autre : il faut une règle unique dès la première transcription.
- **La dépendance à une petite équipe** : le modèle wolof doit être documenté et, si possible, publié.

---

## 6. Comparaison

| | Proposition A | Proposition B |
|---|---|---|
| Compréhension du wolof | Celle d'un modèle généraliste, inconnue à ce jour | Modèle entraîné pour le wolof religieux, cible de 95 % |
| Confiance dans les versets | Index tiers non relu | Réponses relues par un comité de savants, statut affiché |
| Réponse | À lire, tafsir à lancer verset par verset | À écouter d'un bout à l'autre, conversation possible |
| Recherche en wolof dans le tafsir | Non | Oui, une fois le tafsir transcrit |
| Délai avant une première version | Quelques semaines | 2 mois, puis 4 à 6 mois pour le modèle wolof |
| Coût | Gratuit, puis environ 1 $ pour 1 000 recherches | 50 000 à 150 000 $ la première année (estimation grossière) |
| Dépendance | Conditions et quotas d'un fournisseur | Équipe, données et accords à réunir |

## 7. Ce que je recommande

Les deux propositions ne s'opposent pas : A est la première marche de B.

1. **Commencer par le banc d'essai**, commun aux deux. Il dit en deux semaines si les services actuels comprennent déjà le wolof, donc s'il faut ou non entraîner un modèle.
2. **Prendre à B ses deux idées les moins chères** dès la première version : la relecture par un savant des sujets les plus demandés, et la réponse à écouter avec le tafsir existant. Elles ne demandent ni équipe ni budget important.
3. **Lancer tôt la transcription du tafsir**, si les auteurs sont d'accord. C'est l'investissement qui prend le plus de temps et qui sert à tout : la recherche en wolof, le modèle vocal, et même l'affichage du tafsir en texte.

## 8. Questions ouvertes

1. Qui peut enregistrer les questions du banc d'essai, idéalement avec plusieurs voix ?
2. Cagnotte commune ou achats individuels pour financer l'usage ?
3. Une carte bancaire est-elle disponible pour la facturation d'un fournisseur ?
4. Clause sur les mineurs : une case « j'ai 18 ans ou plus », ou un fournisseur sans cette clause ?
5. Les résultats doivent-ils venir uniquement de l'index relu, ou peut-on afficher des suggestions marquées comme non vérifiées ?
6. Les auteurs du tafsir accepteraient-ils qu'il soit transcrit ?
7. Quels savants pourraient former le comité de relecture ?

## 9. Sources

Consultées le 17 novembre 2026.

**Gemini**

- [Conditions de l'API Gemini](https://aistudio.google.com/docs/terms) : palier gratuit interdit en Europe, usage des données, clause sur les mineurs.
- [Limites de débit](https://aistudio.google.com/docs/rate-limits) : quotas par projet.
- [Tarifs](https://aistudio.google.com/docs/pricing) : prix de l'audio en entrée.
- [Relevé tiers des quotas gratuits](https://imisofts.com/blog/gemini-api-free-tier-limits/) : non officiel.
- [Réponse de la communauté Google Cloud sur la clause des mineurs](https://www.googlecloudcommunity.com/gc/AI-ML/Question-Regarding-Age-Restrictions-for-the-Gemini-API/m-p/901641) : non officielle.

**Reconnaissance et synthèse du wolof**

- [Chirp 3 de Google Cloud](https://docs.cloud.google.com/speech-to-text/docs/models/chirp-3?authuser=8) : wolof listé, en préversion.
- [ElevenLabs, transcription du wolof](https://elevenlabs.io/speech-to-text/wolof) : chiffres du fournisseur.
- [Omnilingual ASR de Meta](https://ai.meta.com/research/publications/omnilingual-asr-open-source-multilingual-speech-recognition-for-1600-languages/) et [sa fiche de modèle](https://huggingface.co/facebook/omniASR-LLM-7B/blob/main/README.md).
- [BuzzASR/wolof](https://huggingface.co/BuzzASR/wolof), [Kiriku](https://huggingface.co/AIHubSN/Kiriku-Wolof-ASR) et [whisper-small-wolof](https://huggingface.co/M9and2M/whisper-small-wolof) : modèles wolof ouverts.
- [xTTS wolof de GalsenAI](https://huggingface.co/galsenai/xTTS-v2-wolof) et [étude sur les modèles de parole pour le wolof](https://arxiv.org/html/2509.15362v1) : synthèse vocale.
- [WAXAL de Google](https://blog.google/intl/en-africa/company-news/outreach-and-initiatives/introducing-waxal-a-new-open-dataset-for-african-speech-technology/) : jeu de données africain qui, malgré son nom, ne contient pas le wolof.

**Données du Coran**

- [Index thématique de Tarteel QUL](https://qul.tarteel.ai/resources/ayah-topics/45) et [sa FAQ sur les licences](https://qul.tarteel.ai/faq).
