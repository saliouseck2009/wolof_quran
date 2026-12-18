# Proposition du bloc R · Rappels et invocations

Statut : **à valider par Saliou avant tout code R1**. Cette proposition couvre R1 du brief de phase 4 : migration de la base vers la version 8 et remplacement conditionnel de l'entrée de l'accueil. Elle ne modifie aucun code. La base et l'accueil sont des parties communes de l'application ; aucune implémentation ne commencera avant validation.

## 1. Base version 8 et remise à zéro

La migration est additive. DatabaseHelper.schemaVersion passera de 7 à 8 et QuizSchema.createVersion8 sera appelée à la création puis dans onUpgrade pour chaque base dont oldVersion < 8. Les tables v1 à v7 et les données de lecture restent intactes.

La table proposée est reminder_cards :

| Colonne | Type / contrainte | Usage |
| --- | --- | --- |
| id | TEXT PRIMARY KEY | Identifiant stable du pack : rappel:<id> ou invocation:<id> |
| kind | TEXT NOT NULL | rappel ou invocation |
| viewed_at | INTEGER | Dernière vue, en millisecondes UTC ; nul si jamais vue |
| kept_at | INTEGER | Mise en favori, en millisecondes UTC ; nul si non gardée |
| daily_date | TEXT | Date locale YYYY-MM-DD du rappel choisi pour l'accueil |
| updated_at | INTEGER NOT NULL | Date de dernière écriture |

Un index sur (kind, viewed_at) sert à l'ordre du fil. Un index unique partiel sur daily_date garantit un rappel par jour. La ligne est créée seulement quand la carte est sélectionnée, affichée comme vue ou gardée ; le contenu du pack reste la source de vérité et n'est pas dupliqué dans la base.

La migration sera testée depuis une base v7 réelle et sur une création neuve en v8. Elle ne supprime ni ne renomme aucune table. La remise à zéro du quiz ne touche jamais reminder_cards : elle efface uniquement la progression du quiz selon son contrat existant. Les favoris et l'historique survivent au redémarrage, à une mise à jour de contenu et à « recommencer le quiz ».

## 2. Dépôt, packs et capacités

Les packs existants restent la source :

- rappels : 499 cartes avec id, sourate, plage de versets, type, thèmes, titre, arabe, français et contexte ;
- invocations : 71 cartes avec références, qui, thème, titre, textes du verset et de l'invocation, contexte.

Le dépôt de rappels et d'invocations sera dans les sous-dossiers reminders des couches domain et data. Il combinera une source de packs vérifiés avec l'accès à reminder_cards. Le cas d'usage du rappel du jour recevra une horloge et la date locale injectées ; aucune notification ni ouverture automatique ne sera ajoutée.

Ajouter à QuizFeature :

- reminders('rappels', {'rappels', 'invocations'}) ;
- invocations('invocations', {'invocations'}).

Les deux capacités rejoindront QuizFeatures.appCapabilities et requiredPackIds(). Le pack rappels entraîne le chargement des deux packs ; le pack invocations reste aussi déclarable seul. L'affichage dépend ensuite des règles distantes, de jeux.rappels.langues et de la présence vérifiée des packs. Un pack absent ou invalide conserve l'ancienne carte.

L'onglet Invocations n'apparaît que si la capacité, le pack et la règle distante sont disponibles. Une capacité compilée ne force jamais une activation distante.

## 3. Rappel du jour et ordre du fil

Le premier affichage de l'accueil pour une date locale cherche daily_date = aujourd'hui. Si la ligne existe, son identifiant est réutilisé toute la journée. Sinon l'algorithme :

1. élimine les cartes de type mise_en_garde ;
2. élimine les thèmes utilisés par les rappels des trois jours précédents ;
3. privilégie les cartes jamais vues ;
4. tire une carte de façon déterministe pour la date et le contenu installé ;
5. si toutes les cartes admissibles ont été vues, reprend les plus anciennement vues, avec la variation de thème autant que possible ;
6. écrit la sélection dans une transaction, avec contrainte unique et reprise sûre en cas de lectures concurrentes.

Le fil commence par le rappel du jour, puis les cartes jamais vues en variant les thèmes, puis les cartes vues les plus anciennement. Une carte compte comme vue après deux secondes d'affichage continu ; le préchargement et un défilement rapide ne comptent pas. Les invocations utilisent le même stockage et la même règle de vue dans leur onglet.

## 4. Intégration dans HomePage

DailyReminderCubit et ReminderHomeEntry vivront dans les sous-dossiers reminders. HomePage choisira l'entrée ou DailyInspirationCard sans contenir la logique de sélection.

L'entrée « Ton rappel du jour · thème · sourate début-fin · Ouvrir » est affichée seulement si la règle rappels est active, si la langue est activée dans jeux.rappels.langues, si le pack de cette langue est installé et vérifié, et si une carte a été sélectionnée. Sinon l'ancienne carte reste affichée et inchangée ; l'absence d'une langue ne laisse pas d'espace vide.

Pendant un Ramadan daté, SeasonalThemeCubit conserve la carte du Ramadan en première position et l'entrée du rappel apparaît juste en dessous. Hors Ramadan, l'entrée remplace la carte « Verset du jour ». Elle ne s'ouvre jamais automatiquement.

Fichiers hors quiz envisagés, limités à cette tâche :

- lib/data/datasources/database_helper.dart : version 8 et migration ;
- lib/service_locator.dart : dépôt, horloge et cubit ;
- lib/core/navigation/app_routes.dart : route du fil si nécessaire ;
- lib/presentation/views/home_page.dart : choix de l'entrée ou de l'ancienne carte.

DailyInspirationShareModal, BookmarkCubit et les notifications ne changent pas.

## 5. Dessin de l'entrée

Il n'y a pas de nouvelle maquette. L'entrée réutilise le shell de DailyInspirationCard : même couleur issue de homeCardColor, mêmes coins de 24 points, même padding et même hiérarchie typographique. La capture de référence disponible est [iPhone-01-Accueil.png](/Users/saliouseck/perso/personal_projects/flutter_projects/wolof_quran/store_screenshots/app-store-iphone-6.9/iPhone-01-Accueil.png).

L'entrée compacte conserve le libellé doré, remplacé par « Ton rappel du jour », la pastille douce avec la référence, une ligne de thème et le titre, puis une zone tactile « Ouvrir ». Elle ne recopie pas le long arabe ni la traduction et ne reprend pas les actions audio, partage et nouveau verset : ces actions appartiennent au fil. Elle garde les couleurs, le rayon, la typographie et les espacements à 320 points et avec police agrandie.

La carte saisonnière garde son dessin actuel. Une capture avant/après sur simulateur contrôlable sera ajoutée au point d'arrêt A ; aucun build n'a été lancé depuis le dépôt pour cette proposition.

## 6. Multilingue

Les textes d'interface appartiennent aux ARB de l'application, pas au pack du quiz. Clés minimales :

| Clé | Usage |
| --- | --- |
| dailyReminderTitle | Ton rappel du jour / Your daily reminder / تذكيرك اليومي |
| dailyReminderOpen | Ouvrir / Open / فتح |
| dailyReminderTheme | Thème / Theme / الموضوع |
| dailyReminderReference | Référence / Reference / المرجع |
| dailyReminderFeedTitle | Rappels / Reminders / تذكيرات |
| dailyReminderInvocationsTab | Invocations / Quranic supplications / أدعية قرآنية |
| dailyReminderKeep | Garder / Keep / حفظ |
| dailyReminderUnkeep | Retirer des rappels / Remove / إزالة |
| dailyReminderLoading | Chargement du rappel / Loading reminder / جار تحميل التذكير |
| dailyReminderUnavailable | Rappel indisponible / Reminder unavailable / التذكير غير متاح |

Les packs deviennent sensibles à la langue : rappels.<locale>.json et invocations.<locale>.json, avec fr, en et ar. Le schéma reste identique ; les champs localisés sont titre, thème, qui, contexte et les traductions. Le texte coranique arabe reste ar. En arabe, la carte montre le texte coranique sans traduction ; en anglais, elle utilise la traduction anglaise sélectionnée dans les réglages.

Une langue n'est activée dans jeux.rappels.langues qu'après relecture. Si son pack ou une clé manque, le repli est l'ancienne DailyInspirationCard, sans mélange de langues. Les titres, thèmes, qui, contexte et invocations partielles en anglais et en arabe seront produits en R9 et marqués à relire.

## 7. Tests et risques

Tests R1 : migration v7 vers v8 et création neuve ; survie de reminder_cards après remise à zéro, redémarrage et mise à jour ; même rappel toute la journée et nouveau le lendemain avec horloge injectée ; jamais vues, thèmes variés, exclusion de mise_en_garde et plus anciennes quand tout est vu ; règle coupée, langue non activée, pack absent ou invalide ; Ramadan avec deux cartes ; français, anglais, arabe et repli ; entrée à 320 points et police ×2 ; ouverture du fil sans ouverture automatique.

Risques : 495 des 499 rappels ne sont pas encore relus et le code ne les filtre pas ; la relecture reste une action de Saliou. Les écritures concurrentes et le fuseau local doivent être couverts par transaction et tests. Une carte supprimée d'un pack conserve sa ligne mais doit être affichée comme indisponible jusqu'à décision produit. La migration et HomePage touchent tous les utilisateurs et ne doivent jamais être confondues avec la remise à zéro du quiz.

## Validation demandée

Merci de valider ou corriger la table v8 et sa conservation, les capacités et le chargement des packs, Q5 et Q6, les conditions HomePage et Ramadan, le dessin compact, les ARB et le repli, ainsi que les recommandations appliquées faute de réponse à Q3 bis, Q6, Q7, Q8 et Q10. Aucun code R1 ne commencera avant cet accord.
