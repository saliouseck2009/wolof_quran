# La maîtrise à l'oreille, en wolof (I4)

Demandée par Saliou le 26/12/2026, une fois les 6 236 versets découpés. **Codée le jour même, fermée à distance** (`oreille` dans `regles.json`). Elle prolonge `PROPOSITION-MAITRISE-SOURATE.md` : mêmes étapes, mêmes règles, même médaille.

## 1. Ce que la personne voit

Dans le parcours d'une sourate, deux façons d'apprendre : **« En lisant »** et **« À l'oreille »**.

| Moment | À l'oreille |
| --- | --- |
| **Première fois** | L'audio de la sourate se télécharge une fois ; son poids est affiché avant. La page s'ouvre toute seule à la fin. |
| **Découvrir** | Chaque verset se lit tout seul, récitation puis traduction en wolof. « Traduction seule » permet de n'entendre que le wolof. Le texte français reste sous le verset. |
| **S'exercer, premier sens** | On entend la traduction en wolof : « Quel verset est traduit ici ? », quatre versets en arabe. |
| **S'exercer, second sens** | On voit le verset : « Quelle est sa traduction en wolof ? », trois traductions à écouter. Toucher une ligne la fait entendre et la choisit ; un bouton valide. |
| **Confirmer, entretenir** | Un autre jour, premier sens seulement, comme en lisant. |
| **Après une réponse** | Le verset et sa traduction se réécoutent, pour la bonne réponse et pour l'erreur. |

## 2. Les choix faits, faciles à changer

- **Une seule médaille par sourate**, gagnée en lisant **ou** à l'oreille. Les deux chemins finis : une mention sur la page de la sourate et sur celle de la médaille, pas une seconde médaille.
- **Deux progressions séparées** : savoir un verset en lisant ne le donne pas à l'oreille.
- **Aucun réglage en plus** : le parcours s'ouvre du côté où quelque chose attend aujourd'hui, sinon du côté utilisé la dernière fois.
- **Trois traductions, et non quatre**, quand il faut les écouter : quatre serait long. Elles viennent toutes de la même sourate, sinon la voix ou le sujet donneraient la réponse.
- **La voix ne part pas toute seule** si un lecteur d'écran est actif : les deux voix se couvriraient.

## 3. Comment ça marche

- **Le son** : les petits fichiers du mode « Wolof seul » (`PROPOSITION-WOLOF-SEUL.md`), préparés sur le téléphone à partir de l'audio de la sourate. Le téléphone peut les effacer : ils sont redemandés à chaque ouverture.
- **Un ancien audio**, d'avant une correction, ne va pas avec la découpe : la page demande de le télécharger à nouveau au lieu de jouer un verset mal coupé.
- **La base ne change pas** : la clé `oreille:67:3` à côté de `verset:67:3` dans `quiz_mastery`. La sauvegarde la prend donc déjà.
- **Ouverture** : vague 3, `maitrise` **et** `oreille`. Fermée, la page est celle d'avant, sans le choix ; ce qui est appris reste enregistré.
- Aucune nouvelle dépendance. L'écoute passe par `QuizClipPlayer` et le même arbitre que les autres sons : elle arrête un tafsir en cours, et l'inverse.

## 4. Poids

De 0,2 à 105 Mo selon la sourate : An-Nas 0,6 Mo, Al-Mulk 6,4, Ya-Sin 14, Al-Baqara 102. Il n'y a pas de téléchargement par étape : l'audio d'une sourate est un seul fichier.

## 5. Vérifié, et pas encore

- Tests : règles, questions des 6 122 versets à savoir, lecteur, téléchargement, écrans. Toutes les pages aussi en sombre, en anglais, à six tailles d'écran et avec un grand texte.
- Émulateur Android, avec le vrai audio d'Al-Humaza : téléchargement, découverte, questions dans les deux sens, réponses justes et fausses, départ de la page qui coupe la voix.
- **Pas vérifié** : personne n'a écouté dans l'app si chaque voix est bien celle du verset affiché ; vrais téléphones, iPhone, longue sourate, appel pendant une question, TalkBack et VoiceOver.
