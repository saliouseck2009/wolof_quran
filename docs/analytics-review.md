**Revue de l’analytics — Coran Wolof**

L’intégration Firebase Analytics existe déjà et couvre une grande partie des actions principales. Le travail à privilégier est de fiabiliser les mesures, d’ajouter le contexte des parcours, puis de préparer leur exploitation dans GA4 et BigQuery. Ajouter des événements sans ces étapes donnerait davantage de données difficiles à interpréter.

Périmètre : revue du code Flutter, de la configuration native Android/iOS, du catalogue `docs/analytics.md`, des points d’instrumentation et des tests. Aucune modification du comportement de l’application ni de la configuration distante. Les dimensions GA4, l’export BigQuery, la rétention et les données réellement reçues en production n’ont pas été inspectés : leur configuration reste à vérifier dans la console. Les outils Firebase disponibles ici ne donnent pas accès aux rapports GA4.

**1. Ce qui est déjà en place**

- Service central `AnalyticsService`, implémentation Firebase et implémentation neutre pour les tests et les plateformes non prises en charge.
- Activation sur les builds release, surcharge possible avec `ANALYTICS`, accord explicite et retrait dans les paramètres.
- Collecte native initialement désactivée ; initialisation automatique Firebase retirée sur Android ; suivi automatique des écrans désactivé sur les deux plateformes.
- Événements de navigation, ouverture de sourate, lecture Mushaf, écoute, téléchargement, objectifs, quiz, recherche, partages et soutien.
- Propriétés de segmentation : langue de l’app, thème, récitateur et traduction.
- Crashlytics pour les erreurs et plantages. Les erreurs de téléchargement sont converties en codes courts dans Analytics.
- Tests des trackers, de l’observateur Bloc, de l’interface de consentement et de la cohérence des politiques de confidentialité.

La séparation des trackers et des fonctionnalités facilite l’extension. Conserver cette architecture ; compléter les observations automatiques par des appels explicites lorsque l’intention utilisateur ou le résultat métier ne peut pas être déduit d’un changement de Bloc.

**2. Constats à traiter avant de construire les indicateurs**

Les priorités P1 concernent la justesse des mesures ; P2 concerne leur interprétation et la robustesse de la collecte. Les constats suivants proviennent de la lecture du code, sauf les résultats de tests indiqués plus bas.

| Priorité | Constat et preuve | Conséquence | Amélioration proposée |
| --- | --- | --- | --- |
| P1 | `AudioAnalytics.onVerseCompleted`, `lib/core/analytics/audio_analytics.dart:63`, émet `audio_surah_complete` dès que le dernier verset est terminé. Aucun contrôle de couverture ni dédoublonnage par lecture dans ce tracker. | Atteindre la fin après un saut ou une reprise ne prouve pas que toute la sourate a été écoutée ; une répétition peut produire plusieurs événements. | Garder le sens historique de cet événement. Ajouter une mesure distincte de couverture, fondée sur les versets réellement terminés et un identifiant de lecture, avec une définition explicite du seuil. Utiliser `playbackRevision` pour dédupliquer localement ; prévoir un identifiant adapté si une continuité entre redémarrages est nécessaire. |
| P1 | `_end()`, `audio_analytics.dart:83`, publie la durée seulement quand `onAudio` change de sourate/récitateur/mode/type ou reçoit `null`. Une pause ne publie rien. | Une écoute mise en pause puis une fermeture du processus peut perdre toute sa durée, même si `audio_start` est déjà arrivé dans Firebase. | Ajouter des points de sauvegarde périodiques modérés et à la pause. Envoyer des deltas de temps, avec identifiant et numéro de segment, puis seulement le delta restant à la clôture. Ne jamais additionner ces deltas avec l’actuel total `audio_session`. Continuer à compter l’audio réellement joué en arrière-plan. |
| P1 | `AnalyticsBlocObserver.onCreate/onClose`, `lib/presentation/analytics/analytics_bloc_observer.dart:31` et `:67`, assimile création du Cubit à départ et fermeture du Cubit à `quiz_quit`. Une reprise produit un nouveau `quiz_start`. | `quiz_complete / quiz_start` n’est pas le taux d’achèvement des parties : une partie peut avoir plusieurs départs, et une sortie peut être suivie d’une reprise. | Distinguer partie logique et visite : identifiant de partie, identifiant de visite, reprise, sortie temporaire et abandon explicite. Mesurer l’achèvement par partie distincte et cohorte de départ. Ne pas interpréter une absence de fin comme un abandon certain. |
| P1 | `_onGame`, `analytics_bloc_observer.dart:135`, calcule `seconds` en additionnant `answer.durationMs` de la partie enregistrée. | Ce temps représente les réponses, éventuellement issues de plusieurs visites ; il ne représente pas le temps actif de la visite ou de l’écran de quiz. | Ajouter séparément `answer_seconds` et `active_seconds`, avec compteur de visite suspendu quand l’écran n’est pas visible. Documenter le périmètre de chaque durée et filtrer les agrégations par événement. |
| P2 | `AnalyticsNavigatorObserver` ne journalise qu’aux transitions de routes. `FirebaseAnalyticsService.logScreen`, `firebase_analytics_service.dart:71`, ignore les appels avant accord. Accepter la feuille ne réémet pas l’écran courant. | Au premier accord, l’accueil déjà affiché n’a pas de vue personnalisée correspondante jusqu’à la prochaine navigation. Les onglets d’une même route, notamment recherche/signets, sont également indifférenciés. | Mémoriser l’écran courant et le déclarer une fois après activation réussie, sans rejouer l’historique avant accord. Décrire les sous-vues utiles avec un code stable et éviter les doubles vues. |
| P2 | Les trackers audio/lecture/téléchargement maintiennent leur état même lorsque le service ignore les événements faute d’accord. | Si l’accord change pendant une activité, un événement terminal peut arriver sans départ correspondant, ou une durée peut inclure du temps antérieur à l’accord. | Relier les trackers aux transitions de consentement : couper et remettre à zéro leurs compteurs ; démarrer un nouveau segment à l’accord, sans récupérer l’historique. |
| P2 | `FirebaseAnalyticsService.setEnabled`, `firebase_analytics_service.dart:25`, positionne `_enabled` avant que `_start` réussisse ; `_run` absorbe les erreurs. `_stop` enchaîne Crashlytics puis Analytics sans isoler leurs échecs. | Une initialisation échouée laisse le service logiquement actif sans réessai par un second `setEnabled(true)`. Un échec d’arrêt de Crashlytics peut empêcher l’exécution de la désactivation Analytics. | Séparer consentement souhaité et état effectif, prévoir un réessai borné, désactiver indépendamment chaque SDK et tester les échecs partiels. Un retrait doit bloquer les nouveaux appels immédiatement, avant les écritures asynchrones. |
| P2 | `docs/analytics.md` ne liste pas `maitrise_exercice`, `maitrise_confirmation`, `maitrise_entretien`, présents dans `QuizSessionKind` et envoyés par l’observateur. | Un rapport construit sur les seuls jeux documentés peut exclure les nouveaux parcours. | Synchroniser le catalogue avec les valeurs réellement envoyées et ajouter une vérification du contrat. Garder les codes historiques. |

Autres limites de sens à afficher dans les rapports :

- `pages_read` du Mushaf provient de `PracticePageTimer`, qui valide une page après cinq secondes d’affichage. C’est une approximation d’exposition, pas une preuve de lecture. Une page revisitée peut être recomptée ; ne pas présenter cette somme comme des pages distinctes ou un pourcentage du Coran lu.
- `surah_open` mesure une ouverture de route, sans durée de lecture dans la vue détaillée. Le temps de lecture instrumenté concerne le Mushaf.
- `content_share` arrive au retour de la feuille système. Son statut ne prouve ni livraison ni lecture du contenu par le destinataire. Les erreurs de rendu qui précèdent la feuille ne produisent actuellement pas cet événement. `shareApp()` n’est pas instrumenté.
- `support_action` mesure un appui sur un moyen de soutien, pas un paiement confirmé.
- Les téléchargements représentent des tâches d’archives. Les propriétés `isUpdate`, `isSecondHalf` et `attemptCount` ne sont pas transmises : une action utilisateur peut entraîner plusieurs tâches, et les nouveaux téléchargements sont mélangés aux mises à jour.
- Le Duel a des paramètres de fin différents et aucun `quiz_quit`. Ne pas comparer directement tous ses ratios aux autres jeux.

**3. Données à ajouter, reliées à des décisions produit**

Les noms ci-dessous sont des propositions, pas des événements déjà implémentés. Prioriser les lignes qui répondent à une question que l’équipe suivra effectivement.

| Question à résoudre | Instrumentation proposée | Paramètres utiles | Décision rendue possible |
| --- | --- | --- | --- |
| Où les utilisateurs découvrent-ils une fonctionnalité et passent-ils à l’action ? | `feature_exposure`, `feature_select`, puis événements métier existants | `feature`, `entry_point`, `config_version` | Comparer les entrées accueil, liste, recherche, rappel, reprise et quiz. Une exposition doit correspondre à une fonctionnalité effectivement visible, pas à chaque reconstruction du widget. |
| Qu’est-ce qui empêche une première écoute ? | `audio_play_request`, `audio_play_result`, puis écoute qualifiée | `result`, `reason`, `startup_ms`, `source_type`, `mode`, `reciter`, `surah_code` | Distinguer absence d’intérêt, attente réseau, contenu indisponible et erreur du lecteur. `source_type` indique local/streaming/mixte/inconnu ; la connexion est une dimension distincte. |
| Quelle part de l’écoute est utile et continue ? | `audio_progress` par segments et événement d’écoute qualifiée | `listened_seconds_delta`, `coverage_bucket`, `end_reason` | Suivre les minutes, les longues écoutes, le recours au Wolof seul et les interruptions. Ne pas envoyer un événement par seconde. |
| La lecture hors Mushaf est-elle utilisée ? | `reading_session` | `reader_type`, `active_seconds`, `with_goal`, `entry_point` | Comparer Mushaf et vue détaillée avec la même définition de visibilité, tout en gardant les séries historiques. |
| Quels contenus de quiz posent problème ? | `quiz_answer`, éventuellement `quiz_help` | `question_id`, `pack_version`, `game`, `correct`, `response_ms`, `attempt_index`, `help_used` | Repérer des questions ambiguës, trop difficiles, ou des aides utiles. Séparer première réponse et nouvelle tentative. Identifiants de contenu vers BigQuery ; aucune réponse libre. |
| Les parcours de maîtrise fonctionnent-ils ? | `mastery_step_complete` et contexte sur les événements de quiz | `stage`, `content_type`, `step_code`, `pack_version` | Comparer découverte, confirmation et entretien, et mesurer le retour aux révisions. |
| Le téléchargement bloque-t-il l’usage ? | Enrichir les événements existants et distinguer demande utilisateur/tâche technique | `request_id`, `attempt_index`, `download_ms`, `bytes`, `is_update`, `archive_role`, `connection_type` | Mesurer temps d’attente, échecs et réussite après nouvelle tentative. Couvrir aussi les packs et extraits du quiz, qui ne passent pas tous par la file principale. |
| La recherche aide-t-elle à trouver du contenu ? | `search_result_open` après `quran_search` | `result_kind`, `result_rank_bucket`, `search_outcome`, `translation` | Mesurer recherche → ouverture et résultats vides, sans envoyer la requête. |
| Les rappels ramènent-ils vers une activité utile ? | `reminder_permission_result`, `reminder_setting`, `reminder_schedule_result`, puis `reminder_open` existant | `kind`, `status`, `reason`, `entry_point` | Distinguer refus système, rappel désactivé, échec de programmation et ouverture suivie de lecture/quiz. Une programmation réussie ne prouve pas l’affichage d’une notification locale. |
| Pourquoi un partage échoue-t-il ? | `share_request`, `share_result` | `content`, `format`, `stage`, `status`, `reason` | Séparer rendu, export et feuille système ; mesurer aussi le partage de l’app. Garder `content_share` pour sa série existante. |
| Les rappels et invocations sont-ils consultés ? | `content_open`, `content_favorite_action` pour ces contenus | `content_type`, `content_code`, `action`, `entry_point` | Comprendre la découverte, la consultation et le retour vers ces contenus. Ne pas appliquer cet événement aux signets de versets exclus par la politique actuelle. |
| Quelles campagnes apportent des utilisateurs actifs ? | Liens de campagne et attribution vérifiée par plateforme | codes de source, campagne et publication | Comparer les campagnes sur l’activation et le retour, puis rapprocher les agrégats des consoles des stores. Un lien UTM vers un store ne garantit pas sa continuité jusqu’à l’app, surtout sur iOS. |

Ne pas recopier les dimensions déjà fournies par le SDK : version d’application, plateforme, système et appareil sont à réutiliser après vérification de leur présence. La langue choisie dans l’app reste utile, car elle peut différer de celle du téléphone. Voir les [événements automatiques](https://support.google.com/analytics/answer/9234069) et le [schéma d’export](https://support.google.com/analytics/answer/7029846).

**4. Contrat de données et exploitation dans GA4**

Ajouter un petit contexte commun : `schema_version`, `entry_point`, et, lorsque pertinent, `config_version`/`pack_version`. Garder les propriétés utilisateur pour les préférences durables ; mettre le contexte de l’action dans l’événement pour connaître le réglage effectif au moment de l’action.

Prévoir des identifiants distincts de partie, de lecture et de demande de téléchargement pour relier les étapes. Ils doivent être pseudonymes, limités au besoin métier et jamais utilisés comme dimensions de reporting courantes. Conserver le consentement comme frontière et remettre à zéro ces identifiants au retrait. Sans compte, raisonner par installation observée : un changement de téléphone ou une réinstallation ne peut pas être fusionné de façon fiable.

Le service accepte aujourd’hui des noms et valeurs assez libres. Introduire des méthodes typées ou un schéma validé pour prévenir les paramètres mal nommés, les types incohérents et les textes accidentels. La conversion booléen → 0/1 est déjà présente. Pour les dimensions catégorielles, préférer des codes textuels stables : par exemple ajouter `surah_code = s_002` en conservant `surah = 2` pour l’historique et BigQuery. Google signale que les valeurs entières de paramètres ne sont pas interprétées comme dimensions personnalisées événementielles dans les apps. Voir la [documentation des dimensions](https://support.google.com/analytics/answer/14239696).

À vérifier/configurer dans GA4 :

- Dimensions événementielles prioritaires : `game`, `mode`, `kind`, `reciter`, `content`, `status`, `reason`, `entry_point`, `reader_type`, `surah_code`.
- Dimensions utilisateur pour les préférences déjà collectées, si elles servent aux rapports.
- Métriques personnalisées pour les durées, pages et scores, avec unités et filtres d’événements explicites. Un même paramètre `seconds` ne doit pas mélanger écoute et temps de réponse dans un total global.
- Événements clés correspondant à une valeur réelle : première activité qualifiée et, selon l’objectif produit, fin de partie ou progression. Un clic de soutien ne doit pas être défini comme un don.
- Séparation des environnements de développement et production, vérification des filtres de trafic et de DebugView.
- Paramètres de rétention, accès à la propriété, zone et durée de conservation des exports.

Les dimensions personnalisées nécessitent une déclaration pour leur exploitation dans les rapports ; elles ne deviennent pas immédiatement disponibles après création. Les limites documentées incluent 25 paramètres par événement et 25 propriétés utilisateur : les futurs événements doivent rester compacts. Voir les [limites de collecte](https://support.google.com/analytics/answer/9267744).

**5. BigQuery et tableau de bord**

Vérifier d’abord si la liaison existe ; sinon, préparer un export quotidien GA4 → BigQuery. Cela donne accès aux événements bruts et permet les analyses par partie, parcours et cohorte. Prévoir budgets, droits d’accès et conservation, puis connecter des tables agrégées à Looker Studio si un tableau de bord partagé est souhaité. Les coûts BigQuery dépendent du stockage et des requêtes ; le temps réel n’est pas nécessaire pour commencer. Voir la [documentation de l’export](https://support.google.com/analytics/answer/9358801).

Construire des tables séparées par grain : installation/jour, visite de quiz, partie de quiz, segment d’écoute et demande de téléchargement. Ne pas joindre directement tous les événements d’une installation entre eux : cela multiplierait artificiellement les lignes et les totaux. Dédupliquer les événements métier avec leurs identifiants, agréger les segments d’écoute une seule fois et recalculer les jours récents pour intégrer les remontées tardives hors ligne.

Proposition de première page de suivi :

| Indicateur | Définition proposée |
| --- | --- |
| Utilisateurs hebdomadaires ayant une activité utile | Installations consentantes distinctes avec au moins 60 secondes d’écoute effective, ou une page Mushaf affichée au moins cinq secondes, ou une réponse de quiz. Seuils initiaux à ajuster après observation. |
| Activation | Part des nouvelles installations observées qui atteignent une activité utile dans les 24 heures suivant leur première observation consentie. Ne pas présenter ce chiffre comme couvrant toutes les installations des stores. |
| Rétention J1/J7/J30 | Part d’une cohorte observée qui revient faire une activité utile exactement à J+1/J+7/J+30. Fixer le fuseau et distinguer ce calcul d’un retour dans une fenêtre de sept jours. |
| Écoute | Minutes effectives, médiane par lecture, répartition arabe/Wolof, démarrage réussi, latence p50/p95 et couverture. Ne pas utiliser la seule fin du dernier verset comme complétion intégrale. |
| Quiz | Parties distinctes démarrées puis achevées à horizon fixé, visites reprises, taux de première réponse correcte, aides utilisées et retour à la révision. Présenter séparément le Duel. |
| Lecture et objectifs | Temps visible par lecteur, pages exposées selon le seuil, objectifs créés puis terminés par cohorte, progression et reprise après pause. Comparer les utilisateurs avec/sans objectif comme association, sans conclure à une causalité. |
| Fiabilité | Réussite des demandes audio et téléchargements, motifs d’échec, temps d’attente, et indicateurs Crashlytics par version/OS. |
| Acquisition | Activations et retours J7 par campagne quand l’attribution est disponible ; volume attribué et volume inconnu affichés séparément. |

L’instrumentation actuelle permet déjà un premier suivi des volumes de fonctionnalités, des modes audio, des jeux, des recherches vides et des motifs d’échec des téléchargements. Les parcours détaillés, la couverture d’écoute et les indicateurs par partie demandent les ajouts décrits plus haut.

**6. Respecter le périmètre de collecte existant**

Les données concernent l’usage d’une app religieuse ; l’app l’explique déjà dans son consentement. Garder les exclusions actuelles : texte des recherches, noms d’objectifs/joueurs, signets et identifiants publicitaires. Ne pas ajouter de profil religieux ni d’identifiant permanent externe pour rapprocher les installations.

Chaque ajout de données doit suivre la règle de `docs/analytics.md` : mise à jour du catalogue, des textes de confidentialité dans les trois langues, des pages dans `docs/confidentialite/` et des déclarations des stores. Vérifier aussi les erreurs transmises telles quelles à Crashlytics : l’exclusion des textes dans les événements Analytics ne garantit pas qu’une exception ne contient jamais de texte utilisateur ou de chemin.

Les refus restent hors collecte ; aucune recommandation ne suppose l’envoi d’un événement de refus. Le taux global de consentement n’est donc pas directement calculable avec ce seul flux. Les statistiques portent sur les installations consentantes, avec un possible biais de sélection. Garder les totaux des stores comme référence agrégée distincte, sans prétendre relier chaque installation à GA4.

**7. Ordre de réalisation proposé**

1. **Fiabiliser les mesures existantes** : contrat des durées et fins de sourate, distinction partie/visite, transitions de consentement, robustesse du service et catalogue des jeux. Ajouter des tests ciblés sur ces cas avant de modifier le code.
2. **Rendre les données déjà collectées consultables** : vérifier la réception Android/iOS, déclarer les dimensions/métriques utiles, vérifier l’export quotidien BigQuery et construire les premiers rapports avec leurs limites actuelles.
3. **Comprendre les parcours et les blocages** : `entry_point`, exposition réelle des fonctionnalités, demandes/résultats audio, téléchargements et rappels, puis activation et rétention basées sur une activité utile.
4. **Approfondir le contenu et l’acquisition** : réponses de quiz par contenu/version, progression de maîtrise, recherche → ouverture, partage et campagnes. Retenir les événements qui servent une analyse suivie.

Pour valider une future implémentation : un parcours Android et iOS avant accord, après accord, après retrait puis nouvel accord ; pause/reprise audio, lecture en arrière-plan, fermeture du processus, recherche vide, reprise de quiz, changement de jour, échec/reprise de téléchargement et partage annulé. Vérifier noms, types, cardinalité et nombre d’événements dans DebugView, puis les agrégats dans GA4/BigQuery. Les possibilités de filtrage du trafic de test doivent être vérifiées ; ne pas supposer que DebugView suffit à l’exclure des exports. Voir [DebugView](https://firebase.google.com/docs/analytics/debugview).

**Vérification effectuée pendant cette revue** : les 27 tests existants passent avec la commande suivante. Ils vérifient le comportement local ; ils ne prouvent pas la réception dans Firebase ni la conformité des rapports distants.

```bash
.fvm/flutter_sdk/bin/flutter test \
  test/core/analytics/analytics_trackers_test.dart \
  test/presentation/analytics/analytics_bloc_observer_test.dart \
  test/presentation/analytics/analytics_consent_test.dart \
  test/presentation/privacy_policy_page_test.dart --reporter expanded
```
