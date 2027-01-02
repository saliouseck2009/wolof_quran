# Coran Wolof : mission stores pour la version 1.5.0 (Google Play et App Store)

Ce document est écrit pour un agent IA qui remplit **Google Play Console** et **App Store Connect**. Il se suffit à lui-même : les tâches d'abord, tous les textes à coller ensuite (annexe A). État des fiches relevé le 29 décembre 2026.

## 0. Règles pour l'agent

1. **Ne jamais envoyer, soumettre, publier ni déployer.** Tout préparer, enregistrer en brouillon, puis s'arrêter. Le propriétaire, Saliou Seck, fait ces clics lui-même (liste en partie 8).
2. **Ne rien accepter à sa place** : contrat, conditions, accord Apple ou Google. Le signaler.
3. **Ne saisir aucun mot de passe, code de validation, coordonnée bancaire ou pièce d'identité.** Le propriétaire se connecte.
4. Coller les textes de l'annexe A **tels quels**. Ne pas les reformuler, ne pas les traduire.
5. Avant de changer un champ, **noter sa valeur actuelle** dans le rapport.
6. Une question sans réponse dans ce document : ne pas deviner, laisser le champ et la noter dans le rapport.
7. Les noms des menus peuvent avoir changé : chercher le plus proche.
8. **Ne pas toucher** : nom de l'app, sous-titre, catégories, prix, pays, achats intégrés, paiements et banque, coordonnées, anciennes versions.

## 1. À remplir par Saliou avant de donner ce document

| N° | Décision | Proposition | Réponse |
|---|---|---|---|
| D1 | Numéro de version | `1.5.0` | `1.5.0`, brouillon déjà créé dans App Store Connect |
| D2 | Numéro de build (iOS et Android) | 19 ou plus : le 18 est déjà utilisé. Un nouveau numéro à chaque envoi | Android : **20**, envoyé le 30 décembre. iPhone : **21**, envoyé le 30 décembre (la 20, déjà chez Apple, n'a pas le texte sur la position). **22 pour les deux**, fabriqué et envoyé par Saliou le 2 janvier. **23 pour les deux**, fabriqué le 2 janvier (quiz en anglais), pas encore envoyé. Le prochain sera le **24** |
| D3 | Le parcours « Apprendre une sourate » et « Comprendre ma prière » sont-ils ouverts le jour de la sortie ? | oui | oui (textes du brouillon App Store, 29 décembre) |
| D4 | Le choix entre plusieurs récitateurs est-il ouvert le jour de la sortie ? | oui | **oui** (Saliou, 30 décembre) |
| D5 | Adresse de la politique de confidentialité | https://saliouseck2009.github.io/wolof_quran/confidentialite/ | oui, en ligne depuis le 29 décembre 2026 |
| D6 | Dossier des nouvelles captures d'écran | voir la tâche C2 | **`store_screenshots/1.5.0/`** (30 décembre) |
| D7 | Sortie au moment choisi par Saliou (publication manuelle chez Apple, publication gérée chez Google) | oui | |

**Les textes de l'annexe A tiennent déjà compte de D3 et D4.**

### État au 30 décembre 2026, 20 h (consoles remplies ; seul l'essai TestFlight est parti en vérification)

| Où | Fait | Reste |
|---|---|---|
| App Store Connect, version 1.5.0 | textes T1, T3, T4 et notes T6 (relus : identiques à l'annexe), 7 captures iPhone et 7 iPad dans les trois langues, adresse de confidentialité par langue, questions sur l'âge (4+), copyright, publication manuelle, **build 21 rattaché** | clic « Ajouter pour vérification », le 25 janvier |
| App Store Connect, confidentialité | rien : après les questions, Apple ne propose que « Publier », pas « Enregistrer », et la page publique changerait tout de suite | **C6, le jour de l'envoi (25 janvier), avec l'accord de Saliou** |
| TestFlight | description T7 (français, anglais), notes T6 ; **build 21 en attente de la vérification d'Apple** depuis le 30 décembre, dans « Essai 1.5.0 » (lien public créé, 30 testeurs au plus) et dans `external_tester` (7 anciens testeurs, qui la recevront aussi) | attendre l'accord d'Apple, puis partager le lien (il est dans TestFlight, pas dans ce dépôt public). « Éléments à tester » contient « Toutes les nouvelles fonctionnalités » : T8 est plus précis, au choix de Saliou |
| Google Play, test fermé « Beta test » | **version 20 publiée aux testeurs** le 30 décembre | la version 23 la remplacera avant le 11 janvier |
| Google Play, déclarations | politique de confidentialité et sécurité des données **en cours d'examen chez Google** depuis le 30 décembre | la publication gérée est activée : après l'accord de Google, clic « Publier » dans « Vue d'ensemble de la publication » |
| Google Play, fiche | descriptions et 63 images (téléphone, 7 et 10 pouces, trois langues) en **brouillon** : une fois approuvées et publiées, elles seraient visibles avant la version | à envoyer avec la version |
| Google Play, service de premier plan | **déclaré le 30 décembre** : « Lecture de contenus multimédias », avec le lien de la vidéo (non répertoriée) ; Google n'a pas demandé le texte T9 | envoyé avec les déclarations, en cours d'examen |
| Android Vitals | ANR de la 1.4.1 : 0,04 % (seuil : 0,47 %) ; toutes versions : 0,80 % | |

**À recoller dans les consoles depuis le 2 janvier : le quiz est ouvert en anglais.** Les textes de l'annexe disent maintenant « en français et en anglais ». Changent : T1, T3, T4 et T6 (App Store Connect, trois langues pour T1, T3 et T4), T2 et T4 (Google Play, trois langues), T7 et T8 en anglais (TestFlight). Dans App Store Connect, rattacher aussi le build 23 à la version. T6 dit aussi que les rappels et les invocations sont ouverts.

**Avertissement d'Apple sur le build 20 (90683), réglé dans le build 21** : il manquait `NSLocationWhenInUseUsageDescription`, à cause de DKCamera, embarqué par `file_picker` (fichier de sauvegarde) ; l'app ne demande jamais la position. T6 dit maintenant « the location » dans « PERMISSION TEXTS », recollé aux deux endroits d'App Store Connect.

## 2. L'application

| Élément | Valeur |
|---|---|
| Version en ligne | 1.4.1 (build 18) sur les deux stores |
| Bundle ID iOS et package Android | `com.saliouseck.wolofquran` |
| Apple ID de l'app | `6761394820` |
| App Store | https://apps.apple.com/sn/app/coran-wolof/id6761394820 |
| Google Play | https://play.google.com/store/apps/details?id=com.saliouseck.wolofquran |
| Développeur | Saliou Seck, saliouseck2009@gmail.com |
| Langues des fiches | français, anglais, arabe |
| Appareils | iPhone et iPad (iOS 15 et plus), téléphones et tablettes Android |
| Modèle | gratuit, sans publicité, sans compte |

### Ce qui change pour les stores

1. **L'app peut envoyer des statistiques et des rapports de plantage** (Google Firebase : Analytics et Crashlytics), seulement si la personne accepte. Les fiches disent aujourd'hui « Aucune donnée collectée » : ce sera **faux** avec la 1.5.0.
2. **Un quiz**, que Saliou ouvre à distance par un interrupteur. Apple refuse les fonctions cachées (règle 2.5.19) : il doit être ouvert et décrit pendant la revue.
3. L'écoute sans téléchargement préalable, « Wolof seul », un nouveau lecteur, un fichier de sauvegarde.

### Calendrier proposé

| Quand | Phase |
|---|---|
| Dès maintenant | A : état des lieux et brouillons |
| Avant le 7 janvier 2027 | B : préparer l'essai, qui dure du 11 au 24 janvier |
| 25 janvier | C : envoi aux deux stores |
| Vers le 1er février | D : sortie, avant le Ramadan attendu vers le 8 février |

---

## 3. Phase A : dès maintenant, sans nouvelle version

- [x] **A1. État des lieux, sans rien modifier.** Relever pour chaque store :
  - les alertes, messages de règlement, contrats à accepter et dates limites ;
  - les langues de la fiche et les captures de chaque langue ;
  - l'URL de confidentialité, l'URL d'assistance, les mots-clés (App Store) ;
  - Google : la réponse à **« Public cible et contenu »**. Si une tranche d'âge de moins de 13 ans est cochée, **le signaler en premier** : la 1.5.0 contient Firebase Analytics, et la règle « Familles » de Google limite ces outils. Ne pas changer la réponse ;
  - Google : si la « Publication gérée » est activée ;
  - les pistes de test et les groupes TestFlight qui existent déjà.
- [x] **A2. Android Vitals** (Play Console → Qualité). Relever le taux d'ANR et de plantage de la 1.4.1. Pour comparer : la 1.4.0 avait 1,14 % d'ANR.
- [x] **A3. App Store Connect : créer le brouillon** de la version D1 (si D1 est rempli) et y coller les textes T1, T3 et T4 de l'annexe. La 1.4.1 reste en ligne sans changement.
- [ ] **A4. Google Play : ne rien enregistrer dans la fiche pour l'instant.** Une fois approuvée, une modification de la fiche devient visible même sans nouvelle version. La fiche se change en phase C.

## 4. Phase B : préparer l'essai avec 10 à 20 personnes

Avant : Saliou envoie le même build aux deux consoles. Les fichiers sont dans `build/store-1.5.0/` (hors de git) : `coran-wolof-1.5.0-23.aab` pour Google Play, et `coran-wolof-1.5.0-23.xcarchive` à ouvrir dans Xcode (Distribute App → App Store Connect). Le build 23 remplace le 22. Xcode doit d'abord être connecté au compte Apple (Settings, Accounts).

### B1. Google Play, test interne (100 personnes au plus)

- [ ] Tests → Test interne → liste de testeurs « Essai 1.5.0 ». **Les adresses Gmail viennent de Saliou.**
- [ ] Adresse de retour : `saliouseck2009@gmail.com`.
- [ ] Créer la release avec le build D2, nom `1.5.0 (D2)`, notes : texte T2.
- [ ] Contrôler les permissions du build (tâche C10, dernier point).
- [ ] S'arrêter avant le lancement. Une fois la release lancée par Saliou, lui donner le lien d'inscription. Ne l'envoyer à personne d'autre.

La déclaration « Sécurité des données » n'est pas exigée pour une version présente seulement en test interne.

### B2. TestFlight, groupe externe avec lien public

- [x] Informations de test : description de la bêta (texte T7), e-mail `saliouseck2009@gmail.com`, URL de confidentialité D5, connexion requise : **Non**.
- [x] Groupe externe « Essai 1.5.0 », lien public activé, limite de 30 testeurs.
- [ ] Ajouter le build, « Éléments à tester » : texte T8. Notes pour la revue bêta : texte T6.
- [ ] S'arrêter avant « Envoyer pour vérification ». Apple examine le premier build d'une version avant d'ouvrir le lien : prévoir quelques jours.

---

## 5. Phase C : préparer l'envoi

### Les deux préalables

- [x] **C1. Politique de confidentialité. Bloquant.** Ouvrir https://saliouseck2009.github.io/wolof_quran/confidentialite/ et vérifier trois choses : la page s'affiche, elle porte une date de mise à jour, elle cite Firebase. Puis la saisir dans les deux consoles, à la place de l'ancienne adresse (Google : `https://www.privacypolicies.com/live/65b14f41-1cbe-4e47-ab04-211ff84a8c42` ; Apple : `https://saliouseck2009.github.io/privacy-policy-site/`), un modèle général de février 2026 qui ne correspond pas à l'app.
  - Google Play : l'adresse telle quelle.
  - App Store, champ par langue : ajouter `?lang=fr`, `?lang=en` ou `?lang=ar`.
  - Si la page ne s'affiche pas, ne pas aller plus loin et le signaler.
- [x] **C2. Captures d'écran.** L'accueil, le lecteur et la page de statistiques changent dans la 1.5.0. Les nouvelles captures viennent du dossier D6 : `iphone`, `ipad`, `android` (téléphone) et `tablette`, chacun avec `fr`, `en` et `ar`, déjà numérotées dans l'ordre. Sept images par série.

| Emplacement | En ligne le 29 décembre | À faire |
|---|---|---|
| App Store, iPhone, français | 6 captures récentes (1.4.0) | remplacer par D6 |
| App Store, iPhone, anglais | 8 captures de l'ancienne interface | **remplacer, prioritaire** |
| App Store, iPad, français | 5 captures de l'ancienne interface | **remplacer, prioritaire** |
| App Store, iPad anglais et tout l'arabe | à relever | remplacer si anciennes |
| Google Play, téléphone | 6 captures récentes, les mêmes dans les trois langues | remplacer par D6 |
| Google Play, tablettes | 15 captures de l'ancienne interface | **remplacer, prioritaire** |

Tailles : iPhone 6,9" en 1320 × 2868, iPad 13" en 2064 × 2752, téléphone Android en 1080 × 1920, tablettes Android en 1600 × 2560 (les mêmes pour 7 et 10 pouces). Ne pas mettre une capture d'iPhone ou d'iPad sur Google Play. Garder l'ordre des numéros.

Les titres en arabe des captures ont été écrits par Claude : à faire relire avec les textes de l'annexe A.

### App Store Connect

- [x] **C3. Textes** de la version, en français, anglais et arabe : nouveautés (T1), texte promotionnel (T3), description (T4). La description **doit** être remplacée : l'actuelle dit « Aucune donnée personnelle n'est collectée ».
- [x] **C4. Mots-clés** : garder ceux qui existent et ajouter `quiz` si la limite de 100 caractères le permet.
- [x] **C5. Copyright** : `© 2027 Saliou Seck`.
- [ ] **C6. Confidentialité de l'app** : passer de « Données non collectées » à la déclaration ci-dessous. **Ce formulaire n'a pas de brouillon** (vu le 30 décembre) : chaque type de donnée se termine par « Publier », visible aussitôt. À faire le jour de l'envoi, avec l'accord de Saliou.

| Donnée à cocher | Finalité | Liée à l'identité | Suivi |
|---|---|---|---|
| Localisation → Localisation approximative | Analyses | Non | Non |
| Identifiants → Identifiant de l'appareil | Analyses | Non | Non |
| Données d'utilisation → Interaction avec le produit | Analyses | Non | Non |
| Diagnostics → Données de plantage | Analyses, Fonctionnalité de l'app | Non | Non |
| Diagnostics → Autres données de diagnostic | Analyses, Fonctionnalité de l'app | Non | Non |

  Ne rien cocher d'autre. La localisation approximative est le pays et la ville que Google déduit de l'adresse internet : l'app ne demande pas la position du téléphone.
- [x] **C7. Classification d'âge** : résultat attendu **4+**, inchangé. Si Apple pose de nouvelles questions : tout est « Non » ou « Aucun » (violence, jeux d'argent réels ou simulés, concours, achats aléatoires, contenu créé par les utilisateurs, messagerie, accès libre au web, publicité, contenu médical). Le quiz est gratuit, sans mise ni prix. Ne pas choisir « Conçu pour les enfants ». Si le résultat n'est pas 4+, s'arrêter.
- [x] **C8. Build et revue** : choisir le build D2 traité par TestFlight. Chiffrement : aucune question attendue ; sinon, l'app n'utilise que le chiffrement standard (HTTPS). Connexion requise : **Non**. Notes pour la revue : texte T6. Coordonnées : celles déjà saisies. Achats intégrés : aucun à joindre.
- [x] **C9. Sortie** : « Publier manuellement cette version » si D7 = oui. Publication progressive : désactivée, sauf avis contraire de Saliou.

### Google Play Console

- [ ] **C10. Release de production** : reprendre le build testé (« Promouvoir la release » depuis le test interne), nom `1.5.0 (D2)`, notes : texte T2. Déploiement proposé : 20 %. Contrôler les permissions dans le détail du bundle :
  - **attendues** : `INTERNET`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `VIBRATE`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `com.android.vending.BILLING`, et une permission interne « install referrer » de Google ;
  - **interdites** : `com.google.android.gms.permission.AD_ID`, tout accès aux photos, à la position, au micro ou à la caméra. Si l'une apparaît, s'arrêter et le signaler.
- [x] **C11. Publication gérée** : si D7 = oui, l'activer **avant** d'envoyer quoi que ce soit en revue. La version, la fiche et les déclarations sortiront ensemble, au clic de Saliou.
- [x] **C12. Fiche principale**, trois langues : description complète (texte T4, avec le remplacement indiqué). Noms inchangés. Brève description inchangée, sauf en français où il manque une espace après le tiret (texte T5).
- [x] **C13. Sécurité des données** : refaire le questionnaire.

| Question | Réponse |
|---|---|
| L'app collecte ou partage des données utilisateur | **Oui** |
| Données chiffrées en transit | **Oui** |
| Création de compte | L'app ne permet pas de créer un compte |
| Moyen de demander la suppression des données | **Oui**, par e-mail. Si une adresse web est demandée : `https://saliouseck2009.github.io/wolof_quran/confidentialite/#suppression` |
| Règles « Familles », examen de sécurité indépendant | Non |

| Type de donnée à cocher | Collectée | Partagée | Traitement éphémère | Obligatoire ou facultative | Finalité |
|---|---|---|---|---|---|
| Position → Position approximative | Oui | Non | Non | Facultative | Analyse |
| Activité dans l'app → Interactions avec l'app | Oui | Non | Non | Facultative | Analyse |
| Infos et performances → Journaux de plantage | Oui | Non | Non | Facultative | Analyse |
| Infos et performances → Diagnostics | Oui | Non | Non | Facultative | Analyse |
| Identifiants de l'appareil ou autres | Oui | Non | Non | Facultative | Analyse |

  « Partagée : Non », car Google Firebase traite ces données pour le compte de l'app. Ne rien cocher d'autre.
- [ ] **C14. Autres déclarations** (Contenu de l'application) :

| Déclaration | Réponse |
|---|---|
| Règles de confidentialité | D5 |
| **Identifiant publicitaire** | **Non** : l'app ne l'utilise pas, même avec Firebase |
| Publicités | Non, inchangé |
| Accès à l'application | Tout est accessible sans identifiants, inchangé |
| Service de premier plan | Lecture de contenus multimédias, justification : texte T9 |
| Classification du contenu | Inchangée (3 ans et plus). Si le questionnaire est redemandé : pas de violence, pas de jeux d'argent, pas d'échanges entre utilisateurs, pas d'achats |
| Public cible et contenu | Ne pas modifier. Voir la tâche A1 |
| Alarmes exactes, santé, finance, actualités, administration publique | Non |

- [ ] **C15.** S'arrêter à l'écran de vérification de la release.

## 6. Phase D : après la sortie, lecture seule

- [ ] **D-1.** Le jour même : ouvrir les deux fiches publiques. Vérifier la version, la description, les captures, et que la fiche ne dit plus « Aucune donnée collectée ».
- [ ] **D-2.** Pendant 7 jours : relever les plantages et ANR (Android Vitals, App Store Connect). Le seuil d'alerte de Google est de 0,47 % pour les ANR et de 1,09 % pour les plantages. Au-dessus, prévenir Saliou.
- [ ] **D-3.** Après 48 heures sans problème, proposer à Saliou de passer Google Play de 20 % à 100 %.
- [ ] **D-4.** Relever les nouveaux avis. Ne pas y répondre.

## 7. Rapport à rendre à chaque phase

1. Tâches faites, avec l'ancienne et la nouvelle valeur de chaque champ.
2. Tâches non faites, et pourquoi.
3. Alertes et questions des consoles, recopiées mot à mot.
4. La liste exacte des clics qui restent à Saliou.

## 8. Réservé à Saliou

- [ ] Remplir la partie 1, et envoyer les builds aux deux consoles.
- [x] (fait le 30 décembre) Mettre `"quiz_enabled": true` dans le fichier de configuration **avant l'essai et le laisser pendant la revue**. La version 1.4.1 ne lit pas cet interrupteur : rien ne change pour ses utilisateurs.
- [x] (fait le 30 décembre) Au même moment, ouvrir les récitateurs (D4) : `"audio_separate": true` et `"default_reciter": {"id": "husary", "mode": "arabic_wolof"}`. Les six voix sont dans la liste en ligne depuis le 30 décembre.
- [ ] Vérifier que les jeux ouverts à ce moment-là sont bien ceux des notes pour Apple (texte T6).
- [ ] Faire relire les textes arabes de l'annexe A par une personne qui lit bien l'arabe.
- [ ] Donner les adresses Gmail des testeurs et accepter les contrats éventuels.
- [ ] Cliquer : revue bêta de TestFlight, lancement du test interne, « Publier » dans Confidentialité de l'app, envoi en revue sur les deux stores, puis la sortie.

---

# Annexe A : textes à coller

## T1. App Store, nouveautés (4000 caractères au plus)

**Français**

```text
Nouveau : le Quiz (questions en français et en anglais)
• Une question du jour, 18 récits du Coran à découvrir en questions, et des manches rapides.
• Après l'écoute d'une sourate, quelques questions sur les versets entendus.
• Une révision qui vous repropose les questions manquées au bon moment.
• Un parcours pour apprendre le sens des sourates, avec « Comprendre ma prière » : Al-Fatiha et les dix dernières sourates.

Écouter plus simplement
• Touchez lecture et la sourate démarre : elle se télécharge pendant l'écoute, puis reste disponible sans connexion.
• « Wolof seul » : écoutez l'explication sans la récitation en arabe.
• Choisissez votre récitateur pour l'arabe, suivi de l'explication en wolof.
• Lecteur audio redessiné.
• Sans Wi-Fi, l'application indique combien de Mo vont être utilisés.

Aussi dans cette version
• « Ma lecture » compte maintenant les pages lues sans objectif.
• Sauvegardez votre progression dans un fichier, pour la retrouver sur un autre téléphone.
• Choix des versets à partager plus simple.
• Statistiques d'utilisation facultatives : rien n'est envoyé sans votre accord.
• Corrections et améliorations diverses.
```

**Anglais**

```text
New: the Quiz (questions in English and French)
• A question of the day, 18 stories from the Quran to explore through questions, and quick rounds.
• After listening to a surah, a few questions about the verses you heard.
• A review that brings back the questions you missed at the right time.
• A path to learn the meaning of the surahs, with "Understanding my prayer": Al-Fatiha and the last ten surahs.

Easier listening
• Tap play and the surah starts: it downloads while you listen, then stays available offline.
• "Wolof only": listen to the explanation without the recitation in Arabic.
• Choose your reciter for the Arabic, followed by the explanation in Wolof.
• Redesigned audio player.
• Without Wi-Fi, the app tells you how many MB will be used.

Also in this version
• "My reading" now counts the pages you read without a goal.
• Back up your progress to a file, to find it again on another phone.
• Choosing the verses to share is simpler.
• Optional usage statistics: nothing is sent without your agreement.
• Various fixes and improvements.
```

**Arabe** (à faire relire)

```text
جديد: الاختبار (الأسئلة بالفرنسية والإنجليزية)
• سؤال كل يوم، و18 قصة من القرآن تكتشفها عبر الأسئلة، وجولات سريعة.
• بعد الاستماع إلى سورة، بضعة أسئلة عن الآيات التي سمعتها.
• مراجعة تعيد إليك الأسئلة التي أخطأت فيها في الوقت المناسب.
• مسار لتعلّم معاني السور، مع «أفهم صلاتي»: الفاتحة والسور العشر الأخيرة.

استماع أسهل
• المس زر التشغيل فتبدأ السورة: تُنزَّل أثناء الاستماع ثم تبقى متاحة دون اتصال.
• «الولوفية فقط»: استمع إلى الشرح دون التلاوة العربية.
• اختر القارئ للتلاوة العربية، يليها الشرح بالولوفية.
• مشغّل صوت بتصميم جديد.
• دون Wi-Fi، يخبرك التطبيق بعدد الميغابايت التي ستُستهلك.

أيضًا في هذا الإصدار
• صفحة «قراءتي» تحتسب الآن الصفحات التي تقرؤها دون هدف.
• احفظ تقدّمك في ملف لتستعيده على هاتف آخر.
• اختيار الآيات للمشاركة أصبح أبسط.
• إحصاءات استخدام اختيارية: لا يُرسل شيء دون موافقتك.
• إصلاحات وتحسينات متنوعة.
```

## T2. Google Play, notes de version (500 caractères au plus par langue)

```xml
<fr-FR>
• Nouveau : le Quiz, avec une question du jour, 18 récits du Coran et une révision
• « Comprendre ma prière » : le sens des sourates
• Écoutez tout de suite : la sourate se télécharge pendant l'écoute
• « Wolof seul » : l'explication sans la récitation en arabe
• Choisissez votre récitateur
• Lecteur audio redessiné
• « Ma lecture » compte aussi les pages lues sans objectif
• Sauvegarde de votre progression dans un fichier
• Statistiques facultatives : rien n'est envoyé sans votre accord
</fr-FR>
<en-US>
• New: the Quiz (in English and French), with a question of the day, 18 stories from the Quran and a review
• "Understanding my prayer": the meaning of the surahs
• Listen right away: the surah downloads while you listen
• "Wolof only": the explanation without the recitation in Arabic
• Choose your reciter
• Redesigned audio player
• "My reading" also counts pages read without a goal
• Back up your progress to a file
• Optional statistics: nothing is sent without your agreement
</en-US>
<ar>
• جديد: اختبار (بالفرنسية والإنجليزية) فيه سؤال كل يوم و18 قصة من القرآن ومراجعة
• «أفهم صلاتي»: معاني السور
• استمع فورًا: تُنزَّل السورة أثناء الاستماع
• «الولوفية فقط»: الشرح دون التلاوة العربية
• اختر القارئ
• مشغّل صوت بتصميم جديد
• صفحة «قراءتي» تحتسب أيضًا الصفحات المقروءة دون هدف
• حفظ تقدّمك في ملف
• إحصاءات اختيارية: لا يُرسل شيء دون موافقتك
</ar>
```

## T3. App Store, texte promotionnel (170 caractères au plus)

```text
Nouveau : un quiz pour mieux connaître le Coran, l'écoute sans téléchargement préalable et le mode « Wolof seul ».
```

```text
New: a quiz to know the Quran better (in English and French), listening without downloading first, and the "Wolof only" mode.
```

```text
جديد: اختبار لمعرفة القرآن بشكل أفضل (بالفرنسية والإنجليزية)، والاستماع دون تنزيل مسبق، ووضع «الولوفية فقط».
```

## T4. Description (4000 caractères au plus, les deux stores)

**Français**

```text
Coran Wolof est une application de lecture du Saint Coran avec traduction audio en wolof. Elle s'adresse aux musulmans qui savent réciter l'arabe et souhaitent comprendre le sens des versets en wolof.

LIRE
• Les 114 sourates en texte arabe, avec traduction écrite au choix.
• Mode Mushaf page par page, comme le livre, avec coloration des règles de tajwid.
• Taille de police réglable, thème clair ou sombre.
• L'écran reste allumé pendant la lecture.

ÉCOUTER
• Traduction audio en wolof, verset par verset, par l'imam Assane Sarr.
• Écoute immédiate : la sourate se télécharge pendant l'écoute, puis reste disponible sans connexion.
• Mode « Wolof seul », sans la récitation en arabe.
• Lecture d'un verset, d'une plage de versets ou d'une sourate entière.
• Lecture en arrière-plan, avec les commandes sur l'écran verrouillé.

APPRENDRE AVEC LE QUIZ (en français et en anglais)
• Une question du jour et des manches rapides.
• 18 récits du Coran à découvrir en questions.
• Une révision qui vous repropose les questions manquées.
• Un parcours pour apprendre le sens des sourates, avec « Comprendre ma prière ».

PLANIFIER VOTRE KHATM
• Créez un objectif de lecture : choisissez une durée et un point de départ, l'application calcule le nombre de pages à lire chaque jour.
• Les pages lues sont validées automatiquement dans le Mushaf, ou à la main par page, Juz, Hizb ou sourate.
• Rappel quotidien à l'heure de votre choix.
• Page « Ma lecture » : pages lues, séries de jours, moyenne quotidienne et Khatm terminés.

RETROUVER ET PARTAGER
• Recherche par mots-clés dans le Coran.
• Signets pour retrouver vos versets préférés.
• Partage de versets en image ou en vidéo.
• Verset du jour sur l'écran d'accueil.
• Sauvegarde de votre progression dans un fichier, pour changer de téléphone.

RESPECT DE LA VIE PRIVÉE
L'application est gratuite, sans publicité et sans compte. Vos préférences, vos signets et votre progression sont enregistrés sur votre appareil. Des statistiques d'utilisation et des rapports de plantage ne sont envoyés que si vous l'acceptez, et vous pouvez changer d'avis à tout moment.

Interface disponible en français, en anglais et en arabe.
Texte du Coran : projet Tanzil.
```

**Anglais**

```text
Coran Wolof is an app for reading the Holy Quran with an audio translation in Wolof. It is made for Muslims who can recite Arabic and want to understand the meaning of the verses in Wolof.

READ
• All 114 surahs in Arabic text, with the written translation of your choice.
• Page-by-page Mushaf mode, like the printed book, with tajweed coloring.
• Adjustable font size, light or dark theme.
• The screen stays on while you read.

LISTEN
• Audio translation in Wolof, verse by verse, by Imam Assane Sarr.
• Listen right away: the surah downloads while you listen, then stays available offline.
• "Wolof only" mode, without the recitation in Arabic.
• Play a single verse, a range of verses or a whole surah.
• Background playback with lock screen controls.

LEARN WITH THE QUIZ (in English and French)
• A question of the day and quick rounds.
• 18 stories from the Quran to explore through questions.
• A review that brings back the questions you missed.
• A path to learn the meaning of the surahs, with "Understanding my prayer".

PLAN YOUR KHATM
• Create a reading goal: pick a duration and a starting point, and the app works out how many pages to read each day.
• Pages are validated automatically in the Mushaf, or manually by page, Juz, Hizb or surah.
• Daily reminder at the time you choose.
• "My reading" page: pages read, day streaks, daily average and completed Khatm.

FIND AND SHARE
• Keyword search in the Quran.
• Bookmarks to find your favourite verses again.
• Share verses as an image or a video.
• Verse of the day on the home screen.
• Back up your progress to a file, to move to another phone.

PRIVACY
The app is free, with no ads and no account. Your preferences, bookmarks and progress are stored on your device. Usage statistics and crash reports are only sent if you agree, and you can change your mind at any time.

Interface available in French, English and Arabic.
Quran text: Tanzil project.
```

**Arabe** (à faire relire)

```text
«قرآن ولوف» تطبيق لقراءة القرآن الكريم مع ترجمة صوتية بلغة الولوف. وهو موجَّه للمسلمين الذين يجيدون التلاوة بالعربية ويرغبون في فهم معاني الآيات بلغة الولوف.

القراءة
• السور الـ114 بالنص العربي، مع ترجمة مكتوبة من اختيارك.
• وضع المصحف صفحة بصفحة كما في المصحف المطبوع، مع ألوان أحكام التجويد.
• حجم خط قابل للتعديل، ومظهر فاتح أو داكن.
• تبقى الشاشة مضاءة أثناء القراءة.

الاستماع
• ترجمة صوتية بلغة الولوف آية بآية، للإمام أسان سار.
• استماع فوري: تُنزَّل السورة أثناء الاستماع ثم تبقى متاحة دون اتصال.
• وضع «الولوفية فقط»، دون التلاوة العربية.
• تشغيل آية واحدة أو نطاق من الآيات أو سورة كاملة.
• التشغيل في الخلفية مع أزرار التحكم على شاشة القفل.

تعلّم مع الاختبار (بالفرنسية والإنجليزية)
• سؤال كل يوم وجولات سريعة.
• 18 قصة من القرآن تكتشفها عبر الأسئلة.
• مراجعة تعيد إليك الأسئلة التي أخطأت فيها.
• مسار لتعلّم معاني السور، مع «أفهم صلاتي».

خطّط لختمتك
• أنشئ هدفًا للقراءة: اختر المدة ونقطة البداية، ويحسب التطبيق عدد الصفحات التي تقرؤها كل يوم.
• تُحتسب الصفحات المقروءة تلقائيًا في المصحف، أو يدويًا بالصفحة أو الجزء أو الحزب أو السورة.
• تذكير يومي في الوقت الذي تختاره.
• صفحة «قراءتي»: الصفحات المقروءة، سلاسل الأيام، المعدل اليومي والختمات المكتملة.

البحث والمشاركة
• بحث بالكلمات في القرآن.
• إشارات مرجعية للعودة إلى آياتك المفضلة.
• مشاركة الآيات على شكل صورة أو فيديو.
• آية اليوم على الشاشة الرئيسية.
• حفظ تقدّمك في ملف للانتقال إلى هاتف آخر.

الخصوصية
التطبيق مجاني، بلا إعلانات وبلا حساب. تُحفظ إعداداتك وإشاراتك المرجعية وتقدّمك على جهازك. لا تُرسل إحصاءات الاستخدام وتقارير الأعطال إلا إذا وافقت، ويمكنك تغيير رأيك في أي وقت.

الواجهة متاحة بالفرنسية والإنجليزية والعربية.
نص القرآن: مشروع تنزيل.
```

**Sur Google Play seulement**, remplacer la ligne sur l'écran verrouillé :

- Français : `• Lecture en arrière-plan, avec les commandes dans les notifications et sur l'écran verrouillé.`
- Anglais : `• Background playback with controls in the notification and on the lock screen.`
- Arabe : `• التشغيل في الخلفية مع أزرار التحكم في الإشعارات وعلى شاشة القفل.`

## T5. Google Play, brève description en français (80 caractères au plus)

```text
Lisez le Coran et écoutez le tafsir en wolof — Mushaf, audio, recherche, partage
```

## T6. Notes pour la revue d'Apple (4000 caractères au plus)

```text
Version 1.5.0 adds a quiz and simpler listening to our Quran reader.

NO ACCOUNT
There is no sign-up and no login. Everything is free. There are no ads and no in-app purchase in this version.

THE QUIZ
Home screen > "Quiz". The questions are in English and French: they follow the language of the app, and are in French when the app is in Arabic. The rest of the app is in French, English and Arabic. An internet connection is needed the first time, to download the questions.
Open during this review:
- Question of the day
- Stories of the Quran
- Quick round
- After listening, and Review
- Learn a surah, by reading or by ear in Wolof, with "Understanding my prayer"
- Guess the surah, and Memorization
- 3-life challenge, and Duel for two (two players on one phone)
- The 114 surahs: their numbers and names
There is no betting, no prize and no contact between users over the network.

FEATURES CONTROLLED BY OUR SERVER
The quiz is shown by a setting in a small configuration file on our side. It is on during your review and will stay on.
All the quiz games are open during your review, and so are the daily reminders and the invocations from the Quran: Home screen > "Your daily reminder". On a new install, this card shows the verse of the day until the quiz has been opened once and the app restarted.
A Ramadan look (colors, day of the month) appears on its own during Ramadan, expected around February 8, 2027.

LISTENING
Tap play on a surah: the audio downloads while it plays and is kept for offline use. "Wolof only" plays the translation without the Arabic recitation. The "audio" background mode keeps the Quran audio playing when the device is locked, with lock screen controls.

STATISTICS
At launch, the app asks whether the user agrees to send usage statistics and crash reports (Google Firebase Analytics and Crashlytics). Nothing is sent before a yes, the app works the same after a no, and the choice can be changed in Settings. No advertising identifier and no tracking.

NOTIFICATIONS
Only local notifications scheduled on the device: reading goal reminder and quiz reminder. There is no push server.

BACKUP FILE
Settings > "Backup of my progress" creates a file with the user's goals, bookmarks and quiz progress, and restores it. The user chooses where to keep it.

PERMISSION TEXTS
The app never uses the location, the camera, the microphone, the photo library or the music library. These texts exist only because included libraries (audio, video export, file picker) reference those system features.

SUPPORT THE PROJECT
Settings > "Support the project" opens a web page in Safari: https://saliouseck2009.github.io/wolof_quran/soutenir/
Contributions are optional and unlock nothing in the app. No payment takes place inside the app.
```

## T7. TestFlight, description de la bêta

```text
Coran Wolof : lire le Coran et écouter son explication en wolof. Cette version d'essai ajoute un quiz, l'écoute sans téléchargement préalable et un nouveau lecteur audio.
```

```text
Coran Wolof: read the Quran and listen to its explanation in Wolof. This test version adds a quiz, listening without downloading first and a new audio player.
```

## T8. TestFlight, éléments à tester

```text
• Ouvrez le Quiz et jouez dix minutes par jour.
• Écoutez une sourate sans la télécharger avant, puis « Wolof seul ».
• Dites-nous ce qui vous plaît, ce qui vous ennuie et ce que vous ne comprenez pas.
Cette version remplace l'application que vous avez déjà. Vos objectifs et vos signets restent.
```

```text
• Open the Quiz and play ten minutes a day.
• Listen to a surah without downloading it first, then try "Wolof only".
• Tell us what you like, what bores you and what you do not understand.
This version replaces the app you already have. Your goals and bookmarks stay.
```

## T9. Google Play, justification du service de premier plan (500 caractères au plus)

```text
The app plays the audio translation of the Quran. A media playback foreground service keeps the audio playing when the user leaves the app or locks the screen, and shows the media notification with play and pause, plus previous and next when the neighbouring surah is downloaded. The service starts only when the user starts playback and stops when the user closes the player.
```

Vidéo à joindre : `build/store-1.5.0/google-service-premier-plan.mp4` (hors de git, 68 s, version 20 réelle sur un téléphone simulé, son compris). Sur YouTube, en « Non répertorié », pas « Privé » : Google ne pourrait pas la voir.

- Titre : `Coran Wolof - media playback foreground service`
- Description : `Demo for Google Play review. Audio started by the user keeps playing when the app is in the background and when the screen is locked.`
