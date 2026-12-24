# Garder la progression

Demande de Saliou du 23/12/2026. Statut : **A et B validées le même jour, sans compte. Les deux sont codées (24/12).** Concerne toute l'app (quiz, objectifs de lecture, signets), pas seulement le quiz.

## 1. Ce qui se passe aujourd'hui

| Situation | Progression |
| --- | --- |
| Fermer l'app, redémarrer le téléphone, mettre l'app à jour | Gardée : tout est dans la base du téléphone (`quran_downloads.db`), chaque réponse est écrite aussitôt et une partie commencée reprend. Exception : un Duel non terminé. |
| Réinstaller l'app ou changer de téléphone, Android | Gardée seulement si Google a pu sauvegarder l'app (voir ci-dessous). |
| Changer d'iPhone avec une sauvegarde iCloud ou un transfert | Gardée. |
| Supprimer puis réinstaller l'app, iPhone | Perdue : iOS ne rend les données qu'en restaurant tout le téléphone. |
| Passer d'Android à iPhone, ou l'inverse | Perdue. |
| Effacer les données de l'app | Perdue sur iPhone et, le plus souvent, sur Android. |

**Le problème Android.** La sauvegarde automatique est active par défaut, mais limitée à 25 Mo par app. Au-delà, Android ne sauvegarde **rien** ([documentation](https://developer.android.com/identity/data/autobackup)). Or l'app range dans les dossiers sauvegardés :
- les récitations téléchargées ;
- les polices du Mushaf, 276 Ko par page ouverte, 167 Mo pour les 604 pages : la limite est atteinte vers 90 pages lues ;
- le contenu et l'audio du quiz.

Les utilisateurs les plus assidus sont donc ceux qui ne sont pas sauvegardés. La version des stores (`main`) range l'audio et les polices au même endroit. Lu dans le code et la documentation, **pas encore essayé sur un téléphone**.

## 2. Solutions

**A. Réparer la sauvegarde automatique du téléphone.** Ne sauvegarder que la base et les réglages.
- Android : `dataExtractionRules` (Android 12 et plus) et `fullBackupContent` (avant), en n'incluant que la base et les préférences.
- iPhone : exclure de la sauvegarde l'audio, les polices et le contenu du quiz (`isExcludedFromBackup`), qui se retéléchargent.
- À traiter : après une restauration, `downloaded_surahs` dit qu'une sourate est téléchargée alors que ses fichiers manquent (`isSurahDownloaded` ne regarde que la base). Vérifier les fichiers au premier lancement.
- Limites : une fois par nuit environ, en Wi-Fi, si la sauvegarde Google est active. Ne couvre ni la réinstallation sur iPhone, ni le passage d'un système à l'autre.

**B. Un fichier de sauvegarde.** Dans les paramètres : « Sauvegarder ma progression » crée un petit fichier que l'on range où l'on veut (Drive, Fichiers, WhatsApp), « Restaurer » le relit. Couvre tous les cas, sans compte ni serveur.
- Contenu : quiz, objectifs et lecture, signets, réglages. Jamais l'audio.
- Le fichier porte la version de la base : une app plus récente sait relire un ancien fichier.
- `share_plus` est déjà là pour l'envoi. Choisir un fichier demande une nouvelle dépendance (`file_picker`), donc l'accord de Saliou.
- Limite : il faut y penser. Un rappel discret après une médaille ou un khatm.

**C. Un compte (Google, Apple) et un serveur.** Automatique et sur plusieurs téléphones, mais :
- la politique de confidentialité dit « ni compte, ni nom, ni adresse e-mail » : elle est à réécrire, avec les déclarations des stores ;
- il faut proposer aussi la connexion Apple, la suppression du compte, et gérer les conflits entre deux téléphones ;
- un serveur à surveiller et à payer si l'app grandit.

## 3. Décisions (Saliou, 23/12)

| # | Question | Décision (S1 à S3) ou recommandation (S4) |
| --- | --- | --- |
| S1 | Réparer la sauvegarde automatique (A) ? | **Oui**, avant la sortie. |
| S2 | Ajouter le fichier (B) et la dépendance `file_picker` ? | **Oui**, dans la même version. |
| S3 | Un compte (C) ? | **Non.** À revoir si des utilisateurs demandent plusieurs téléphones. |
| S4 | Restaurer sur une app qui a déjà une progression ? | Remplacer, après avoir montré les deux dates et demandé une confirmation. À confirmer par Saliou. |

**Ordre** : A d'abord, elle ne touche pas à la base. B après les deux parcours de maîtrise, quand les tables ne bougent plus : le fichier copie ces tables.

## 4. Conséquence pour le parcours de maîtrise (P2)

Une partie enregistrée garde le texte de ses questions (`items_json`), environ 1 Ko chacune. Tout le Coran en maîtrise ferait près de 19 Mo : trop près de la limite. À la fin d'une partie du parcours, ne garder que les réponses et l'état des versets.

## 5. Vérifier

- Android : `adb shell bmgr backupnow <app>`, désinstaller, réinstaller, retrouver la progression ; même essai avec plus de 25 Mo d'audio.
- iPhone : fichiers exclus relus par `isExcludedFromBackup`.

**Fait le 24/12 pour A**
- Émulateur Android 16, transport de sauvegarde local, 40 Mo d'audio présents : sauvegarde acceptée (290 Ko), puis application désinstallée et réinstallée ; la base et les réglages sont revenus, ni l'audio ni les polices. La vraie sauvegarde Google, la nuit et en Wi-Fi, reste à voir sur un téléphone.
- Simulateur iPhone : les quatre dossiers (`quran_audio`, `qcf_fonts`, `quiz_content`, `quiz_audio`) portent la marque d'exclusion, la base ne la porte pas.
- Sourates dites téléchargées sans leurs fichiers : oubliées à la première lecture de la liste, par test automatique.

**Fait le 24/12 pour B**
- Aller-retour entre l'émulateur Android et le simulateur iPhone, fichier abîmé refusé sans rien perdre. Fichier d'une version plus récente refusé avec un message clair, par test automatique. Reste à voir sur de vrais téléphones.
