// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Coran Wolof';

  @override
  String get welcome => 'Bienvenue dans Coran Wolof';

  @override
  String get quran => 'Coran';

  @override
  String get mushaf => 'Mushaf';

  @override
  String get surah => 'Sourate';

  @override
  String get ayah => 'Verset';

  @override
  String get play => 'Lire';

  @override
  String get pause => 'Pause';

  @override
  String get stop => 'Arrêter';

  @override
  String get settings => 'Paramètres';

  @override
  String get language => 'Langue';

  @override
  String get theme => 'Thème';

  @override
  String get tajweedColoring => 'Coloration tajwid';

  @override
  String get tajweedColoringDescription =>
      'Afficher les règles de tajwid en couleur dans le Mushaf';

  @override
  String get dark => 'Sombre';

  @override
  String get light => 'Clair';

  @override
  String get arabic => 'Arabe';

  @override
  String get french => 'Français';

  @override
  String get english => 'Anglais';

  @override
  String get wolof => 'Wolof';

  @override
  String get search => 'Rechercher';

  @override
  String get features => 'Fonctionnalités';

  @override
  String get searchInQuran => 'Rechercher dans le Coran';

  @override
  String get favorites => 'Favoris';

  @override
  String bookmarksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count signets',
      one: '1 signet',
      zero: '0 signet',
    );
    return '$_temp0';
  }

  @override
  String get bookmarks => 'Signets';

  @override
  String get recitation => 'Lecteur audio';

  @override
  String get translation => 'Traduction';

  @override
  String get current => 'Actuel';

  @override
  String get system => 'Système';

  @override
  String get version => 'Version';

  @override
  String get support => 'Support';

  @override
  String get rateApp => 'Évaluer l\'app';

  @override
  String get getHelp => 'Obtenir de l\'aide';

  @override
  String get giveRating => 'Donnez votre avis';

  @override
  String get close => 'Fermer';

  @override
  String get developedWithLove =>
      'Développé avec ❤️ pour la communauté musulmane';

  @override
  String get surahs => 'Sourates';

  @override
  String get searchSurah => 'Rechercher une sourate...';

  @override
  String get verses => 'versets';

  @override
  String get revelation => 'Révélation';

  @override
  String get meccan => 'Mecquoise';

  @override
  String get medinan => 'Médinoise';

  @override
  String get noSurahFound => 'Aucune sourate trouvée';

  @override
  String get tryDifferentSearch => 'Essayez un autre terme de recherche';

  @override
  String get quranSettings => 'Paramètres du Coran';

  @override
  String get translationSettings => 'Traduction';

  @override
  String get selectTranslation => 'Sélectionner la traduction';

  @override
  String get currentTranslation => 'Traduction actuelle';

  @override
  String get changeTranslation => 'Changer la traduction';

  @override
  String get translationDescription =>
      'Choisissez votre traduction préférée pour les versets et chapitres du Coran';

  @override
  String translationUpdated(String language) {
    return 'Traduction mise à jour vers $language';
  }

  @override
  String get cancel => 'Annuler';

  @override
  String get searchQuran => 'Rechercher dans le Coran';

  @override
  String get enterWordsToSearch => 'Saisissez des mots à rechercher...';

  @override
  String get searchTheQuran => 'Recherchez dans le Coran';

  @override
  String get enterWordsToFindVerses =>
      'Saisissez des mots pour trouver des versets dans le Coran';

  @override
  String get searchError => 'Erreur de recherche';

  @override
  String get noResultsFound => 'Aucun résultat trouvé';

  @override
  String get tryDifferentSearchTerms => 'Essayez d\'autres termes de recherche';

  @override
  String foundOccurrences(int occurrences, int verses) {
    String _temp0 = intl.Intl.pluralLogic(
      occurrences,
      locale: localeName,
      other: '$occurrences occurrences',
      one: '1 occurrence',
    );
    String _temp1 = intl.Intl.pluralLogic(
      verses,
      locale: localeName,
      other: '$verses versets',
      one: '1 verset',
    );
    return '$_temp0 dans $_temp1';
  }

  @override
  String get audioNotAvailable =>
      'Audio non disponible. Veuillez d\'abord télécharger la sourate.';

  @override
  String get checkInternetConnection =>
      'Vérifiez votre connexion Internet et réessayez';

  @override
  String get connectionTimeout =>
      'Délai de connexion dépassé. Veuillez réessayer';

  @override
  String get audioFileNotFound => 'Fichier audio introuvable sur le serveur';

  @override
  String get accessDeniedToAudio => 'Accès refusé au fichier audio';

  @override
  String get notEnoughStorage => 'Espace de stockage insuffisant';

  @override
  String get downloadFailed => 'Échec du téléchargement. Veuillez réessayer';

  @override
  String surahsDownloaded(int count) {
    return '$count/114 Sourates téléchargées';
  }

  @override
  String downloadedSurahsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count / 114 téléchargées',
      one: '1 / 114 téléchargée',
      zero: '0 / 114 téléchargée',
    );
    return '$_temp0';
  }

  @override
  String get fullScreen => 'Plein écran';

  @override
  String get downloaded => 'Téléchargée';

  @override
  String get notDownloaded => 'Non téléchargée';

  @override
  String get downloading => 'Téléchargement...';

  @override
  String downloadedSuccessfully(String surahName) {
    return '$surahName téléchargée avec succès';
  }

  @override
  String downloadFailedWithError(String error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get dioStatus404 =>
      'L’audio de ce chapitre n’est pas encore disponible. Merci de réessayer plus tard';

  @override
  String errorCheckingDownloadStatus(String error) {
    return 'Erreur lors de la vérification du statut de téléchargement : $error';
  }

  @override
  String get checkFailed => 'Vérification échouée';

  @override
  String get downloadToPlay => 'Télécharger pour lire';

  @override
  String get downloadLabel => 'Télécharger';

  @override
  String get continueDownload => 'Continuer';

  @override
  String get mobileDataDownloadTitle => 'Télécharger sans Wi-Fi';

  @override
  String get mobileDataDownloadMessage =>
      'Le Wi-Fi n\'est pas disponible. Télécharger avec les données mobiles peut consommer votre forfait. Voulez-vous continuer ?';

  @override
  String get audioNotYetAvailable =>
      'L\'audio de cette sourate n\'est pas encore disponible.';

  @override
  String get audioNotYetAvailableShort => 'Bientôt';

  @override
  String get audioNowAvailable => 'Disponible maintenant';

  @override
  String get newAudioUpdatesTitle => 'Nouveaux audios';

  @override
  String get noNewAudioUpdates =>
      'Aucune nouvelle disponibilité audio pour le moment.';

  @override
  String newAudioBadge(int count) {
    return 'Nouveau ($count)';
  }

  @override
  String newAudioUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles sourates audio disponibles',
      one: '1 nouvelle sourate audio disponible',
    );
    return '$_temp0';
  }

  @override
  String get pauseSurah => 'Mettre en pause la Sourate';

  @override
  String get resumeSurah => 'Reprendre la Sourate';

  @override
  String get playSurah => 'Lire la Sourate';

  @override
  String get arabicAndTranslation => 'Arabe et Traduction';

  @override
  String get arabicOnly => 'Arabe Seulement';

  @override
  String get translationOnly => 'Traduction Seulement';

  @override
  String get fontSettings => 'Paramètres de Police';

  @override
  String get ayahFontSize => 'Taille de Police des Versets';

  @override
  String get fontSizeDescription =>
      'Ajuster la taille du texte arabe dans les versets';

  @override
  String get small => 'Petit';

  @override
  String get large => 'Grand';

  @override
  String get shareAyah => 'Partager le Verset';

  @override
  String get customizeAndShare => 'Personnaliser et Partager';

  @override
  String get backgroundStyle => 'Style d\'Arrière-plan';

  @override
  String get displayStyle => 'Style d\'Affichage';

  @override
  String get shareImage => 'Partager l\'Image';

  @override
  String get shareVideo => 'Partager la Vidéo';

  @override
  String get shareCaptureFailed => 'Impossible de capturer l’image.';

  @override
  String get shareVideoGenerationFailed => 'Échec de la génération vidéo.';

  @override
  String get shareVideoUnavailableInScreenshotMode =>
      'Le partage vidéo est indisponible en mode captures d’écran.';

  @override
  String get shareActionCancelled => 'Action annulée.';

  @override
  String get shareSelectReciterForVideo =>
      'Veuillez sélectionner un récitateur pour générer la vidéo.';

  @override
  String get shareAudioUnavailableForSurah =>
      'Audio non disponible pour cette sourate.';

  @override
  String get shareAudioNotDownloaded =>
      'Audio non téléchargé pour ce récitateur. Téléchargez les audios puis réessayez.';

  @override
  String get shareAudioFileMissingAyah =>
      'Fichier audio introuvable pour cet ayah.';

  @override
  String get shareAudioFileMissingDevice =>
      'Fichier audio manquant sur l’appareil.';

  @override
  String get shareDismissed => 'Partage annulé.';

  @override
  String get shareUnavailable => 'Partage indisponible sur cet appareil.';

  @override
  String shareUnexpectedError(String error) {
    return 'Erreur : $error';
  }

  @override
  String shareDefaultText(String surahName, int verseNumber) {
    return 'Inspiration quotidienne - $surahName - Verset $verseNumber';
  }

  @override
  String shareDefaultTextRange(
    String surahName,
    int firstVerse,
    int lastVerse,
  ) {
    return 'Inspiration quotidienne - $surahName - Versets $firstVerse–$lastVerse';
  }

  @override
  String shareVideoTooLong(int minutes) {
    return 'Vidéo trop longue (maximum $minutes min). Choisissez moins de versets.';
  }

  @override
  String shareAudioMissingVerses(String verses) {
    return 'Audio non téléchargé pour les versets : $verses.';
  }

  @override
  String shareVideoProgress(int current, int total) {
    return 'Verset $current sur $total';
  }

  @override
  String get shareToolText => 'Texte';

  @override
  String get shareToolBackground => 'Fond';

  @override
  String shareToolVersesRange(int first, int last) {
    return 'Versets $first–$last';
  }

  @override
  String get shareImageShort => 'Image';

  @override
  String get shareVideoShort => 'Vidéo';

  @override
  String shareVerseLabel(int verse) {
    return 'Verset $verse';
  }

  @override
  String shareBackgroundNamed(String name) {
    return 'Fond · $name';
  }

  @override
  String get shareModeBoth => 'Arabe + traduction';

  @override
  String get shareModeArabic => 'Arabe';

  @override
  String get shareModeTranslation => 'Traduction';

  @override
  String get shareBgMushaf => 'Mon Mushaf';

  @override
  String get shareBgIvory => 'Ivoire';

  @override
  String get shareBgCream => 'Crème';

  @override
  String get shareBgSand => 'Sable';

  @override
  String get shareBgGold => 'Doré';

  @override
  String get shareBgSage => 'Sauge';

  @override
  String get shareBgDeepGreen => 'Vert profond';

  @override
  String get shareBgNight => 'Nuit';

  @override
  String get shareBgBlack => 'Noir';

  @override
  String get bookmarkAdded => 'Marque-page ajouté';

  @override
  String get bookmarkRemoved => 'Marque-page supprimé';

  @override
  String get noBookmarksDescription =>
      'Marquez vos versets préférés pour y accéder facilement';

  @override
  String get clearAllBookmarks => 'Tout effacer';

  @override
  String get confirmClearBookmarks => 'Effacer tous les marque-pages ?';

  @override
  String get clearBookmarksMessage => 'Cette action ne peut pas être annulée.';

  @override
  String get clear => 'Effacer';

  @override
  String get explorer => 'Explorer';

  @override
  String get errorLoadingBookmarks => 'Erreur lors du chargement des signets';

  @override
  String get noBookmarks => 'Aucun signet';

  @override
  String get allBookmarksCleared => 'Tous les signets ont été supprimés';

  @override
  String get salamAlaikum => 'As-salam alaykum';

  @override
  String get homeTagline => 'Découvrez la sagesse des versets en wolof';

  @override
  String get dailyInspirationTitle => 'Inspiration quotidienne';

  @override
  String get loadingDailyInspiration =>
      'Chargement de l\'inspiration quotidienne...';

  @override
  String get holyQuran => 'Le Noble Coran';

  @override
  String get tapForDailyVerse =>
      'Appuyez pour obtenir votre verset du jour du Coran';

  @override
  String get tapAnywhereToStart => 'Touchez n\'importe où pour commencer';

  @override
  String get tapToReadArabicMore => 'Appuyez pour lire l\'arabe et plus';

  @override
  String get openSurah => 'Ouvrir la sourate';

  @override
  String get bookmark => 'Marquer';

  @override
  String get bookmarked => 'Marqué';

  @override
  String get readSurahs => 'Lire les sourates';

  @override
  String get readByPage => 'Lire page par page';

  @override
  String get listenAudio => 'Écouter l\'audio';

  @override
  String get findVerses => 'Trouver des versets';

  @override
  String get savedAyahs => 'Versets enregistrés';

  @override
  String get settingsDescription => 'Personnalisez votre expérience de lecture';

  @override
  String get changeAppLanguage => 'Changer la langue de l\'application';

  @override
  String get chooseAppTheme => 'Choisir le thème de l\'application';

  @override
  String get managePreferences => 'Gérer les préférences';

  @override
  String get about => 'À propos';

  @override
  String get aboutSubtitle =>
      'Version de l\'application et informations légales';

  @override
  String get aboutDescription =>
      'Une application pour lire le Coran et écouter la traduction en langue wolof.';

  @override
  String get aboutContentSourcesTitle => 'Sources du contenu';

  @override
  String get quranTextSourceTitle => 'Source du texte coranique';

  @override
  String get audioManifestSourceTitle => 'Manifeste de disponibilité audio';

  @override
  String get tafsirAudioSourceTitle => 'Source de l\'audio tafsir';

  @override
  String get tafsirAudioSourceDetails =>
      'Imam Assane Sarr (Sénégal, Dakar, Mosquée Saad Ibn Abi Waqqas, Unité 21)';

  @override
  String get aboutContactTitle => 'Contact';

  @override
  String get contactEmailLabel => 'Email';

  @override
  String get copyLabel => 'Copier';

  @override
  String get copiedToClipboard => 'Copie dans le presse-papiers';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get privacyPolicySubtitle => 'Votre vie privée compte';

  @override
  String get privacyPolicyValue => 'Consulter';

  @override
  String get privacyPolicyPageTitle => 'Politique de confidentialité';

  @override
  String privacyPolicyLastUpdated(String date) {
    return 'Dernière mise à jour : $date';
  }

  @override
  String get privacyPolicyIntro =>
      'Coran Wolof ne demande ni compte, ni nom, ni adresse e-mail. Des statistiques d\'utilisation ne sont envoyées que si vous l\'acceptez, et vous pouvez changer d\'avis à tout moment.';

  @override
  String get privacyPolicyLocalDataTitle =>
      'Données stockées sur votre appareil';

  @override
  String get privacyPolicyLocalDataBody =>
      '- Les fichiers audio téléchargés\n- Les signets, les objectifs et la progression de lecture\n- Vos réponses et votre progression dans le quiz\n- Vos préférences : langue, thème, taille de police, récitateur choisi\n\nSi la sauvegarde de votre téléphone est activée (Google ou iCloud), elle les contient aussi, sauf les fichiers audio. Vous pouvez en plus créer un fichier de sauvegarde et le ranger où vous voulez.';

  @override
  String get privacyPolicyInternetTitle => 'Accès Internet';

  @override
  String get privacyPolicyInternetBody =>
      'L\'application utilise une connexion Internet pour :\n\n- télécharger les récitations du Coran et le contenu du quiz, depuis GitHub, Quran Foundation et QuranicAudio ;\n- vérifier ses réglages et, une fois par jour, demander à notre petit serveur, hébergé par Cloudflare, si des récitations ont été retirées ou changées ;\n- envoyer les statistiques, si vous les avez acceptées.\n\nComme pour tout site, ces services reçoivent l\'adresse internet de votre téléphone. L\'application ne leur envoie ni nom ni compte, et notre serveur ne garde rien sur les personnes.';

  @override
  String get privacyPolicyPermissionsTitle => 'Permissions';

  @override
  String get privacyPolicyPermissionsBody =>
      '- Internet : pour télécharger l\'audio et le quiz\n- Lecture audio : pour jouer les récitations, y compris en arrière-plan\n- Notifications : pour les rappels que vous activez, programmés sur votre téléphone';

  @override
  String get privacyPolicyThirdPartyTitle => 'Liens externes';

  @override
  String get privacyPolicyThirdPartyBody =>
      'L\'application peut ouvrir des liens vers d\'autres services. Ils ont leurs propres politiques de confidentialité, et nous ne contrôlons pas leurs pratiques.';

  @override
  String get privacyPolicyChildrenTitle => 'Adapté à tous les âges';

  @override
  String get privacyPolicyChildrenBody =>
      'L\'application convient à tous les âges et ne contient pas de publicité. Pour un enfant, c\'est à un parent de répondre à la demande sur les statistiques ; sans accord, rien n\'est envoyé.';

  @override
  String get analyticsConsentTitle => 'Aidez-nous à améliorer l\'app';

  @override
  String get analyticsConsentBody =>
      'Acceptez-vous d\'envoyer des statistiques d\'utilisation et des rapports de plantage ? L\'app marche de la même façon si vous refusez.';

  @override
  String get analyticsConsentCollected =>
      'Ce qui est envoyé : pages ouvertes, sourates lues ou écoutées, jeux joués, téléchargements et erreurs, avec un identifiant propre à l\'app, sans votre nom.';

  @override
  String get analyticsConsentNever =>
      'Jamais envoyés : vos recherches, le nom de vos objectifs et vos signets. Aucune publicité.';

  @override
  String get analyticsConsentChange =>
      'Vous pouvez changer d\'avis à tout moment dans les paramètres.';

  @override
  String get analyticsConsentAccept => 'J\'accepte';

  @override
  String get analyticsConsentRefuse => 'Je refuse';

  @override
  String get analyticsSetting => 'Statistiques d\'utilisation';

  @override
  String get analyticsSettingSubtitle => 'Aider à améliorer l\'app';

  @override
  String get privacyPolicyAnalyticsTitle =>
      'Statistiques et rapports de plantage';

  @override
  String get privacyPolicyAnalyticsBody =>
      'Seulement si vous l\'acceptez, l\'application envoie à Google Firebase (Analytics et Crashlytics) :\n\n- les pages ouvertes, les sourates lues ou écoutées, les jeux joués, les téléchargements et les partages ;\n- la langue, le thème, la traduction et le récitateur choisis, et des chiffres d\'usage comme le nombre de pages lues ou le score d\'une partie ;\n- le modèle du téléphone, la version du système et de l\'application, et le lieu approximatif (pays et ville), déduit de l\'adresse internet ;\n- les erreurs et les plantages.\n\nCes données portent un identifiant propre à l\'application, sans votre nom ni votre adresse e-mail. Elles montrent l\'usage d\'une application du Coran, ce qui peut laisser supposer votre religion : c\'est pourquoi rien n\'est envoyé sans votre accord.\n\nElles servent uniquement à améliorer l\'application, jamais à la publicité. Nous ne les vendons pas et ne les donnons à personne : Google les traite pour nous, parfois hors de votre pays. Elles voyagent chiffrées (HTTPS).\n\nLe texte de vos recherches, le nom de vos objectifs et vos signets ne sont jamais envoyés.';

  @override
  String get privacyPolicyRetentionTitle =>
      'Durée de conservation et suppression';

  @override
  String privacyPolicyRetentionBody(String email) {
    return 'Google efface les statistiques détaillées 14 mois au plus après votre dernière utilisation, et commence à effacer les rapports de plantage après 90 jours. Il ne reste ensuite que des totaux.\n\nVous pouvez retirer votre accord à tout moment dans Paramètres, puis Statistiques d\'utilisation : l\'envoi s\'arrête et l\'identifiant est effacé du téléphone.\n\nPour demander la suppression de données déjà envoyées, écrivez à $email. Supprimer l\'application efface ce qu\'elle a enregistré sur votre appareil.';
  }

  @override
  String get privacyPolicyMessagesTitle => 'Quand vous nous écrivez';

  @override
  String get privacyPolicyMessagesBody =>
      'Si vous nous envoyez un message, par exemple avec « Signaler une erreur », nous recevons votre adresse e-mail et ce que vous avez écrit. Nous nous en servons seulement pour vous répondre et corriger l\'application.';

  @override
  String get privacyPolicyContactTitle => 'Contact';

  @override
  String privacyPolicyContactBody(String email) {
    return 'Pour toute question concernant cette politique : $email';
  }

  @override
  String privacyPolicyPublisher(String name) {
    return 'Éditeur : $name';
  }

  @override
  String get privacyPolicyAgeRating =>
      'Cette application est destinée à tous les publics (tout âge).';

  @override
  String get privacyPolicyOnlineVersion => 'Politique complète en ligne';

  @override
  String get quranSettingsDescription => 'Personnalisez votre lecture du Coran';

  @override
  String get audioAndReciters => 'Audio et récitateurs';

  @override
  String get manageRecitersAndDownloadAudio =>
      'Choisir un récitateur et télécharger l\'audio';

  @override
  String get viewAvailableReciters => 'Voir les récitateurs disponibles';

  @override
  String get unknown => 'Inconnu';

  @override
  String get availableReciters => 'Récitateurs disponibles';

  @override
  String get errorLoadingReciters =>
      'Erreur lors du chargement des récitateurs';

  @override
  String get retry => 'Réessayer';

  @override
  String get noRecitersAvailable => 'Aucun récitateur disponible';

  @override
  String get checkBackLaterReciters =>
      'Revenez plus tard pour voir les récitateurs disponibles';

  @override
  String get selectReciter => 'Choisir un récitateur';

  @override
  String get browseAndSelectReciterHint =>
      'Touchez la carte pour parcourir • Touchez le bouton pour définir par défaut';

  @override
  String get defaultReciter => 'Récitateur par défaut';

  @override
  String get available => 'Disponible';

  @override
  String selectedAsDefaultReciter(String name) {
    return '$name choisi comme récitateur par défaut';
  }

  @override
  String get audioDownloads => 'Téléchargements audio';

  @override
  String get noReciterSelected => 'Aucun récitateur choisi';

  @override
  String get change => 'Changer';

  @override
  String surahAudioDeleted(String surahName) {
    return 'Audio de $surahName supprimé';
  }

  @override
  String get downloadInProgress =>
      'Un téléchargement est déjà en cours. Veuillez attendre la fin avant d\'en lancer un autre.';

  @override
  String get surahDownloadAlreadyInProgress =>
      'Le téléchargement de cette sourate est déjà en cours.';

  @override
  String get queued => 'En file';

  @override
  String get alreadyQueued =>
      'Cette sourate est déjà dans la file de téléchargement.';

  @override
  String get retryDownload => 'Relancer le téléchargement';

  @override
  String get deleteAudioLabel => 'Supprimer l\'audio';

  @override
  String get confirmDeleteSurahAudioTitle => 'Supprimer l\'audio ?';

  @override
  String confirmDeleteSurahAudioMessage(String surahName) {
    return 'Êtes-vous sûr de vouloir supprimer l\'audio de $surahName ? Cette action est irréversible.';
  }

  @override
  String get delete => 'Supprimer';

  @override
  String get downloadFailedShort => 'Téléchargement échoué';

  @override
  String queuePositionLabel(int position) {
    return 'En file (#$position)';
  }

  @override
  String get playbackModeOff => 'Mode de lecture : arrêt en fin de piste';

  @override
  String get playbackModeRepeatOne => 'Mode de lecture : répéter la piste';

  @override
  String get playbackModeRepeatAll => 'Mode de lecture : répéter la file';

  @override
  String get playbackModeShuffle => 'Mode de lecture : aléatoire';

  @override
  String get selectSurah => 'Sélectionner une sourate';

  @override
  String pageNumberLabel(int page) {
    return 'Page $page';
  }

  @override
  String get shareGeneratingVideo => 'Génération de la vidéo en cours...';

  @override
  String get sharePreparingContent => 'Préparation du partage...';

  @override
  String get previousVerse => 'Verset précédent';

  @override
  String get nextVerse => 'Verset suivant';

  @override
  String juzLabel(int juz) {
    return 'Juz $juz';
  }

  @override
  String hizbFull(int n) {
    return 'Hizb $n';
  }

  @override
  String hizbOneQuarter(int n) {
    return '1/4 Hizb $n';
  }

  @override
  String hizbHalf(int n) {
    return '1/2 Hizb $n';
  }

  @override
  String get nowPlaying => 'En cours de lecture';

  @override
  String get collapsePlayer => 'Réduire';

  @override
  String get previousSurah => 'Précédent';

  @override
  String get nextSurah => 'Suivant';

  @override
  String get rewind10s => 'Reculer 10s';

  @override
  String get forward10s => 'Avancer 10s';

  @override
  String hizbThreeQuarter(int n) {
    return '3/4 Hizb $n';
  }

  @override
  String get supportProject => 'Soutenir le projet';

  @override
  String get supportSubtitle => 'Contribuez au maintien de l\'application';

  @override
  String get supportPageTitle => 'Soutenir Coran Wolof';

  @override
  String get supportUnavailableOnIosTitle =>
      'Le soutien est indisponible sur iOS';

  @override
  String get supportUnavailableOnIosBody =>
      'Pour respecter les règles de l\'App Store, cette section de soutien est actuellement désactivée sur iOS.';

  @override
  String get supportIosWebBody =>
      'Toutes les informations pour soutenir le projet sont sur notre page web, qui s\'ouvre dans Safari.';

  @override
  String get supportOpenWebPage => 'Ouvrir la page de soutien';

  @override
  String get supportAppleBody =>
      'Votre contribution via Apple aide à maintenir l\'application gratuite.';

  @override
  String supportContribute(String price) {
    return 'Contribuer $price';
  }

  @override
  String get supportProcessing => 'Traitement…';

  @override
  String get supportSecurePayment =>
      'Paiement traité de façon sécurisée par Apple.';

  @override
  String get supportThankYouTitle => 'Merci pour votre soutien !';

  @override
  String get supportThankYouBody =>
      'Votre contribution aide à garder Coran Wolof gratuit pour tous. Partager l\'application à vos proches est une autre belle façon de la soutenir.';

  @override
  String get supportShareApp => 'Partager l\'application';

  @override
  String get shareAppSubtitle => 'Faites-la découvrir à un proche';

  @override
  String get shareAppValue => 'Envoyer le lien';

  @override
  String get supportShareText =>
      'J\'utilise Coran Wolof pour lire et écouter le Coran avec la traduction en wolof. Essayez-la !';

  @override
  String get supportContributeAgain => 'Contribuer à nouveau';

  @override
  String get supportIapUnavailable =>
      'Les achats intégrés ne sont pas disponibles sur cet appareil.';

  @override
  String get supportProductUnavailable =>
      'La contribution est temporairement indisponible. Réessayez plus tard.';

  @override
  String get supportPaymentFailed => 'Le paiement n\'a pas pu aboutir.';

  @override
  String get payWithWave => 'Wave';

  @override
  String get piSpiPayment => 'PI SPI';

  @override
  String get copyId => 'Copier l\'identifiant';

  @override
  String get supportValue => 'Jazaakumullaahu khairan';

  @override
  String get wolofOnly => 'Wolof seul';

  @override
  String get arabicAndWolof => 'Arabe et wolof';

  @override
  String get wolofOnlyDescription =>
      'Écouter la traduction sans la récitation en arabe';

  @override
  String get changeAudioContent => 'Changer ce que vous écoutez';

  @override
  String get playThisVerse => 'Ce verset';

  @override
  String playVersesCountWolof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lire $count versets en wolof',
      one: 'Lire 1 verset en wolof',
    );
    return '$_temp0';
  }

  @override
  String get playVerseRange => 'Lire plusieurs versets';

  @override
  String get playUntilSurahEnd => 'Jusqu\'à la fin';

  @override
  String get customVerseRange => 'Personnalisée';

  @override
  String get rangeStartLabel => 'De';

  @override
  String get rangeEndLabel => 'À';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versets',
      one: '1 verset',
    );
    return '$_temp0';
  }

  @override
  String playVersesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lire $count versets',
      one: 'Lire 1 verset',
    );
    return '$_temp0';
  }

  @override
  String verseRangeSubtitle(String reference) {
    return 'Lecture continue à partir de $reference';
  }

  @override
  String addVersesChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count versets',
      one: '+1 verset',
    );
    return '$_temp0';
  }

  @override
  String get surahEndChip => 'Fin de la sourate';

  @override
  String get chooseFirstVerse => 'Choisir le premier verset';

  @override
  String get chooseLastVerse => 'Choisir le dernier verset';

  @override
  String get searchSurahOrNumber => 'Rechercher une sourate ou un numéro';

  @override
  String verseCountShort(int count) {
    return '$count v.';
  }

  @override
  String get quizLanguageNotice => 'Le quiz est en français pour l’instant.';

  @override
  String get quizProblem =>
      'Quelque chose n’a pas marché. Réessaie dans un instant.';

  @override
  String get quizTile => 'Quiz';

  @override
  String get readingGoals => 'Mes objectifs';

  @override
  String get readingGoalsSubtitle => 'Planifiez votre Khatm';

  @override
  String get newReadingGoal => 'Nouvel objectif';

  @override
  String get editReadingGoal => 'Modifier l\'objectif';

  @override
  String get readingGoalsOngoing => 'En cours';

  @override
  String get readingGoalsPlanned => 'Planifiés';

  @override
  String get readingGoalsFinished => 'Terminés';

  @override
  String get noReadingGoalsTitle => 'Aucun objectif de lecture';

  @override
  String get noReadingGoalsDescription =>
      'Planifiez un Khatm à votre rythme : choisissez une durée et l\'application vous indique combien de pages lire chaque jour.';

  @override
  String get noReadingGoalsInSection => 'Rien ici pour le moment';

  @override
  String get createReadingGoal => 'Créer un objectif';

  @override
  String get continueReading => 'Continuer la lecture';

  @override
  String readingProgressLabel(int validated, int total) {
    return '$validated/$total pages';
  }

  @override
  String readingValidatedOf(int validated, int total) {
    return '$validated pages lues sur $total';
  }

  @override
  String percentValue(int percent) {
    return '$percent %';
  }

  @override
  String readingTodayProgress(int read, int target) {
    return 'Aujourd\'hui : $read/$target pages';
  }

  @override
  String get readingTodayDone => 'Objectif du jour atteint ✓';

  @override
  String readingRemainingToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il reste $count pages à lire aujourd\'hui',
      one: 'Il reste 1 page à lire aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String readingDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours restants',
      one: '1 jour restant',
    );
    return '$_temp0';
  }

  @override
  String readingEndsOn(String date) {
    return 'Fin le $date';
  }

  @override
  String readingStartsOn(String date) {
    return 'Début le $date';
  }

  @override
  String readingPaceAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages d\'avance',
      one: '1 page d\'avance',
    );
    return '$_temp0';
  }

  @override
  String readingPaceBehind(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages de retard',
      one: '1 page de retard',
    );
    return '$_temp0';
  }

  @override
  String get readingPaceOnTrack => 'Dans les temps';

  @override
  String get readingStatusActive => 'Actif';

  @override
  String get readingStatusPaused => 'En pause';

  @override
  String get readingStatusPlanned => 'Planifié';

  @override
  String get readingStatusCompleted => 'Terminé';

  @override
  String get readingStatusExpired => 'Expiré';

  @override
  String get readingStatusAbandoned => 'Abandonné';

  @override
  String get readingGoalFollowed => 'Suivi dans le Mushaf';

  @override
  String get followGoal => 'Suivre cet objectif';

  @override
  String get renameGoal => 'Renommer';

  @override
  String get changeEndDate => 'Modifier la date de fin';

  @override
  String get pauseGoal => 'Mettre en pause';

  @override
  String get resumeGoal => 'Reprendre';

  @override
  String get abandonGoal => 'Abandonner';

  @override
  String get deleteGoal => 'Supprimer';

  @override
  String get duplicateGoal => 'Dupliquer l\'objectif';

  @override
  String get reactivateGoal => 'Réactiver';

  @override
  String get extendGoal => 'Prolonger';

  @override
  String get deleteGoalConfirmTitle => 'Supprimer cet objectif ?';

  @override
  String get deleteGoalConfirmBody =>
      'Sa progression et son historique seront perdus. Cette action est irréversible.';

  @override
  String get abandonGoalConfirmTitle => 'Abandonner cet objectif ?';

  @override
  String get abandonGoalConfirmBody =>
      'Sa progression est conservée et vous pourrez le réactiver plus tard.';

  @override
  String get confirm => 'Confirmer';

  @override
  String get markPagesRead => 'Marquer des pages comme lues';

  @override
  String get untilPageMode => 'Jusqu\'à une page';

  @override
  String get pageRangeMode => 'Plage de pages';

  @override
  String get untilPageHint =>
      'Marque toutes les pages non lues jusqu\'à ce point.';

  @override
  String get fromPageLabel => 'De la page';

  @override
  String get toPageLabel => 'À la page';

  @override
  String get pageFieldLabel => 'Page';

  @override
  String pagesToMarkSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages seront marquées comme lues',
      one: '1 page sera marquée comme lue',
      zero: 'Aucune nouvelle page à marquer',
    );
    return '$_temp0';
  }

  @override
  String pagesAlreadyRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count déjà lues',
      one: '1 déjà lue',
    );
    return '$_temp0';
  }

  @override
  String get markAsRead => 'Marquer comme lues';

  @override
  String pagesMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages marquées comme lues',
      one: '1 page marquée comme lue',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'Annuler';

  @override
  String invalidPage(int total) {
    return 'Saisissez une page entre 1 et $total';
  }

  @override
  String get goalName => 'Nom de l\'objectif';

  @override
  String get goalNameHint => 'ex. Khatm Ramadan';

  @override
  String defaultGoalName(int number) {
    return 'Khatm $number';
  }

  @override
  String get goalDuration => 'Durée';

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String daysUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'jours',
      one: 'jour',
    );
    return '$_temp0';
  }

  @override
  String get customDuration => 'Perso';

  @override
  String get pickEndDate => 'Date de fin';

  @override
  String get goalStartPoint => 'Point de départ';

  @override
  String get startFromBeginning => 'Début du Coran';

  @override
  String get startFromCurrentPage => 'Page actuelle';

  @override
  String get startFromChosenPage => 'Page choisie';

  @override
  String get goalStartDate => 'Date de début';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get chooseDate => 'Choisir une date';

  @override
  String get goalSummary => 'Récapitulatif';

  @override
  String get pagesToRead => 'Pages à lire';

  @override
  String averagePerDay(String pages) {
    return 'Environ $pages pages par jour';
  }

  @override
  String get goalCreate => 'Créer l\'objectif';

  @override
  String get goalSave => 'Enregistrer';

  @override
  String get nextStep => 'Suivant';

  @override
  String get homeReadingTitle => 'Lecture en cours';

  @override
  String get seeAllGoals => 'Tous les objectifs';

  @override
  String get chooseSurah => 'Choisir une sourate';

  @override
  String resumeAtPage(int page) {
    return 'Reprendre à la page $page';
  }

  @override
  String goalDates(String start, String end) {
    return '$start → $end';
  }

  @override
  String completedOn(String date) {
    return 'Terminé le $date';
  }

  @override
  String get freeReading => 'Lecture libre';

  @override
  String get freeReadingDescription =>
      'Parcourez le Mushaf sans objectif. Les pages que vous lisez comptent dans « Ma lecture ».';

  @override
  String get readingActions => 'Lecture';

  @override
  String get markThisPageRead => 'Marquer cette page comme lue';

  @override
  String get unmarkThisPage => 'Retirer la validation';

  @override
  String get readUntilHere => 'J\'ai lu jusqu\'ici';

  @override
  String readUntilHereConfirm(int from, int to, String goal) {
    return 'Marquer les pages $from à $to comme lues dans « $goal » ?';
  }

  @override
  String get readUntilHereNothing =>
      'Toutes les pages jusqu\'ici sont déjà lues.';

  @override
  String get markSeveralPages => 'Marquer plusieurs pages';

  @override
  String get viewProgress => 'Voir ma progression';

  @override
  String get switchGoal => 'Changer d\'objectif';

  @override
  String get switchGoalSubtitle =>
      'Sa dernière position de lecture sera restaurée.';

  @override
  String get switchToFreeReading => 'Passer en lecture libre';

  @override
  String get followAGoal => 'Suivre un objectif';

  @override
  String pageNotCounted(int page) {
    return 'Page $page non comptabilisée — lecture trop courte';
  }

  @override
  String pageMarkedRead(int page) {
    return 'Page $page marquée comme lue';
  }

  @override
  String goalCompletedToast(String name) {
    return 'Alhamdulillah ! « $name » est terminé.';
  }

  @override
  String get readingTrackingSettings => 'Suivi de lecture';

  @override
  String get readingTrackingSubtitle =>
      'Validation automatique des pages dans le Mushaf';

  @override
  String get autoTracking => 'Suivi automatique de lecture';

  @override
  String get autoTrackingDescription =>
      'Une page est comptée comme lue, dans l\'objectif suivi ou en lecture libre, après un temps minimum d\'affichage. Vous pouvez toujours marquer les pages à la main.';

  @override
  String get autoTrackingThreshold => 'Temps minimum par page';

  @override
  String secondsShort(int count) {
    return '$count s';
  }

  @override
  String get enabled => 'Activé';

  @override
  String get disabled => 'Désactivé';

  @override
  String todayShort(int read, int target) {
    return 'Aujourd\'hui $read/$target';
  }

  @override
  String get todayDoneShort => 'Objectif du jour atteint ✓';

  @override
  String get markReadShort => 'Marquer comme lue';

  @override
  String continuousProgressLabel(int page) {
    return 'Progression continue jusqu\'à la page $page';
  }

  @override
  String get readingNotStarted => 'Aucune page lue pour le moment';

  @override
  String todayTarget(int count) {
    return 'Objectif : $count pages';
  }

  @override
  String todayRead(int count) {
    return 'Lues : $count pages';
  }

  @override
  String recommendedPace(String pages) {
    return 'Environ $pages pages par jour jusqu\'à la fin';
  }

  @override
  String get pagesSectionTitle => 'Pages';

  @override
  String get legendRead => 'Lue';

  @override
  String get legendUnread => 'Non lue';

  @override
  String get legendSkipped => 'Sautée';

  @override
  String get missingPages => 'Pages manquantes';

  @override
  String get noMissingPages => 'Aucune page sautée.';

  @override
  String pageRangeLabel(int from, int to) {
    return 'Pages $from–$to';
  }

  @override
  String get historyTitle => 'Historique de lecture';

  @override
  String get noPagesThatDay => 'Aucune page';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get journalTitle => 'Validations';

  @override
  String get noValidations => 'Aucune validation pour le moment.';

  @override
  String get validationSourceAuto => 'automatique';

  @override
  String get validationSourceManual => 'manuelle';

  @override
  String get actionPage => 'Page';

  @override
  String get actionRange => 'Plage de pages';

  @override
  String get actionReadUntil => 'Lu jusqu\'ici';

  @override
  String get actionJuz => 'Juz';

  @override
  String get actionHizb => 'Hizb';

  @override
  String get actionSurah => 'Sourate';

  @override
  String get actionUnmark => 'Validation retirée';

  @override
  String get markSection => 'Marquer Juz / Hizb / Sourate';

  @override
  String get sectionJuz => 'Juz';

  @override
  String get sectionHizb => 'Hizb';

  @override
  String get sectionSurah => 'Sourate';

  @override
  String sharedPagePrevious(int page) {
    return 'La page $page contient aussi la fin de la section précédente. Décochez-la si vous ne l\'avez pas lue entièrement.';
  }

  @override
  String sharedPageNext(int page) {
    return 'La page $page contient aussi le début de la section suivante. Décochez-la si vous ne l\'avez pas lue entièrement.';
  }

  @override
  String includePage(int page) {
    return 'Inclure la page $page';
  }

  @override
  String sectionPagesSummary(String range, String count) {
    return '$range · $count';
  }

  @override
  String markSectionConfirm(String name) {
    return 'Marquer $name comme lu';
  }

  @override
  String get statsTitle => 'Ma lecture';

  @override
  String get statTotalPages => 'Pages lues';

  @override
  String get statKhatmCompleted => 'Khatm terminés';

  @override
  String get statCurrentStreak => 'Série en cours';

  @override
  String get statBestStreak => 'Meilleure série';

  @override
  String get statAverage => 'Moyenne par jour (30 j)';

  @override
  String get statBestDay => 'Meilleur jour';

  @override
  String get statReadingTime => 'Temps de lecture actif';

  @override
  String periodDays(int count) {
    return '$count j';
  }

  @override
  String get chartTitle => 'Pages par jour';

  @override
  String get statsSubtitle => 'Vos pages lues, jour après jour';

  @override
  String freePagesToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages aujourd\'hui',
      one: '1 page aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String statTodayPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: 'Rien pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String statInGoals(int count) {
    return '$count dans vos objectifs';
  }

  @override
  String statInFreeReading(int count) {
    return '$count en lecture libre';
  }

  @override
  String get byGoalTitle => 'Par objectif';

  @override
  String get completedKhatmTitle => 'Khatm terminés';

  @override
  String get noStatsYet =>
      'Lisez quelques pages du Mushaf et vos performances apparaîtront ici.';

  @override
  String hoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String minutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String get encouragement => 'Continuez à votre rythme.';

  @override
  String get reminderDaily => 'Rappel quotidien';

  @override
  String get reminderTime => 'Heure du rappel';

  @override
  String get reminderSheetHint =>
      'Un rappel est envoyé à cette heure tant que le quota du jour n\'est pas atteint.';

  @override
  String get setReminder => 'Rappel';

  @override
  String get remindersGlobal => 'Rappels de lecture';

  @override
  String get remindersGlobalDescription =>
      'Autoriser les rappels pour les objectifs qui en demandent un. Rien n\'est envoyé une fois le quota du jour atteint.';

  @override
  String get reminderPermissionDenied =>
      'Les notifications sont désactivées pour l\'application. Activez-les dans les réglages du téléphone pour recevoir des rappels.';

  @override
  String get reminderTitle => 'Votre lecture du jour';

  @override
  String reminderBodySingle(int count, String goal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il vous reste $count pages pour « $goal ».',
      one: 'Il vous reste 1 page pour « $goal ».',
    );
    return '$_temp0';
  }

  @override
  String reminderBodyMulti(int count) {
    return '$count objectifs attendent votre lecture.';
  }

  @override
  String get goalCompletedTitle => 'Alhamdulillah !';

  @override
  String get goalCompletedBody =>
      'Vous avez terminé votre parcours de lecture du Coran.';

  @override
  String actualDuration(String days) {
    return 'Durée réelle : $days';
  }

  @override
  String get startNewKhatm => 'Nouveau Khatm';

  @override
  String get viewHistory => 'Voir l\'historique';

  @override
  String get readingGoalsHintTitle => 'Suivez votre lecture';

  @override
  String get readingGoalsHintBody =>
      'Créez un objectif pour savoir chaque jour combien de pages lire, et validez votre progression directement dans le Mushaf.';

  @override
  String get later => 'Plus tard';

  @override
  String get markPagesShort => 'Marquer des pages';

  @override
  String get markSectionShort => 'Marquer une section';

  @override
  String statBestDayOn(String date) {
    return 'Meilleur jour · $date';
  }

  @override
  String readUntilHereConfirmSingle(int page, String goal) {
    return 'Marquer la page $page comme lue dans « $goal » ?';
  }

  @override
  String surahAyahCount(int count) {
    return '$count versets';
  }

  @override
  String get totalLabel => 'Total';

  @override
  String get lastPageReadTag => 'dernière page lue';

  @override
  String lastPageReadLabel(int page) {
    return 'Dernière page lue : $page';
  }

  @override
  String get readUntilHereSubtitle =>
      'Valider toutes les pages jusqu\'à celle-ci';

  @override
  String get markSeveralPagesSubtitle => 'Jusqu\'à une page ou une plage';

  @override
  String get markSectionSubtitle => 'Valider par unité';

  @override
  String get viewProgressSubtitle => 'Statistiques et jours restants';

  @override
  String get followAGoalSubtitle => 'Reprendre un khatm en cours';

  @override
  String get newGoalSubtitle => 'Choisir une durée et un point de départ';

  @override
  String get freeReadingShort => 'Parcourez le Mushaf sans objectif.';

  @override
  String pageOfTotal(int total) {
    return 'page de $total';
  }

  @override
  String get juzEndChip => 'Fin du Juz';

  @override
  String get hizbEndChip => 'Fin du Hizb';

  @override
  String pagesInRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages dans la plage',
      one: '1 page dans la plage',
    );
    return '$_temp0';
  }

  @override
  String get rangeInverted =>
      'Plage inversée — aucune nouvelle page à marquer.';

  @override
  String get customDurationLabel => 'Durée personnalisée';

  @override
  String pagesPerDayApprox(String pages) {
    return '~$pages pages/jour';
  }

  @override
  String get chooseShort => 'Choisir';

  @override
  String get pickEndDateAction => 'Choisir une date de fin';

  @override
  String get verseOfTheDay => 'Verset du jour';

  @override
  String get listenAction => 'Écouter';

  @override
  String get anotherVerse => 'Autre verset';

  @override
  String get ramadanGreeting => 'Ramadan Moubarak';

  @override
  String get ramadanTagline => 'Le mois du Coran';

  @override
  String get ramadanTheme => 'Thème Ramadan';

  @override
  String get ramadanThemeSubtitle =>
      'Habiller l\'application aux couleurs du Ramadan';

  @override
  String ramadanDay(int day) {
    return 'Jour $day du Ramadan';
  }

  @override
  String ramadanNight(int night) {
    return 'Nuit $night du Ramadan';
  }

  @override
  String ramadanTonight(int night) {
    return 'Ce soir : nuit $night';
  }

  @override
  String get ramadanStartsTonight => 'Le Ramadan commence ce soir';

  @override
  String get ramadanLastTenNights => 'Les 10 dernières nuits';

  @override
  String get eidGreeting => 'Korité Moubarak';

  @override
  String get eidTagline => 'Bonne fête à vous et à vos proches';

  @override
  String get ramadanAdjustDate => 'Ajuster la date';

  @override
  String get ramadanStartTitle => 'Début de votre Ramadan';

  @override
  String get ramadanStartSubtitle =>
      'Quel jour votre communauté a-t-elle commencé le jeûne ?';

  @override
  String ramadanStartToday(String date) {
    return 'Aujourd\'hui, $date';
  }

  @override
  String get ramadanStartOutside => 'Hors du Ramadan';

  @override
  String get ramadanStartNote =>
      'Les jours et les nuits de l\'application suivent ce choix. Vous pourrez le changer à tout moment.';

  @override
  String get ramadanStartSetting => 'Début du Ramadan';

  @override
  String get ramadanStartKhatm => 'Commencer mon Khatm';

  @override
  String get ramadanKhatmName => 'Khatm du Ramadan';

  @override
  String get shareBgRamadan => 'Nuit du Ramadan';

  @override
  String get goToVerse => 'Aller au verset';

  @override
  String goToVerseField(int max) {
    return 'Numéro du verset (1 à $max)';
  }

  @override
  String goToVerseInvalid(int max) {
    return 'Saisissez un numéro entre 1 et $max';
  }

  @override
  String get goToPage => 'Aller à la page';

  @override
  String goToPageField(int max) {
    return 'Numéro de la page (1 à $max)';
  }

  @override
  String get goToVerseConfirm => 'Aller';

  @override
  String verseLabel(int number) {
    return 'Verset $number';
  }

  @override
  String get searchReferenceHint =>
      'Astuce : tapez une référence comme 2:255 ou Baqara 255 pour ouvrir directement un verset.';

  @override
  String goToVerseHint(int max) {
    return 'Aller à un verset (1 à $max)';
  }

  @override
  String get surahList => 'Liste des sourates';

  @override
  String resumedAtVerse(int number) {
    return 'Reprise au verset $number';
  }

  @override
  String get displayAndSettings => 'Affichage et réglages';

  @override
  String get followVerses => 'Suivre la lecture';

  @override
  String get stopFollowingVerses => 'Arrêter le suivi';

  @override
  String get shareVideoNeedsAudio =>
      'La vidéo a besoin de la récitation de cette sourate, qui n\'est pas encore téléchargée. Téléchargez-la maintenant pour créer la vidéo.';

  @override
  String get shareVideoCreate => 'Créer la vidéo';

  @override
  String get dailyReminderTitle => 'Ton rappel du jour';

  @override
  String get dailyReminderUnavailable => 'Rappel indisponible';

  @override
  String get dailyReminderInvocationsTab => 'Invocations';

  @override
  String get reminderTabReminders => 'Rappels';

  @override
  String get reminderInvocationsTitle => 'Invocations du Coran';

  @override
  String reminderAll(int count) {
    return 'Toutes · $count';
  }

  @override
  String get reminderEmpty => 'Rien à afficher pour l\'instant.';

  @override
  String get reminderListen => 'Écouter';

  @override
  String get reminderStop => 'Arrêter';

  @override
  String get reminderTafsir => 'Tafsir wolof';

  @override
  String get reminderKeep => 'Garder';

  @override
  String get reminderKept => 'Gardé';

  @override
  String get reminderShare => 'Partager';

  @override
  String get reminderQuran => 'Coran';

  @override
  String get reminderClose => 'Fermer';

  @override
  String reminderNextHint(String theme, String reference) {
    return 'Glisse vers le haut · $theme · $reference';
  }

  @override
  String get reminderLastHint => 'C\'était la dernière carte';

  @override
  String get reminderRecitationUnavailable =>
      'La récitation n\'est pas disponible pour l\'instant. Vérifie ta connexion.';

  @override
  String get reminderSeeFullVerse => 'Voir le verset complet';

  @override
  String reminderFullVerseTitle(String reference) {
    return 'Verset complet · $reference';
  }

  @override
  String reminderAlsoIn(String references) {
    return 'Aussi en $references';
  }

  @override
  String reminderCounter(int index, int total, String theme) {
    return '$index / $total · $theme';
  }

  @override
  String get reminderInvocationTitle => 'Invocation';

  @override
  String get reminderSwipeInvocation =>
      'Glisse pour l\'invocation suivante du thème';

  @override
  String get reminderMine => 'Mes rappels';

  @override
  String reminderKeptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versets gardés',
      one: '1 verset gardé',
      zero: 'Aucun verset gardé',
    );
    return '$_temp0';
  }

  @override
  String get reminderNoFavorites =>
      'Garde un rappel ou une invocation avec le cœur pour le retrouver ici.';

  @override
  String get reminderRemove => 'Retirer de Mes rappels';

  @override
  String get reminderTafsirTitle => 'Tafsir en wolof';

  @override
  String get reminderTafsirHint =>
      'Le tafsir récite d\'abord le verset en arabe, puis l\'explique en wolof.';

  @override
  String get reminderTafsirHintWolof =>
      'Le verset est expliqué en wolof, sans la récitation en arabe.';

  @override
  String get reminderOpenInQuran => 'Ouvrir dans le Coran';

  @override
  String get reminderShareTitle => 'Partager ce rappel';

  @override
  String get reminderShareInvocationTitle => 'Partager cette invocation';

  @override
  String get reminderShareHeader => 'Un rappel du Coran';

  @override
  String get reminderShareInvocationHeader => 'Une invocation du Coran';

  @override
  String get reminderShareImage => 'Partager l\'image';

  @override
  String get reminderShareLinksNote =>
      'Les liens Google Play et App Store sont ajoutés au message de partage.';

  @override
  String reminderShareMessage(
    String title,
    String reference,
    String android,
    String ios,
  ) {
    return '$title · $reference\nCoran Wolof, sur Android : $android\nsur iPhone : $ios';
  }

  @override
  String get reminderStoresLine => 'Google Play · App Store';

  @override
  String get reminderThemeSavoirEtReflexion => 'Savoir et réflexion';

  @override
  String get reminderThemeFoiEtTawhid => 'Foi et unicité';

  @override
  String get reminderThemeEsperanceEtReconfort => 'Espérance';

  @override
  String get reminderThemeGratitude => 'Gratitude';

  @override
  String get reminderThemeVieEtAuDela => 'Vie et au-delà';

  @override
  String get reminderThemePriereEtAdoration => 'Prière et adoration';

  @override
  String get reminderThemeJusticeEtHonnetete => 'Justice et honnêteté';

  @override
  String get reminderThemePatience => 'Patience';

  @override
  String get reminderThemeParoleEtComportement => 'Parole et comportement';

  @override
  String get reminderThemeConfianceEnAllah => 'Confiance en Allah';

  @override
  String get reminderThemeInvocation => 'Invocation';

  @override
  String get reminderThemeRepentir => 'Repentir';

  @override
  String get reminderThemeParentsEtFamille => 'Parents et famille';

  @override
  String get reminderThemeHumilite => 'Humilité';

  @override
  String get reminderThemeMisericordeEtPardon => 'Miséricorde et pardon';

  @override
  String get reminderThemeGenerosite => 'Générosité';

  @override
  String get reminderThemeProtection => 'Protection';

  @override
  String get reminderThemePardonEtMisericorde => 'Pardon et miséricorde';

  @override
  String get reminderThemeAideEtVictoire => 'Aide et victoire';

  @override
  String get reminderThemeGuidanceEtFermete => 'Guidance et fermeté';

  @override
  String get reminderThemeFamilleEtDescendance => 'Famille et descendance';

  @override
  String get reminderThemeMortEtAuDela => 'Mort et au-delà';

  @override
  String get reminderThemeBienIciBasEtAuDela => 'Bien ici-bas et au-delà';

  @override
  String get reminderThemePatienceEtEpreuve => 'Patience et épreuve';

  @override
  String get reminderThemeSavoirEtSagesse => 'Savoir et sagesse';

  @override
  String get reminderThemeParents => 'Parents';

  @override
  String get reminderThemeAcceptationDesOeuvres => 'Acceptation des œuvres';

  @override
  String get homeGoals => 'Objectifs';

  @override
  String get startReading => 'Commencer la lecture';

  @override
  String get startReadingAction => 'Commencer';

  @override
  String get resumeReading => 'Reprendre';

  @override
  String get prayerGoalTitle => 'Comprendre ma prière';

  @override
  String get prayerGoalStart =>
      'Le sens d\'Al-Fatiha et des dix dernières sourates';

  @override
  String prayerGoalProgress(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sourates acquises sur $total',
      one: '1 sourate acquise sur $total',
    );
    return '$_temp0';
  }

  @override
  String get dailyQuestionTitle => 'Question du jour';

  @override
  String get dailyQuestionWaiting => 'Une nouvelle question t\'attend';

  @override
  String get dailyQuestionDone => 'C\'est fait pour aujourd\'hui';

  @override
  String get backupTitle => 'Sauvegarde de ma progression';

  @override
  String get backupSubtitle => 'Un fichier à garder où vous voulez';

  @override
  String get backupNever => 'Aucun fichier';

  @override
  String backupLast(String date) {
    return 'Dernier fichier : $date';
  }

  @override
  String get backupExplanation =>
      'Un petit fichier avec votre quiz, vos objectifs, vos lectures, vos signets et vos réglages. Rangez-le où vous voulez : Drive, WhatsApp, e-mail… L\'audio téléchargé n\'y est pas.';

  @override
  String get backupSave => 'Sauvegarder ma progression';

  @override
  String get backupRestore => 'Restaurer un fichier';

  @override
  String get backupSaved => 'Progression sauvegardée';

  @override
  String get backupSaveFailed => 'Le fichier n\'a pas pu être créé.';

  @override
  String get backupUnreadable =>
      'Ce fichier n\'est pas une sauvegarde de l\'application, ou il est abîmé. Rien n\'a changé.';

  @override
  String get backupNewer =>
      'Ce fichier vient d\'une version plus récente. Mettez l\'application à jour, puis réessayez. Rien n\'a changé.';

  @override
  String get backupConfirmTitle => 'Restaurer ce fichier ?';

  @override
  String backupFileDate(String date) {
    return 'Ce fichier, créé le $date';
  }

  @override
  String backupPhoneDate(String date) {
    return 'Ce téléphone, utilisé le $date';
  }

  @override
  String get backupPhoneEmpty => 'Ce téléphone n\'a pas encore de progression.';

  @override
  String get backupReplaces =>
      'La progression de ce téléphone sera remplacée. Vous ne pourrez pas la retrouver.';

  @override
  String get backupOlder => 'Ce fichier est plus ancien que ce téléphone.';

  @override
  String get backupReplaceAction => 'Remplacer';

  @override
  String get backupRestoreAction => 'Restaurer';

  @override
  String backupGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objectifs',
      one: '1 objectif',
      zero: 'aucun objectif',
    );
    return '$_temp0';
  }

  @override
  String backupBookmarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count signets',
      one: '1 signet',
      zero: 'aucun signet',
    );
    return '$_temp0';
  }

  @override
  String backupAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réponses au quiz',
      one: '1 réponse au quiz',
      zero: 'aucune réponse au quiz',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoredTitle => 'Progression restaurée';

  @override
  String get backupRestoredBody =>
      'Tout ce que contenait le fichier est de retour.';

  @override
  String get backupFailedTitle => 'Restauration impossible';

  @override
  String get backupFailedBody => 'Votre progression n\'a pas changé.';

  @override
  String get correctedAudioTitle => 'Audio corrigé';

  @override
  String correctedAudioOne(String surah) {
    return 'L\'audio de la sourate $surah a été corrigé : certains versets n\'étaient pas à leur place.';
  }

  @override
  String correctedAudioSeveral(String surahs) {
    return 'L\'audio des sourates $surahs a été corrigé : certains versets n\'étaient pas à leur place.';
  }

  @override
  String correctedAudioMore(String surahs, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'de $count autres',
      one: 'd\'une autre',
    );
    return 'L\'audio des sourates $surahs et $_temp0 a été corrigé : certains versets n\'étaient pas à leur place.';
  }

  @override
  String correctedAudioLastTwo(String first, String last) {
    return '$first et $last';
  }

  @override
  String updateAudio(int megabytes) {
    return 'Mettre à jour ($megabytes Mo)';
  }

  @override
  String correctedAudioMark(int megabytes) {
    return 'Audio corrigé · Mettre à jour ($megabytes Mo)';
  }

  @override
  String surahAudioUpdated(String surah) {
    return 'Audio de la sourate $surah mis à jour';
  }

  @override
  String get quranAndWolof => 'Coran et wolof';

  @override
  String get quranOnly => 'Coran seul';

  @override
  String get arabicAndWolofDescription =>
      'La récitation de l\'imam, puis son explication en wolof';

  @override
  String get quranAndWolofDescription =>
      'Chaque verset, puis son explication en wolof par Imam Sarr';

  @override
  String get quranOnlyDescription => 'La récitation, sans explication';

  @override
  String get recitersSection => 'Récitateurs';

  @override
  String get reciterWithdrawn => 'N\'est plus proposé';

  @override
  String reciterNoLongerAvailable(String name) {
    return '$name n\'est plus proposé. Vous écoutez de nouveau Imam Sarr.';
  }

  @override
  String get wolofMissing =>
      'La récitation est sur votre téléphone, mais pas encore l\'explication en wolof de cette sourate.';

  @override
  String get downloadWolof => 'Télécharger le wolof';

  @override
  String downloadWolofSize(int megabytes) {
    return 'Télécharger le wolof · $megabytes Mo';
  }

  @override
  String get listenInArabicThisTime => 'Écouter en arabe cette fois';

  @override
  String get shareVideoSound => 'Son de la vidéo';

  @override
  String get shareVideoArabicKept =>
      'L\'arabe n\'a pas pu être retiré de tous ces versets : il restera dans la vidéo.';

  @override
  String get shareVideoArabicOnly => 'Vidéo en arabe seul';

  @override
  String shareVideoVoiceNotAllowed(String name) {
    return 'Le partage en vidéo n\'est pas permis avec la voix de $name. Vous pouvez partager l\'image, ou faire la vidéo avec l\'audio d\'Imam Sarr.';
  }

  @override
  String get shareVideoWithImamSarr => 'Vidéo avec Imam Sarr';

  @override
  String get preparingAudio => 'Préparation de l\'audio…';

  @override
  String get mobileDataListenTitle => 'Écouter sans Wi-Fi';

  @override
  String mobileDataListenMessage(int megabytes) {
    return '$megabytes Mo vont passer par vos données mobiles.';
  }

  @override
  String get mobileDataListenNote =>
      'Au-dessus de 20 Mo, l\'application vous redemandera. Ce choix se change dans les réglages du Coran.';

  @override
  String get listeningNeedsConnection =>
      'Il faut une connexion pour écouter la suite.';

  @override
  String get listeningNeedsMobileData =>
      'Cet audio n\'est pas encore sur votre téléphone, et le Wi-Fi n\'est pas disponible.';

  @override
  String listeningNextOnMobileData(int megabytes) {
    return 'La suite demande $megabytes Mo de données mobiles.';
  }

  @override
  String get mobileDataSetting => 'Écouter avec les données mobiles';

  @override
  String get mobileDataSettingSubtitle =>
      'Sans Wi-Fi, demander seulement au-dessus de 20 Mo';

  @override
  String get keptAudioSetting => 'Audio gardé par l\'application';

  @override
  String get keptAudioSettingSubtitle =>
      'Ce que vous écoutez reste sur le téléphone, jusqu\'à cette taille';

  @override
  String get keptAudioDescription =>
      'Au-delà, l\'audio écouté il y a le plus longtemps est effacé. Ce que vous avez téléchargé vous-même n\'est jamais effacé.';

  @override
  String keptAudioUsed(String used, String limit) {
    return '$used sur $limit';
  }

  @override
  String get keptAudioLimit => 'Place maximale';

  @override
  String keptAudioClear(String size) {
    return 'Vider ($size)';
  }

  @override
  String get keptAudioEmpty => 'Rien à vider';

  @override
  String get keptAudioInUse => 'L\'audio en cours d\'écoute est gardé.';

  @override
  String megabytesShort(int count) {
    return '$count Mo';
  }

  @override
  String gigabytesShort(int count) {
    return '$count Go';
  }

  @override
  String get voiceClosed =>
      'Cette voix n\'est plus proposée pour le moment. Ce qui est sur votre téléphone reste là.';

  @override
  String get voiceClosedQuestion =>
      'Écouter avec Imam Sarr cette fois ? Votre réglage ne change pas.';

  @override
  String get listenWithImamSarr => 'Écouter avec Imam Sarr';

  @override
  String get recitationSourceTitle => 'Source des récitations';

  @override
  String get keptRecitationsTitle => 'Garder les sourates que vous écoutez ?';

  @override
  String get keptRecitationsBody =>
      'Elles resteront sur votre téléphone, pour les réécouter sans connexion.';

  @override
  String get keptRecitationsNote =>
      'Sinon, une récitation que vous n\'avez pas téléchargée vous-même est effacée au bout de sept jours. Ce choix se change dans les réglages du Coran.';

  @override
  String get keptRecitationsYes => 'Garder';

  @override
  String get keptRecitationsNo => 'Non, merci';

  @override
  String get keptRecitationsSetting => 'Garder les récitations écoutées';

  @override
  String keptRecitationsSettingSubtitle(int megabytes) {
    return 'Sinon, elles sont effacées au bout de sept jours. Jamais plus de $megabytes Mo.';
  }

  @override
  String get playbackModeOffShort => 'Sans répétition';

  @override
  String get playbackModeRepeatOneShort => 'Répéter';

  @override
  String get playbackModeRepeatAllShort => 'Tout répéter';

  @override
  String get playbackModeShuffleShort => 'Aléatoire';

  @override
  String verseOfCount(int verse, int count) {
    return 'Verset $verse sur $count';
  }

  @override
  String get surahIntroduction => 'Introduction';

  @override
  String get shareChooseVerses => 'Choisir les versets';

  @override
  String get shareWholeSurah => 'Toute la sourate';

  @override
  String get shareTapToAdd => 'Touchez un autre verset pour l’ajouter.';

  @override
  String get shareTapToRemove => 'Touchez une extrémité pour l’enlever.';

  @override
  String shareImageOfVerse(int verse) {
    return 'Image · verset $verse';
  }

  @override
  String get shareLengthUnknown =>
      'La durée s’affiche quand l’audio est sur le téléphone.';
}
