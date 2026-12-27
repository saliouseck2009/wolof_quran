# Où commence le wolof : résultat

État au 26 décembre 2026. Les 114 sourates sont traitées, et chaque lot a été validé à l'écoute par Saliou.

## Versets par lot

| Lot | Versets | Coupés | Sans coupe |
|---|---|---|---|
| Al-Fatiha | 7 | 7 (100 %) | 0 |
| Juz Amma (78 à 114) | 564 | 564 (100 %) | 0 |
| Sourates 50 à 77 | 1042 | 1042 (100 %) | 0 |
| Sourates 19 à 49 | 2380 | 2380 (100 %) | 0 |
| Sourates 2 à 18 | 2243 | 2243 (100 %) | 0 |
| **Total** | **6236** | **6236 (100 %)** | **0** |

Tous les versets ont une coupe. 1 009 ont été écoutés, les autres reposent sur l'accord des mesures.

Les 352 versets que la méthode laissait sans coupe ont été vérifiés un par un par Saliou le 26 décembre : `proposer.py` propose une ou plusieurs coupes, `verifier.py` construit les pages `extraits/verifier-1.html` à `-4.html`.

## Ce que Saliou a écouté

| Date | Versets | Résultat |
|---|---|---|
| 24 déc. | 100 versets du Juz Amma, tirés au hasard | 100 bons |
| 24 déc. | 106 coupes : 100 versets des sourates 50 à 77 tirés au hasard, 59:17 et 5 coupes d'Al-Fatiha avancées | 106 bonnes |
| 24 déc. | 5 versets d'une page d'essai (sourates 52 à 68) | 5 bons |
| 25 déc. | 150 versets des sourates 19 à 49 : 100 où toutes les mesures concordent, 50 où une seule hésite | 150 bons (44:37 noté « arabe entendu » par erreur de touche) |
| 26 déc. | 100 versets des sourates 2 à 18, tirés au hasard | 100 bons |
| 26 déc. | 60 coupes qui reposent surtout sur le deuxième juge, dans tout le Coran | 60 bonnes |
| 26 déc. | Versets restants, page 1 : 78 coupes proposées, vérifiées une par une | 78 bonnes |
| 26 déc. | Versets restants, page 2 : 97 versets | 89 premières propositions bonnes, 6 fois une autre, 2 coupes déplacées par Saliou |
| 26 déc. | Versets restants, page 3 : 73 versets | 62 premières propositions bonnes, 4 fois une autre, 7 coupes déplacées par Saliou |
| 26 déc. | Versets restants, page 4 : 104 versets, dont 8 où l'arabe revient au milieu | 82 premières propositions bonnes, 17 fois une autre, 5 coupes déplacées par Saliou |
| 26 déc. | À revoir 1 : 32 coupes retirées, 9 longs silences, 4 déjà acceptés | 6 des 32 étaient fausses et sont corrigées, les 4 sont confirmés |
| 26 déc. | À revoir 2 : 56 coupes retirées | 40 commençaient trop tard, souvent d'une syllabe (0,3 s), et sont corrigées |
| 26 déc. | À revoir 3 : 13 écarts de 0,2 à 0,4 s | la coupe la plus tôt est bonne pour les 13 |
| 26 déc. | À revoir 4 : 24 écarts de 0,2 à 0,6 s | 17 coupes livrées confirmées, 7 avancées, de 0,3 s au plus |

Tous sont dans `reference.json` (1009 versets).

Les 352 versets des quatre pages ont été vérifiés un par un. Pour 258 d'entre eux, les deux méthodes tombaient au même endroit : 2 seulement étaient faux (7:64 et 61:14).

Pour les autres versets, ces écoutes sont des tirages : quelques mauvaises coupes peuvent rester. Une erreur signalée se corrige en écrivant la bonne coupe dans `reference.json`, puis `voix.py conclude`.

## La méthode

1. **Les pauses** (`voix.py`) : chaque creux du son est une coupe possible.
2. **La voix** (`voix.py`) : le programme apprend seul à distinguer la récitation du wolof, puis juge chaque bout de son entre deux pauses.
3. **Les mots** (`reconnaitre.py`) : un modèle qui connaît le Coran vérifie que le verset est récité avant la coupe, et pas après. Il tourne sur l'ordinateur, rien n'est envoyé.
4. **Un deuxième juge** (`arbitre.py`) : un petit réseau, avec ses propres mesures, cherche la coupe sans voir la première.

Une coupe est livrée si tout concorde, si une seule mesure hésite mais que le deuxième juge trouve la même coupe, si elle vient du deuxième juge et que les mots ne la contredisent pas, ou si Saliou l'a validée.

Dans l'ordre : `couper.py fetch`, `voix.py decide`, `reconnaitre.py`, `arbitre.py judge`, `voix.py conclude`, `voix.py borrow` (essaie la coupe du deuxième juge là où la nôtre est refusée, puis refaire `reconnaitre.py` et `conclude`), `proposer.py between` (écarte les coupes où les deux mesures ont de la voix entre elles, puis encore `reconnaitre.py` et `conclude`), puis `ecouter.py` pour une page d'écoute au hasard, ou `verifier.py` pour vérifier verset par verset.

## Erreurs trouvées et corrigées

- Premier mot en wolof coupé dans environ 4 % des versets des sourates 50 à 77 : les pauses y sont très courtes. Trouvé par contrôle avant l'écoute, corrigé par le point 2 (chaque bout de son jugé seul) et le point 4.
- Al-Fatiha : les premières coupes des versets 1, 4, 5, 6 et 7 commençaient 1,4 à 2,4 s trop tard. Remplacées après écoute.
- Sourates 2 et 3 : l'enregistrement est différent (stéréo, voix plus proche de la parole). Le deuxième juge a dû apprendre ces deux sourates à part (`arbitre.py learn debut 2 3`).
- Surtout dans la sourate 7 : la première coupe tombait parfois avant le dernier mot du verset. La coupe du deuxième juge la remplace.
- L'inverse, surtout dans les sourates 2 et 3 : le deuxième juge coupe parfois avant le dernier mot arabe. Vu grâce aux corrections de la page 2 (2:95, 3:175). Les 32 coupes livrées qui ont de la voix entre les deux mesures ont été retirées et réécoutées : 6 étaient fausses (2:132, 2:282, 3:3, 3:67, 8:67, 8:73).
- Surtout dans la sourate 7 : le deuxième juge coupe parfois trop tard, après le début du wolof. Vu grâce aux corrections de la page 3 (7:102, 7:105, 7:109). Les 56 coupes livrées où il hésite sur le passage entre les deux mesures ont été retirées et réécoutées : 40 étaient trop tardives.
- Même défaut, en plus petit : 5 coupes jamais écoutées ont été avancées de 0,2 à 0,4 s selon la règle tirée de ces verdicts (38:19, 38:48, 74:38, 77:15, 77:37). Pour 8 autres, l'écart de 0,2 à 0,3 s n'était pas tranché. Saliou a confirmé la coupe la plus tôt pour les 13. Les 24 derniers écarts du même type (0,2 à 0,6 s), livrés avec la coupe la plus tardive, ont été écoutés : 17 étaient bons, 7 ont été avancés. Il ne reste aucun cas de ce type non écouté.
- Le cas inverse (76 versets jamais écoutés où il peut rester un bout de son arabe) ne dépasse pas 0,3 s et ne retire aucun mot wolof : laissé tel quel.

## Fichiers audio qui contiennent le mauvais verset

Le début de chaque fichier des 114 sourates a été comparé au texte.

- **Sourate 17** (fichiers 53 à 103 décalés d'un verset) : archive remplacée par Saliou le 25 décembre. Vérifié, chaque fichier contient son verset.
- **17:52** (contenait aussi le verset 53) : corrigé par Saliou le 26 décembre, vérifié et coupé.
- **46:11** et **83:27** (copies des versets 12 et 36) : archives remplacées par Saliou le 26 décembre. Vérifié, et les deux versets sont coupés.
- **26:106** (sans wolof), **19:87, 29:39, 55:42, 55:47 et 85:20** (plusieurs versets) : fichiers remplacés par Saliou le 26 décembre. Vérifié, chacun contient son verset, et les six sont coupés. Ces six coupes n'ont pas été écoutées.
- **25:27** : la récitation finit par le premier mot du verset 28. Coupe vérifiée par Saliou.

## Sourates 28, 35 et 83

Saliou a corrigé les archives le 24 décembre. Elles ont maintenant un fichier par verset. Avant, l'audio était décalé à partir de 28:27 et de 35:18.

## Le wolof seul

`isoler.py` écrit la traduction en wolof sans la récitation, dans `extraits/wolof-seul/` (hors de git) : un mp3 par verset et un par sourate, 25 h en tout, environ 700 Mo pour chaque série. Fait le 26 décembre pour les 114 sourates. Les 6 236 fichiers ont été comparés à l'original : même son, bon instant, rien d'autre que du silence retiré à la fin. À refaire si une coupe change. L'imam a donné son accord, et ces fichiers se partagent librement (Saliou, 26 décembre).

## À savoir avant d'utiliser ces coupes dans l'app

- **Un audio déjà téléchargé peut être l'ancien.** Douze sourates ont été remplacées (9, 11, 17, 19, 26, 28, 29, 35, 46, 55, 83 et 85) et l'app les propose à nouveau, sans obliger. Une coupe ne vaut que pour le fichier mesuré : l'app compare les durées, à 0,1 seconde près.
- **L'app ne lit pas `debuts-wolof.json`.** Après toute correction d'une coupe, lancer `exporter.py`, qui écrit `assets/audio/wolof_cuts_imamsarr.json`.

## Jouer une coupe sur un téléphone

Mesuré le 26 décembre : démarrer au milieu du mp3 ne suffit pas, le début du premier mot peut rester muet jusqu'à 0,1 seconde. `recopier.py` écrit un petit mp3 qui commence au bon échantillon, sans réencoder : aucun écart sur un émulateur Android ni avec le moteur audio d'Apple. L'app fait la même chose dans `lib/core/utils/mp3_cutter.dart`. Les chiffres sont dans [PROPOSITION-WOLOF-SEUL.md](../PROPOSITION-WOLOF-SEUL.md). Reste à écouter sur de vrais téléphones.
