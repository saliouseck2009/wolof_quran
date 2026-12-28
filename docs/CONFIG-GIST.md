# Le Gist de configuration

Un seul fichier en ligne, `support_config.json`, commande plusieurs choses dans l'app sans passer par les stores. Cette fiche dit ce que fait chaque champ et ce qu'on peut y écrire.

- **Le lire** : https://gist.githubusercontent.com/saliouseck2009/e0ef3cffe91ba33e27f0b5c1825a11f0/raw/support_config.json
- **Le modifier** : ouvrir le Gist sur GitHub avec le compte `saliouseck2009`, bouton « Edit ».
- **Quand l'app le voit** : à son lancement, puis au plus une fois par heure quand on y revient. GitHub peut montrer l'ancien fichier pendant environ 5 minutes.
- **Sans connexion** : l'app garde la dernière valeur reçue.

## En un coup d'œil

| Je veux… | J'écris | Depuis |
|---|---|---|
| Ouvrir le quiz | `"quiz_enabled": true` | prochaine version |
| Proposer les récitateurs | `"audio_separate": true` | prochaine version |
| Choisir la voix des nouveaux utilisateurs | `"default_reciter": {"id": "husary", "mode": "arabic_wolof"}` | prochaine version |
| Revenir à « Télécharger d'abord » | `"auto_download": false` | prochaine version |
| Éteindre l'habillage du Ramadan | dans `seasonal_theme`, `"enabled": false` | 1.4.1 |
| Fermer le soutien sur iPhone | `"ios_support_enabled": false` | 1.4.1 |

« Prochaine version » : les personnes restées en 1.4.1 ou avant ne voient aucun changement.

## Le quiz et l'audio

### `quiz_enabled`

| Valeur | Effet |
|---|---|
| `true` | « Quiz » apparaît sur l'accueil |
| `false` ou absent | le quiz est caché |

Les jeux à l'intérieur du quiz s'ouvrent ailleurs, un par un : voir `docs/quiz/A-FAIRE-SALIOU.md`, partie 3.

### `auto_download`

| Valeur | Effet |
|---|---|
| `true` ou absent | toucher ▶ suffit, l'app va chercher l'audio toute seule |
| `false` | il faut télécharger la sourate avant de l'écouter, comme en 1.4.1 |

C'est un frein de secours. Normalement, on n'y touche pas.

### `audio_separate`

| Valeur | Effet |
|---|---|
| `true` | le Coran et le wolof sont proposés à part : on peut choisir un récitateur |
| `false` ou absent | tout le monde a l'ancien audio d'Imam Sarr |

- Ceux qui écoutent déjà Imam Sarr gardent leur réglage : rien ne change pour eux.
- Remettre `false` arrête les nouveaux téléchargements. Chacun garde les sourates déjà sur son téléphone.
- Avant d'ouvrir : ton essai sur les deux téléphones. Notre petit serveur est en marche.

### `recitation_service_url`

L'adresse de notre petit serveur, qui dit à l'app quelles récitations de Quran Foundation ont été retirées ou changées. À écrire seulement si le serveur déménage.

| Valeur | Effet |
|---|---|
| absent | l'app demande au vrai serveur, dont l'adresse est dans l'app |
| une adresse `https://…` | l'app demande à cette adresse |

Une mauvaise adresse fait effacer, au bout de sept jours, les récitations gardées sur les téléphones connectés.

### `default_reciter`

La voix de quelqu'un qui n'a encore rien choisi ni écouté. Sert seulement si `audio_separate` est à `true`.

| Partie | Valeurs possibles |
|---|---|
| `id` | `"husary"` : Mahmoud Khalil Al-Husary. `"minshawi"`, `"abdulbasit"`, `"alafasy"`, `"sudais"`, `"shuraym"` : les cinq autres récitateurs. Aucun des six n'est encore dans le catalogue : tant qu'il n'y est pas, l'app prend Imam Sarr. `"imamsarr"` : Imam Sarr, avec son wolof seulement |
| `mode` | `"arabic_wolof"` : l'arabe, puis le wolof. `"arabic"` : l'arabe seul. `"wolof"` : le wolof seul, pour `imamsarr` uniquement |

Absent ou mal écrit : l'app prend la première voix du catalogue. D'autres `id` s'ajouteront avec les prochains récitateurs.

## L'habillage du Ramadan

### `seasonal_theme`

```json
"seasonal_theme": {
  "id": "ramadan",
  "enabled": true,
  "start": "2027-02-08",
  "end": "2027-03-09",
  "eid_end": "2027-03-11"
}
```

| Partie | Valeurs possibles |
|---|---|
| `id` | `"ramadan"`, la seule saison qui existe |
| `enabled` | `true` : l'habillage suit les dates. `false` : éteint partout. Obligatoire |
| `start` | premier jour de jeûne, pour les premiers qui commencent |
| `end` | dernier jour de jeûne, à ajouter quand il est annoncé. Absent : l'app compte 30 jours |
| `eid_end` | dernier jour des vœux de Korité. Absent : pas de vœux de Korité |

- Les dates s'écrivent toujours année-mois-jour : `"2027-02-08"`. Les deux jours sont compris.
- Une seule date mal écrite, et tout l'habillage reste éteint.
- Sans `start`, l'habillage s'allume tout de suite.

## La page « Soutenir le projet »

### Sur Android

| Champ | Ce qu'on y met |
|---|---|
| `wave_url` | l'adresse de paiement Wave |
| `wave_label` | le texte du bouton, par exemple `"Wave"` |
| `pi_spi_qr_data` | le contenu du QR code PI-SPI |
| `pi_spi_text` | le code PI-SPI à copier |

### Sur iPhone

| Champ | Valeurs possibles |
|---|---|
| `ios_support_enabled` | `true` ou absent : la page propose le site de soutien. `false` : elle ne le propose plus |
| `ios_support_url` | l'adresse de ce site, normalement `"https://saliouseck2009.github.io/wolof_quran/soutenir/"` |

### Les messages

`message_fr`, `message_en`, `message_ar` : le texte de la page, en français, en anglais et en arabe.

Un champ absent garde le texte ou l'adresse écrits dans l'app.

### `enabled`

**Ce champ ne fait rien.** L'app le lit, mais aucune page ne s'en sert : `"enabled": false` ne cache pas la page de soutien. À ne pas confondre avec `ios_support_enabled`, ni avec `enabled` dans `seasonal_theme`, qui marchent.

## Écrire des explications dans le Gist

Les vrais commentaires (`//` ou `#`) sont interdits : l'app ne pourrait plus lire le fichier. Mais elle ignore les champs qu'elle ne connaît pas, dans toutes les versions. On peut donc écrire l'explication dans un champ qui commence par `_aide`.

À coller juste après la première accolade `{` :

```json
"_aide": "Toutes les explications : docs/CONFIG-GIST.md dans le projet",
"_aide_quiz_enabled": "true = le quiz apparait sur l'accueil ; false = il est cache",
"quiz_enabled": false,
"_aide_auto_download": "true = ecouter sans telecharger ; false = telecharger d'abord",
"auto_download": true,
"_aide_audio_separate": "true = on peut choisir un recitateur ; false = Imam Sarr, comme avant",
"audio_separate": false,
"_aide_default_reciter": "id : husary, minshawi, abdulbasit, alafasy, sudais, shuraym ou imamsarr ; mode : arabic_wolof, arabic, ou wolof (imamsarr seulement)",
"default_reciter": {"id": "husary", "mode": "arabic_wolof"},
"_aide_seasonal_theme": "enabled : true ou false ; dates en annee-mois-jour, par exemple 2027-02-08",
```

Ces lignes ne changent rien dans l'app : tout y est à sa valeur de départ.

## Les erreurs qui cassent tout

| Erreur | Ce qu'il faut |
|---|---|
| `"quiz_enabled": "true"` | `true` et `false` sans guillemets |
| `"quiz_enabled": True` | tout en minuscules |
| une virgule après le dernier champ | pas de virgule avant `}` |
| une virgule oubliée entre deux champs | une virgule à la fin de chaque ligne, sauf la dernière |
| des guillemets « » ou “ ” | seulement les guillemets droits `"` |
| `// un commentaire` | un champ `_aide…` |

Si le fichier est mal écrit, l'app ne se bloque pas : elle garde sa dernière bonne version. Mais ton changement n'arrive pas.

**Vérifier après chaque modification.** Attends 5 minutes, puis lance cette commande. Si elle affiche le fichier, il est bien écrit ; si elle affiche une erreur, elle donne le numéro de la ligne.

```bash
curl -s https://gist.githubusercontent.com/saliouseck2009/e0ef3cffe91ba33e27f0b5c1825a11f0/raw/support_config.json | python3 -m json.tool --no-ensure-ascii
```

## Pour le code

Lecture : `lib/data/datasources/remote_config_service.dart`, et `lib/core/config/` (`support_config.dart`, `seasonal_theme_config.dart`, `default_reciter_config.dart`). Un champ ajouté dans le code s'ajoute aussi ici.
