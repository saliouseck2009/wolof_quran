# Le petit serveur, chez Cloudflare

**Approche validée par Saliou, serveur codé et mis en ligne le 28/12/2026.** Premier vrai contrôle le même jour à 12 h 17 : les six voix sont lues en entier, 6 236 versets chacune, aucun verset manquant. L'app est branchée dessus dans le code (étape Q3, faite dans la session audio) ; reste l'essai sur les vrais téléphones (Q5).

| | Adresse |
| --- | --- |
| Vrai serveur | `https://coran-wolof-audio.coran-wolof.workers.dev/v1/recitations` |
| Serveur d'essai | `https://coran-wolof-audio-test.coran-wolof.workers.dev/v1/recitations` |

Le code est hors de ce dépôt : `~/perso/personal_projects/coran-wolof-serveur`. Son `README.md` explique chaque pièce et la mise en ligne.

Suite de `PROPOSITION-QURAN-FOUNDATION.md`, « Le petit serveur » (étapes Q1 et Q3).

## En bref

- Un seul programme chez Cloudflare (un « Worker »), avec sa petite base intégrée (un « Durable Object »). Offre gratuite.
- Il se réveille toutes les heures, et demande une fois par jour à Quran Foundation ce qui a changé. Après un échec, il réessaie six heures plus tard.
- L'app l'interroge une fois par jour et reçoit environ 2 Ko : l'adresse des fichiers de chaque voix, les versets retirés, les versets dont l'adresse a changé, et **combien de temps elle peut garder ses fichiers**.
- Aucun fichier audio, aucune donnée sur les personnes.
- Une vérification sur GitHub envoie un e-mail à Saliou si le contrôle ne se fait plus.

## Pourquoi cette approche

| Fait vérifié le 28/12 | Conséquence |
| --- | --- |
| Offre gratuite : 100 000 appels par jour, mais **10 ms de calcul** par appel et par réveil | Un Worker seul ne suffit pas pour lire la liste complète d'une voix |
| Liste complète d'une voix : 2 à 5 Mo, car elle contient aussi le minutage des mots. Lecture : 8 à 50 ms, sur une liste imitée, un peu plus grosse que la vraie | Il faut plus de calcul, au premier jour et quand Quran Foundation refait une liste |
| Durable Object : 30 secondes de calcul par appel, disponible dans l'offre gratuite, base comprise | C'est lui qui lit les listes et garde l'état |
| Quand un verset est supprimé, Quran Foundation envoie seulement un numéro de ligne | Il faut garder la liste « numéro, verset, adresse », pas seulement le jeton |
| Les serveurs de Cloudflare partagent leurs adresses avec d'autres clients, et la limite de Quran Foundation (300 demandes par minute) se compte par adresse | Un refus peut arriver sans faute de notre part : d'où les nouveaux essais, toutes les six heures |

Écartés :
- **KV** : deux endroits à tenir d'accord, sans régler le problème du calcul.
- **D1** : marcherait, mais le calcul resterait limité à 10 ms. La liste complète d'une voix arrive en un seul bloc : seuls les changements se lisent par pages.
- **R2** : demande un abonnement avec passage en caisse, même pour la partie gratuite.

**Prouvé le 28/12.** La documentation donne 30 secondes au Durable Object sans dire clairement que l'offre gratuite y a droit en entier. Le vrai serveur a lu les six listes complètes, l'une après l'autre, en moins d'une minute. Si cela cessait de marcher, la liste serait lue sur le Mac de Saliou et envoyée au serveur ; le contrôle du jour, très léger, resterait chez Cloudflare. Le contrat avec l'app ne changerait pas.

## 1. Ce qui tourne et ce qui est gardé

À chaque réveil (toutes les heures), pour chacune des six voix :

1. contrôle réussi il y a moins de 20 heures, ou échec il y a moins de 5 h 30 : ne rien faire ;
2. demander un jeton d'accès (valable une heure) ;
3. demander les changements depuis le dernier contrôle, toutes les pages ;
4. si une liste complète est demandée, la lire et remplacer l'ancienne ;
5. enregistrer **ensemble** les changements, le nouveau jeton de suivi et l'heure. En cas d'échec, rien ne bouge et on recommence six heures plus tard. Une voix jamais contrôlée est essayée toutes les heures.

Gardé, pour chaque voix : le jeton de suivi, l'heure du dernier contrôle réussi, et 6 236 lignes « numéro, verset, adresse ». Plus un journal des 90 derniers jours, utile si Quran Foundation demande des preuves.

**Protection** : si plus de 10 % des versets d'une voix disparaissent d'un coup, le serveur n'applique rien et prévient Saliou. Il confirme, ou la règle des sept jours s'applique.

| Voix | `id` | Numéro chez Quran Foundation |
| --- | --- | --- |
| Al-Husary | `husary` | 6 |
| Al-Minshawi (murattal) | `minshawi` | 9 |
| Abdul Basit (murattal) | `abdulbasit` | 2 |
| Alafasy | `alafasy` | 7 |
| As-Sudais | `sudais` | 3 |
| Ash-Shuraym | `shuraym` | 10 |

## 2. Le contrat entre l'app et le serveur

### La demande

`GET https://coran-wolof-audio.coran-wolof.workers.dev/v1/recitations`

- Sans paramètre ni identifiant. Toute autre adresse répond 404.
- L'adresse est écrite dans l'app, et remplaçable à distance par une nouvelle clé du Gist, `recitation_service_url` (décrite dans `docs/CONFIG-GIST.md`).

### La réponse

```json
{
  "version": 1,
  "generated_at": "2027-01-20T09:12:00Z",
  "source": "ok",
  "attention": [],
  "voices": [
    {
      "id": "husary",
      "qf_id": 6,
      "state": "ok",
      "checked_at": "2027-01-20T06:17:04Z",
      "keep_for_s": 594304,
      "url": "https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/{sss}{aaa}.mp3",
      "missing": ["2:3"],
      "other_urls": { "2:4": "https://verses.quran.foundation/Husary/v2/002004.mp3" }
    }
  ]
}
```

Les deux versets de l'exemple sont inventés.

| Champ | Sens |
| --- | --- |
| `version` | 1. Un changement qui casse l'app aurait une autre adresse, `/v2/` |
| `source` | `ok` ; `unreachable` : Quran Foundation ne répond pas ; `refused` : elle refuse notre clé |
| `attention` | pour Saliou seulement ; l'app l'ignore |
| `state` | `ok`, ou `removed` : la voix est retirée, et `url` est alors vide |
| `checked_at` | dernier contrôle réussi de cette voix |
| `keep_for_s` | **secondes pendant lesquelles l'app peut garder ses fichiers, à partir de maintenant** |
| `url` | adresse d'un verset : `{sss}` sourate et `{aaa}` verset, sur trois chiffres |
| `missing` | versets qui n'existent plus |
| `other_urls` | versets dont l'adresse ne suit pas `url` |

Une voix jamais contrôlée n'est pas dans la réponse. Le serveur envoie toujours l'état complet, jamais « ce qui a changé depuis » : un téléphone éteint pendant trois mois est à jour en une demande. Il ne connaît pas la taille des fichiers, Quran Foundation ne la donne pas : l'app la prend ailleurs.

### Limite connue : un MP3 changé à la même adresse

Le contrôle compare les **adresses**, pas le contenu des fichiers. Si Quran Foundation change un MP3 sans changer son adresse, l'app garde l'ancien. Leurs règles demandent le remplacement quand l'adresse change, pas dans ce cas.

Pour forcer un remplacement, Saliou ajoute `?v=2` à l'adresse du verset dans `other_urls`, avec le réglage `OVERRIDES` (partie 6). Leurs deux serveurs audio acceptent cet ajout (vérifié le 28/12). L'app doit donc comparer l'adresse **entière**, `?` compris.

### Calcul de `keep_for_s` par le serveur

| Situation | Valeur |
| --- | --- |
| `source` vaut `ok` | sept jours, moins le temps écoulé depuis `checked_at`, jamais sous 0 |
| `unreachable` (pas de réponse, erreur 5xx, 429) | sept jours : leurs règles permettent de garder tant qu'ils sont injoignables. Seulement si notre dernier essai a moins de 24 heures ; sinon, c'est notre réveil qui est arrêté, et le temps court |
| `refused` (401, 403, clé refusée) ou erreur chez nous | comme `ok` : le temps court |

### Quand l'app demande

- À l'ouverture et au retour dans l'app, si la dernière réponse date de plus de 24 heures, et si une voix de Quran Foundation est choisie ou a des fichiers sur le téléphone.
- Après un échec : au plus une fois par heure. Attente maximale : 10 secondes, sans bloquer l'écran.

### Ce que l'app fait de la réponse

Pour chaque fichier, l'app note **l'adresse d'où il vient**. Pour un fichier collé avec le wolof, elle note toutes les adresses qu'il contient.

| Cas | L'app |
| --- | --- |
| `state` vaut `removed` | efface tous les fichiers de la voix, collés compris, et ne la propose plus |
| le verset est dans `missing` | efface son fichier et ceux qui le contiennent ; il n'est plus joué |
| l'adresse du verset n'est plus celle notée | efface tout de suite, puis reprend le nouveau fichier selon le réglage des données mobiles |
| rien de tout cela | garde, et note l'heure de la réponse et `keep_for_s` |
| la voix manque dans la réponse, ou `state` est inconnu | n'efface rien, le temps de cette voix continue de courir |
| réponse illisible, `version` inconnue, code autre que 200 | comme un serveur en panne |

L'app ignore les champs qu'elle ne connaît pas.

### Quand le temps est écoulé

Le temps est écoulé quand l'heure de la réponse plus `keep_for_s` est passée. Si l'horloge du téléphone a reculé avant l'heure de la réponse, on fait comme si le temps était écoulé.

1. L'app redemande au serveur. Bonne réponse : on repart.
2. Échec : l'app demande un verset au serveur audio de Quran Foundation (en-tête seul).
   - **Il ne répond pas** : pas d'internet. Tout est gardé et jouable.
   - **Il répond** : internet marche, notre serveur non. Les fichiers sont effacés, l'écoute directe continue.

**Aucun effacement pour cause de délai sans ce test juste avant.** Pendant le test, l'app écoute en direct, pas le vieux fichier.

Une app jamais ouverte ne peut rien vérifier : elle le fait dès l'ouverture, avant de jouer un fichier gardé. Un fichier que la personne n'a pas demandé à garder part toujours sept jours après son arrivée, quoi que dise le serveur.

## 3. Les pannes

| Panne | Ce qui se passe |
| --- | --- |
| Quran Foundation injoignable | Un essai toutes les six heures. Les fichiers restent. E-mail après 48 heures |
| Un réveil manqué | Le suivant le rattrape, une heure après |
| Contrôles en échec chez nous | `keep_for_s` diminue. E-mail après 48 heures, donc cinq jours pour réparer |
| Notre serveur ne répond plus | Les fichiers vivent encore jusqu'à sept jours après le dernier contrôle, puis sont effacés si internet marche |
| Limite gratuite atteinte | Cloudflare répond par une erreur jusqu'à minuit UTC, sans rien facturer. L'app réessaie plus tard |
| Pas d'internet sur le téléphone | Tout est gardé, vérification au retour |
| Quran Foundation refuse la clé | E-mail. Sept jours, puis effacement |

La limite gratuite permet environ 100 000 téléphones par jour, à une demande chacun.

## 4. Clés et abus

- `QF_CLIENT_ID` et `QF_CLIENT_SECRET` sont des secrets Cloudflare, tapés par Saliou. Jamais dans un fichier, le Gist, l'app ou un message.
- Droit demandé à Quran Foundation : `content.sync.read` seulement. Il suffit (vérifié le 28/12). L'app chez Quran Foundation doit être créée **dès le départ** en « Backend/server app » : une app mobile à qui on ajoute une clé ne reçoit pas ce droit (`invalid_scope`). La bonne est « Coran Wolof Serveur ».
- L'adresse est publique : une clé dans l'app se lirait. Quelqu'un peut donc épuiser la limite d'un jour. Il lui faudrait tenir sept jours de suite pour gêner les fichiers gardés, et l'écoute directe marcherait toujours. Pas d'autre protection au départ.
- La réponse ne contient ni les listes de Quran Foundation, ni leurs minutages : ce n'est pas une copie de leurs données.
- Rien n'est gardé sur les personnes, et les journaux d'appels sont éteints. L'adresse internet du téléphone passe par Cloudflare, comme pour tout site : une phrase à ajouter à la politique de confidentialité.
- Clé divulguée : en créer une autre chez Quran Foundation, et les prévenir sous 24 heures (leurs règles, 3.2).

## 5. Où vit le code

- **Un nouveau dépôt GitHub privé, `coran-wolof-serveur`.** Séparé de l'app, qui est publique. Il ne contient aucun secret non plus.
- Privé aussi pour l'alerte : dans un dépôt public, GitHub éteint les vérifications planifiées après 60 jours sans activité.
- Mise en ligne depuis le Mac, par une commande que Claude Code prépare et que Saliou lance. Rien ne part tout seul.
- L'adresse gratuite en `workers.dev` suffit pour commencer. Cloudflare conseille un nom de domaine pour un service important : la clé du Gist permettra d'en changer sans passer par les stores.

## 6. Essais et alertes

Deux serveurs, avec le même code : `coran-wolof-audio-test` (environnement de test de Quran Foundation, sourates 1 et 2) et `coran-wolof-audio`.

Au premier contrôle, le serveur d'essai n'a accepté que deux voix, Al-Husary et Alafasy. Les quatre autres sont en `big_change` : la liste reçue était trop incomplète. Les essais sur les téléphones se font donc avec ces deux voix.

Leur service ne permet pas de provoquer un changement. On le remplace donc par :
- des tests automatiques avec de fausses réponses : verset changé, supprimé, liste refaite, voix retirée, refus, panne, réponse vide ;
- un réglage `OVERRIDES` dans Cloudflare, qui force un état. Exemple : `{"husary":{"missing":["2:3"]}}`. Il sert à essayer sur les vrais téléphones, et plus tard à **retirer une voix en une minute** si Quran Foundation le demande.

Avant la sortie, sur les deux téléphones avec le serveur de test :
1. verset retiré, verset changé, voix retirée ;
2. mode avion au-delà du délai : tout reste ;
3. serveur coupé et internet présent au-delà du délai : tout s'efface, l'écoute directe marche.

Le délai de sept jours est réduit à cinq minutes sur le serveur de test, avec `{"husary":{"keep_for_s":300}}`. Ensuite, le vrai serveur tourne au moins sept jours avant l'envoi aux stores.

**Alerte** : une fois par jour, GitHub lit la réponse du serveur. Il échoue, et GitHub envoie un e-mail à Saliou, si le serveur ne répond pas, si un `checked_at` a plus de 48 heures, ou si `attention` n'est pas vide. Cette vérification est hors de Cloudflare : elle marche même si tout Cloudflare est en panne.

## Ce que Saliou doit faire

Fait le 28/12 : compte et app chez Quran Foundation, compte Cloudflare, clés, mise en ligne des deux serveurs, dépôt privé, alerte (e-mail d'échec reçu, puis vérification réussie).

L'ancienne app « Coran Wolof » est archivée dans la console de Quran Foundation. Il ne reste rien à faire de son côté pour le serveur.

## Message à Quran Foundation : pas envoyé

Décision de Saliou, le 28/12/2026. Leurs règles et leur FAQ, relues le même jour, répondent déjà à deux des trois questions prévues :
- un serveur qui fait Content Sync, avec des téléphones mis à jour au moins tous les sept jours : permis ;
- une vidéo d'un verset, avec le crédit : permise.

**Risque accepté** : leurs règles ne parlent pas d'un fichier qui colle leur récitation et notre wolof, et réservent ce qui n'est pas permis clairement. S'ils le refusaient un jour, l'app lirait les deux sons l'un après l'autre, sans les coller ; le serveur ne changerait pas. Contact : `developers@quran.com`.

## Sources, lues le 28/12/2026

- Cloudflare : [limites des Workers](https://developers.cloudflare.com/workers/platform/limits/), [prix](https://developers.cloudflare.com/workers/platform/pricing/), [réveils planifiés](https://developers.cloudflare.com/workers/configuration/cron-triggers/), [limites](https://developers.cloudflare.com/durable-objects/platform/limits/) et [prix des Durable Objects](https://developers.cloudflare.com/durable-objects/platform/pricing/), [KV](https://developers.cloudflare.com/kv/platform/limits/), [D1](https://developers.cloudflare.com/d1/platform/pricing/), [R2](https://developers.cloudflare.com/r2/get-started/), [workers.dev](https://developers.cloudflare.com/workers/configuration/routing/workers-dev/)
- Quran Foundation : [règles](https://api-docs.quran.foundation/legal/developer-terms/), [Content Sync](https://api-docs.quran.foundation/docs/tutorials/content-sync/getting-started/), [suivi](https://api-docs.quran.foundation/docs/tutorials/content-sync/client-flow/), [listes complètes](https://api-docs.quran.foundation/docs/tutorials/content-sync/full-copies-and-recovery/), [clés](https://api-docs.quran.foundation/docs/quickstart/manual-authentication/), [limites](https://api-docs.quran.foundation/docs/quickstart/rate-limits/), [questions fréquentes](https://api-docs.quran.foundation/docs/tutorials/faq/)
- GitHub : [vérifications planifiées](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows), [e-mails](https://docs.github.com/en/actions/concepts/workflows-and-actions/notifications-for-workflow-runs)
