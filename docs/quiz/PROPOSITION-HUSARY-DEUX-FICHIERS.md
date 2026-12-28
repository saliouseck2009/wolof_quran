# Al-Husary et le wolof : deux fichiers à la suite

Plan écrit le 28 décembre 2026, **à valider par Saliou avant de coder**. Rien n'est commencé.

## Ce qu'on veut

Un seul wolof d'Imam Sarr, celui qui est déjà en ligne, pour tous les récitateurs. Pour Al-Husary, le lecteur joue l'arabe du verset, puis le fichier wolof du même verset. Aucune copie à publier.

Pourquoi lui seulement : son audio n'a pas le même format que notre wolof. Collés en un seul fichier, le lecteur d'Apple s'arrête après l'arabe. Joués l'un après l'autre, tout s'entend, avec environ 80 ms entre les deux.

## La règle principale

**Pour toute l'app, un verset reste un seul son.** Seul le lecteur sait qu'il y a deux fichiers derrière. Les écrans, la notification, la répétition et le quiz continuent de compter en versets.

## Ce qui change

| Endroit | Changement |
|---|---|
| `joined_audio_data_source.dart` | Pour deux formats différents : écrit l'arabe `SSS-AAA.mp3` comme aujourd'hui, et le wolof à côté, dans le même dossier temporaire. La durée du verset est la somme des deux |
| Nouveau `verse_player.dart` | Une couche entre notre service et `just_audio`. Elle reçoit des versets, donne un ou deux fichiers au lecteur, et traduit dans les deux sens : numéro, position, durée, fin |
| `audio_player_service.dart` | Passe par cette couche. Ses règles ne changent pas |
| `verse_video_builder.dart` | Pour la vidéo partagée d'un verset d'Al-Husary : met les deux sons à la suite |
| `audio_mode.dart`, catalogue préparé | La série spéciale `wolof-imamsarr-22k` disparaît : Al-Husary prend `wolof-imamsarr`, comme les autres |

## Ce qui ne change pas

- Les cinq autres récitateurs et Imam Sarr : un fichier par verset, comme aujourd'hui.
- Les rappels et le quiz : ils n'utilisent que les fichiers d'Imam Sarr.
- Aucune base de données, aucune notification, aucune nouvelle dépendance.
- L'audio d'Al-Husary n'est pas modifié ni remis en ligne.

## Les cas à garantir

Chacun aura son test.

1. Le passage de l'arabe au wolof ne compte pas comme un verset fini. Le verset compte **une fois**, à la fin du wolof.
2. « Suivant » et « Précédent » vont au verset d'à côté, jamais au wolof du même verset.
3. Déplacer la barre dans la partie wolof tombe au bon endroit du wolof, et la barre ne revient pas à zéro entre les deux voix.
4. Répéter une sourate ou une plage reprend à l'arabe du premier verset.
5. Pause pendant le wolof, puis reprise : même endroit.
6. Un verset qui arrive pendant l'écoute s'ajoute avec ses deux fichiers, jamais un seul. Rien n'est ajouté juste au moment du passage : sur iPhone, cela peut rejouer le verset.
7. L'introduction, « Coran seul » et « Wolof seul » gardent un seul fichier.
8. La sourate suivante s'enchaîne écran éteint.
9. Si l'un des deux fichiers est effacé par le téléphone, l'app refait les deux.
10. Changer de mode ou de récitateur pendant l'écoute garde le verset en cours.

## Les étapes

| Étape | Contenu |
|---|---|
| D1 | La couche `verse_player.dart` et ses tests, sans rien changer à l'écoute actuelle. Tous les tests du lecteur doivent passer sans être modifiés |
| D2 | Al-Husary en deux fichiers, retrait de la série spéciale, vidéo partagée |
| D3 | Essai sur l'Android simulé et l'iPhone simulé : les dix cas, écran éteint, cinq autres récitateurs et Imam Sarr compris |
| D4 | « Quiz TEST » sur l'iPhone 13 et le Galaxy A16, et le cahier de test. **Arrêt : essai de Saliou** |

Un commit par étape, sur l'ordinateur seulement.

## Le risque

Al-Husary est le récitateur prévu par défaut : un défaut ici toucherait tous les nouveaux utilisateurs. D'où D1 sans aucun effet visible, puis l'essai sur les deux téléphones avant la sortie. Les 80 ms ont été mesurées avec le lecteur d'Apple sur le Mac, pas encore sur un iPhone.

**Si l'essai ne convient pas**, deux retours possibles : publier la copie au format d'Al-Husary, déjà prête sur le Mac (742 Mo) ; ou choisir un autre récitateur par défaut, à distance, dans le Gist.
