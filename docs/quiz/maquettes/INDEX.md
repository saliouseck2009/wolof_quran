# Maquettes du quiz (page « Version fun » du canvas)

Copie des 84 écrans du canvas https://claude.ai/artifact/DduSX5mvKEzbJJMdJegg9F, exportée le 15/12/2026 pour que Claude Code puisse les lire sans accès à claude.ai.

- `*.dc.html` : le source de chaque écran (cadre 390 × 844, styles en ligne). C'est la référence pour les textes, couleurs, tailles et espacements. Les fichiers chargent `./support.js` (moteur du canvas, absent ici) : ils s'ouvrent quand même dans un navigateur, sauf 6 écrans à gabarits (`FunColl`, `FunCollVide`, `FunMedShare`, `FunMedailles`, `FunPerfReussites`, `MedShareImage`) dont certaines listes restent vides.
- `png/` : capture de chaque écran (390 × 844), pour voir la mise en page d'un coup d'œil. Même réserve pour les 6 écrans à gabarits.
- `canvas.json` : disposition du canvas (lignes, titres, notes).
- Polices des maquettes : Poppins 400/500/600/700 et Amiri pour l'arabe. Dans l'app, l'arabe utilise la police **Hafs** déjà embarquée, pas Amiri.
- Les maquettes des lignes 4, 10, 12, 13 et 14 ne sont pas encore à jour des décisions du 15/12 (tâches M4, M5, R0 du plan) ; le plan fait foi sur ces points.
- Les liens `href` entre écrans indiquent la navigation prévue.

Les numéros de ligne ci-dessous sont ceux cités dans le plan (« Ligne du canvas »).

## 1 · Accueil Quiz
- `FunHub.dc.html` : Accueil Quiz
- `FunHubFait.dc.html` : Accueil : tout est fait aujourd’hui
- `FunHubNew.dc.html` : Accueil : première visite
- `FunContenuPrep.dc.html` : Première ouverture : préparation des questions
- `FunContenuHorsLigne.dc.html` : Première ouverture sans connexion
## 2 · Question du jour
- `FunQdj.dc.html` : Question du jour
- `FunQdjFin.dc.html` : Bonne réponse, jour validé
- `FunQdjOups.dc.html` : Mauvaise réponse, jour validé
## 3 · Manche : les récits des prophètes
- `FunRecits.dc.html` : Liste des récits
- `FunRecit.dc.html` : Un récit (modèle)
- `FunQuestion.dc.html` : Question
- `FunBravo.dc.html` : Bonne réponse
- `FunOups.dc.html` : Mauvaise réponse
- `FunBilan.dc.html` : Bilan de manche
- `FunQVerset.dc.html` : Coup de pouce : voir le verset
- `FunQuitManche.dc.html` : Quitter la manche
- `FunRecitNew.dc.html` : Récit pas encore commencé
## 4 · Devine la sourate
- `FunDevine.dc.html` : Devine : écoute
- `FunDevineOk.dc.html` : Devine : bonne réponse
- `FunDevineOups.dc.html` : Devine : mauvaise réponse
- `FunDevineFin.dc.html` : Bilan de la série
## 5 · Duel à deux, face à face
- `FunDuel.dc.html` : Départ
- `FunDuelPret.dc.html` : Prêts ?
- `FunDuelVis.dc.html` : En jeu
- `FunDuelVisRes.dc.html` : Résultat de la question
- `FunDuelFin.dc.html` : Fin du duel
- `FunDuelPause.dc.html` : Duel en pause
## 6 · Après l’écoute (la signature)
- `FunLecteur.dc.html` : Lecteur : la carte
- `FunEcoute.dc.html` : Question avec réécoute
- `FunEcouteFin.dc.html` : Bilan, retour à l’écoute
## 7 · Révision
- `FunRev.dc.html` : Départ
- `FunRevQ.dc.html` : Question reformulée
- `FunRevFin.dc.html` : Bilan
- `FunRevVide.dc.html` : Rien à revoir
## 8 · Rappel quotidien
- `FunRappel.dc.html` : Choisir le moment du rappel
- `FunNotif.dc.html` : La notification
- `FunReglages.dc.html` : Réglages du quiz
- `FunReset.dc.html` : Recommencer à zéro
## 9 · Défi 3 vies
- `FunDefi.dc.html` : Départ
- `FunDefiQ.dc.html` : En jeu
- `FunDefiFin.dc.html` : Fin et record
- `FunDefiVie.dc.html` : Une vie perdue
- `FunQuitDefi.dc.html` : Arrêter le défi
## 10 · Collection des 114 sourates
- `FunColl.dc.html` : La collection
- `FunCollFiche.dc.html` : Fiche d’une sourate
- `FunCollQ.dc.html` : Entraînement
- `FunCollFin.dc.html` : Sourate complétée
- `FunCollVide.dc.html` : Collection vide
- `FunEpreuve.dc.html` : Épreuve : départ
- `FunEpreuveQ1.dc.html` : Épreuve : arabe → traduction
- `FunEpreuveQ1Res.dc.html` : Réponse + versets à découvrir
- `FunEpreuveQ2.dc.html` : Épreuve : traduction → arabe
- `FunEpreuveQ2Res.dc.html` : Mauvaise réponse + découverte
- `FunEpreuveFin.dc.html` : Médaille de sourate
- `FunEpreuveRate.dc.html` : Épreuve ratée
- `FunEpreuveParts.dc.html` : Longue sourate en parties (60 versets)
## 11 · Mes performances
- `FunPerf.dc.html` : Départ : la semaine
- `FunPerfCal.dc.html` : Mon calendrier
- `FunPerfReussites.dc.html` : Mes réussites
- `FunPerfChiffres.dc.html` : Tous mes chiffres
- `FunMedailles.dc.html` : Toutes les médailles
- `FunPerfVide.dc.html` : Performances : première visite
## 11 bis · Une médaille : obtention, détail et partage
- `FunBilanFin.dc.html` : Bilan de la dernière manche
- `FunMedUnlock.dc.html` : Nouvelle médaille (fin du récit)
- `FunMedaille.dc.html` : Détail d’une médaille
- `FunMedShare.dc.html` : Partager la médaille
- `MedShareImage.dc.html` : Image à partager (9:16)
## 12 · Mémorisation (hifz) : zone au choix
- `FunMemoZone.dc.html` : Choix de la zone et du niveau
- `FunMemoSourate.dc.html` : De quelle sourate ?
- `FunMemoSuite.dc.html` : Quel verset vient après ? (pièges)
- `FunMemoBilan.dc.html` : Bilan et confusions
## 13 · Rappels et invocations (hors quiz)
- `FunAppHome.dc.html` : Accueil de l’app : entrée Rappels
- `FunRappelModal.dc.html` : Rappel du jour à l’ouverture
- `FunRappelFeed.dc.html` : Fil de rappels immersif
- `FunRappelTafsir.dc.html` : Tafsir en wolof du verset
- `FunRappelFavoris.dc.html` : Mes rappels gardés
- `FunRappelShare.dc.html` : Partager un rappel
- `FunDuaList.dc.html` : Invocations : liste par thème
- `FunDuaCard.dc.html` : Une invocation
## 14 · Audio et hors connexion : aucun jeu bloqué par le son
- `FunAudioPrep.dc.html` : Première partie : environ 1 Mo
- `FunAudioSilence.dc.html` : Pas de connexion : on joue en lisant
- `FunAudioErreur.dc.html` : Le son ne charge pas (sans pénalité)
- `FunAudioStockage.dc.html` : Réglages : hors connexion
- `FunAudioJuz.dc.html` : Mémorisation : juz pas encore téléchargé
