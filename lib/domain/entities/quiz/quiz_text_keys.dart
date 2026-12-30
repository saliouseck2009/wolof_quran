// Text keys of the `textes` pack used by the app, declared in one place
// so a test can check each against docs/quiz/textes/textes-quiz.json.

/// A key of the `textes` pack and the variables its text uses.
class QuizTextKey {
  final String section;
  final String key;

  /// Names of the `{variables}` of the text.
  final Set<String> variables;

  const QuizTextKey(this.section, this.key, [this.variables = const {}]);

  @override
  String toString() => '$section.$key';
}

/// Every text key the quiz uses.
abstract final class QuizTextKeys {
  static const reglagesMomentLibre = QuizTextKey('reglages', 'moment_libre');
  static const oreilleMedailleDeux = QuizTextKey('oreille', 'medaille_deux');
  static const oreilleMedailleEcouter = QuizTextKey(
    'oreille',
    'medaille_ecouter',
  );
  static const oreilleMedailleLire = QuizTextKey('oreille', 'medaille_lire');
  static const oreilleSonIndisponible = QuizTextKey(
    'oreille',
    'son_indisponible',
  );
  static const oreilleChoisir = QuizTextKey('oreille', 'choisir', {'lettre'});
  static const oreilleChoix = QuizTextKey('oreille', 'choix', {'lettre'});
  static const oreilleChoixAide = QuizTextKey('oreille', 'choix_aide');
  static const oreilleQuestionTraduction = QuizTextKey(
    'oreille',
    'question_traduction',
  );
  static const oreilleQuestionVerset = QuizTextKey(
    'oreille',
    'question_verset',
  );
  static const oreilleEcouter = QuizTextKey('oreille', 'ecouter');
  static const oreilleEcouterTraduction = QuizTextKey(
    'oreille',
    'ecouter_traduction',
  );
  static const oreilleEcouterVerset = QuizTextKey('oreille', 'ecouter_verset');
  static const oreilleDecouvrirTexte = QuizTextKey(
    'oreille',
    'decouvrir_texte',
  );
  static const oreilleAudioPlaceTexte = QuizTextKey(
    'oreille',
    'audio_place_texte',
  );
  static const oreilleAudioPlaceTitre = QuizTextKey(
    'oreille',
    'audio_place_titre',
  );
  static const oreilleAudioEchecTexte = QuizTextKey(
    'oreille',
    'audio_echec_texte',
  );
  static const oreilleAudioEchecTitre = QuizTextKey(
    'oreille',
    'audio_echec_titre',
  );
  static const oreilleAudioAttenteTexte = QuizTextKey(
    'oreille',
    'audio_attente_texte',
  );
  static const oreilleAudioAttente = QuizTextKey('oreille', 'audio_attente', {
    'n',
  });
  static const oreilleAudioBouton = QuizTextKey('oreille', 'audio_bouton');
  static const oreilleAudioAncienTexte = QuizTextKey(
    'oreille',
    'audio_ancien_texte',
    {'taille'},
  );
  static const oreilleAudioAncienTitre = QuizTextKey(
    'oreille',
    'audio_ancien_titre',
  );
  static const oreilleAudioTexte = QuizTextKey('oreille', 'audio_texte', {
    'taille',
  });
  static const oreilleAudioTitre = QuizTextKey('oreille', 'audio_titre');
  static const oreilleResteUn = QuizTextKey('oreille', 'reste_un');
  static const oreilleReste = QuizTextKey('oreille', 'reste', {'n'});
  static const oreilleFinMedailleTexte = QuizTextKey(
    'oreille',
    'fin_medaille_texte',
  );
  static const oreilleDeuxFacons = QuizTextKey('oreille', 'deux_facons');
  static const oreilleGagneeTexte = QuizTextKey('oreille', 'gagnee_texte');
  static const oreilleRegleMedailleLire = QuizTextKey(
    'oreille',
    'regle_medaille_lire',
  );
  static const oreilleRegleMedaille = QuizTextKey('oreille', 'regle_medaille');
  static const oreilleRegle = QuizTextKey('oreille', 'regle');
  static const oreilleChoixEcouter = QuizTextKey('oreille', 'choix_ecouter');
  static const oreilleChoixLire = QuizTextKey('oreille', 'choix_lire');
  static const maPriereMessagePartage = QuizTextKey(
    'ma_priere',
    'message_partage',
  );
  static const maPriereMedailleNom = QuizTextKey('ma_priere', 'medaille_nom');
  static const maPriereTuileFini = QuizTextKey('ma_priere', 'tuile_fini');
  static const maPriereFinComplet = QuizTextKey('ma_priere', 'fin_complet');
  static const maPriereFinCompte = QuizTextKey('ma_priere', 'fin_compte', {
    'n',
    'total',
  });
  static const maPriereBoutonVoir = QuizTextKey('ma_priere', 'bouton_voir');
  static const maPriereBoutonContinuer = QuizTextKey(
    'ma_priere',
    'bouton_continuer',
    {'sourate'},
  );
  static const maPriereBoutonCommencer = QuizTextKey(
    'ma_priere',
    'bouton_commencer',
    {'sourate'},
  );
  static const maPriereFiniTexte = QuizTextKey('ma_priere', 'fini_texte', {
    'date',
  });
  static const maPriereFiniTitre = QuizTextKey('ma_priere', 'fini_titre');
  static const maPrierePresqueTexte = QuizTextKey('ma_priere', 'presque_texte');
  static const maPrierePresque = QuizTextKey('ma_priere', 'presque');
  static const maPriereSansPresseTexte = QuizTextKey(
    'ma_priere',
    'sans_presse_texte',
  );
  static const maPriereSansPresse = QuizTextKey('ma_priere', 'sans_presse');
  static const maPriereRythmeTexte = QuizTextKey('ma_priere', 'rythme_texte');
  static const maPriereRythmeUn = QuizTextKey('ma_priere', 'rythme_un');
  static const maPriereRythme = QuizTextKey('ma_priere', 'rythme', {'n'});
  static const maPriereRegle = QuizTextKey('ma_priere', 'regle');
  static const maPriereRegleTitre = QuizTextKey('ma_priere', 'regle_titre');
  static const maPriereEtatDemain = QuizTextKey('ma_priere', 'etat_demain');
  static const maPriereEtatAcquise = QuizTextKey('ma_priere', 'etat_acquise');
  static const maPriereCompteUne = QuizTextKey('ma_priere', 'compte_une', {
    'n',
    'total',
  });
  static const maPriereCompte = QuizTextKey('ma_priere', 'compte', {
    'n',
    'total',
  });
  static const maPriereLigne = QuizTextKey('ma_priere', 'ligne', {
    'n',
    'versets',
  });
  static const maPriereSousTitre = QuizTextKey('ma_priere', 'sous_titre');
  static const maPriereTitre = QuizTextKey('ma_priere', 'titre');
  static const reglagesSonsTexte = QuizTextKey('reglages', 'sons_texte');
  static const reglagesSons = QuizTextKey('reglages', 'sons');
  static const memorisationElargirJuz = QuizTextKey(
    'memorisation',
    'elargir_juz',
    {'n'},
  );
  static const partageSauvegarder = QuizTextKey('partage', 'sauvegarder');
  static const signalerCopie = QuizTextKey('signaler', 'copie', {'email'});
  static const signalerCorps = QuizTextKey('signaler', 'corps', {
    'contenu',
    'id',
    'question',
    'reference',
    'reponse',
    'version',
  });
  static const signalerObjet = QuizTextKey('signaler', 'objet', {'id'});
  static const signalerBouton = QuizTextKey('signaler', 'bouton');
  static const badgesCollectionCompleteTexte = QuizTextKey(
    'badges',
    'collection_complete_texte',
  );
  static const badgesCollectionCompleteTitre = QuizTextKey(
    'badges',
    'collection_complete_titre',
  );
  static const collectionCommentConfirmer = QuizTextKey(
    'collection',
    'comment_confirmer',
  );
  static const collectionCommentExercer = QuizTextKey(
    'collection',
    'comment_exercer',
  );
  static const collectionCommentApprendre = QuizTextKey(
    'collection',
    'comment_apprendre',
    {'n'},
  );
  static const numerosFicheSu = QuizTextKey('numeros', 'fiche_su', {'date'});
  static const numerosFicheAConfirmer = QuizTextKey(
    'numeros',
    'fiche_a_confirmer',
  );
  static const numerosFicheEnCours = QuizTextKey('numeros', 'fiche_en_cours');
  static const numerosFicheApprendre = QuizTextKey(
    'numeros',
    'fiche_apprendre',
  );
  static const numerosFinRetour = QuizTextKey('numeros', 'fin_retour');
  static const numerosFinDemain = QuizTextKey('numeros', 'fin_demain');
  static const numerosFinReapprendreBouton = QuizTextKey(
    'numeros',
    'fin_reapprendre_bouton',
  );
  static const numerosFinCompteUn = QuizTextKey('numeros', 'fin_compte_un', {
    'n',
    'total',
  });
  static const numerosFinCompte = QuizTextKey('numeros', 'fin_compte', {
    'n',
    'total',
  });
  static const numerosFinConfirmesUn = QuizTextKey(
    'numeros',
    'fin_confirmes_un',
  );
  static const numerosFinConfirmes = QuizTextKey('numeros', 'fin_confirmes', {
    'n',
  });
  static const numerosFinGroupeSuivant = QuizTextKey(
    'numeros',
    'fin_groupe_suivant',
  );
  static const numerosFinGroupeTexte = QuizTextKey(
    'numeros',
    'fin_groupe_texte',
  );
  static const numerosFinGroupeTitre = QuizTextKey(
    'numeros',
    'fin_groupe_titre',
    {'debut', 'fin'},
  );
  static const numerosFauxVerifie = QuizTextKey('numeros', 'faux_verifie');
  static const numerosFauxConfirme = QuizTextKey('numeros', 'faux_confirme');
  static const numerosFauxExercice = QuizTextKey('numeros', 'faux_exercice');
  static const numerosBonConfirme = QuizTextKey('numeros', 'bon_confirme', {
    'sourate',
  });
  static const numerosBonEncore = QuizTextKey('numeros', 'bon_encore');
  static const numerosBonSu = QuizTextKey('numeros', 'bon_su');
  static const numerosSaisieValider = QuizTextKey('numeros', 'saisie_valider');
  static const numerosSaisieEffacer = QuizTextKey('numeros', 'saisie_effacer');
  static const numerosSaisieAide = QuizTextKey('numeros', 'saisie_aide');
  static const numerosCarteVerification = QuizTextKey(
    'numeros',
    'carte_verification',
  );
  static const numerosCarteConfirmation = QuizTextKey(
    'numeros',
    'carte_confirmation',
  );
  static const numerosDecouvrirTexte = QuizTextKey(
    'numeros',
    'decouvrir_texte',
  );
  static const numerosSens = QuizTextKey('numeros', 'sens');
  static const numerosBoutonVerifier = QuizTextKey(
    'numeros',
    'bouton_verifier',
  );
  static const numerosBoutonConfirmer = QuizTextKey(
    'numeros',
    'bouton_confirmer',
  );
  static const numerosBoutonReprendre = QuizTextKey(
    'numeros',
    'bouton_reprendre',
    {'debut', 'fin'},
  );
  static const numerosBoutonExercer = QuizTextKey('numeros', 'bouton_exercer', {
    'debut',
    'fin',
  });
  static const numerosBoutonApprendre = QuizTextKey(
    'numeros',
    'bouton_apprendre',
    {'debut', 'fin'},
  );
  static const numerosFini = QuizTextKey('numeros', 'fini');
  static const numerosRafraichirTexte = QuizTextKey(
    'numeros',
    'rafraichir_texte',
  );
  static const numerosDemainTexteUn = QuizTextKey('numeros', 'demain_texte_un');
  static const numerosDemainTexte = QuizTextKey('numeros', 'demain_texte', {
    'n',
  });
  static const numerosAVerifierUn = QuizTextKey('numeros', 'a_verifier_un');
  static const numerosAVerifier = QuizTextKey('numeros', 'a_verifier', {'n'});
  static const numerosAConfirmerTexte = QuizTextKey(
    'numeros',
    'a_confirmer_texte',
  );
  static const numerosAConfirmerUn = QuizTextKey('numeros', 'a_confirmer_un');
  static const numerosAConfirmer = QuizTextKey('numeros', 'a_confirmer', {'n'});
  static const numerosSusUn = QuizTextKey('numeros', 'sus_un', {'n', 'total'});
  static const numerosSus = QuizTextKey('numeros', 'sus', {'n', 'total'});
  static const numerosGroupe = QuizTextKey('numeros', 'groupe', {
    'debut',
    'fin',
  });
  static const numerosQuestionNom = QuizTextKey('numeros', 'question_nom', {
    'n',
  });
  static const numerosQuestionNumero = QuizTextKey(
    'numeros',
    'question_numero',
    {'sourate'},
  );
  static const dialoguesResetVersetsUn = QuizTextKey(
    'dialogues',
    'reset_versets_un',
  );
  static const dialoguesResetVersets = QuizTextKey(
    'dialogues',
    'reset_versets',
    {'n'},
  );
  static const maitriseEtapeVerset = QuizTextKey('maitrise', 'etape_verset', {
    'n',
  });
  static const maitriseMedailleJours = QuizTextKey(
    'maitrise',
    'medaille_jours',
  );
  static const maitriseMedailleEtapesUne = QuizTextKey(
    'maitrise',
    'medaille_etapes_une',
  );
  static const maitriseMedailleEtapes = QuizTextKey(
    'maitrise',
    'medaille_etapes',
  );
  static const maitriseMedailleVersets = QuizTextKey(
    'maitrise',
    'medaille_versets',
  );
  static const maitriseVoirMedaille = QuizTextKey('maitrise', 'voir_medaille');
  static const maitriseContinuer = QuizTextKey('maitrise', 'continuer');
  static const maitriseApprendre = QuizTextKey('maitrise', 'apprendre');
  static const maitriseFicheGagnee = QuizTextKey('maitrise', 'fiche_gagnee', {
    'date',
  });
  static const maitriseFicheACommencer = QuizTextKey(
    'maitrise',
    'fiche_a_commencer',
    {'n'},
  );
  static const maitriseFicheMedaille = QuizTextKey(
    'maitrise',
    'fiche_medaille',
  );
  static const maitriseTuileFini = QuizTextKey('maitrise', 'tuile_fini');
  static const maitriseTuileDemain = QuizTextKey('maitrise', 'tuile_demain', {
    'sourate',
  });
  static const maitriseTuileVerifierUn = QuizTextKey(
    'maitrise',
    'tuile_verifier_un',
    {'sourate'},
  );
  static const maitriseTuileVerifier = QuizTextKey(
    'maitrise',
    'tuile_verifier',
    {'n', 'sourate'},
  );
  static const maitriseTuileConfirmerUn = QuizTextKey(
    'maitrise',
    'tuile_confirmer_un',
    {'sourate'},
  );
  static const maitriseTuileConfirmer = QuizTextKey(
    'maitrise',
    'tuile_confirmer',
    {'n', 'sourate'},
  );
  static const maitriseTuileSusUn = QuizTextKey('maitrise', 'tuile_sus_un', {
    'n',
    'sourate',
    'total',
  });
  static const maitriseTuileSus = QuizTextKey('maitrise', 'tuile_sus', {
    'n',
    'sourate',
    'total',
  });
  static const maitriseTuileDebut = QuizTextKey('maitrise', 'tuile_debut', {
    'sourate',
  });
  static const maitriseTuileTitre = QuizTextKey('maitrise', 'tuile_titre');
  static const maitriseFinMedailleTexte = QuizTextKey(
    'maitrise',
    'fin_medaille_texte',
  );
  static const maitriseFinDemain = QuizTextKey('maitrise', 'fin_demain');
  static const maitriseFinVerifiesTexteUne = QuizTextKey(
    'maitrise',
    'fin_verifies_texte_une',
    {'n', 'total'},
  );
  static const maitriseFinVerifiesTexte = QuizTextKey(
    'maitrise',
    'fin_verifies_texte',
    {'n', 'total'},
  );
  static const maitriseFinVerifiesTitre = QuizTextKey(
    'maitrise',
    'fin_verifies_titre',
  );
  static const maitriseFinReapprendreBouton = QuizTextKey(
    'maitrise',
    'fin_reapprendre_bouton',
  );
  static const maitriseFinReapprendre = QuizTextKey(
    'maitrise',
    'fin_reapprendre',
  );
  static const maitriseFinResteUn = QuizTextKey('maitrise', 'fin_reste_un');
  static const maitriseFinReste = QuizTextKey('maitrise', 'fin_reste', {'n'});
  static const maitriseFinConfirmesZero = QuizTextKey(
    'maitrise',
    'fin_confirmes_zero',
  );
  static const maitriseFinConfirmesUn = QuizTextKey(
    'maitrise',
    'fin_confirmes_un',
  );
  static const maitriseFinConfirmes = QuizTextKey('maitrise', 'fin_confirmes', {
    'n',
  });
  static const maitriseFinContinuer = QuizTextKey('maitrise', 'fin_continuer');
  static const maitriseFinRetour = QuizTextKey('maitrise', 'fin_retour');
  static const maitriseFinEtapeSuivante = QuizTextKey(
    'maitrise',
    'fin_etape_suivante',
  );
  static const maitriseFinEtapeTexte = QuizTextKey(
    'maitrise',
    'fin_etape_texte',
  );
  static const maitriseFinEtapeTitre = QuizTextKey(
    'maitrise',
    'fin_etape_titre',
    {'n'},
  );
  static const maitriseFauxVerifie = QuizTextKey('maitrise', 'faux_verifie', {
    'lettre',
  });
  static const maitriseFauxConfirme = QuizTextKey('maitrise', 'faux_confirme', {
    'lettre',
  });
  static const maitriseFauxExercice = QuizTextKey('maitrise', 'faux_exercice', {
    'lettre',
  });
  static const maitriseBonVerifie = QuizTextKey('maitrise', 'bon_verifie');
  static const maitriseBonConfirme = QuizTextKey('maitrise', 'bon_confirme');
  static const maitriseBonEncore = QuizTextKey('maitrise', 'bon_encore');
  static const maitriseBonSu = QuizTextKey('maitrise', 'bon_su');
  static const maitriseCarteVerification = QuizTextKey(
    'maitrise',
    'carte_verification',
    {'sourate'},
  );
  static const maitriseCarteConfirmation = QuizTextKey(
    'maitrise',
    'carte_confirmation',
    {'sourate'},
  );
  static const maitriseCarte = QuizTextKey('maitrise', 'carte', {
    'n',
    'sourate',
  });
  static const maitriseNoteRefrain = QuizTextKey('maitrise', 'note_refrain');
  static const maitriseNoteLettres = QuizTextKey('maitrise', 'note_lettres');
  static const maitriseRelu = QuizTextKey('maitrise', 'relu');
  static const maitrisePret = QuizTextKey('maitrise', 'pret');
  static const maitriseVersetPrecedent = QuizTextKey(
    'maitrise',
    'verset_precedent',
  );
  static const maitriseVersetSuivant = QuizTextKey(
    'maitrise',
    'verset_suivant',
  );
  static const maitriseDecouvrirTexte = QuizTextKey(
    'maitrise',
    'decouvrir_texte',
  );
  static const maitriseDecouvrirCompteur = QuizTextKey(
    'maitrise',
    'decouvrir_compteur',
    {'n', 'total'},
  );
  static const maitriseAutreSourate = QuizTextKey('maitrise', 'autre_sourate');
  static const maitriseBoutonSuivante = QuizTextKey(
    'maitrise',
    'bouton_suivante',
    {'sourate'},
  );
  static const maitriseBoutonVerifier = QuizTextKey(
    'maitrise',
    'bouton_verifier',
  );
  static const maitriseBoutonConfirmer = QuizTextKey(
    'maitrise',
    'bouton_confirmer',
  );
  static const maitriseBoutonReprendre = QuizTextKey(
    'maitrise',
    'bouton_reprendre',
    {'n'},
  );
  static const maitriseBoutonExercer = QuizTextKey(
    'maitrise',
    'bouton_exercer',
    {'n'},
  );
  static const maitriseBoutonDecouvrir = QuizTextKey(
    'maitrise',
    'bouton_decouvrir',
    {'n'},
  );
  static const maitriseGagneeTexte = QuizTextKey('maitrise', 'gagnee_texte');
  static const maitriseGagnee = QuizTextKey('maitrise', 'gagnee', {'date'});
  static const maitriseRafraichirTexte = QuizTextKey(
    'maitrise',
    'rafraichir_texte',
  );
  static const maitriseRafraichir = QuizTextKey('maitrise', 'rafraichir');
  static const maitriseDemainTexteUn = QuizTextKey(
    'maitrise',
    'demain_texte_un',
  );
  static const maitriseDemainTexte = QuizTextKey('maitrise', 'demain_texte', {
    'n',
  });
  static const maitriseDemain = QuizTextKey('maitrise', 'demain');
  static const maitriseAVerifierTexte = QuizTextKey(
    'maitrise',
    'a_verifier_texte',
  );
  static const maitriseAVerifierUn = QuizTextKey('maitrise', 'a_verifier_un');
  static const maitriseAVerifier = QuizTextKey('maitrise', 'a_verifier', {'n'});
  static const maitriseAConfirmerTexte = QuizTextKey(
    'maitrise',
    'a_confirmer_texte',
  );
  static const maitriseAConfirmerUn = QuizTextKey('maitrise', 'a_confirmer_un');
  static const maitriseAConfirmer = QuizTextKey('maitrise', 'a_confirmer', {
    'n',
  });
  static const maitriseEtatConfirmee = QuizTextKey(
    'maitrise',
    'etat_confirmee',
  );
  static const maitriseEtatAConfirmer = QuizTextKey(
    'maitrise',
    'etat_a_confirmer',
  );
  static const maitriseEtatEnCours = QuizTextKey('maitrise', 'etat_en_cours', {
    'n',
    'total',
  });
  static const maitriseEtatADecouvrir = QuizTextKey(
    'maitrise',
    'etat_a_decouvrir',
  );
  static const maitriseEtapeVersets = QuizTextKey('maitrise', 'etape_versets', {
    'debut',
    'fin',
  });
  static const maitriseEtape = QuizTextKey('maitrise', 'etape', {'n'});
  static const maitriseEtapesTitre = QuizTextKey('maitrise', 'etapes_titre');
  static const maitriseSusUn = QuizTextKey('maitrise', 'sus_un', {
    'n',
    'total',
  });
  static const maitriseSus = QuizTextKey('maitrise', 'sus', {'n', 'total'});
  static const maitriseConfirmesUn = QuizTextKey('maitrise', 'confirmes_un', {
    'n',
    'total',
  });
  static const maitriseConfirmes = QuizTextKey('maitrise', 'confirmes', {
    'n',
    'total',
  });
  static const maitriseRegle = QuizTextKey('maitrise', 'regle');
  static const maitriseCarteLabel = QuizTextKey('maitrise', 'carte_label', {
    'n',
    'versets',
  });
  static const bilansDefiNouveauRecord = QuizTextKey(
    'bilans',
    'defi_nouveau_record',
  );
  static const devineFinCaseRatee = QuizTextKey('devine', 'fin_case_ratee', {
    'sourate',
  });
  static const devineFinCaseTrouvee = QuizTextKey(
    'devine',
    'fin_case_trouvee',
    {'sourate'},
  );
  static const devineFinNouvelleSerie = QuizTextKey(
    'devine',
    'fin_nouvelle_serie',
  );
  static const devineFinPrisePour = QuizTextKey('devine', 'fin_prise_pour', {
    'autre',
  });
  static const devineFinReecouter = QuizTextKey('devine', 'fin_reecouter');
  static const devineFinRelire = QuizTextKey('devine', 'fin_relire');
  static const devineFinRelireTitre = QuizTextKey('devine', 'fin_relire_titre');
  static const devineFinNiveauRetour = QuizTextKey(
    'devine',
    'fin_niveau_retour',
    {'niveau'},
  );
  static const devineFinNiveauGagne = QuizTextKey(
    'devine',
    'fin_niveau_gagne',
    {'niveau'},
  );
  static const devineFinNiveauEncore = QuizTextKey(
    'devine',
    'fin_niveau_encore',
    {'seuil'},
  );
  static const devineFinNiveauRegle = QuizTextKey(
    'devine',
    'fin_niveau_regle',
    {'seuil', 'total'},
  );
  static const devineFinVersNiveau = QuizTextKey('devine', 'fin_vers_niveau', {
    'niveau',
  });
  static const devineFinSerieX = QuizTextKey('devine', 'fin_serie_x', {'n'});
  static const devineFinRecordEgale = QuizTextKey('devine', 'fin_record_egale');
  static const devineFinEntete = QuizTextKey('devine', 'fin_entete');
  static const etatsVidesPerformancesInfo = QuizTextKey(
    'etats_vides',
    'performances_info',
  );
  static const etatsVidesPerformancesTexte = QuizTextKey(
    'etats_vides',
    'performances_texte',
  );
  static const etatsVidesPerformancesTitre = QuizTextKey(
    'etats_vides',
    'performances_titre',
  );
  static const badgesChampionDuelTexte = QuizTextKey(
    'badges',
    'champion_duel_texte',
    {'n'},
  );
  static const badgesChampionDuelTitre = QuizTextKey(
    'badges',
    'champion_duel_titre',
  );
  static const badgesDemiCollectionTexte = QuizTextKey(
    'badges',
    'demi_collection_texte',
    {'n'},
  );
  static const badgesDemiCollectionTitre = QuizTextKey(
    'badges',
    'demi_collection_titre',
  );
  static const badgesUnMoisTexte = QuizTextKey('badges', 'un_mois_texte', {
    'n',
    'total',
  });
  static const badgesUnMoisTitre = QuizTextKey('badges', 'un_mois_titre');
  static const badgesMemoireSolideTexte = QuizTextKey(
    'badges',
    'memoire_solide_texte',
    {'n'},
  );
  static const badgesMemoireSolideTitre = QuizTextKey(
    'badges',
    'memoire_solide_titre',
  );
  static const badgesDefiReussiTexte = QuizTextKey(
    'badges',
    'defi_reussi_texte',
    {'n'},
  );
  static const badgesDefiReussiTitre = QuizTextKey(
    'badges',
    'defi_reussi_titre',
  );
  static const badgesUneSemaineTexte = QuizTextKey(
    'badges',
    'une_semaine_texte',
    {'n'},
  );
  static const badgesUneSemaineTitre = QuizTextKey(
    'badges',
    'une_semaine_titre',
  );
  static const badgesContinuer = QuizTextKey('badges', 'continuer');
  static const badgesVoir = QuizTextKey('badges', 'voir');
  static const badgesPourToujoursPlusieurs = QuizTextKey(
    'badges',
    'pour_toujours_plusieurs',
  );
  static const badgesPourToujours = QuizTextKey('badges', 'pour_toujours');
  static const badgesNouveaux = QuizTextKey('badges', 'nouveaux', {'n'});
  static const badgesNouveau = QuizTextKey('badges', 'nouveau');
  static const performancesVideJouer = QuizTextKey(
    'performances',
    'vide_jouer',
  );
  static const performancesVideQuestions = QuizTextKey(
    'performances',
    'vide_questions',
  );
  static const performancesVideSourates = QuizTextKey(
    'performances',
    'vide_sourates',
  );
  static const performancesVideMedailles = QuizTextKey(
    'performances',
    'vide_medailles',
  );
  static const performancesVideAttend = QuizTextKey(
    'performances',
    'vide_attend',
  );
  static const performancesVideJour = QuizTextKey('performances', 'vide_jour');
  static const performancesMaLectureTexte = QuizTextKey(
    'performances',
    'ma_lecture_texte',
  );
  static const performancesMaLecture = QuizTextKey(
    'performances',
    'ma_lecture',
  );
  static const performancesMoyenne = QuizTextKey('performances', 'moyenne');
  static const performancesMinutes = QuizTextKey('performances', 'minutes', {
    'n',
  });
  static const performancesHeures = QuizTextKey('performances', 'heures', {
    'n',
  });
  static const performancesLectureActive = QuizTextKey(
    'performances',
    'lecture_active',
  );
  static const performancesKhatmsUn = QuizTextKey('performances', 'khatms_un');
  static const performancesKhatms = QuizTextKey('performances', 'khatms');
  static const performancesPagesLuesUne = QuizTextKey(
    'performances',
    'pages_lues_une',
  );
  static const performancesPagesLues = QuizTextKey(
    'performances',
    'pages_lues',
  );
  static const performancesDuelsGagnesUn = QuizTextKey(
    'performances',
    'duels_gagnes_un',
  );
  static const performancesDuelsGagnes = QuizTextKey(
    'performances',
    'duels_gagnes',
  );
  static const performancesSouratesCollection = QuizTextKey(
    'performances',
    'sourates_collection',
  );
  static const performancesRecordDefi = QuizTextKey(
    'performances',
    'record_defi',
  );
  static const performancesMaitriseesUne = QuizTextKey(
    'performances',
    'maitrisees_une',
  );
  static const performancesMaitrisees = QuizTextKey(
    'performances',
    'maitrisees',
  );
  static const performancesTrouveesPremierCoup = QuizTextKey(
    'performances',
    'trouvees_premier_coup',
  );
  static const performancesReponduesUne = QuizTextKey(
    'performances',
    'repondues_une',
  );
  static const performancesRepondues = QuizTextKey('performances', 'repondues');
  static const performancesAvecOuSansObjectif = QuizTextKey(
    'performances',
    'avec_ou_sans_objectif',
  );
  static const performancesSectionLecture = QuizTextKey(
    'performances',
    'section_lecture',
  );
  static const performancesSectionQuiz = QuizTextKey(
    'performances',
    'section_quiz',
  );
  static const performancesRecitNom = QuizTextKey('performances', 'recit_nom', {
    'prophete',
  });
  static const performancesCommencer = QuizTextKey('performances', 'commencer');
  static const performancesBadgeObtenu = QuizTextKey(
    'performances',
    'badge_obtenu',
    {'date'},
  );
  static const performancesBadges = QuizTextKey('performances', 'badges');
  static const performancesCompte = QuizTextKey('performances', 'compte', {
    'n',
    'total',
  });
  static const performancesToutVoir = QuizTextKey('performances', 'tout_voir');
  static const performancesMedaillesRecits = QuizTextKey(
    'performances',
    'medailles_recits',
  );
  static const performancesGraceUtilisee = QuizTextKey(
    'performances',
    'grace_utilisee',
  );
  static const performancesGraceDisponible = QuizTextKey(
    'performances',
    'grace_disponible',
  );
  static const performancesGraphiqueLecteur = QuizTextKey(
    'performances',
    'graphique_lecteur',
    {'jours', 'max', 'n'},
  );
  static const performancesGraphiqueVide = QuizTextKey(
    'performances',
    'graphique_vide',
  );
  static const performancesMaximum = QuizTextKey('performances', 'maximum', {
    'n',
  });
  static const performancesPeriode = QuizTextKey('performances', 'periode', {
    'n',
  });
  static const performancesQuestionsParJour = QuizTextKey(
    'performances',
    'questions_par_jour',
  );
  static const performancesMoisSuivant = QuizTextKey(
    'performances',
    'mois_suivant',
  );
  static const performancesMoisPrecedent = QuizTextKey(
    'performances',
    'mois_precedent',
  );
  static const performancesAujourdhui = QuizTextKey(
    'performances',
    'aujourdhui',
  );
  static const performancesJourFait = QuizTextKey('performances', 'jour_fait');
  static const performancesJourAVenir = QuizTextKey(
    'performances',
    'jour_a_venir',
  );
  static const performancesJourRien = QuizTextKey('performances', 'jour_rien');
  static const performancesJourGrace = QuizTextKey(
    'performances',
    'jour_grace',
  );
  static const performancesJourQuiz = QuizTextKey('performances', 'jour_quiz');
  static const performancesJourLecture = QuizTextKey(
    'performances',
    'jour_lecture',
  );
  static const performancesJourLesDeux = QuizTextKey(
    'performances',
    'jour_les_deux',
  );
  static const performancesChiffresTexteAucune = QuizTextKey(
    'performances',
    'chiffres_texte_aucune',
  );
  static const performancesChiffresTexteUne = QuizTextKey(
    'performances',
    'chiffres_texte_une',
    {'p'},
  );
  static const performancesChiffresTexte = QuizTextKey(
    'performances',
    'chiffres_texte',
    {'n', 'p'},
  );
  static const performancesChiffresTitre = QuizTextKey(
    'performances',
    'chiffres_titre',
  );
  static const performancesReussitesBadgesUn = QuizTextKey(
    'performances',
    'reussites_badges_un',
    {'n'},
  );
  static const performancesReussitesBadges = QuizTextKey(
    'performances',
    'reussites_badges',
    {'n'},
  );
  static const performancesReussitesMedaillesUne = QuizTextKey(
    'performances',
    'reussites_medailles_une',
    {'n'},
  );
  static const performancesReussitesMedailles = QuizTextKey(
    'performances',
    'reussites_medailles',
    {'n'},
  );
  static const performancesReussitesTitre = QuizTextKey(
    'performances',
    'reussites_titre',
  );
  static const performancesCalendrierTexte = QuizTextKey(
    'performances',
    'calendrier_texte',
  );
  static const performancesCalendrierTitre = QuizTextKey(
    'performances',
    'calendrier_titre',
  );
  static const performancesExplorer = QuizTextKey('performances', 'explorer');
  static const performancesRecitManchesUne = QuizTextKey(
    'performances',
    'recit_manches_une',
    {'prophete'},
  );
  static const performancesRecitManches = QuizTextKey(
    'performances',
    'recit_manches',
    {'n', 'prophete'},
  );
  static const performancesRecitSemaine = QuizTextKey(
    'performances',
    'recit_semaine',
  );
  static const performancesEnRevision = QuizTextKey(
    'performances',
    'en_revision',
  );
  static const performancesRetrouveesUne = QuizTextKey(
    'performances',
    'retrouvees_une',
  );
  static const performancesRetrouvees = QuizTextKey(
    'performances',
    'retrouvees',
  );
  static const performancesPremierCoupUne = QuizTextKey(
    'performances',
    'premier_coup_une',
  );
  static const performancesPremierCoup = QuizTextKey(
    'performances',
    'premier_coup',
    {'n'},
  );
  static const performancesQuestionsUne = QuizTextKey(
    'performances',
    'questions_une',
  );
  static const performancesQuestions = QuizTextKey('performances', 'questions');
  static const performancesTaSemaine = QuizTextKey(
    'performances',
    'ta_semaine',
  );
  static const performancesTonRecord = QuizTextKey(
    'performances',
    'ton_record',
  );
  static const performancesCetteSemaine = QuizTextKey(
    'performances',
    'cette_semaine',
  );
  static const performancesJoursAffileeUn = QuizTextKey(
    'performances',
    'jours_affilee_un',
  );
  static const performancesJoursAffilee = QuizTextKey(
    'performances',
    'jours_affilee',
  );
  static const performancesTitre = QuizTextKey('performances', 'titre');
  static const duelVerset = QuizTextKey('duel', 'verset', {'ref'});
  static const jeuxDuelSousTitre = QuizTextKey('jeux', 'duel_sous_titre');
  static const jeuxDuelTitre = QuizTextKey('jeux', 'duel_titre');
  static const dialoguesArreterDuel = QuizTextKey('dialogues', 'arreter_duel');
  static const dialoguesReprendre = QuizTextKey('dialogues', 'reprendre');
  static const dialoguesDuelPauseTexte = QuizTextKey(
    'dialogues',
    'duel_pause_texte',
    {'q', 'total'},
  );
  static const dialoguesDuelPause = QuizTextKey('dialogues', 'duel_pause');
  static const duelTerminer = QuizTextKey('duel', 'terminer');
  static const duelRevanche = QuizTextKey('duel', 'revanche');
  static const duelJustes = QuizTextKey('duel', 'justes', {'n', 'total'});
  static const duelPts = QuizTextKey('duel', 'pts', {'n'});
  static const duelEgalite = QuizTextKey('duel', 'egalite');
  static const duelBienJoue = QuizTextKey('duel', 'bien_joue', {'nom'});
  static const duelVictoire = QuizTextKey('duel', 'victoire', {'nom'});
  static const duelScore = QuizTextKey('duel', 'score', {'a', 'b'});
  static const duelFin = QuizTextKey('duel', 'fin');
  static const duelPointsBonus = QuizTextKey('duel', 'points_bonus', {
    'b',
    'n',
  });
  static const duelPoints = QuizTextKey('duel', 'points', {'n'});
  static const duelTemps = QuizTextKey('duel', 'temps');
  static const duelRate = QuizTextKey('duel', 'rate');
  static const duelBonne = QuizTextKey('duel', 'bonne');
  static const duelPauseBouton = QuizTextKey('duel', 'pause_bouton');
  static const duelRapidite = QuizTextKey('duel', 'rapidite', {'n'});
  static const duelEnvoyee = QuizTextKey('duel', 'envoyee', {'nom'});
  static const duelQuestion = QuizTextKey('duel', 'question', {'n', 'total'});
  static const duelPretFait = QuizTextKey('duel', 'pret_fait');
  static const duelPret = QuizTextKey('duel', 'pret');
  static const duelPretAide = QuizTextKey('duel', 'pret_aide');
  static const duelNQuestions = QuizTextKey('duel', 'n_questions', {'n'});
  static const duelPrets = QuizTextKey('duel', 'prets');
  static const duelLancer = QuizTextKey('duel', 'lancer');
  static const duelConsigne = QuizTextKey('duel', 'consigne');
  static const duelTheme = QuizTextKey('duel', 'theme');
  static const duelQuestions = QuizTextKey('duel', 'questions');
  static const duelVs = QuizTextKey('duel', 'vs');
  static const duelNom2 = QuizTextKey('duel', 'nom2');
  static const duelNom1 = QuizTextKey('duel', 'nom1');
  static const duelPrenom = QuizTextKey('duel', 'prenom');
  static const duelJoueur2 = QuizTextKey('duel', 'joueur2');
  static const duelJoueur1 = QuizTextKey('duel', 'joueur1');
  static const duelTitre = QuizTextKey('duel', 'titre');
  static const reglagesChronoDefiTexte = QuizTextKey(
    'reglages',
    'chrono_defi_texte',
  );
  static const reglagesChronoDefi = QuizTextKey('reglages', 'chrono_defi');
  static const jeuxDefiSousTitre = QuizTextKey('jeux', 'defi_sous_titre');
  static const jeuxDefiTitre = QuizTextKey('jeux', 'defi_titre');
  static const dialoguesContinuerJouer = QuizTextKey(
    'dialogues',
    'continuer_jouer',
  );
  static const dialoguesQuitterDefiTexte = QuizTextKey(
    'dialogues',
    'quitter_defi_texte',
  );
  static const dialoguesQuitterDefiTitre = QuizTextKey(
    'dialogues',
    'quitter_defi_titre',
  );
  static const bilansDefiPlusQuUne = QuizTextKey('bilans', 'defi_plus_qu_une');
  static const bilansDefiViePerdue = QuizTextKey('bilans', 'defi_vie_perdue');
  static const defiFinErreur = QuizTextKey('defi', 'fin_erreur');
  static const defiFinErreurs = QuizTextKey('defi', 'fin_erreurs', {'n'});
  static const defiFinMoyenne = QuizTextKey('defi', 'fin_moyenne');
  static const defiFinJouee = QuizTextKey('defi', 'fin_jouee');
  static const defiFinJouees = QuizTextKey('defi', 'fin_jouees');
  static const defiFinRecord = QuizTextKey('defi', 'fin_record', {'n'});
  static const defiFinAncien = QuizTextKey('defi', 'fin_ancien', {'n'});
  static const defiFinScoreUn = QuizTextKey('defi', 'fin_score_un');
  static const defiFinScore = QuizTextKey('defi', 'fin_score');
  static const defiFinTout = QuizTextKey('defi', 'fin_tout');
  static const defiFinTitre = QuizTextKey('defi', 'fin_titre');
  static const defiFinNouveauRecord = QuizTextKey('defi', 'fin_nouveau_record');
  static const defiQuitterTerminer = QuizTextKey('defi', 'quitter_terminer');
  static const defiQuitterNouveau = QuizTextKey('defi', 'quitter_nouveau');
  static const defiQuitterRecord = QuizTextKey('defi', 'quitter_record', {'n'});
  static const defiQuitterScoreZero = QuizTextKey('defi', 'quitter_score_zero');
  static const defiQuitterScoreUn = QuizTextKey('defi', 'quitter_score_un');
  static const defiQuitterScore = QuizTextKey('defi', 'quitter_score', {'n'});
  static const defiIraRevision = QuizTextKey('defi', 'ira_revision');
  static const defiSansFauteFin = QuizTextKey('defi', 'sans_faute_fin');
  static const defiPlusDeVie = QuizTextKey('defi', 'plus_de_vie');
  static const defiResteVies = QuizTextKey('defi', 'reste_vies', {'n'});
  static const defiTempsEcoule = QuizTextKey('defi', 'temps_ecoule');
  static const defiSecondes = QuizTextKey('defi', 'secondes', {'n'});
  static const defiViesDescription = QuizTextKey('defi', 'vies_description', {
    'n',
    'total',
  });
  static const defiPasIndice = QuizTextKey('defi', 'pas_indice');
  static const defiCarteSourates = QuizTextKey('defi', 'carte_sourates');
  static const defiCarteRecit = QuizTextKey('defi', 'carte_recit', {
    'prophete',
  });
  static const defiBattu = QuizTextKey('defi', 'battu');
  static const defiPremier = QuizTextKey('defi', 'premier');
  static const defiEncore = QuizTextKey('defi', 'encore', {'n'});
  static const defiRecordCourt = QuizTextKey('defi', 'record_court', {'n'});
  static const defiBonnesUne = QuizTextKey('defi', 'bonnes_une', {'n'});
  static const defiBonnes = QuizTextKey('defi', 'bonnes', {'n'});
  static const defiQuestionN = QuizTextKey('defi', 'question_n', {'n'});
  static const defiTuileRecord = QuizTextKey('defi', 'tuile_record', {'n'});
  static const defiLancer = QuizTextKey('defi', 'lancer');
  static const defiChronoOui = QuizTextKey('defi', 'chrono_oui');
  static const defiChronoNon = QuizTextKey('defi', 'chrono_non');
  static const defiChrono = QuizTextKey('defi', 'chrono', {'s'});
  static const defiThemeSourates = QuizTextKey('defi', 'theme_sourates');
  static const defiThemeRecits = QuizTextKey('defi', 'theme_recits');
  static const defiThemeTout = QuizTextKey('defi', 'theme_tout');
  static const defiQuestions = QuizTextKey('defi', 'questions');
  static const defiModeSansFaute = QuizTextKey('defi', 'mode_sans_faute');
  static const defiModeVies = QuizTextKey('defi', 'mode_vies', {'n'});
  static const defiMode = QuizTextKey('defi', 'mode');
  static const defiRecordAucun = QuizTextKey('defi', 'record_aucun');
  static const defiRecordUn = QuizTextKey('defi', 'record_un');
  static const defiRecord = QuizTextKey('defi', 'record', {'n'});
  static const defiIntroSansFaute = QuizTextKey('defi', 'intro_sans_faute');
  static const defiIntro = QuizTextKey('defi', 'intro', {'n'});
  static const dialoguesResetDefi = QuizTextKey('dialogues', 'reset_defi');
  static const memorisationRecitationAttente = QuizTextKey(
    'memorisation',
    'recitation_attente',
    {'n'},
  );
  static const memorisationRecitationEnCours = QuizTextKey(
    'memorisation',
    'recitation_en_cours',
    {'fait', 'n', 'total'},
  );
  static const memorisationRecitationATelecharger = QuizTextKey(
    'memorisation',
    'recitation_a_telecharger',
    {'n', 'taille'},
  );
  static const memorisationRecitationPret = QuizTextKey(
    'memorisation',
    'recitation_pret',
    {'n'},
  );
  static const memorisationRecitationEcoute = QuizTextKey(
    'memorisation',
    'recitation_ecoute',
  );
  static const audioJuzPlusTard = QuizTextKey('audio', 'juz_plus_tard');
  static const audioJuzJouer = QuizTextKey('audio', 'juz_jouer');
  static const audioJuzTelecharger = QuizTextKey('audio', 'juz_telecharger', {
    'n',
  });
  static const audioJuzMobile = QuizTextKey('audio', 'juz_mobile', {'taille'});
  static const audioJuzAttente = QuizTextKey('audio', 'juz_attente');
  static const audioJuzWifi = QuizTextKey('audio', 'juz_wifi', {'n'});
  static const audioJuzDetail = QuizTextKey('audio', 'juz_detail', {
    'n',
    'recitateur',
    'taille',
  });
  static const audioJuzTexte = QuizTextKey('audio', 'juz_texte');
  static const audioJuzTexteJeu = QuizTextKey('audio', 'juz_texte_jeu');
  static const audioJuzTitrePartiel = QuizTextKey(
    'audio',
    'juz_titre_partiel',
    {'n'},
  );
  static const audioJuzTitre = QuizTextKey('audio', 'juz_titre', {'n'});
  static const audioStockageJuzPartiel = QuizTextKey(
    'audio',
    'stockage_juz_partiel',
    {'n'},
  );
  static const audioStockageJuzReduire = QuizTextKey(
    'audio',
    'stockage_juz_reduire',
  );
  static const audioStockageJuzVoir = QuizTextKey('audio', 'stockage_juz_voir');
  static const audioStockageJuzTotal = QuizTextKey(
    'audio',
    'stockage_juz_total',
    {'taille'},
  );
  static const audioStockageJuzTous = QuizTextKey('audio', 'stockage_juz_tous');
  static const audioStockageGroupeJuz = QuizTextKey(
    'audio',
    'stockage_groupe_juz',
  );
  static const dialoguesResetMemorisationUn = QuizTextKey(
    'dialogues',
    'reset_memorisation_un',
  );
  static const dialoguesResetMemorisation = QuizTextKey(
    'dialogues',
    'reset_memorisation',
    {'n'},
  );
  static const memorisationRetour = QuizTextKey('memorisation', 'retour');
  static const memorisationArabe = QuizTextKey('memorisation', 'arabe');
  static const memorisationChanger = QuizTextKey('memorisation', 'changer');
  static const memorisationRecommencer = QuizTextKey(
    'memorisation',
    'recommencer',
  );
  static const memorisationBilanSansFaute = QuizTextKey(
    'memorisation',
    'bilan_sans_faute',
  );
  static const memorisationBilanErreursUne = QuizTextKey(
    'memorisation',
    'bilan_erreurs_une',
  );
  static const memorisationBilanErreurs = QuizTextKey(
    'memorisation',
    'bilan_erreurs',
    {'n'},
  );
  static const memorisationBilanConfusions = QuizTextKey(
    'memorisation',
    'bilan_confusions',
  );
  static const memorisationBilanConfusion = QuizTextKey(
    'memorisation',
    'bilan_confusion',
  );
  static const memorisationBilanParSourate = QuizTextKey(
    'memorisation',
    'bilan_par_sourate',
  );
  static const memorisationBilanVusUn = QuizTextKey(
    'memorisation',
    'bilan_vus_un',
    {'total'},
  );
  static const memorisationBilanVus = QuizTextKey('memorisation', 'bilan_vus', {
    'total',
    'vus',
  });
  static const memorisationBilanEcartMoins = QuizTextKey(
    'memorisation',
    'bilan_ecart_moins',
    {'n'},
  );
  static const memorisationBilanEcartPlus = QuizTextKey(
    'memorisation',
    'bilan_ecart_plus',
    {'n'},
  );
  static const memorisationBilanReussite = QuizTextKey(
    'memorisation',
    'bilan_reussite',
    {'p'},
  );
  static const memorisationBilanTitre = QuizTextKey(
    'memorisation',
    'bilan_titre',
    {'niveau', 'zone'},
  );
  static const memorisationExplicationSourate = QuizTextKey(
    'memorisation',
    'explication_sourate',
    {'n', 'sourate'},
  );
  static const memorisationExplicationSuite = QuizTextKey(
    'memorisation',
    'explication_suite',
    {'apres', 'avant'},
  );
  static const memorisationVersetSuivant = QuizTextKey(
    'memorisation',
    'verset_suivant',
  );
  static const memorisationVersetAffiche = QuizTextKey(
    'memorisation',
    'verset_affiche',
  );
  static const memorisationSourateFaux = QuizTextKey(
    'memorisation',
    'sourate_faux',
    {'n', 'sourate'},
  );
  static const memorisationSourateBon = QuizTextKey(
    'memorisation',
    'sourate_bon',
    {'n', 'sourate'},
  );
  static const memorisationSuiteFaux = QuizTextKey(
    'memorisation',
    'suite_faux',
    {'ref'},
  );
  static const memorisationSuiteBon = QuizTextKey('memorisation', 'suite_bon', {
    'ref',
  });
  static const memorisationVersetAvant = QuizTextKey(
    'memorisation',
    'verset_avant',
  );
  static const memorisationNoteRefrain = QuizTextKey(
    'memorisation',
    'note_refrain',
  );
  static const memorisationNotePieges = QuizTextKey(
    'memorisation',
    'note_pieges',
  );
  static const memorisationNoteZone = QuizTextKey('memorisation', 'note_zone');
  static const memorisationSourateNumero = QuizTextKey(
    'memorisation',
    'sourate_numero',
    {'n'},
  );
  static const memorisationQuestionSuite = QuizTextKey(
    'memorisation',
    'question_suite',
  );
  static const memorisationQuestionSourate = QuizTextKey(
    'memorisation',
    'question_sourate',
  );
  static const memorisationNouvelleTexte = QuizTextKey(
    'memorisation',
    'nouvelle_texte',
  );
  static const memorisationNouvelle = QuizTextKey('memorisation', 'nouvelle');
  static const memorisationReprendre = QuizTextKey('memorisation', 'reprendre');
  static const memorisationEnCoursTexte = QuizTextKey(
    'memorisation',
    'en_cours_texte',
    {'q', 'total', 'zone'},
  );
  static const memorisationEnCoursTitre = QuizTextKey(
    'memorisation',
    'en_cours_titre',
  );
  static const memorisationCommencerUne = QuizTextKey(
    'memorisation',
    'commencer_une',
    {'zone'},
  );
  static const memorisationCommencer = QuizTextKey(
    'memorisation',
    'commencer',
    {'n', 'zone'},
  );
  static const memorisationElargirZone = QuizTextKey(
    'memorisation',
    'elargir_zone',
    {'zone'},
  );
  static const memorisationElargirVoisines = QuizTextKey(
    'memorisation',
    'elargir_voisines',
  );
  static const memorisationElargir = QuizTextKey('memorisation', 'elargir');
  static const memorisationAucune = QuizTextKey('memorisation', 'aucune');
  static const memorisationPossiblesUne = QuizTextKey(
    'memorisation',
    'possibles_une',
  );
  static const memorisationPossibles = QuizTextKey(
    'memorisation',
    'possibles',
    {'n'},
  );
  static const memorisationNombre = QuizTextKey('memorisation', 'nombre');
  static const memorisationPiegesTexte = QuizTextKey(
    'memorisation',
    'pieges_texte',
  );
  static const memorisationPieges = QuizTextKey('memorisation', 'pieges');
  static const memorisationNormalTexte = QuizTextKey(
    'memorisation',
    'normal_texte',
  );
  static const memorisationNormal = QuizTextKey('memorisation', 'normal');
  static const memorisationNiveau = QuizTextKey('memorisation', 'niveau');
  static const memorisationRecitation = QuizTextKey(
    'memorisation',
    'recitation',
    {'recitateur'},
  );
  static const memorisationChoisir = QuizTextKey('memorisation', 'choisir');
  static const memorisationDejaTravaille = QuizTextKey(
    'memorisation',
    'deja_travaille',
  );
  static const memorisationResumeVersets = QuizTextKey(
    'memorisation',
    'resume_versets',
    {'n'},
  );
  static const memorisationResumeSouratesUne = QuizTextKey(
    'memorisation',
    'resume_sourates_une',
  );
  static const memorisationResumeSourates = QuizTextKey(
    'memorisation',
    'resume_sourates',
    {'n'},
  );
  static const memorisationZoneSouratesPlusieurs = QuizTextKey(
    'memorisation',
    'zone_sourates_plusieurs',
    {'n'},
  );
  static const memorisationZoneQuartPlusieurs = QuizTextKey(
    'memorisation',
    'zone_quart_plusieurs',
    {'n'},
  );
  static const memorisationZoneHizbPlusieurs = QuizTextKey(
    'memorisation',
    'zone_hizb_plusieurs',
    {'n'},
  );
  static const memorisationZoneJuzPlusieurs = QuizTextKey(
    'memorisation',
    'zone_juz_plusieurs',
    {'n'},
  );
  static const memorisationZoneTout = QuizTextKey('memorisation', 'zone_tout');
  static const memorisationZoneQuart = QuizTextKey(
    'memorisation',
    'zone_quart',
    {'n'},
  );
  static const memorisationZoneHizb = QuizTextKey('memorisation', 'zone_hizb', {
    'n',
  });
  static const memorisationZoneJuz = QuizTextKey('memorisation', 'zone_juz', {
    'n',
  });
  static const memorisationOngletTout = QuizTextKey(
    'memorisation',
    'onglet_tout',
  );
  static const memorisationOngletQuart = QuizTextKey(
    'memorisation',
    'onglet_quart',
  );
  static const memorisationOngletHizb = QuizTextKey(
    'memorisation',
    'onglet_hizb',
  );
  static const memorisationOngletJuz = QuizTextKey(
    'memorisation',
    'onglet_juz',
  );
  static const memorisationOngletSourates = QuizTextKey(
    'memorisation',
    'onglet_sourates',
  );
  static const memorisationOu = QuizTextKey('memorisation', 'ou');
  static const memorisationTuileZone = QuizTextKey(
    'memorisation',
    'tuile_zone',
    {'p', 'zone'},
  );
  static const memorisationTuileTexte = QuizTextKey(
    'memorisation',
    'tuile_texte',
  );
  static const memorisationTitre = QuizTextKey('memorisation', 'titre');
  static const partageMessageSourate = QuizTextKey(
    'partage',
    'message_sourate',
    {'sourate'},
  );
  static const dialoguesResetMedaillesSouratesUne = QuizTextKey(
    'dialogues',
    'reset_medailles_sourates_une',
  );
  static const dialoguesResetMedaillesSourates = QuizTextKey(
    'dialogues',
    'reset_medailles_sourates',
    {'n'},
  );
  static const dialoguesResetSouratesUne = QuizTextKey(
    'dialogues',
    'reset_sourates_une',
  );
  static const dialoguesResetSourates = QuizTextKey(
    'dialogues',
    'reset_sourates',
    {'n'},
  );
  static const bilansVoirSourate = QuizTextKey('bilans', 'voir_sourate');
  static const bilansMedailleSourateTexte = QuizTextKey(
    'bilans',
    'medaille_sourate_texte',
  );
  static const bilansMedaillesSouratesVide = QuizTextKey(
    'bilans',
    'medailles_sourates_vide',
  );
  static const bilansMedaillesRegleSourates = QuizTextKey(
    'bilans',
    'medailles_regle_sourates',
  );
  static const bilansMedaillesGroupeSourates = QuizTextKey(
    'bilans',
    'medailles_groupe_sourates',
  );
  static const partageImageDecouvreSourates = QuizTextKey(
    'partage',
    'image_decouvre_sourates',
  );
  static const partageImageProgressionSouratesUne = QuizTextKey(
    'partage',
    'image_progression_sourates_une',
  );
  static const partageImageProgressionSourates = QuizTextKey(
    'partage',
    'image_progression_sourates',
    {'n'},
  );
  static const epreuveVersetCourt = QuizTextKey('epreuve', 'verset_court', {
    'n',
  });
  static const epreuveVoirResultat = QuizTextKey('epreuve', 'voir_resultat');
  static const epreuveSuivante = QuizTextKey('epreuve', 'suivante');
  static const epreuveSonIndisponible = QuizTextKey(
    'epreuve',
    'son_indisponible',
  );
  static const epreuveArreter = QuizTextKey('epreuve', 'arreter');
  static const epreuveEcouter = QuizTextKey('epreuve', 'ecouter');
  static const epreuveTonChoix = QuizTextKey('epreuve', 'ton_choix');
  static const epreuveBonneReponse = QuizTextKey('epreuve', 'bonne_reponse');
  static const epreuveResultatFaux = QuizTextKey('epreuve', 'resultat_faux');
  static const epreuveResultatBon = QuizTextKey('epreuve', 'resultat_bon');
  static const etatsVidesCollectionTexte = QuizTextKey(
    'etats_vides',
    'collection_texte',
  );
  static const etatsVidesCollectionTitre = QuizTextKey(
    'etats_vides',
    'collection_titre',
  );
  static const jeuxCollectionSousTitre = QuizTextKey(
    'jeux',
    'collection_sous_titre',
  );
  static const jeuxCollectionTitre = QuizTextKey('jeux', 'collection_titre');
  static const collectionQuestionArabe = QuizTextKey(
    'collection',
    'question_arabe',
  );
  static const collectionQuestionSens = QuizTextKey(
    'collection',
    'question_sens',
  );
  static const collectionLire = QuizTextKey('collection', 'lire');
  static const collectionTrouverSens = QuizTextKey(
    'collection',
    'trouver_sens',
  );
  static const collectionSavoirADecouvrir = QuizTextKey(
    'collection',
    'savoir_a_decouvrir',
  );
  static const collectionSavoirSensTrouve = QuizTextKey(
    'collection',
    'savoir_sens_trouve',
    {'sens', 'sourate'},
  );
  static const collectionSavoirSens = QuizTextKey('collection', 'savoir_sens');
  static const collectionSavoirNumero = QuizTextKey(
    'collection',
    'savoir_numero',
  );
  static const collectionFicheCeQueTuSais = QuizTextKey(
    'collection',
    'fiche_ce_que_tu_sais',
  );
  static const collectionFicheMedinoise = QuizTextKey(
    'collection',
    'fiche_medinoise',
    {'n'},
  );
  static const collectionFicheMecquoise = QuizTextKey(
    'collection',
    'fiche_mecquoise',
    {'n'},
  );
  static const collectionFicheSourate = QuizTextKey(
    'collection',
    'fiche_sourate',
    {'n'},
  );
  static const collectionCaseDescription = QuizTextKey(
    'collection',
    'case_description',
    {'n', 'sourate', 'etat'},
  );
  static const collectionCommentNote = QuizTextKey(
    'collection',
    'comment_note',
  );
  static const collectionCommentTitre = QuizTextKey(
    'collection',
    'comment_titre',
  );
  static const collectionReprendre = QuizTextKey('collection', 'reprendre');
  static const collectionFiltreVide = QuizTextKey('collection', 'filtre_vide');
  static const collectionLegendeCompletee = QuizTextKey(
    'collection',
    'legende_completee',
  );
  static const collectionFiltreADecouvrir = QuizTextKey(
    'collection',
    'filtre_a_decouvrir',
  );
  static const collectionFiltreJuzAmma = QuizTextKey(
    'collection',
    'filtre_juz_amma',
  );
  static const collectionFiltreEnCours = QuizTextKey(
    'collection',
    'filtre_en_cours',
  );
  static const collectionFiltreToutes = QuizTextKey(
    'collection',
    'filtre_toutes',
  );
  static const collectionSousTitre = QuizTextKey('collection', 'sous_titre');
  static const collectionCompleteesZero = QuizTextKey(
    'collection',
    'completees_zero',
  );
  static const collectionCompleteesUne = QuizTextKey(
    'collection',
    'completees_une',
  );
  static const collectionCompletees = QuizTextKey('collection', 'completees', {
    'n',
  });
  static const collectionTuileCompte = QuizTextKey(
    'collection',
    'tuile_compte',
    {'n', 'total'},
  );
  static const audioMo = QuizTextKey('audio', 'mo', {'n'});
  static const audioViderGarder = QuizTextKey('audio', 'vider_garder');
  static const audioViderConfirmer = QuizTextKey('audio', 'vider_confirmer');
  static const audioViderTexte = QuizTextKey('audio', 'vider_texte', {
    'taille',
  });
  static const audioViderTitre = QuizTextKey('audio', 'vider_titre');
  static const audioStockageVider = QuizTextKey('audio', 'stockage_vider', {
    'taille',
  });
  static const audioStockageGarderTexte = QuizTextKey(
    'audio',
    'stockage_garder_texte',
  );
  static const audioStockageGarder = QuizTextKey('audio', 'stockage_garder');
  static const audioStockageWifiTexte = QuizTextKey(
    'audio',
    'stockage_wifi_texte',
  );
  static const audioStockageWifi = QuizTextKey('audio', 'stockage_wifi');
  static const audioStockageGroupeOptions = QuizTextKey(
    'audio',
    'stockage_groupe_options',
  );
  static const audioStockageTaillePartielle = QuizTextKey(
    'audio',
    'stockage_taille_partielle',
    {'fait', 'total'},
  );
  static const audioStockageTaille = QuizTextKey('audio', 'stockage_taille', {
    'taille',
  });
  static const audioStockageVersetsAVenir = QuizTextKey(
    'audio',
    'stockage_versets_a_venir',
    {'n'},
  );
  static const audioStockageVersetsEnCours = QuizTextKey(
    'audio',
    'stockage_versets_en_cours',
    {'n'},
  );
  static const audioStockageVersetsAttenteWifi = QuizTextKey(
    'audio',
    'stockage_versets_attente_wifi',
    {'n'},
  );
  static const audioStockageVersets = QuizTextKey('audio', 'stockage_versets', {
    'n',
  });
  static const audioStockageDifficile = QuizTextKey(
    'audio',
    'stockage_difficile',
  );
  static const audioStockageMoyen = QuizTextKey('audio', 'stockage_moyen');
  static const audioStockageFacile = QuizTextKey('audio', 'stockage_facile');
  static const audioStockageGroupeDevine = QuizTextKey(
    'audio',
    'stockage_groupe_devine',
  );
  static const audioStockagePlace = QuizTextKey('audio', 'stockage_place', {
    'taille',
  });
  static const reglagesGerer = QuizTextKey('reglages', 'gerer');
  static const reglagesHorsConnexionTexteLots = QuizTextKey(
    'reglages',
    'hors_connexion_texte_lots',
  );
  static const reglagesHorsConnexion = QuizTextKey(
    'reglages',
    'hors_connexion',
  );
  static const reglagesRecitateurDefaut = QuizTextKey(
    'reglages',
    'recitateur_defaut',
  );
  static const reglagesRecitateurBientot = QuizTextKey(
    'reglages',
    'recitateur_bientot',
    {'recitateur'},
  );
  static const reglagesRecitateur = QuizTextKey('reglages', 'recitateur');
  static const reglagesGroupeRecitation = QuizTextKey(
    'reglages',
    'groupe_recitation',
  );
  static const questionEcouterTafsir = QuizTextKey(
    'question',
    'ecouter_tafsir',
  );
  static const jeuxApresEcouteSousTitre = QuizTextKey(
    'jeux',
    'apres_ecoute_sous_titre',
  );
  static const jeuxApresEcouteTitre = QuizTextKey('jeux', 'apres_ecoute_titre');
  static const ecouteTafsirIndisponible = QuizTextKey(
    'ecoute',
    'tafsir_indisponible',
  );
  static const ecouteIndisponible = QuizTextKey('ecoute', 'indisponible');
  static const ecouteTuileVideBouton = QuizTextKey(
    'ecoute',
    'tuile_vide_bouton',
  );
  static const ecouteTuileVide = QuizTextKey('ecoute', 'tuile_vide');
  static const ecouteTuileAttente = QuizTextKey('ecoute', 'tuile_attente', {
    'debut',
    'fin',
    'sourate',
  });
  static const ecouteVoirRecit = QuizTextKey('ecoute', 'voir_recit', {
    'prophete',
  });
  static const ecouteReprendre = QuizTextKey('ecoute', 'reprendre', {'n'});
  static const ecouteFinTexteErreurs = QuizTextKey(
    'ecoute',
    'fin_texte_erreurs',
  );
  static const ecouteFinTexte = QuizTextKey('ecoute', 'fin_texte', {
    'debut',
    'fin',
    'sourate',
  });
  static const ecouteFinScore = QuizTextKey('ecoute', 'fin_score', {
    'n',
    'total',
  });
  static const ecouteFinTitre = QuizTextKey('ecoute', 'fin_titre');
  static const ecouteReecouter = QuizTextKey('ecoute', 'reecouter', {'n'});
  static const ecouteQuestionCarte = QuizTextKey('ecoute', 'question_carte', {
    'debut',
    'fin',
  });
  static const ecoutePlusTard = QuizTextKey('ecoute', 'plus_tard');
  static const ecouteRepondre = QuizTextKey('ecoute', 'repondre');
  static const ecouteCarteInfo = QuizTextKey('ecoute', 'carte_info');
  static const ecouteCarteQuestion = QuizTextKey('ecoute', 'carte_question', {
    'debut',
    'fin',
  });
  static const ecouteCarteLabel = QuizTextKey('ecoute', 'carte_label', {'n'});
  static const epreuveVersetQuestion = QuizTextKey(
    'epreuve',
    'verset_question',
  );
  static const epreuveTraductionQuestion = QuizTextKey(
    'epreuve',
    'traduction_question',
  );
  static const devineErreurLecture = QuizTextKey('devine', 'erreur_lecture');
  static const devineChoisirMode = QuizTextKey('devine', 'choisir_mode');
  static const devineQuitter = QuizTextKey('devine', 'quitter');
  static const devineFinTerminer = QuizTextKey('devine', 'fin_terminer');
  static const devineFinRevoir = QuizTextKey('devine', 'fin_revoir');
  static const devineFinSerie = QuizTextKey('devine', 'fin_serie', {'n'});
  static const devineFinRecord = QuizTextKey('devine', 'fin_record', {
    'score',
    'total',
  });
  static const devineFinScore = QuizTextKey('devine', 'fin_score', {
    'score',
    'total',
  });
  static const devineFinTitre = QuizTextKey('devine', 'fin_titre');
  static const devineContinuer = QuizTextKey('devine', 'continuer');
  static const devineARevoir = QuizTextKey('devine', 'a_revoir');
  static const devineMauvaiseReponse = QuizTextKey(
    'devine',
    'mauvaise_reponse',
    {'sourate'},
  );
  static const devineBonneReponse = QuizTextKey('devine', 'bonne_reponse', {
    'sourate',
  });
  static const devineChargement = QuizTextKey('devine', 'chargement');
  static const devineJouer = QuizTextKey('devine', 'jouer');
  static const devineRejouer = QuizTextKey('devine', 'rejouer');
  static const devineCompteur = QuizTextKey('devine', 'compteur', {
    'n',
    'total',
  });
  static const devineNiveau = QuizTextKey('devine', 'niveau', {'niveau'});
  static const devineModeLecture = QuizTextKey('devine', 'mode_lecture');
  static const devineModeEcoute = QuizTextKey('devine', 'mode_ecoute');
  static const devineTitre = QuizTextKey('devine', 'titre');
  static const audioErreurLire = QuizTextKey('audio', 'erreur_lire');
  static const audioErreurReessayer = QuizTextKey('audio', 'erreur_reessayer');
  static const audioErreurTexte = QuizTextKey('audio', 'erreur_texte');
  static const audioErreurTitre = QuizTextKey('audio', 'erreur_titre');
  static const audioContinuerLectureAttendre = QuizTextKey(
    'audio',
    'continuer_lecture_attendre',
  );
  static const audioContinuerLectureBouton = QuizTextKey(
    'audio',
    'continuer_lecture_bouton',
  );
  static const audioContinuerLectureTexte = QuizTextKey(
    'audio',
    'continuer_lecture_texte',
  );
  static const audioContinuerLectureTitre = QuizTextKey(
    'audio',
    'continuer_lecture_titre',
  );
  static const audioPrepLire = QuizTextKey('audio', 'prep_lire');
  static const audioPrepCommencer = QuizTextKey('audio', 'prep_commencer');
  static const audioPrepAttente = QuizTextKey('audio', 'prep_attente');
  static const audioPrepQuitter = QuizTextKey('audio', 'prep_quitter');
  static const audioPrepRecitation = QuizTextKey('audio', 'prep_recitation', {
    'recitateur',
  });
  static const audioPrepReste = QuizTextKey('audio', 'prep_reste');
  static const audioPrepWifi = QuizTextKey('audio', 'prep_wifi');
  static const audioPrepMobile = QuizTextKey('audio', 'prep_mobile');
  static const audioPrepTaille = QuizTextKey('audio', 'prep_taille', {
    'fait',
    'total',
  });
  static const audioPrepPartie = QuizTextKey('audio', 'prep_partie', {'n'});
  static const audioPrepSousTitre = QuizTextKey('audio', 'prep_sous_titre', {
    'n',
  });
  static const audioPrepTitre = QuizTextKey('audio', 'prep_titre');
  static const questionDevineQuestion = QuizTextKey(
    'question',
    'devine_question',
  );
  static const accueilRecitsSousTitreSuivant = QuizTextKey(
    'accueil',
    'recits_sous_titre_suivant',
    {'prophete'},
  );
  static const partageMessageRecit = QuizTextKey('partage', 'message_recit', {
    'prophete',
  });
  static const partageImageBas = QuizTextKey('partage', 'image_bas');
  static const partageImageDecouvre = QuizTextKey('partage', 'image_decouvre');
  static const partageImageProgressionUne = QuizTextKey(
    'partage',
    'image_progression_une',
    {'total'},
  );
  static const partageImageProgression = QuizTextKey(
    'partage',
    'image_progression',
    {'n', 'total'},
  );
  static const partageImageTitre = QuizTextKey('partage', 'image_titre');
  static const partageImageApp = QuizTextKey('partage', 'image_app');
  static const partageBoutonPartager = QuizTextKey(
    'partage',
    'bouton_partager',
  );
  static const partageEcranTexte = QuizTextKey('partage', 'ecran_texte');
  static const partageEcranTitre = QuizTextKey('partage', 'ecran_titre');
  static const partagePartagerMaMedaille = QuizTextKey(
    'partage',
    'partager_ma_medaille',
  );
  static const partagePartager = QuizTextKey('partage', 'partager');
  static const bilansMedailleManchesFaitesUne = QuizTextKey(
    'bilans',
    'medaille_manches_faites_une',
    {'m'},
  );
  static const bilansMedailleManchesFaites = QuizTextKey(
    'bilans',
    'medaille_manches_faites',
    {'m', 'total'},
  );
  static const bilansMedailleObtenueCourt = QuizTextKey(
    'bilans',
    'medaille_obtenue_court',
    {'date'},
  );
  static const bilansMedailleAGagner = QuizTextKey(
    'bilans',
    'medaille_a_gagner',
  );
  static const bilansMedailleEnCours = QuizTextKey(
    'bilans',
    'medaille_en_cours',
  );
  static const bilansMedailleObtenue = QuizTextKey(
    'bilans',
    'medaille_obtenue',
  );
  static const bilansReprendre = QuizTextKey('bilans', 'reprendre');
  static const bilansMedailleProchaine = QuizTextKey(
    'bilans',
    'medaille_prochaine',
  );
  static const bilansMedaillesRegle = QuizTextKey('bilans', 'medailles_regle');
  static const bilansMedaillesSur = QuizTextKey('bilans', 'medailles_sur', {
    'total',
  });
  static const bilansMedaillesGroupe = QuizTextKey(
    'bilans',
    'medailles_groupe',
  );
  static const bilansMedaillesTitre = QuizTextKey('bilans', 'medailles_titre');
  static const bilansRejouerRecit = QuizTextKey('bilans', 'rejouer_recit');
  static const bilansMedailleSourates = QuizTextKey(
    'bilans',
    'medaille_sourates',
  );
  static const bilansMedailleTrouveesSeul = QuizTextKey(
    'bilans',
    'medaille_trouvees_seul',
  );
  static const bilansMedailleEtoiles = QuizTextKey(
    'bilans',
    'medaille_etoiles',
  );
  static const bilansMedailleObtenueLe = QuizTextKey(
    'bilans',
    'medaille_obtenue_le',
    {'date'},
  );
  static const bilansMedailleTitrePage = QuizTextKey(
    'bilans',
    'medaille_titre_page',
  );
  static const bilansVoirMedailles = QuizTextKey('bilans', 'voir_medailles');
  static const bilansMedailleCompte = QuizTextKey('bilans', 'medaille_compte', {
    'n',
    'total',
  });
  static const bilansMedailleTexte = QuizTextKey('bilans', 'medaille_texte', {
    'prophete',
  });
  static const bilansMedailleNouvelle = QuizTextKey(
    'bilans',
    'medaille_nouvelle',
  );
  static const bilansRecevoirMedaille = QuizTextKey(
    'bilans',
    'recevoir_medaille',
  );
  static const bilansMedailleProgressionUne = QuizTextKey(
    'bilans',
    'medaille_progression_une',
    {'prophete', 'total'},
  );
  static const dialoguesResetEtoilesUne = QuizTextKey(
    'dialogues',
    'reset_etoiles_une',
  );
  static const dialoguesResetRevisions = QuizTextKey(
    'dialogues',
    'reset_revisions',
  );
  static const dialoguesResetEtoiles = QuizTextKey(
    'dialogues',
    'reset_etoiles',
    {'n'},
  );
  static const dialoguesResetMedaillesUne = QuizTextKey(
    'dialogues',
    'reset_medailles_une',
  );
  static const dialoguesResetMedailles = QuizTextKey(
    'dialogues',
    'reset_medailles',
    {'n'},
  );
  static const dialoguesResetEffacer = QuizTextKey(
    'dialogues',
    'reset_effacer',
  );
  static const dialoguesResetGarder = QuizTextKey('dialogues', 'reset_garder');
  static const dialoguesResetTexte = QuizTextKey('dialogues', 'reset_texte');
  static const dialoguesResetTitre = QuizTextKey('dialogues', 'reset_titre');
  static const reglagesEffacer = QuizTextKey('reglages', 'effacer');
  static const reglagesRecommencerTexte = QuizTextKey(
    'reglages',
    'recommencer_texte',
  );
  static const reglagesRecommencer = QuizTextKey('reglages', 'recommencer');
  static const reglagesCoupsDePouceTexte = QuizTextKey(
    'reglages',
    'coups_de_pouce_texte',
  );
  static const reglagesCoupsDePouce = QuizTextKey('reglages', 'coups_de_pouce');
  static const reglagesVibrations = QuizTextKey('reglages', 'vibrations');
  static const reglagesGroupeProgression = QuizTextKey(
    'reglages',
    'groupe_progression',
  );
  static const reglagesGroupeJeu = QuizTextKey('reglages', 'groupe_jeu');
  static const reglagesGroupeRappel = QuizTextKey('reglages', 'groupe_rappel');
  static const reglagesChanger = QuizTextKey('reglages', 'changer');
  static const reglagesMomentTexte = QuizTextKey('reglages', 'moment_texte', {
    'heure',
    'moment',
  });
  static const reglagesMoment = QuizTextKey('reglages', 'moment');
  static const reglagesRappelTexte = QuizTextKey('reglages', 'rappel_texte');
  static const reglagesRappel = QuizTextKey('reglages', 'rappel');
  static const reglagesTitre = QuizTextKey('reglages', 'titre');
  static const reglagesMomentSoir = QuizTextKey('reglages', 'moment_soir');
  static const reglagesMomentMidi = QuizTextKey('reglages', 'moment_midi');
  static const reglagesMomentFajr = QuizTextKey('reglages', 'moment_fajr');
  static const reglagesRappelRefus = QuizTextKey('reglages', 'rappel_refus');
  static const reglagesRappelEnregistrer = QuizTextKey(
    'reglages',
    'rappel_enregistrer',
  );
  static const reglagesRappelPlusTard = QuizTextKey(
    'reglages',
    'rappel_plus_tard',
  );
  static const reglagesRappelActiver = QuizTextKey(
    'reglages',
    'rappel_activer',
  );
  static const reglagesRappelApercuQuand = QuizTextKey(
    'reglages',
    'rappel_apercu_quand',
  );
  static const reglagesRappelApercuApp = QuizTextKey(
    'reglages',
    'rappel_apercu_app',
  );
  static const reglagesRappelApercu = QuizTextKey('reglages', 'rappel_apercu');
  static const reglagesRappelVers = QuizTextKey('reglages', 'rappel_vers', {
    'heure',
  });
  static const reglagesRappelTitre = QuizTextKey('reglages', 'rappel_titre');
  static const messagesRappelProposition = QuizTextKey(
    'messages',
    'rappel_proposition',
  );
  static const notificationsQdjSoirTexteSans = QuizTextKey(
    'notifications',
    'qdj_soir_texte_sans',
  );
  static const notificationsQdjSoirTexte = QuizTextKey(
    'notifications',
    'qdj_soir_texte',
    {'teaser'},
  );
  static const notificationsQdjSoirTitre = QuizTextKey(
    'notifications',
    'qdj_soir_titre',
  );
  static const notificationsQdjMidiTexteSans = QuizTextKey(
    'notifications',
    'qdj_midi_texte_sans',
  );
  static const notificationsQdjMidiTexte = QuizTextKey(
    'notifications',
    'qdj_midi_texte',
    {'teaser'},
  );
  static const notificationsQdjMidiTitre = QuizTextKey(
    'notifications',
    'qdj_midi_titre',
  );
  static const notificationsQdjFajrTexteSans = QuizTextKey(
    'notifications',
    'qdj_fajr_texte_sans',
  );
  static const notificationsQdjFajrTexte = QuizTextKey(
    'notifications',
    'qdj_fajr_texte',
    {'teaser'},
  );
  static const notificationsQdjFajrTitre = QuizTextKey(
    'notifications',
    'qdj_fajr_titre',
  );
  static const notificationsRevisionTexte = QuizTextKey(
    'notifications',
    'revision_texte',
  );
  static const notificationsRevisionTitreUne = QuizTextKey(
    'notifications',
    'revision_titre_une',
  );
  static const notificationsRevisionTitre = QuizTextKey(
    'notifications',
    'revision_titre',
    {'n'},
  );
  static const messagesBienvenue = QuizTextKey('messages', 'bienvenue');
  static const accueilRecitsSousTitreEnCours = QuizTextKey(
    'accueil',
    'recits_sous_titre_en_cours',
    {'m', 'prophete', 'total'},
  );
  static const accueilRecitsSousTitreDebut = QuizTextKey(
    'accueil',
    'recits_sous_titre_debut',
  );
  static const accueilChoisisTonJeu = QuizTextKey('accueil', 'choisis_ton_jeu');
  static const accueilARevoir = QuizTextKey('accueil', 'a_revoir');
  static const accueilQdjFaiteSousTitre = QuizTextKey(
    'accueil',
    'qdj_faite_sous_titre',
  );
  static const accueilQdjFaiteTitre = QuizTextKey('accueil', 'qdj_faite_titre');
  static const accueilQdjFaiteLabel = QuizTextKey('accueil', 'qdj_faite_label');
  static const accueilQdjLabelPremiere = QuizTextKey(
    'accueil',
    'qdj_label_premiere',
  );
  static const accueilQdjLabel = QuizTextKey('accueil', 'qdj_label');
  static const accueilJour1 = QuizTextKey('accueil', 'jour_1');
  static const accueilTitre = QuizTextKey('accueil', 'titre');
  static const accueilQdjFaiteTitreErreur = QuizTextKey(
    'accueil',
    'qdj_faite_titre_erreur',
  );
  static const accueilRecitsBadge = QuizTextKey('accueil', 'recits_badge', {
    'n',
  });
  static const jeuxMancheRapideSousTitre = QuizTextKey(
    'jeux',
    'manche_rapide_sous_titre',
  );
  static const etatsVidesRevisionMancheRapideAr = QuizTextKey(
    'etats_vides',
    'revision_manche_rapide_ar',
  );
  static const etatsVidesRevisionMancheRapide = QuizTextKey(
    'etats_vides',
    'revision_manche_rapide',
  );
  static const etatsVidesRevisionContinuer = QuizTextKey(
    'etats_vides',
    'revision_continuer',
    {'prophete'},
  );
  static const etatsVidesRevisionEnAttendant = QuizTextKey(
    'etats_vides',
    'revision_en_attendant',
  );
  static const etatsVidesRevisionProchaineNombreUne = QuizTextKey(
    'etats_vides',
    'revision_prochaine_nombre_une',
  );
  static const etatsVidesRevisionProchaineNombre = QuizTextKey(
    'etats_vides',
    'revision_prochaine_nombre',
    {'n'},
  );
  static const etatsVidesRevisionProchaineTitre = QuizTextKey(
    'etats_vides',
    'revision_prochaine_titre',
    {'jour'},
  );
  static const etatsVidesRecitVuQdj = QuizTextKey(
    'etats_vides',
    'recit_vu_qdj',
  );
  static const questionPasCetteFois = QuizTextKey('question', 'pas_cette_fois');
  static const messagesQdjMauvaise = QuizTextKey('messages', 'qdj_mauvaise');
  static const messagesQdjBonne = QuizTextKey('messages', 'qdj_bonne');
  static const accueilJoursUn = QuizTextKey('accueil', 'jours_un');
  static const accueilJours = QuizTextKey('accueil', 'jours', {'n'});
  static const questionQdjRattrape = QuizTextKey('question', 'qdj_rattrape', {
    'n',
  });
  static const questionQdjEncore = QuizTextKey('question', 'qdj_encore', {
    'n',
    'prophete',
  });
  static const questionQdjRevient = QuizTextKey('question', 'qdj_revient');
  static const questionQdjJourValideQuandMemeUn = QuizTextKey(
    'question',
    'qdj_jour_valide_quand_meme_un',
  );
  static const questionQdjJourValideQuandMeme = QuizTextKey(
    'question',
    'qdj_jour_valide_quand_meme',
    {'n'},
  );
  static const questionQdjJourValideUn = QuizTextKey(
    'question',
    'qdj_jour_valide_un',
  );
  static const questionQdjJourValide = QuizTextKey(
    'question',
    'qdj_jour_valide',
    {'n'},
  );
  static const questionQdjCarte = QuizTextKey('question', 'qdj_carte', {
    'prophete',
  });
  static const questionQdjTitre = QuizTextKey('question', 'qdj_titre');
  static const bilansRapideTexteParfait = QuizTextKey(
    'bilans',
    'rapide_texte_parfait',
  );
  static const bilansRapideTexte = QuizTextKey('bilans', 'rapide_texte');
  static const bilansRapideScoreUne = QuizTextKey(
    'bilans',
    'rapide_score_une',
    {'n'},
  );
  static const bilansRapideScore = QuizTextKey('bilans', 'rapide_score', {
    'n',
    'total',
  });
  static const jeuxMancheRapideTitre = QuizTextKey(
    'jeux',
    'manche_rapide_titre',
  );
  static const jeuxEtoilesSur = QuizTextKey('jeux', 'etoiles_sur', {
    'n',
    'total',
  });
  static const jeuxRecitsOrdre = QuizTextKey('jeux', 'recits_ordre');
  static const jeuxRecitsEnCoursManche = QuizTextKey(
    'jeux',
    'recits_en_cours_manche',
    {'m', 'titre'},
  );
  static const jeuxRecitsEnCours = QuizTextKey('jeux', 'recits_en_cours');
  static const jeuxRecitsResume = QuizTextKey('jeux', 'recits_resume', {
    'm',
    'n',
  });
  static const jeuxRecitResumeUne = QuizTextKey('jeux', 'recit_resume_une', {
    'n',
  });
  static const contenuTitre = QuizTextKey('contenu', 'titre');
  static const contenuPrepTitre = QuizTextKey('contenu', 'prep_titre');
  static const contenuPrepSousTitre = QuizTextKey('contenu', 'prep_sous_titre');
  static const contenuPrepPaquet = QuizTextKey('contenu', 'prep_paquet');
  static const contenuPrepTaille = QuizTextKey('contenu', 'prep_taille', {
    'fait',
    'total',
  });
  static const contenuPrepHorsLigne = QuizTextKey('contenu', 'prep_hors_ligne');
  static const contenuPrepMisesAJour = QuizTextKey(
    'contenu',
    'prep_mises_a_jour',
  );
  static const contenuPrepBoutonAttente = QuizTextKey(
    'contenu',
    'prep_bouton_attente',
  );
  static const contenuPrepBouton = QuizTextKey('contenu', 'prep_bouton');
  static const contenuHorsLigneTitre = QuizTextKey(
    'contenu',
    'hors_ligne_titre',
  );
  static const contenuHorsLigneTexte = QuizTextKey(
    'contenu',
    'hors_ligne_texte',
  );
  static const contenuHorsLigneBadge = QuizTextKey(
    'contenu',
    'hors_ligne_badge',
  );
  static const contenuReessayer = QuizTextKey('contenu', 'reessayer');
  static const contenuRetourLecture = QuizTextKey('contenu', 'retour_lecture');
  static const contenuMajTitre = QuizTextKey('contenu', 'maj_titre');
  static const contenuMajTexte = QuizTextKey('contenu', 'maj_texte', {
    'version',
  });
  static const contenuMajBouton = QuizTextKey('contenu', 'maj_bouton');
  static const bilansARevoir = QuizTextKey('bilans', 'a_revoir');
  static const bilansAvecIndice = QuizTextKey('bilans', 'avec_indice');
  static const bilansBilanTitreFin = QuizTextKey('bilans', 'bilan_titre_fin', {
    'm',
    'prophete',
    'total',
  });
  static const bilansBilanTitreManche = QuizTextKey(
    'bilans',
    'bilan_titre_manche',
    {'m', 'prophete'},
  );
  static const bilansMancheReussie = QuizTextKey('bilans', 'manche_reussie');
  static const bilansMancheSuivante = QuizTextKey('bilans', 'manche_suivante', {
    'm',
    'titre',
  });
  static const bilansMedailleProgression = QuizTextKey(
    'bilans',
    'medaille_progression',
    {'m', 'prophete', 'total'},
  );
  static const bilansRecitTermine = QuizTextKey('bilans', 'recit_termine');
  static const bilansRetourQuiz = QuizTextKey('bilans', 'retour_quiz');
  static const bilansRevisionFinTexte = QuizTextKey(
    'bilans',
    'revision_fin_texte',
  );
  static const bilansRevisionFinTitre = QuizTextKey(
    'bilans',
    'revision_fin_titre',
    {'n'},
  );
  static const bilansRevisionFinTitrePartiel = QuizTextKey(
    'bilans',
    'revision_fin_titre_partiel',
    {'n', 'total'},
  );
  static const bilansRevisionFinTitreUne = QuizTextKey(
    'bilans',
    'revision_fin_titre_une',
  );
  static const bilansRevisionMaitrisee = QuizTextKey(
    'bilans',
    'revision_maitrisee',
  );
  static const bilansRevisionProchaineDans = QuizTextKey(
    'bilans',
    'revision_prochaine_dans',
    {'n'},
  );
  static const bilansRevisionProchaineDemain = QuizTextKey(
    'bilans',
    'revision_prochaine_demain',
  );
  static const bilansTerminer = QuizTextKey('bilans', 'terminer');
  static const bilansTrouveesSeul = QuizTextKey('bilans', 'trouvees_seul');
  static const dialoguesArreterPourLInstant = QuizTextKey(
    'dialogues',
    'arreter_pour_l_instant',
  );
  static const dialoguesContinuerManche = QuizTextKey(
    'dialogues',
    'continuer_manche',
  );
  static const dialoguesQuitterMancheGardees = QuizTextKey(
    'dialogues',
    'quitter_manche_gardees',
    {'n'},
  );
  static const dialoguesQuitterMancheReprise = QuizTextKey(
    'dialogues',
    'quitter_manche_reprise',
    {'q', 'total'},
  );
  static const dialoguesQuitterMancheTexte = QuizTextKey(
    'dialogues',
    'quitter_manche_texte',
  );
  static const dialoguesQuitterMancheTitre = QuizTextKey(
    'dialogues',
    'quitter_manche_titre',
  );
  static const etatsVidesMancheVerrouillee = QuizTextKey(
    'etats_vides',
    'manche_verrouillee',
    {'m'},
  );
  static const etatsVidesRecitPasCommence = QuizTextKey(
    'etats_vides',
    'recit_pas_commence',
    {'n'},
  );
  static const etatsVidesRevisionProchaine = QuizTextKey(
    'etats_vides',
    'revision_prochaine',
    {'jour', 'n'},
  );
  static const etatsVidesRevisionTexte = QuizTextKey(
    'etats_vides',
    'revision_texte',
  );
  static const etatsVidesRevisionTitre = QuizTextKey(
    'etats_vides',
    'revision_titre',
  );
  static const messagesMancheFinie = QuizTextKey('messages', 'manche_finie', {
    'prophete',
  });
  static const messagesRecitFini = QuizTextKey('messages', 'recit_fini', {
    'prophete',
  });
  static const jeuxCommencerRecit = QuizTextKey('jeux', 'commencer_recit');
  static const jeuxCommencerRevision = QuizTextKey(
    'jeux',
    'commencer_revision',
  );
  static const jeuxJouerManche = QuizTextKey('jeux', 'jouer_manche', {'m'});
  static const jeuxLireDansSourates = QuizTextKey('jeux', 'lire_dans_sourates');
  static const jeuxMancheEntete = QuizTextKey('jeux', 'manche_entete', {
    'm',
    'n',
  });
  static const jeuxRecitLabel = QuizTextKey('jeux', 'recit_label');
  static const jeuxRecitProgression = QuizTextKey('jeux', 'recit_progression', {
    'm',
    'max',
    'n',
    'total',
  });
  static const jeuxRecitResume = QuizTextKey('jeux', 'recit_resume', {
    'm',
    'n',
  });
  static const jeuxRecitsTitre = QuizTextKey('jeux', 'recits_titre');
  static const jeuxRevisionARevoir = QuizTextKey('jeux', 'revision_a_revoir', {
    'n',
  });
  static const jeuxRevisionAttendUne = QuizTextKey(
    'jeux',
    'revision_attend_une',
  );
  static const jeuxRevisionAttendent = QuizTextKey(
    'jeux',
    'revision_attendent',
    {'n'},
  );
  static const jeuxRevisionCompteur = QuizTextKey('jeux', 'revision_compteur', {
    'n',
    'total',
  });
  static const jeuxRevisionLigneManquee = QuizTextKey(
    'jeux',
    'revision_ligne_manquee',
    {'jour'},
  );
  static const jeuxRevisionManqueeUne = QuizTextKey(
    'jeux',
    'revision_manquee_une',
    {'jour'},
  );
  static const jeuxRevisionManquees = QuizTextKey('jeux', 'revision_manquees', {
    'jour',
  });
  static const jeuxRevisionPalierJours = QuizTextKey(
    'jeux',
    'revision_palier_jours',
    {'n'},
  );
  static const jeuxRevisionPaliers = QuizTextKey('jeux', 'revision_paliers');
  static const jeuxRevisionTitre = QuizTextKey('jeux', 'revision_titre');
  static const questionAvecIndiceInfo = QuizTextKey(
    'question',
    'avec_indice_info',
  );
  static const questionBonneReponseEtait = QuizTextKey(
    'question',
    'bonne_reponse_etait',
    {'reponse'},
  );
  static const questionBravo = QuizTextKey('question', 'bravo');
  static const questionCarteRecit = QuizTextKey('question', 'carte_recit', {
    'n',
    'prophete',
    'total',
  });
  static const questionContinuer = QuizTextKey('question', 'continuer');
  static const questionCoupDePouce = QuizTextKey('question', 'coup_de_pouce');
  static const questionDAffilee = QuizTextKey('question', 'd_affilee', {'n'});
  static const questionFormuleeAutrement = QuizTextKey(
    'question',
    'formulee_autrement',
  );
  static const questionPresque = QuizTextKey('question', 'presque');
  static const questionRetirerReponse = QuizTextKey(
    'question',
    'retirer_reponse',
  );
  static const questionRevenirQuestion = QuizTextKey(
    'question',
    'revenir_question',
  );
  static const questionRevientRevision = QuizTextKey(
    'question',
    'revient_revision',
  );
  static const questionRevisionArabe = QuizTextKey(
    'question',
    'revision_arabe',
  );
  static const questionRevisionLabel = QuizTextKey(
    'question',
    'revision_label',
  );
  static const questionTrouveAvecIndice = QuizTextKey(
    'question',
    'trouve_avec_indice',
  );
  static const questionTrouveSeul = QuizTextKey('question', 'trouve_seul');
  static const questionVersetPanneauTitre = QuizTextKey(
    'question',
    'verset_panneau_titre',
  );
  static const questionVoirVerset = QuizTextKey('question', 'voir_verset');

  static const List<QuizTextKey> all = [
    reglagesMomentLibre,
    oreilleMedailleDeux,
    oreilleMedailleEcouter,
    oreilleMedailleLire,
    oreilleSonIndisponible,
    oreilleChoisir,
    oreilleChoix,
    oreilleChoixAide,
    oreilleQuestionTraduction,
    oreilleQuestionVerset,
    oreilleEcouter,
    oreilleEcouterTraduction,
    oreilleEcouterVerset,
    oreilleDecouvrirTexte,
    oreilleAudioPlaceTexte,
    oreilleAudioPlaceTitre,
    oreilleAudioEchecTexte,
    oreilleAudioEchecTitre,
    oreilleAudioAttenteTexte,
    oreilleAudioAttente,
    oreilleAudioBouton,
    oreilleAudioAncienTexte,
    oreilleAudioAncienTitre,
    oreilleAudioTexte,
    oreilleAudioTitre,
    oreilleResteUn,
    oreilleReste,
    oreilleFinMedailleTexte,
    oreilleDeuxFacons,
    oreilleGagneeTexte,
    oreilleRegleMedailleLire,
    oreilleRegleMedaille,
    oreilleRegle,
    oreilleChoixEcouter,
    oreilleChoixLire,
    maPriereMessagePartage,
    maPriereMedailleNom,
    maPriereTuileFini,
    maPriereFinComplet,
    maPriereFinCompte,
    maPriereBoutonVoir,
    maPriereBoutonContinuer,
    maPriereBoutonCommencer,
    maPriereFiniTexte,
    maPriereFiniTitre,
    maPrierePresqueTexte,
    maPrierePresque,
    maPriereSansPresseTexte,
    maPriereSansPresse,
    maPriereRythmeTexte,
    maPriereRythmeUn,
    maPriereRythme,
    maPriereRegle,
    maPriereRegleTitre,
    maPriereEtatDemain,
    maPriereEtatAcquise,
    maPriereCompteUne,
    maPriereCompte,
    maPriereLigne,
    maPriereSousTitre,
    maPriereTitre,
    reglagesSonsTexte,
    reglagesSons,
    memorisationElargirJuz,
    partageSauvegarder,
    signalerCopie,
    signalerCorps,
    signalerObjet,
    signalerBouton,
    badgesCollectionCompleteTexte,
    badgesCollectionCompleteTitre,
    collectionCommentConfirmer,
    collectionCommentExercer,
    collectionCommentApprendre,
    numerosFicheSu,
    numerosFicheAConfirmer,
    numerosFicheEnCours,
    numerosFicheApprendre,
    numerosFinRetour,
    numerosFinDemain,
    numerosFinReapprendreBouton,
    numerosFinCompteUn,
    numerosFinCompte,
    numerosFinConfirmesUn,
    numerosFinConfirmes,
    numerosFinGroupeSuivant,
    numerosFinGroupeTexte,
    numerosFinGroupeTitre,
    numerosFauxVerifie,
    numerosFauxConfirme,
    numerosFauxExercice,
    numerosBonConfirme,
    numerosBonEncore,
    numerosBonSu,
    numerosSaisieValider,
    numerosSaisieEffacer,
    numerosSaisieAide,
    numerosCarteVerification,
    numerosCarteConfirmation,
    numerosDecouvrirTexte,
    numerosSens,
    numerosBoutonVerifier,
    numerosBoutonConfirmer,
    numerosBoutonReprendre,
    numerosBoutonExercer,
    numerosBoutonApprendre,
    numerosFini,
    numerosRafraichirTexte,
    numerosDemainTexteUn,
    numerosDemainTexte,
    numerosAVerifierUn,
    numerosAVerifier,
    numerosAConfirmerTexte,
    numerosAConfirmerUn,
    numerosAConfirmer,
    numerosSusUn,
    numerosSus,
    numerosGroupe,
    numerosQuestionNom,
    numerosQuestionNumero,
    dialoguesResetVersetsUn,
    dialoguesResetVersets,
    maitriseEtapeVerset,
    maitriseMedailleJours,
    maitriseMedailleEtapesUne,
    maitriseMedailleEtapes,
    maitriseMedailleVersets,
    maitriseVoirMedaille,
    maitriseContinuer,
    maitriseApprendre,
    maitriseFicheGagnee,
    maitriseFicheACommencer,
    maitriseFicheMedaille,
    maitriseTuileFini,
    maitriseTuileDemain,
    maitriseTuileVerifierUn,
    maitriseTuileVerifier,
    maitriseTuileConfirmerUn,
    maitriseTuileConfirmer,
    maitriseTuileSusUn,
    maitriseTuileSus,
    maitriseTuileDebut,
    maitriseTuileTitre,
    maitriseFinMedailleTexte,
    maitriseFinDemain,
    maitriseFinVerifiesTexteUne,
    maitriseFinVerifiesTexte,
    maitriseFinVerifiesTitre,
    maitriseFinReapprendreBouton,
    maitriseFinReapprendre,
    maitriseFinResteUn,
    maitriseFinReste,
    maitriseFinConfirmesZero,
    maitriseFinConfirmesUn,
    maitriseFinConfirmes,
    maitriseFinContinuer,
    maitriseFinRetour,
    maitriseFinEtapeSuivante,
    maitriseFinEtapeTexte,
    maitriseFinEtapeTitre,
    maitriseFauxVerifie,
    maitriseFauxConfirme,
    maitriseFauxExercice,
    maitriseBonVerifie,
    maitriseBonConfirme,
    maitriseBonEncore,
    maitriseBonSu,
    maitriseCarteVerification,
    maitriseCarteConfirmation,
    maitriseCarte,
    maitriseNoteRefrain,
    maitriseNoteLettres,
    maitriseRelu,
    maitrisePret,
    maitriseVersetPrecedent,
    maitriseVersetSuivant,
    maitriseDecouvrirTexte,
    maitriseDecouvrirCompteur,
    maitriseAutreSourate,
    maitriseBoutonSuivante,
    maitriseBoutonVerifier,
    maitriseBoutonConfirmer,
    maitriseBoutonReprendre,
    maitriseBoutonExercer,
    maitriseBoutonDecouvrir,
    maitriseGagneeTexte,
    maitriseGagnee,
    maitriseRafraichirTexte,
    maitriseRafraichir,
    maitriseDemainTexteUn,
    maitriseDemainTexte,
    maitriseDemain,
    maitriseAVerifierTexte,
    maitriseAVerifierUn,
    maitriseAVerifier,
    maitriseAConfirmerTexte,
    maitriseAConfirmerUn,
    maitriseAConfirmer,
    maitriseEtatConfirmee,
    maitriseEtatAConfirmer,
    maitriseEtatEnCours,
    maitriseEtatADecouvrir,
    maitriseEtapeVersets,
    maitriseEtape,
    maitriseEtapesTitre,
    maitriseSusUn,
    maitriseSus,
    maitriseConfirmesUn,
    maitriseConfirmes,
    maitriseRegle,
    maitriseCarteLabel,
    bilansDefiNouveauRecord,
    devineFinCaseRatee,
    devineFinCaseTrouvee,
    devineFinNouvelleSerie,
    devineFinPrisePour,
    devineFinReecouter,
    devineFinRelire,
    devineFinRelireTitre,
    devineFinNiveauRetour,
    devineFinNiveauGagne,
    devineFinNiveauEncore,
    devineFinNiveauRegle,
    devineFinVersNiveau,
    devineFinSerieX,
    devineFinRecordEgale,
    devineFinEntete,
    etatsVidesPerformancesInfo,
    etatsVidesPerformancesTexte,
    etatsVidesPerformancesTitre,
    badgesChampionDuelTexte,
    badgesChampionDuelTitre,
    badgesDemiCollectionTexte,
    badgesDemiCollectionTitre,
    badgesUnMoisTexte,
    badgesUnMoisTitre,
    badgesMemoireSolideTexte,
    badgesMemoireSolideTitre,
    badgesDefiReussiTexte,
    badgesDefiReussiTitre,
    badgesUneSemaineTexte,
    badgesUneSemaineTitre,
    badgesContinuer,
    badgesVoir,
    badgesPourToujoursPlusieurs,
    badgesPourToujours,
    badgesNouveaux,
    badgesNouveau,
    performancesVideJouer,
    performancesVideQuestions,
    performancesVideSourates,
    performancesVideMedailles,
    performancesVideAttend,
    performancesVideJour,
    performancesMaLectureTexte,
    performancesMaLecture,
    performancesMoyenne,
    performancesMinutes,
    performancesHeures,
    performancesLectureActive,
    performancesKhatmsUn,
    performancesKhatms,
    performancesPagesLuesUne,
    performancesPagesLues,
    performancesDuelsGagnesUn,
    performancesDuelsGagnes,
    performancesSouratesCollection,
    performancesRecordDefi,
    performancesMaitriseesUne,
    performancesMaitrisees,
    performancesTrouveesPremierCoup,
    performancesReponduesUne,
    performancesRepondues,
    performancesAvecOuSansObjectif,
    performancesSectionLecture,
    performancesSectionQuiz,
    performancesRecitNom,
    performancesCommencer,
    performancesBadgeObtenu,
    performancesBadges,
    performancesCompte,
    performancesToutVoir,
    performancesMedaillesRecits,
    performancesGraceUtilisee,
    performancesGraceDisponible,
    performancesGraphiqueLecteur,
    performancesGraphiqueVide,
    performancesMaximum,
    performancesPeriode,
    performancesQuestionsParJour,
    performancesMoisSuivant,
    performancesMoisPrecedent,
    performancesAujourdhui,
    performancesJourFait,
    performancesJourAVenir,
    performancesJourRien,
    performancesJourGrace,
    performancesJourQuiz,
    performancesJourLecture,
    performancesJourLesDeux,
    performancesChiffresTexteAucune,
    performancesChiffresTexteUne,
    performancesChiffresTexte,
    performancesChiffresTitre,
    performancesReussitesBadgesUn,
    performancesReussitesBadges,
    performancesReussitesMedaillesUne,
    performancesReussitesMedailles,
    performancesReussitesTitre,
    performancesCalendrierTexte,
    performancesCalendrierTitre,
    performancesExplorer,
    performancesRecitManchesUne,
    performancesRecitManches,
    performancesRecitSemaine,
    performancesEnRevision,
    performancesRetrouveesUne,
    performancesRetrouvees,
    performancesPremierCoupUne,
    performancesPremierCoup,
    performancesQuestionsUne,
    performancesQuestions,
    performancesTaSemaine,
    performancesTonRecord,
    performancesCetteSemaine,
    performancesJoursAffileeUn,
    performancesJoursAffilee,
    performancesTitre,
    duelVerset,
    jeuxDuelSousTitre,
    jeuxDuelTitre,
    dialoguesArreterDuel,
    dialoguesReprendre,
    dialoguesDuelPauseTexte,
    dialoguesDuelPause,
    duelTerminer,
    duelRevanche,
    duelJustes,
    duelPts,
    duelEgalite,
    duelBienJoue,
    duelVictoire,
    duelScore,
    duelFin,
    duelPointsBonus,
    duelPoints,
    duelTemps,
    duelRate,
    duelBonne,
    duelPauseBouton,
    duelRapidite,
    duelEnvoyee,
    duelQuestion,
    duelPretFait,
    duelPret,
    duelPretAide,
    duelNQuestions,
    duelPrets,
    duelLancer,
    duelConsigne,
    duelTheme,
    duelQuestions,
    duelVs,
    duelNom2,
    duelNom1,
    duelPrenom,
    duelJoueur2,
    duelJoueur1,
    duelTitre,
    reglagesChronoDefiTexte,
    reglagesChronoDefi,
    jeuxDefiSousTitre,
    jeuxDefiTitre,
    dialoguesContinuerJouer,
    dialoguesQuitterDefiTexte,
    dialoguesQuitterDefiTitre,
    bilansDefiPlusQuUne,
    bilansDefiViePerdue,
    defiFinErreur,
    defiFinErreurs,
    defiFinMoyenne,
    defiFinJouee,
    defiFinJouees,
    defiFinRecord,
    defiFinAncien,
    defiFinScoreUn,
    defiFinScore,
    defiFinTout,
    defiFinTitre,
    defiFinNouveauRecord,
    defiQuitterTerminer,
    defiQuitterNouveau,
    defiQuitterRecord,
    defiQuitterScoreZero,
    defiQuitterScoreUn,
    defiQuitterScore,
    defiIraRevision,
    defiSansFauteFin,
    defiPlusDeVie,
    defiResteVies,
    defiTempsEcoule,
    defiSecondes,
    defiViesDescription,
    defiPasIndice,
    defiCarteSourates,
    defiCarteRecit,
    defiBattu,
    defiPremier,
    defiEncore,
    defiRecordCourt,
    defiBonnesUne,
    defiBonnes,
    defiQuestionN,
    defiTuileRecord,
    defiLancer,
    defiChronoOui,
    defiChronoNon,
    defiChrono,
    defiThemeSourates,
    defiThemeRecits,
    defiThemeTout,
    defiQuestions,
    defiModeSansFaute,
    defiModeVies,
    defiMode,
    defiRecordAucun,
    defiRecordUn,
    defiRecord,
    defiIntroSansFaute,
    defiIntro,
    dialoguesResetDefi,
    memorisationRecitationAttente,
    memorisationRecitationEnCours,
    memorisationRecitationATelecharger,
    memorisationRecitationPret,
    memorisationRecitationEcoute,
    audioJuzPlusTard,
    audioJuzJouer,
    audioJuzTelecharger,
    audioJuzMobile,
    audioJuzAttente,
    audioJuzWifi,
    audioJuzDetail,
    audioJuzTexte,
    audioJuzTexteJeu,
    audioJuzTitrePartiel,
    audioJuzTitre,
    audioStockageJuzPartiel,
    audioStockageJuzReduire,
    audioStockageJuzVoir,
    audioStockageJuzTotal,
    audioStockageJuzTous,
    audioStockageGroupeJuz,
    dialoguesResetMemorisationUn,
    dialoguesResetMemorisation,
    memorisationRetour,
    memorisationArabe,
    memorisationChanger,
    memorisationRecommencer,
    memorisationBilanSansFaute,
    memorisationBilanErreursUne,
    memorisationBilanErreurs,
    memorisationBilanConfusions,
    memorisationBilanConfusion,
    memorisationBilanParSourate,
    memorisationBilanVusUn,
    memorisationBilanVus,
    memorisationBilanEcartMoins,
    memorisationBilanEcartPlus,
    memorisationBilanReussite,
    memorisationBilanTitre,
    memorisationExplicationSourate,
    memorisationExplicationSuite,
    memorisationVersetSuivant,
    memorisationVersetAffiche,
    memorisationSourateFaux,
    memorisationSourateBon,
    memorisationSuiteFaux,
    memorisationSuiteBon,
    memorisationVersetAvant,
    memorisationNoteRefrain,
    memorisationNotePieges,
    memorisationNoteZone,
    memorisationSourateNumero,
    memorisationQuestionSuite,
    memorisationQuestionSourate,
    memorisationNouvelleTexte,
    memorisationNouvelle,
    memorisationReprendre,
    memorisationEnCoursTexte,
    memorisationEnCoursTitre,
    memorisationCommencerUne,
    memorisationCommencer,
    memorisationElargirZone,
    memorisationElargirVoisines,
    memorisationElargir,
    memorisationAucune,
    memorisationPossiblesUne,
    memorisationPossibles,
    memorisationNombre,
    memorisationPiegesTexte,
    memorisationPieges,
    memorisationNormalTexte,
    memorisationNormal,
    memorisationNiveau,
    memorisationRecitation,
    memorisationChoisir,
    memorisationDejaTravaille,
    memorisationResumeVersets,
    memorisationResumeSouratesUne,
    memorisationResumeSourates,
    memorisationZoneSouratesPlusieurs,
    memorisationZoneQuartPlusieurs,
    memorisationZoneHizbPlusieurs,
    memorisationZoneJuzPlusieurs,
    memorisationZoneTout,
    memorisationZoneQuart,
    memorisationZoneHizb,
    memorisationZoneJuz,
    memorisationOngletTout,
    memorisationOngletQuart,
    memorisationOngletHizb,
    memorisationOngletJuz,
    memorisationOngletSourates,
    memorisationOu,
    memorisationTuileZone,
    memorisationTuileTexte,
    memorisationTitre,
    partageMessageSourate,
    dialoguesResetMedaillesSouratesUne,
    dialoguesResetMedaillesSourates,
    dialoguesResetSouratesUne,
    dialoguesResetSourates,
    bilansVoirSourate,
    bilansMedailleSourateTexte,
    bilansMedaillesSouratesVide,
    bilansMedaillesRegleSourates,
    bilansMedaillesGroupeSourates,
    partageImageDecouvreSourates,
    partageImageProgressionSouratesUne,
    partageImageProgressionSourates,
    epreuveVersetCourt,
    epreuveVoirResultat,
    epreuveSuivante,
    epreuveSonIndisponible,
    epreuveArreter,
    epreuveEcouter,
    epreuveTonChoix,
    epreuveBonneReponse,
    epreuveResultatFaux,
    epreuveResultatBon,
    etatsVidesCollectionTexte,
    etatsVidesCollectionTitre,
    jeuxCollectionSousTitre,
    jeuxCollectionTitre,
    collectionQuestionArabe,
    collectionQuestionSens,
    collectionLire,
    collectionTrouverSens,
    collectionSavoirADecouvrir,
    collectionSavoirSensTrouve,
    collectionSavoirSens,
    collectionSavoirNumero,
    collectionFicheCeQueTuSais,
    collectionFicheMedinoise,
    collectionFicheMecquoise,
    collectionFicheSourate,
    collectionCaseDescription,
    collectionCommentNote,
    collectionCommentTitre,
    collectionReprendre,
    collectionFiltreVide,
    collectionLegendeCompletee,
    collectionFiltreADecouvrir,
    collectionFiltreJuzAmma,
    collectionFiltreEnCours,
    collectionFiltreToutes,
    collectionSousTitre,
    collectionCompleteesZero,
    collectionCompleteesUne,
    collectionCompletees,
    collectionTuileCompte,
    audioMo,
    audioViderGarder,
    audioViderConfirmer,
    audioViderTexte,
    audioViderTitre,
    audioStockageVider,
    audioStockageGarderTexte,
    audioStockageGarder,
    audioStockageWifiTexte,
    audioStockageWifi,
    audioStockageGroupeOptions,
    audioStockageTaillePartielle,
    audioStockageTaille,
    audioStockageVersetsAVenir,
    audioStockageVersetsEnCours,
    audioStockageVersetsAttenteWifi,
    audioStockageVersets,
    audioStockageDifficile,
    audioStockageMoyen,
    audioStockageFacile,
    audioStockageGroupeDevine,
    audioStockagePlace,
    reglagesGerer,
    reglagesHorsConnexionTexteLots,
    reglagesHorsConnexion,
    reglagesRecitateurDefaut,
    reglagesRecitateurBientot,
    reglagesRecitateur,
    reglagesGroupeRecitation,
    questionEcouterTafsir,
    jeuxApresEcouteSousTitre,
    jeuxApresEcouteTitre,
    ecouteTafsirIndisponible,
    ecouteIndisponible,
    ecouteTuileVideBouton,
    ecouteTuileVide,
    ecouteTuileAttente,
    ecouteVoirRecit,
    ecouteReprendre,
    ecouteFinTexteErreurs,
    ecouteFinTexte,
    ecouteFinScore,
    ecouteFinTitre,
    ecouteReecouter,
    ecouteQuestionCarte,
    ecoutePlusTard,
    ecouteRepondre,
    ecouteCarteInfo,
    ecouteCarteQuestion,
    ecouteCarteLabel,
    epreuveVersetQuestion,
    epreuveTraductionQuestion,
    devineErreurLecture,
    devineChoisirMode,
    devineQuitter,
    devineFinTerminer,
    devineFinRevoir,
    devineFinSerie,
    devineFinRecord,
    devineFinScore,
    devineFinTitre,
    devineContinuer,
    devineARevoir,
    devineMauvaiseReponse,
    devineBonneReponse,
    devineChargement,
    devineJouer,
    devineRejouer,
    devineCompteur,
    devineNiveau,
    devineModeLecture,
    devineModeEcoute,
    devineTitre,
    audioErreurLire,
    audioErreurReessayer,
    audioErreurTexte,
    audioErreurTitre,
    audioContinuerLectureAttendre,
    audioContinuerLectureBouton,
    audioContinuerLectureTexte,
    audioContinuerLectureTitre,
    audioPrepLire,
    audioPrepCommencer,
    audioPrepAttente,
    audioPrepQuitter,
    audioPrepRecitation,
    audioPrepReste,
    audioPrepWifi,
    audioPrepMobile,
    audioPrepTaille,
    audioPrepPartie,
    audioPrepSousTitre,
    audioPrepTitre,
    questionDevineQuestion,
    accueilRecitsSousTitreSuivant,
    partageMessageRecit,
    partageImageBas,
    partageImageDecouvre,
    partageImageProgressionUne,
    partageImageProgression,
    partageImageTitre,
    partageImageApp,
    partageBoutonPartager,
    partageEcranTexte,
    partageEcranTitre,
    partagePartagerMaMedaille,
    partagePartager,
    bilansMedailleManchesFaitesUne,
    bilansMedailleManchesFaites,
    bilansMedailleObtenueCourt,
    bilansMedailleAGagner,
    bilansMedailleEnCours,
    bilansMedailleObtenue,
    bilansReprendre,
    bilansMedailleProchaine,
    bilansMedaillesRegle,
    bilansMedaillesSur,
    bilansMedaillesGroupe,
    bilansMedaillesTitre,
    bilansRejouerRecit,
    bilansMedailleSourates,
    bilansMedailleTrouveesSeul,
    bilansMedailleEtoiles,
    bilansMedailleObtenueLe,
    bilansMedailleTitrePage,
    bilansVoirMedailles,
    bilansMedailleCompte,
    bilansMedailleTexte,
    bilansMedailleNouvelle,
    bilansRecevoirMedaille,
    bilansMedailleProgressionUne,
    dialoguesResetEtoilesUne,
    dialoguesResetRevisions,
    dialoguesResetEtoiles,
    dialoguesResetMedaillesUne,
    dialoguesResetMedailles,
    dialoguesResetEffacer,
    dialoguesResetGarder,
    dialoguesResetTexte,
    dialoguesResetTitre,
    reglagesEffacer,
    reglagesRecommencerTexte,
    reglagesRecommencer,
    reglagesCoupsDePouceTexte,
    reglagesCoupsDePouce,
    reglagesVibrations,
    reglagesGroupeProgression,
    reglagesGroupeJeu,
    reglagesGroupeRappel,
    reglagesChanger,
    reglagesMomentTexte,
    reglagesMoment,
    reglagesRappelTexte,
    reglagesRappel,
    reglagesTitre,
    reglagesMomentSoir,
    reglagesMomentMidi,
    reglagesMomentFajr,
    reglagesRappelRefus,
    reglagesRappelEnregistrer,
    reglagesRappelPlusTard,
    reglagesRappelActiver,
    reglagesRappelApercuQuand,
    reglagesRappelApercuApp,
    reglagesRappelApercu,
    reglagesRappelVers,
    reglagesRappelTitre,
    messagesRappelProposition,
    notificationsQdjSoirTexteSans,
    notificationsQdjSoirTexte,
    notificationsQdjSoirTitre,
    notificationsQdjMidiTexteSans,
    notificationsQdjMidiTexte,
    notificationsQdjMidiTitre,
    notificationsQdjFajrTexteSans,
    notificationsQdjFajrTexte,
    notificationsQdjFajrTitre,
    notificationsRevisionTexte,
    notificationsRevisionTitreUne,
    notificationsRevisionTitre,
    messagesBienvenue,
    accueilRecitsSousTitreEnCours,
    accueilRecitsSousTitreDebut,
    accueilChoisisTonJeu,
    accueilARevoir,
    accueilQdjFaiteSousTitre,
    accueilQdjFaiteTitre,
    accueilQdjFaiteLabel,
    accueilQdjLabelPremiere,
    accueilQdjLabel,
    accueilJour1,
    accueilTitre,
    accueilQdjFaiteTitreErreur,
    accueilRecitsBadge,
    jeuxMancheRapideSousTitre,
    etatsVidesRevisionMancheRapideAr,
    etatsVidesRevisionMancheRapide,
    etatsVidesRevisionContinuer,
    etatsVidesRevisionEnAttendant,
    etatsVidesRevisionProchaineNombreUne,
    etatsVidesRevisionProchaineNombre,
    etatsVidesRevisionProchaineTitre,
    etatsVidesRecitVuQdj,
    questionPasCetteFois,
    messagesQdjMauvaise,
    messagesQdjBonne,
    accueilJoursUn,
    accueilJours,
    questionQdjRattrape,
    questionQdjEncore,
    questionQdjRevient,
    questionQdjJourValideQuandMemeUn,
    questionQdjJourValideQuandMeme,
    questionQdjJourValideUn,
    questionQdjJourValide,
    questionQdjCarte,
    questionQdjTitre,
    bilansRapideTexteParfait,
    bilansRapideTexte,
    bilansRapideScoreUne,
    bilansRapideScore,
    jeuxMancheRapideTitre,
    jeuxEtoilesSur,
    jeuxRecitsOrdre,
    jeuxRecitsEnCoursManche,
    jeuxRecitsEnCours,
    jeuxRecitsResume,
    jeuxRecitResumeUne,
    contenuTitre,
    contenuPrepTitre,
    contenuPrepSousTitre,
    contenuPrepPaquet,
    contenuPrepTaille,
    contenuPrepHorsLigne,
    contenuPrepMisesAJour,
    contenuPrepBoutonAttente,
    contenuPrepBouton,
    contenuHorsLigneTitre,
    contenuHorsLigneTexte,
    contenuHorsLigneBadge,
    contenuReessayer,
    contenuRetourLecture,
    contenuMajTitre,
    contenuMajTexte,
    contenuMajBouton,
    bilansARevoir,
    bilansAvecIndice,
    bilansBilanTitreFin,
    bilansBilanTitreManche,
    bilansMancheReussie,
    bilansMancheSuivante,
    bilansMedailleProgression,
    bilansRecitTermine,
    bilansRetourQuiz,
    bilansRevisionFinTexte,
    bilansRevisionFinTitre,
    bilansRevisionFinTitrePartiel,
    bilansRevisionFinTitreUne,
    bilansRevisionMaitrisee,
    bilansRevisionProchaineDans,
    bilansRevisionProchaineDemain,
    bilansTerminer,
    bilansTrouveesSeul,
    dialoguesArreterPourLInstant,
    dialoguesContinuerManche,
    dialoguesQuitterMancheGardees,
    dialoguesQuitterMancheReprise,
    dialoguesQuitterMancheTexte,
    dialoguesQuitterMancheTitre,
    etatsVidesMancheVerrouillee,
    etatsVidesRecitPasCommence,
    etatsVidesRevisionProchaine,
    etatsVidesRevisionTexte,
    etatsVidesRevisionTitre,
    messagesMancheFinie,
    messagesRecitFini,
    jeuxCommencerRecit,
    jeuxCommencerRevision,
    jeuxJouerManche,
    jeuxLireDansSourates,
    jeuxMancheEntete,
    jeuxRecitLabel,
    jeuxRecitProgression,
    jeuxRecitResume,
    jeuxRecitsTitre,
    jeuxRevisionARevoir,
    jeuxRevisionAttendUne,
    jeuxRevisionAttendent,
    jeuxRevisionCompteur,
    jeuxRevisionLigneManquee,
    jeuxRevisionManqueeUne,
    jeuxRevisionManquees,
    jeuxRevisionPalierJours,
    jeuxRevisionPaliers,
    jeuxRevisionTitre,
    questionAvecIndiceInfo,
    questionBonneReponseEtait,
    questionBravo,
    questionCarteRecit,
    questionContinuer,
    questionCoupDePouce,
    questionDAffilee,
    questionFormuleeAutrement,
    questionPresque,
    questionRetirerReponse,
    questionRevenirQuestion,
    questionRevientRevision,
    questionRevisionArabe,
    questionRevisionLabel,
    questionTrouveAvecIndice,
    questionTrouveSeul,
    questionVersetPanneauTitre,
    questionVoirVerset,
  ];
}
