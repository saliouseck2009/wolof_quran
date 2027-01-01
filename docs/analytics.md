# Statistiques d'utilisation et plantages

Google Analytics et Crashlytics, projet Firebase `coran-wolof-app` (compte personnel de Saliou). Code : `lib/core/analytics/` et `lib/presentation/analytics/`.

## Règles

- **Rien n'est envoyé sans accord.** La question est posée à l'ouverture (`AnalyticsConsentPrompt`), la réponse se change dans Paramètres > Statistiques d'utilisation. Fermer la feuille sans répondre n'envoie rien et la question revient au lancement suivant.
- **Jamais de texte saisi** : recherche, nom d'un objectif, nom d'un joueur. Seulement des codes et des nombres. Jamais de montant ni d'identifiant publicitaire.
- Un événement renommé commence une nouvelle série dans les rapports : ajouter des noms, ne pas les changer.
- Toute nouvelle donnée envoyée doit être ajoutée ici, dans la politique de confidentialité (3 langues, dans l'app et dans `docs/confidentialite/` : un test compare les deux) et dans les déclarations des stores.

## Événements

| Nom | Quand | Paramètres |
| --- | --- | --- |
| `screen_view` | une page nommée s'affiche (pas les feuilles) | `firebase_screen` |
| `surah_open` | une sourate est ouverte en lecture (le temps passé n'est pas mesuré) | `surah`, `surah_code` |
| `mushaf_session` | le Mushaf est quitté, ou l'app passe en arrière-plan (5 s minimum) | `seconds`, `pages_read`, `with_goal` |
| `audio_start` | le tafsir commence à jouer | `surah`, `surah_code`, `reciter`, `mode` (`arabic_wolof`, `wolof`, `arabic`), `kind` (`surah`, `range`, `verse`) |
| `audio_progress` | pendant l'écoute : à une pause (10 s minimum), toutes les 5 minutes environ, à la fin d'un verset, puis à la fin de l'écoute | les mêmes, et `seconds` **depuis le `audio_progress` précédent** |
| `audio_session` | l'écoute se termine ou change de sourate | les mêmes, et `seconds` sans les pauses |
| `audio_surah_complete` | le dernier verset d'une sourate est écouté, même si des versets ont été sautés | `surah`, `surah_code`, `reciter`, `mode`, `verses` (versets différents écoutés jusqu'au bout depuis que la sourate a été lancée) |
| `audio_download_start` / `_success` / `_fail` | file de téléchargement | `surah`, `surah_code`, `reciter`, `update` (fin : remplace une sourate déjà sur le téléphone), `reason` (échec) |
| `goal_create` | objectif créé | `days`, `start_page`, `reminder` |
| `goal_complete` / `goal_abandon` / `goal_pause` | changement d'état | `pages_read`, `total_pages` |
| `goal_reminder` | rappel activé ou coupé | `enabled` |
| `quiz_start` | partie commencée ou reprise | `game`, `resumed` |
| `quiz_complete` | partie finie | `game`, `correct`, `answered`, `seconds` (Duel : `game`, `answered`) |
| `quiz_quit` | partie fermée avant la fin (pas mesuré pour le Duel) | `game`, `answered`, `questions` |
| `quran_search` | recherche terminée | `found`, `results`, `surah_shortcut` |
| `content_share` | feuille de partage fermée | `content` (`verse_image`, `verse_video`, `medal`, `reminder`, `invocation`, `app`), `status` |
| `support_action` | moyen de soutien touché | `method` (`wave`, `pi_spi`, `web_page`, `apple`) |
| `reminder_open` | notification touchée | `kind` (`reading`, `quiz`) |

`game` : `manche`, `revision`, `rapide`, `qdj`, `devine`, `ecoute`, `collection`, `epreuve`, `memorisation`, `defi`, `maitrise_exercice`, `maitrise_confirmation`, `maitrise_entretien`, `duel`.

Propriétés d'utilisateur : `app_language`, `theme_mode`, `reciter`, `translation`.

## Bien lire les chiffres

- **Temps d'écoute : additionner `audio_progress`, jamais `audio_session`, et jamais les deux.** `audio_session` n'arrive pas quand le système ferme l'app pendant une pause ; sa série est gardée pour comparer avec le passé.
- **Sourate écoutée en entier** : `audio_surah_complete` avec `verses` égal au nombre de versets de la sourate. Une écoute reprise au milieu, ou après une fermeture de l'app, en compte moins.
- **Trier par sourate** : utiliser `surah_code` (`s_002`). Dans une app, Google Analytics ne lit pas un nombre comme une dimension ([aide de Google](https://support.google.com/analytics/answer/14239696)).
- **Parties finies** : comparer `quiz_complete` aux `quiz_start` qui ont `resumed = 0`. Une partie reprise envoie un `quiz_start` de plus, et `quiz_quit` veut dire « page fermée », pas « partie abandonnée ».
- `seconds` de `quiz_complete` est le temps des réponses, pas le temps passé sur la page. Ne pas additionner les `seconds` d'événements différents.
- `pages_read` du Mushaf : pages restées affichées au moins 5 secondes. Une page revue compte de nouveau.
- `support_action` est un appui, pas un don. `content_share` ne prouve pas que le message est parti.
- Le premier `screen_view` après l'accord est la page affichée à ce moment ; les pages vues avant ne sont jamais envoyées.

Un paramètre n'apparaît dans les rapports de Google Analytics qu'une fois déclaré : Admin > Définitions personnalisées. Commencer par `surah_code`, `mode`, `kind`, `reciter`, `game`, `content`, `status`, `reason` en dimensions, `seconds` et `verses` en métriques.

Limites : une lecture en cours quand le système ferme l'app n'est pas comptée, et une écoute perd au plus ses 5 dernières minutes environ ; les événements hors ligne partent au retour du réseau, mais les plus anciens (72 h environ) peuvent être perdus.

## Vérifier

Seuls les builds de release envoient. Pour voir les événements en direct dans Firebase > DebugView :

```bash
fvm flutter run --dart-define=ANALYTICS=true
```

et, sur Android :

```bash
adb shell setprop debug.firebase.analytics.app com.saliouseck.wolofquran
```

**App « Quiz TEST »** : la construire avec `--dart-define=ANALYTICS=false`, et sans les plugins `google-services` et `crashlytics` dans la copie (son identifiant n'existe pas dans `google-services.json`).

## iOS

Firebase démarre avec `firebase_options.dart`, sans `GoogleService-Info.plist`. `ios/scripts/upload_crashlytics_symbols.sh` envoie les symboles à Crashlytics pendant une archive ; s'il échoue, il affiche un avertissement sans bloquer.

## Déclarations des stores

À saisir par Saliou, avant l'envoi de la version. « Lié à l'identité » : non (ni compte ni nom). « Suivi publicitaire » : non.

**Google Play, Sécurité des données** : l'app collecte des données, facultatives, chiffrées en transit, suppression sur demande par e-mail. Finalité : analyse.

- Activité dans l'app : interactions avec l'app
- Infos et performances : journaux de plantage, diagnostics
- Identifiants de l'appareil ou autres identifiants (identifiant d'installation)
- Position approximative (pays et ville déduits de l'adresse IP par Google Analytics)
- Identifiant publicitaire : l'app ne l'utilise pas

**App Store, Confidentialité de l'app** : finalité « Analyses », non lié à l'utilisateur, pas de suivi.

- Données d'utilisation : interaction avec le produit
- Identifiants : identifiant de l'appareil
- Diagnostics : données de plantage, autres données de diagnostic (déclarées par Firebase lui-même)
- Localisation approximative
