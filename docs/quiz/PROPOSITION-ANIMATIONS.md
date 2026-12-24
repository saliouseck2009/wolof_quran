# Animer le quiz comme un vrai jeu

Demande de Saliou du 23/12/2026 : « que les différents widgets, pages et résultats soient animés », **à faire en dernier**, une fois les nouvelles parties en place. Statut : **N1 à N3 codés le 24/12**, style à juger sur téléphone. **N4 (sons) codé le 24/12** : la goutte d'eau, éteinte par défaut.

## 1. Avant N1

- Aucune animation dans les écrans du quiz (`views/quiz`, `widgets/quiz`), à part le chrono du Duel et celui du Défi. Le résultat remplace la question d'un coup, dans la même image.
- La pièce de la médaille et les confettis sont des dessins fixes, alors que les briefs prévoyaient une pièce animée (V13, `BRIEF-PHASE-2.md`).
- Les pages s'ouvrent avec la transition ordinaire du système.
- Vibrations présentes. Sons repoussés depuis la phase 2 (Q6).

Dix jeux partagent le même écran de question (`QuizQuestionView`) : l'animer une fois les anime tous, parcours de maîtrise compris. Le Duel a le sien.

## 2. Ce qui sera animé

| Moment | Animation |
| --- | --- |
| **Répondre** | Le bouton s'enfonce, court suspense (0,3 s), puis la couleur le remplit. Juste : coche qui se dessine et légère impulsion. Faux : le cadre tremble, puis la bonne réponse s'allume. |
| **Résultat** | Le panneau monte du bas, le titre rebondit, le compteur de série saute d'un cran. |
| **Question suivante** | L'ancienne glisse dehors, la nouvelle entre, les réponses arrivent l'une après l'autre. La barre avance en glissant. |
| **Pages** | Une transition propre au quiz. La tuile, la case de la sourate ou la médaille touchée grandit jusqu'à sa page. |
| **Fin de partie** | Le score défile jusqu'à sa valeur, les lignes du bilan arrivent une par une. |
| **Médailles et badges** | La pièce tourne, les rayons s'ouvrent, les confettis tombent vraiment. |
| **Parcours de maîtrise** | Le verset appris rejoint sa place dans l'étape, l'étape se remplit, le verset confirmé devient doré, le chemin avance jusqu'à la suivante. |
| **Numéros des sourates** | Les chiffres tapés rebondissent, la case de la sourate se retourne quand elle est sue. |
| **Défi et Duel** | Le cœur perdu se brise, le record clignote une fois ; dans le Duel, le point file vers le camp du joueur. |
| **Accueil du quiz** | Les tuiles arrivent en cascade à l'ouverture, les barres se remplissent. |

## 3. Règles

1. **Jamais d'attente** : moins de 0,5 s pour tout ce qui se répète, et un toucher passe à la suite. Seule une médaille prend 2 s environ. Une partie d'An-Naba a 120 questions : 1 s de trop par question ferait 2 minutes.
2. **Le texte du Coran ne rebondit pas et ne tremble pas** : il apparaît en fondu, seul le cadre autour bouge.
3. **Les confettis restent rares** : médaille, badge, sourate complétée, record. Les rayons restent réservés aux médailles (décision du 21/12).
4. « Réduire les animations » du téléphone est respecté : tout devient un simple fondu.
5. Le temps du Défi et du Duel ne s'écoule pas pendant une animation.
6. Aucun être vivant dessiné.
7. Rien à installer : les outils de Flutter suffisent. Durées et courbes au même endroit (`QuizMotion`), pour garder un seul style.
8. Fluide sur le Galaxy A16, mesuré en mode profil.

## 4. Ordre

En dernier, après les deux parcours de maîtrise et le fichier de sauvegarde. Avant la sortie, sauf avis contraire de Saliou.

1. **N1 (codé le 24/12)** : `QuizMotion` et l'écran de question (réponse, résultat, question suivante). Le point d'arrêt prévu ici a été levé par Saliou le 24/12, faute de temps pour essayer.
2. **N2 (codé le 24/12)** : pages, accueil, fins de partie, médailles et badges.
3. **N3 (codé le 24/12)** : parcours de maîtrise, numéros, Défi, Duel.
4. **N4 (codé le 24/12)** : sons. Saliou a choisi à l'écoute la famille E, la goutte d'eau, **éteinte par défaut**.
   - `sons/make_sounds.py` fabrique vingt-quatre sons par calcul, huit par moment (juste, faux, médaille) : rien n'est enregistré ni téléchargé, donc aucun droit à demander. A à D : bois et papier. E à H, ajoutés parce que Saliou a demandé d'autres sons, plus ronds et une famille par lettre : goutte d'eau, galets, calebasse, bouchon. Sans mélodie ni note qui tient ; seule la médaille D a un léger bruit de pièce, éteint aussitôt pour ne pas rappeler une cloche.
   - Les fichiers `.wav` ne sont pas dans le dépôt : la commande `python3 make_sounds.py` les refait à l'identique dans `sons/ecoute/`, à côté de la page d'écoute.
   - Contrôlé par la mesure, **pas à l'oreille** : durée, volume égal entre les versions d'un même moment (mesuré au-dessus de 500 Hz, comme un haut-parleur de téléphone), aucune saturation, coups de la médaille calés sur la pièce (100, 227, 407 et 900 ms).
   - Dans l'app : `assets/sounds/quiz/` (`right`, `wrong`, `medal`, copies de `juste-e`, `faux-e`, `medaille-e`), réglage « Sons » du quiz, jamais pendant une récitation, muets quand le téléphone est en silencieux. Détails dans le journal.

Tests : les 76 `pumpAndSettle` du quiz attendent la fin des animations. Aucune ne doit donc tourner sans fin, et chaque écran est aussi testé avec les animations réduites.

## 5. À trancher

| # | Question | Décision (A2) ou recommandation (A1) |
| --- | --- | --- |
| A1 | Style ? | Vif sur les boutons et les récompenses, calme sur les versets. À régler après l'essai de Saliou. |
| A2 | Des sons courts (juste, faux, médaille) ? | **Oui, discrets** (Saliou, 23/12) : sans musique, jamais pendant une récitation, fichiers libres de droits choisis à l'écoute. **La goutte d'eau, éteinte par défaut** (Saliou, 24/12) : l'utilisateur l'active et la désactive dans les réglages du quiz. |
