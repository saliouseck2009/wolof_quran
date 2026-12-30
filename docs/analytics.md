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
| `surah_open` | une sourate est ouverte en lecture | `surah` |
| `mushaf_session` | le Mushaf est quitté, ou l'app passe en arrière-plan (5 s minimum) | `seconds`, `pages_read`, `with_goal` |
| `audio_start` | le tafsir commence à jouer | `surah`, `reciter`, `mode` (`arabic_wolof`, `wolof`, `arabic`), `kind` (`surah`, `range`, `verse`) |
| `audio_session` | l'écoute se termine ou change de sourate | les mêmes, et `seconds` sans les pauses |
| `audio_surah_complete` | le dernier verset d'une sourate est écouté | `surah`, `reciter`, `mode` |
| `audio_download_start` / `_success` / `_fail` | file de téléchargement | `surah`, `reciter`, `reason` (échec) |
| `goal_create` | objectif créé | `days`, `start_page`, `reminder` |
| `goal_complete` / `goal_abandon` / `goal_pause` | changement d'état | `pages_read`, `total_pages` |
| `goal_reminder` | rappel activé ou coupé | `enabled` |
| `quiz_start` | partie commencée ou reprise | `game`, `resumed` |
| `quiz_complete` | partie finie | `game`, `correct`, `answered`, `seconds` (Duel : `game`, `answered`) |
| `quiz_quit` | partie fermée avant la fin (pas mesuré pour le Duel) | `game`, `answered`, `questions` |
| `quran_search` | recherche terminée | `found`, `results`, `surah_shortcut` |
| `content_share` | feuille de partage fermée | `content` (`verse_image`, `verse_video`, `medal`, `reminder`, `invocation`), `status` |
| `support_action` | moyen de soutien touché | `method` (`wave`, `pi_spi`, `web_page`, `apple`) |
| `reminder_open` | notification touchée | `kind` (`reading`, `quiz`) |

`game` : `manche`, `revision`, `rapide`, `qdj`, `devine`, `ecoute`, `collection`, `epreuve`, `memorisation`, `defi`, `duel`.

Propriétés d'utilisateur : `app_language`, `theme_mode`, `reciter`, `translation`.

Limites : une écoute ou une lecture en cours quand le système ferme l'app n'est pas comptée ; les événements hors ligne partent au retour du réseau, mais les plus anciens (72 h environ) peuvent être perdus.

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
