# Décisions sur les rappels

Réponses rendues par la page `decisions-rappels.html` (`docs/quiz/tools/relecture_decisions.py`). Contenu publié le 31/12/2026 (`20261231-100f3898`) ; les rappels restent fermés dans l'app.

## Reçu le 31/12/2026 : 27 décisions sur 197, il en reste 170

- **14 titres changés** : 2:153, 3:31, 4:17-18, 4:36-37, 5:9, 5:90-91, 5:100, 6:34, 14:26, 16:70, 17:34-35, 18:30-31, 18:107-108, 18:110.
- **2 phrases d'explication ajoutées** : 4:17-18, 18:110.
- **6 rappels retirés** : 6:151, 22:1-2, 22:78, 34:1-2, 39:6, 86:5-7. Il reste 493 rappels.
- **Montrés tels quels** : 2:255, 4:36-37 (sans phrase), 67:12.
- **8:2-4, texte français corrigé** à la demande de Saliou : « dans le sentir d'Allah » → « dans le sentier d'Allah ». Seul ce mot change, et seulement dans ce rappel.

Les titres et phrases en anglais et en arabe ont suivi, écrits par Claude, à relire comme les autres.

## D'où vient « dans le sentir d'Allah »

Le contenu du quiz et des rappels a été fait avec la copie de Quran.ai de la traduction de Hamidullah. La même faute est sur quran.com et quranenc.com. L'édition de Tanzil, celle que l'app montre dans la lecture du Coran, écrit « dans le sentier d'Allah ». Vérifié en ligne le 31/12/2026.

Les autres fautes de la partie « Traduction » (34:1-2, 34:6, 42:20, 51:20-22, 54:17) ne sont pas non plus dans l'édition de Tanzil. 34:1-2 a été retiré à cause d'une de ces fautes : il pourrait revenir avec le bon texte.

## 31/12/2026, ensuite : la traduction de l'app

Saliou a demandé d'utiliser partout la traduction de l'app. Le français de tous les rappels et de toutes les invocations en vient, lettre pour lettre (`tools/traduction_app.py`). La correction de 8:2-4 n'est donc plus une exception. Les 4 décisions qui restaient sur des fautes de l'ancienne copie n'ont plus d'objet : **il reste 166 décisions**.

## 31/12/2026, suite : un second agent

Saliou préfère confier la vérification à un agent qui a accès à une documentation islamique. Dossier : `python3 docs/quiz/tools/dossier_decisions.py`, qui crée `build/verification-islamique.zip` (166 points sur 156 rappels, et les 71 invocations). L'agent rend `resultats-rappels.json`, `resultats-invocations.json` et `RAPPORT.md` ; Saliou donne l'accord final, puis Claude Code applique.

## Réponses du second agent (31/12/2026)

Réponses gardées dans `docs/quiz/verification/seconde-relecture/`. Contrôle : dossier de départ intact, 166 points sur 166 et 71 invocations sur 71, une raison et une source partout.

- 139 acceptés, 38 changés, 1 gardé, 40 invocations justes : **rien n'est encore appliqué**.
- 40 à décider par Saliou : page `build/verification-islamique/decisions.html`, faite par `docs/quiz/tools/verification_decisions.py`. Ses décisions reviennent en texte (« Décisions après la vérification »).
- Sources rouvertes par sondage : elles disent ce que l'agent rapporte. Une erreur : pour 17:80, il n'avait lu que la version anglaise abrégée d'Ibn Kathir. La version arabe dit bien que cet avis est le plus connu, donc la phrase de l'app était juste.
- En appliquant : garder les noms des cartes (Musa, Nuh, Ibrahim…), l'agent écrit Moïse, Noé, Abraham. L'anglais et l'arabe des titres et des phrases doivent suivre.
- « rappels » et « invocations » restent fermés jusqu'à l'accord de Saliou.

## 31/12/2026, le soir : les 40 décisions de Saliou, tout est appliqué

- **3 rappels retirés** : 20:15-16, 30:38-39, 51:47-49. Il en reste 490.
- **16 invocations retirées** : 4:75, 7:89, 12:33, 12:101, 14:35-36, 19:4-6, 23:26, 26:117-118, 26:169, 27:44, 38:41, 44:20, 54:10, 66:8, 66:11, 71:28. Il en reste 55.
- **14 phrases qui citent les savants** ajoutées ou changées, et 7 invocations gardées avec leur phrase (17:24 sans phrase).
- Avec elles, les réponses acceptées ou réécrites par le second agent : en tout 29 titres, 143 phrases et 1 genre (41:49-51 devient une mise en garde).
- L'anglais et l'arabe des titres et des phrases ont suivi, écrits par Claude : à relire avant d'ouvrir ces langues.
- Aucun verset ni aucune traduction n'a changé (contrôle dans le script et `sourced_texts_test.dart`).
- Contenu reconstruit dans `dist/` (`20261231-08296fcb`), **publié le soir même** avec l'accord de Saliou, les 10 paquets vérifiés en ligne. Rappels et invocations toujours fermés.
