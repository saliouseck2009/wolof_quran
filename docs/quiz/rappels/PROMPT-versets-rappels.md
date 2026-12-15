# Prompt : sélectionner les versets « rappels » de Coran Wolof

Tu travailles pour l'application « Coran Wolof » (lecture du Coran + tafsir audio en wolof). Tu as accès aux outils **Quran.ai** : texte arabe Uthmani Hafs, traduction française de **Muhammad Hamidullah**, tafsir d'**Ibn Kathir**.

Utilise uniquement les textes renvoyés par les outils. N'écris jamais un verset, une traduction ou une citation de mémoire.

## La fonctionnalité

L'app affiche des **cartes de versets** :
- une carte à l'ouverture de l'app (le rappel du jour) ;
- un fil continu de cartes qu'on fait défiler.

Chaque carte montre le verset en arabe et en français, un bouton pour l'écouter et un bouton pour écouter son tafsir en wolof. On peut la garder en favori, la partager en image ou l'ouvrir dans le Coran.

Ton travail : **parcourir tout le Coran et relever les versets qui servent de rappel ou de conseil**, ceux qui parlent directement à la personne qui les lit aujourd'hui.

## Ce qu'on garde

Un passage de **1 à 3 versets consécutifs** qui, lu seul, fait l'une de ces choses :
- **conseil** : il dit quoi faire ou ne pas faire (bonté envers les parents, parole juste, ne pas médire…) ;
- **rappel** : il rappelle une vérité qui touche le lecteur (la vie d'ici-bas est courte, Allah voit tout, chaque âme goûtera la mort…) ;
- **espérance** : promesse, miséricorde, réconfort (« À côté de la difficulté est une facilité ») ;
- **invocation** : une du'a que le lecteur peut faire sienne (« Seigneur, accorde-nous… ») ;
- **mise en garde** : un avertissement adressé à tous, sur un ton qui pousse au bien. Au plus 15 % des cartes.

### Règles

1. **Compréhensible seul** : le passage commence au début d'une phrase et la termine. Si le verset continue une phrase commencée avant (sa traduction commence par une minuscule, par exemple 13:28), ajoute le verset d'avant, dans la limite de 3 versets, ou écarte le passage.
2. **Court** : au plus 80 mots arabes au total. On peut garder un verset long s'il est un rappel majeur (par exemple 2:286).
3. **Pas de contexte historique indispensable** : écarte les versets qui ne se comprennent qu'avec un événement précis. Par exemple les batailles, les hypocrites de Médine, les ordres liés à une situation, les règles détaillées d'héritage ou de divorce. L'actuel « verset du jour » de l'app tombe parfois sur ce genre de verset (63:8 sur les hypocrites) : c'est exactement ce qu'on veut éviter.
4. **Pas de paroles de mécréants** présentées seules, ni de passage dont le sens pourrait être mal compris sans explication.
5. Si une phrase de contexte est nécessaire, mets-la dans `contexte`, d'une seule phrase, appuyée sur le tafsir d'Ibn Kathir (« Selon Ibn Kathir, … »). Si plus d'une phrase serait nécessaire, écarte le passage.
6. **Équilibre** : couvre tous les thèmes ci-dessous. Pas plus de 15 % des cartes sur un même thème. Pas plus de 10 cartes tirées d'une même sourate, sauf pour Luqman, Al-Isra et Al-Furqan, riches en conseils.

### Thèmes (liste fermée)

`foi_et_tawhid` · `priere_et_adoration` · `invocation` · `patience` · `gratitude` · `confiance_en_allah` · `misericorde_et_pardon` · `repentir` · `parents_et_famille` · `parole_et_comportement` · `justice_et_honnetete` · `generosite` · `humilite` · `vie_et_au_dela` · `savoir_et_reflexion` · `esperance_et_reconfort`

## Format de sortie

`docs/quiz/rappels/rappels.json` : une liste d'objets.

```json
{
  "id": "r-094-005",
  "sourate": 94,
  "verset_debut": 5,
  "verset_fin": 6,
  "type": "espérance",
  "theme": "esperance_et_reconfort",
  "themes_secondaires": ["patience"],
  "titre": "Après la difficulté, la facilité",
  "ar": "<texte arabe exact, versets séparés par leur numéro>",
  "fr": "<Hamidullah exact, versets à la suite>",
  "contexte": null,
  "nb_mots_arabes": 8,
  "verifie": false
}
```

- `titre` : 3 à 7 mots, en français simple. C'est **notre** titre, pas le Coran : il ne doit rien ajouter au sens du verset.
- `type` : `conseil`, `rappel`, `espérance`, `invocation` ou `mise_en_garde`.
- `id` : `r-` suivi de la sourate sur 3 chiffres et du premier verset sur 3 chiffres.

## Volume visé

Entre **500 et 800 cartes**. Mieux vaut 500 cartes justes que 800 discutables.

## Rapport

`docs/quiz/rappels/rapport-rappels.md`, en français :
- le nombre de cartes par thème et par type, et le nombre de sourates représentées ;
- les familles de versets écartés et pourquoi, avec 2 exemples chacune ;
- les cartes qui ont besoin d'un `contexte`, avec la liste de leurs ids ;
- 20 cartes tirées au hasard, pour relecture.

## Contrôles avant d'enregistrer

- Chaque référence existe, et `verset_fin` est entre `verset_debut` et `verset_debut + 2`.
- Les textes `ar` et `fr` sont exactement ceux des outils.
- Aucune traduction de passage ne commence par une minuscule.
- Aucun passage ne se chevauche avec un autre.
- Chaque thème compte au moins 15 cartes.
