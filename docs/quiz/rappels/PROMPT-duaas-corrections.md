# Prompt : appliquer les décisions sur les invocations

Tu reprends `docs/quiz/rappels/duaas.json` (76 cartes). Tu as accès aux outils Quran.ai. N'écris aucun texte coranique de mémoire.

Saliou a tranché les 28 cartes « à discuter ». Applique exactement ces décisions.

## 1. Retirer (6 cartes)

Supprime ces cartes du fichier :

| Carte | Raison |
| --- | --- |
| 3:35 | Choix de Saliou |
| 3:36 | Choix de Saliou (commence en milieu de phrase) |
| 7:149 | Constat de regret, pas une demande adressée à Allah |
| 12:92 | Parole de Youssouf à ses frères, pas adressée à Allah |
| 20:45 | Crainte exprimée, sans demande |
| 68:32 | Espoir des propriétaires du jardin, pas une invocation |

## 2. Corriger (1 carte)

Remplace la carte **26:87-89** (Ibrahim, elle commence par « et ne me couvre pas… ») par une carte **26:83-85**, l'invocation d'Ibrahim qui commence par « Seigneur, accorde-moi sagesse… ».
- `qui` : « Ibrahim ».
- Choisis le thème dans la liste fermée.
- Le titre est unique, de 3 à 7 mots.
- `ar_invocation` et `fr_invocation` sont des extraits exacts de `ar_verset` et `fr_verset`.

## 3. Ajouter (2 cartes, en exception à la limite de 4 versets)

- **113:1-5** (Al-Falaq) : la sourate entière.
- **114:1-6** (An-Nas) : la sourate entière.

Pour ces deux cartes :
- `qui` : « enseignée au Prophète » ;
- `theme` : `protection` ;
- `ar_invocation` et `fr_invocation` reprennent le texte complet ;
- ajoute `"exception_longueur": true`.

## 4. Garder (21 cartes) : passer de `a_discuter` à `ok`

2:250 · 3:26-27 · 4:75 · 5:118 · 7:89 · 12:33 · 14:35-36 · 18:24 · 19:18 · 23:26 · 23:93-94 · 26:117-118 · 26:169 · 27:44 · 28:21 · 38:41 · 39:46 · 40:27 · 44:20 · 54:10 · 71:28

Pour **5:118** (parole de ‘Isa au Jour dernier) et **38:41** (Ayyub), vérifie qu'un `contexte` d'une phrase, selon Ibn Kathir, est présent. Ajoute-le s'il manque.

Ne modifie pas les 48 cartes déjà au statut `ok`.

## Ce que tu rends

- `docs/quiz/rappels/duaas_v2.json` : 72 cartes attendues (76 − 6 retirées − 1 remplacée + 1 nouvelle + 2 ajoutées), toutes au statut `ok`.
- Un court rapport `docs/quiz/rappels/rapport-duaas-v2.md` qui liste ce qui a changé.

## Contrôles

- 72 cartes, aucune au statut `a_discuter`.
- Les ids et les titres sont uniques.
- `ar_invocation` est contenu dans `ar_verset`, et `fr_invocation` dans `fr_verset`.
- Aucun passage ne se chevauche avec un autre.
- Les cartes non citées ici sont identiques à celles de `duaas.json`.
