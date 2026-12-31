# Coran Wolof

Application Flutter pour lire le Coran et écouter son tafsir audio en wolof.

- Android : https://play.google.com/store/apps/details?id=com.saliouseck.wolofquran
- iOS : https://apps.apple.com/sn/app/coran-wolof/id6761394820

## Démarrer

```bash
flutter pub get
flutter run
```

Le code suit une organisation en couches dans `lib/` : `core/`, `data/`, `domain/`, `presentation/`, avec l'injection de dépendances dans `service_locator.dart`.

## Quiz

Le quiz (question du jour, récits des prophètes, Devine la sourate, révision, mémorisation, rappels et invocations…) est entièrement conçu ; son contenu n'est pas livré avec l'app mais téléchargé et mis à jour à distance. Tout est décrit dans [`docs/quiz/README.md`](docs/quiz/README.md) : modifier une question, retirer une question, changer une règle, publier.

## Sources et crédits

- Texte du Coran : [Tanzil](https://tanzil.net/docs/tanzil_project) ([qui utilise Tanzil](https://tanzil.net/docs/who_is_using_tanzil)) ; [quran_text.dart](https://github.com/aqeelshamz/quran/blob/main/lib/quran_text.dart)
- Tafsir audio en wolof : Imam Assane Sarr, Sénégal, Dakar, Mosquée Saad Ibn Abī Waqqas, unité 21
- Texte arabe des rappels et des invocations : [Quran.ai](https://quran.ai), édition Uthmani Hafs
- Traduction française (lecture, quiz, rappels et invocations) : Muhammad Hamidullah, du package [quran](https://github.com/aqeelshamz/quran)
- Récitation (quiz) : Mahmoud Khalil Al-Husary, via [Quran Foundation](https://quran.foundation)

## Contact

saliouseck2009@gmail.com

---

<details><summary>Notes d'origine</summary>

Quran text source : https://tanzil.net/docs/tanzil_project
Tafsir audio : Imam Assane Sarr Sénégal, Dakar , Mosquée Saad Ibn Abī Waqqas unité 21 
Contact : saliouseck2009@gmail.com
https://tanzil.net/docs/who_is_using_tanzil 
https://github.com/aqeelshamz/quran/blob/main/lib/quran_text.dart

</details>
