// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Wolof Quran';

  @override
  String get welcome => 'Welcome to Wolof Quran';

  @override
  String get quran => 'Quran';

  @override
  String get mushaf => 'Mushaf';

  @override
  String get surah => 'Surah';

  @override
  String get ayah => 'Ayah';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get stop => 'Stop';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get tajweedColoring => 'Tajweed coloring';

  @override
  String get tajweedColoringDescription =>
      'Show colored tajweed rules in the Mushaf';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get arabic => 'Arabic';

  @override
  String get french => 'French';

  @override
  String get english => 'English';

  @override
  String get wolof => 'Wolof';

  @override
  String get search => 'Search';

  @override
  String get features => 'Features';

  @override
  String get searchInQuran => 'Search in Quran';

  @override
  String get favorites => 'Favorites';

  @override
  String bookmarksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bookmarks',
      one: '1 bookmark',
    );
    return '$_temp0';
  }

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get recitation => 'Listen';

  @override
  String get translation => 'Translation';

  @override
  String get current => 'Current';

  @override
  String get system => 'System';

  @override
  String get version => 'Version';

  @override
  String get support => 'Support';

  @override
  String get rateApp => 'Rate App';

  @override
  String get getHelp => 'Get help';

  @override
  String get giveRating => 'Give your rating';

  @override
  String get close => 'Close';

  @override
  String get developedWithLove => 'Developed with ❤️ for the Muslim community';

  @override
  String get surahs => 'Surahs';

  @override
  String get searchSurah => 'Search surah...';

  @override
  String get verses => 'verses';

  @override
  String get revelation => 'Revelation';

  @override
  String get meccan => 'Meccan';

  @override
  String get medinan => 'Medinan';

  @override
  String get noSurahFound => 'No surah found';

  @override
  String get tryDifferentSearch => 'Try a different search term';

  @override
  String get quranSettings => 'Quran Settings';

  @override
  String get translationSettings => 'Translation';

  @override
  String get selectTranslation => 'Select Translation';

  @override
  String get currentTranslation => 'Current Translation';

  @override
  String get changeTranslation => 'Change Translation';

  @override
  String get translationDescription =>
      'Choose your preferred translation for Quran verses and chapters';

  @override
  String translationUpdated(String language) {
    return 'Translation updated to $language';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get searchQuran => 'Search Quran';

  @override
  String get enterWordsToSearch => 'Enter words to search...';

  @override
  String get searchTheQuran => 'Search the Quran';

  @override
  String get enterWordsToFindVerses =>
      'Enter words to find verses in the Quran';

  @override
  String get searchError => 'Search Error';

  @override
  String get noResultsFound => 'No Results Found';

  @override
  String get tryDifferentSearchTerms => 'Try different search terms';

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
      other: '$verses verses',
      one: '1 verse',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String get audioNotAvailable =>
      'Audio not available. Please download the surah first.';

  @override
  String get checkInternetConnection =>
      'Check your internet connection and try again';

  @override
  String get connectionTimeout => 'Connection timeout. Please try again';

  @override
  String get audioFileNotFound => 'Audio file not found on server';

  @override
  String get accessDeniedToAudio => 'Access denied to audio file';

  @override
  String get notEnoughStorage => 'Not enough storage space available';

  @override
  String get downloadFailed => 'Download failed. Please try again';

  @override
  String surahsDownloaded(int count) {
    return '$count/114 Surahs Downloaded';
  }

  @override
  String downloadedSurahsCount(int count) {
    return '$count / 114 downloaded';
  }

  @override
  String get fullScreen => 'Full screen';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get notDownloaded => 'Not downloaded';

  @override
  String get downloading => 'Downloading...';

  @override
  String downloadedSuccessfully(String surahName) {
    return '$surahName downloaded successfully';
  }

  @override
  String downloadFailedWithError(String error) {
    return 'Download failed: $error';
  }

  @override
  String get tryAgain => 'Try Again';

  @override
  String get dioStatus404 =>
      'Audio for this chapter is not yet available. Please try again later.';

  @override
  String errorCheckingDownloadStatus(String error) {
    return 'Error checking download status: $error';
  }

  @override
  String get checkFailed => 'Check failed';

  @override
  String get downloadToPlay => 'Download to play';

  @override
  String get downloadLabel => 'Download';

  @override
  String get continueDownload => 'Continue';

  @override
  String get mobileDataDownloadTitle => 'Download without Wi-Fi';

  @override
  String get mobileDataDownloadMessage =>
      'Wi-Fi is not available. Downloading with mobile data may consume your data plan. Do you want to continue?';

  @override
  String get audioNotYetAvailable =>
      'Audio for this surah is not yet available.';

  @override
  String get audioNotYetAvailableShort => 'Not yet available';

  @override
  String get audioNowAvailable => 'Now available';

  @override
  String get newAudioUpdatesTitle => 'New Audio Updates';

  @override
  String get noNewAudioUpdates => 'No new audio updates right now.';

  @override
  String newAudioBadge(int count) {
    return 'New ($count)';
  }

  @override
  String newAudioUpdatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new surahs now available',
      one: '1 new surah now available',
    );
    return '$_temp0';
  }

  @override
  String get pauseSurah => 'Pause Surah';

  @override
  String get resumeSurah => 'Resume Surah';

  @override
  String get playSurah => 'Play Surah';

  @override
  String get arabicAndTranslation => 'Arabic & Translation';

  @override
  String get arabicOnly => 'Arabic Only';

  @override
  String get translationOnly => 'Translation Only';

  @override
  String get fontSettings => 'Font Settings';

  @override
  String get ayahFontSize => 'Ayah Font Size';

  @override
  String get fontSizeDescription => 'Adjust the size of Arabic text in verses';

  @override
  String get small => 'Small';

  @override
  String get large => 'Large';

  @override
  String get shareAyah => 'Share Ayah';

  @override
  String get customizeAndShare => 'Customize & Share';

  @override
  String get backgroundStyle => 'Background Style';

  @override
  String get displayStyle => 'Display Style';

  @override
  String get shareImage => 'Share Image';

  @override
  String get shareVideo => 'Share Video';

  @override
  String get shareCaptureFailed => 'Could not capture the image.';

  @override
  String get shareVideoGenerationFailed => 'Failed to generate video.';

  @override
  String get shareVideoUnavailableInScreenshotMode =>
      'Video sharing is unavailable in screenshot mode.';

  @override
  String get shareActionCancelled => 'Action cancelled.';

  @override
  String get shareSelectReciterForVideo =>
      'Please select a reciter to generate the video.';

  @override
  String get shareAudioUnavailableForSurah =>
      'Audio unavailable for this surah.';

  @override
  String get shareAudioNotDownloaded =>
      'Audio not downloaded for this reciter. Download the audios then try again.';

  @override
  String get shareAudioFileMissingAyah => 'Audio file not found for this ayah.';

  @override
  String get shareAudioFileMissingDevice => 'Audio file missing on the device.';

  @override
  String get shareDismissed => 'Share cancelled.';

  @override
  String get shareUnavailable => 'Sharing unavailable on this device.';

  @override
  String shareUnexpectedError(String error) {
    return 'Error: $error';
  }

  @override
  String shareDefaultText(String surahName, int verseNumber) {
    return 'Daily Inspiration - $surahName - Verse $verseNumber';
  }

  @override
  String shareDefaultTextRange(
    String surahName,
    int firstVerse,
    int lastVerse,
  ) {
    return 'Daily Inspiration - $surahName - Verses $firstVerse–$lastVerse';
  }

  @override
  String shareVideoTooLong(int minutes) {
    return 'Video too long (maximum $minutes min). Pick fewer verses.';
  }

  @override
  String shareAudioMissingVerses(String verses) {
    return 'No downloaded audio for verses: $verses.';
  }

  @override
  String shareVideoProgress(int current, int total) {
    return 'Verse $current of $total';
  }

  @override
  String get shareToolText => 'Text';

  @override
  String get shareToolBackground => 'Background';

  @override
  String shareToolVersesRange(int first, int last) {
    return 'Verses $first–$last';
  }

  @override
  String get shareImageShort => 'Image';

  @override
  String get shareVideoShort => 'Video';

  @override
  String shareVerseLabel(int verse) {
    return 'Verse $verse';
  }

  @override
  String shareBackgroundNamed(String name) {
    return 'Background · $name';
  }

  @override
  String get shareModeBoth => 'Arabic + translation';

  @override
  String get shareModeArabic => 'Arabic';

  @override
  String get shareModeTranslation => 'Translation';

  @override
  String get shareBgMushaf => 'My Mushaf';

  @override
  String get shareBgIvory => 'Ivory';

  @override
  String get shareBgCream => 'Cream';

  @override
  String get shareBgSand => 'Sand';

  @override
  String get shareBgGold => 'Gold';

  @override
  String get shareBgSage => 'Sage';

  @override
  String get shareBgDeepGreen => 'Deep green';

  @override
  String get shareBgNight => 'Night';

  @override
  String get shareBgBlack => 'Black';

  @override
  String get bookmarkAdded => 'Bookmark added';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get noBookmarksDescription =>
      'Bookmark your favorite verses to access them easily';

  @override
  String get clearAllBookmarks => 'Clear All';

  @override
  String get confirmClearBookmarks => 'Clear all bookmarks?';

  @override
  String get clearBookmarksMessage => 'This action cannot be undone.';

  @override
  String get clear => 'Clear';

  @override
  String get explorer => 'Explorer';

  @override
  String get errorLoadingBookmarks => 'Error loading bookmarks';

  @override
  String get noBookmarks => 'No Bookmarks';

  @override
  String get allBookmarksCleared => 'All bookmarks cleared';

  @override
  String get salamAlaikum => 'As-salamu alaykum';

  @override
  String get homeTagline => 'Discover the wisdom of verses in Wolof';

  @override
  String get dailyInspirationTitle => 'Daily Inspiration';

  @override
  String get loadingDailyInspiration => 'Loading daily inspiration...';

  @override
  String get holyQuran => 'The Holy Quran';

  @override
  String get tapForDailyVerse => 'Tap to get your daily verse from the Quran';

  @override
  String get tapAnywhereToStart => 'Tap anywhere to start';

  @override
  String get tapToReadArabicMore => 'Tap to read Arabic & more';

  @override
  String get openSurah => 'Open Surah';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get bookmarked => 'Bookmarked';

  @override
  String get readSurahs => 'Read Surahs';

  @override
  String get readByPage => 'Read page by page';

  @override
  String get listenAudio => 'Listen Audio';

  @override
  String get findVerses => 'Find Verses';

  @override
  String get savedAyahs => 'Saved Ayahs';

  @override
  String get settingsDescription => 'Customize your reading experience';

  @override
  String get changeAppLanguage => 'Change the app language';

  @override
  String get chooseAppTheme => 'Choose the app theme';

  @override
  String get managePreferences => 'Manage preferences';

  @override
  String get about => 'About';

  @override
  String get aboutSubtitle => 'App version and legal information';

  @override
  String get aboutDescription =>
      'An app to read the Quran and listen to translation in Wolof.';

  @override
  String get aboutContentSourcesTitle => 'Content Sources';

  @override
  String get quranTextSourceTitle => 'Quran text source';

  @override
  String get audioManifestSourceTitle => 'Audio availability manifest';

  @override
  String get tafsirAudioSourceTitle => 'Tafsir audio source';

  @override
  String get tafsirAudioSourceDetails =>
      'Imam Assane Sarr (Senegal, Dakar, Mosque Saad Ibn Abi Waqqas, Unite 21)';

  @override
  String get aboutContactTitle => 'Contact';

  @override
  String get contactEmailLabel => 'Email';

  @override
  String get copyLabel => 'Copy';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicySubtitle => 'Your privacy matters';

  @override
  String get privacyPolicyValue => 'View';

  @override
  String get privacyPolicyPageTitle => 'Privacy Policy';

  @override
  String privacyPolicyLastUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String get privacyPolicyIntro =>
      'Wolof Quran asks for no account, name or email address. Usage statistics are only sent if you agree, and you can change your mind at any time.';

  @override
  String get privacyPolicyLocalDataTitle => 'Data stored on your device';

  @override
  String get privacyPolicyLocalDataBody =>
      '- Downloaded audio files\n- Bookmarks, goals and reading progress\n- Your quiz answers and progress\n- Your preferences: language, theme, font size, selected reciter\n\nIf the backup of your phone is on (Google or iCloud), it also holds them, except the audio files. You can also create a backup file and keep it wherever you want.';

  @override
  String get privacyPolicyInternetTitle => 'Internet access';

  @override
  String get privacyPolicyInternetBody =>
      'The app uses an internet connection to:\n\n- download Quran recitations and the quiz content, from GitHub, Quran Foundation and QuranicAudio;\n- check its settings and, once a day, ask our small server, hosted by Cloudflare, whether recitations were removed or changed;\n- send statistics, if you agreed to them.\n\nAs with any website, these services receive the internet address of your phone. The app sends them no name and no account, and our server keeps nothing about people.';

  @override
  String get privacyPolicyPermissionsTitle => 'Permissions';

  @override
  String get privacyPolicyPermissionsBody =>
      '- Internet: to download the audio and the quiz\n- Audio playback: to play recitations, including in the background\n- Notifications: for the reminders you turn on, scheduled on your phone';

  @override
  String get privacyPolicyThirdPartyTitle => 'External links';

  @override
  String get privacyPolicyThirdPartyBody =>
      'The app may open links to other services. They have their own privacy policies, and we do not control their practices.';

  @override
  String get privacyPolicyChildrenTitle => 'Suitable for all ages';

  @override
  String get privacyPolicyChildrenBody =>
      'The app is suitable for all ages and has no advertising. For a child, a parent should answer the question about statistics; without agreement, nothing is sent.';

  @override
  String get analyticsConsentTitle => 'Help us improve the app';

  @override
  String get analyticsConsentBody =>
      'Do you agree to send usage statistics and crash reports? The app works the same way if you decline.';

  @override
  String get analyticsConsentCollected =>
      'What is sent: pages opened, surahs read or listened to, games played, downloads and errors, with an identifier specific to the app, without your name.';

  @override
  String get analyticsConsentNever =>
      'Never sent: your searches, the names of your goals and your bookmarks. No advertising.';

  @override
  String get analyticsConsentChange =>
      'You can change your mind at any time in the settings.';

  @override
  String get analyticsConsentAccept => 'I agree';

  @override
  String get analyticsConsentRefuse => 'I decline';

  @override
  String get analyticsSetting => 'Usage statistics';

  @override
  String get analyticsSettingSubtitle => 'Help improve the app';

  @override
  String get privacyPolicyAnalyticsTitle => 'Statistics and crash reports';

  @override
  String get privacyPolicyAnalyticsBody =>
      'Only if you agree, the app sends to Google Firebase (Analytics and Crashlytics):\n\n- pages opened, surahs read or listened to, games played, downloads and shares;\n- the chosen language, theme, translation and reciter, and usage figures such as the number of pages read or the score of a game;\n- the phone model, the system and app versions, and the approximate location (country and city), derived from the internet address;\n- errors and crashes.\n\nThis data carries an identifier specific to the app, without your name or email address. It shows the use of a Quran app, which may suggest your religion: that is why nothing is sent without your agreement.\n\nIt is only used to improve the app, never for advertising. We do not sell it or give it to anyone: Google processes it for us, sometimes outside your country. It is encrypted in transit (HTTPS).\n\nThe text of your searches, the names of your goals and your bookmarks are never sent.';

  @override
  String get privacyPolicyRetentionTitle => 'Data retention and deletion';

  @override
  String privacyPolicyRetentionBody(String email) {
    return 'Google deletes detailed statistics at most 14 months after you last used the app, and starts deleting crash reports after 90 days. Only totals remain after that.\n\nYou can withdraw your agreement at any time in Settings, then Usage statistics: sending stops and the identifier is erased from the phone.\n\nTo ask for the deletion of data already sent, write to $email. Deleting the app erases what it stored on your device.';
  }

  @override
  String get privacyPolicyMessagesTitle => 'When you write to us';

  @override
  String get privacyPolicyMessagesBody =>
      'If you send us a message, for example with “Signaler une erreur” (report a mistake), we receive your email address and what you wrote. We only use them to answer you and to correct the app.';

  @override
  String get privacyPolicyContactTitle => 'Contact';

  @override
  String privacyPolicyContactBody(String email) {
    return 'For any question regarding this policy: $email';
  }

  @override
  String privacyPolicyPublisher(String name) {
    return 'Publisher: $name';
  }

  @override
  String get privacyPolicyAgeRating =>
      'This app is rated for all audiences (all ages).';

  @override
  String get privacyPolicyOnlineVersion => 'Full policy online';

  @override
  String get quranSettingsDescription =>
      'Customize your Quran reading experience';

  @override
  String get audioAndReciters => 'Audio & Reciters';

  @override
  String get manageRecitersAndDownloadAudio =>
      'Choose a reciter and download audio';

  @override
  String get viewAvailableReciters => 'View available reciters';

  @override
  String get unknown => 'Unknown';

  @override
  String get availableReciters => 'Available Reciters';

  @override
  String get errorLoadingReciters => 'Error loading reciters';

  @override
  String get retry => 'Retry';

  @override
  String get noRecitersAvailable => 'No reciters available';

  @override
  String get checkBackLaterReciters =>
      'Check back later for available reciters';

  @override
  String get selectReciter => 'Choose a reciter';

  @override
  String get browseAndSelectReciterHint =>
      'Tap card to browse • Tap select button to choose default';

  @override
  String get defaultReciter => 'Default reciter';

  @override
  String get available => 'Available';

  @override
  String selectedAsDefaultReciter(String name) {
    return '$name is now the default reciter';
  }

  @override
  String get audioDownloads => 'Audio Downloads';

  @override
  String get noReciterSelected => 'No reciter selected';

  @override
  String get change => 'Change';

  @override
  String surahAudioDeleted(String surahName) {
    return '$surahName audio removed';
  }

  @override
  String get downloadInProgress =>
      'Another download is already in progress. Please wait for it to finish.';

  @override
  String get surahDownloadAlreadyInProgress =>
      'This surah is already being downloaded.';

  @override
  String get queued => 'Queued';

  @override
  String get alreadyQueued => 'This surah is already in the download queue.';

  @override
  String get retryDownload => 'Retry download';

  @override
  String get deleteAudioLabel => 'Delete audio';

  @override
  String get confirmDeleteSurahAudioTitle => 'Delete audio?';

  @override
  String confirmDeleteSurahAudioMessage(String surahName) {
    return 'Are you sure you want to delete the audio for $surahName? This action cannot be undone.';
  }

  @override
  String get delete => 'Delete';

  @override
  String get downloadFailedShort => 'Download failed';

  @override
  String queuePositionLabel(int position) {
    return 'Queued (#$position)';
  }

  @override
  String get playbackModeOff => 'Playback mode: Off';

  @override
  String get playbackModeRepeatOne => 'Playback mode: Repeat one';

  @override
  String get playbackModeRepeatAll => 'Playback mode: Repeat all';

  @override
  String get playbackModeShuffle => 'Playback mode: Shuffle';

  @override
  String get selectSurah => 'Select a surah';

  @override
  String pageNumberLabel(int page) {
    return 'Page $page';
  }

  @override
  String get shareGeneratingVideo => 'Generating video...';

  @override
  String get sharePreparingContent => 'Preparing share content...';

  @override
  String get previousVerse => 'Previous verse';

  @override
  String get nextVerse => 'Next verse';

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
  String get nowPlaying => 'Now Playing';

  @override
  String get collapsePlayer => 'Collapse';

  @override
  String get previousSurah => 'Previous';

  @override
  String get nextSurah => 'Next';

  @override
  String get rewind10s => 'Rewind 10s';

  @override
  String get forward10s => 'Forward 10s';

  @override
  String hizbThreeQuarter(int n) {
    return '3/4 Hizb $n';
  }

  @override
  String get supportProject => 'Support the project';

  @override
  String get supportSubtitle => 'Help keep the app free and growing';

  @override
  String get supportPageTitle => 'Support Wolof Quran';

  @override
  String get supportUnavailableOnIosTitle => 'Support is unavailable on iOS';

  @override
  String get supportUnavailableOnIosBody =>
      'To comply with App Store policies, this support section is currently disabled on iOS.';

  @override
  String get supportIosWebBody =>
      'All the information to support the project is on our web page, which opens in Safari.';

  @override
  String get supportOpenWebPage => 'Open the support page';

  @override
  String get supportAppleBody =>
      'Your contribution through Apple helps keep the app free.';

  @override
  String supportContribute(String price) {
    return 'Contribute $price';
  }

  @override
  String get supportProcessing => 'Processing…';

  @override
  String get supportSecurePayment => 'Payment securely processed by Apple.';

  @override
  String get supportThankYouTitle => 'Thank you for your support!';

  @override
  String get supportThankYouBody =>
      'Your contribution helps keep Wolof Quran free for everyone. Sharing the app with your loved ones is another great way to support it.';

  @override
  String get supportShareApp => 'Share the app';

  @override
  String get shareAppSubtitle => 'Help someone close to you discover it';

  @override
  String get shareAppValue => 'Send the link';

  @override
  String get supportShareText =>
      'I use Wolof Quran to read and listen to the Quran with Wolof translation. Give it a try!';

  @override
  String get supportContributeAgain => 'Contribute again';

  @override
  String get supportIapUnavailable =>
      'In-app purchases are not available on this device.';

  @override
  String get supportProductUnavailable =>
      'The contribution is temporarily unavailable. Please try again later.';

  @override
  String get supportPaymentFailed => 'The payment could not be completed.';

  @override
  String get payWithWave => 'Wave';

  @override
  String get piSpiPayment => 'PI SPI';

  @override
  String get copyId => 'Copy ID';

  @override
  String get supportValue => 'Jazaakumullaahu khairan';

  @override
  String get wolofOnly => 'Wolof only';

  @override
  String get arabicAndWolof => 'Arabic and Wolof';

  @override
  String get wolofOnlyDescription =>
      'Listen to the translation without the recitation in Arabic';

  @override
  String get changeAudioContent => 'Change what you hear';

  @override
  String get playThisVerse => 'This verse';

  @override
  String playVersesCountWolof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play $count verses in Wolof',
      one: 'Play 1 verse in Wolof',
    );
    return '$_temp0';
  }

  @override
  String get playVerseRange => 'Play multiple verses';

  @override
  String get playUntilSurahEnd => 'Until the end';

  @override
  String get customVerseRange => 'Custom';

  @override
  String get rangeStartLabel => 'From';

  @override
  String get rangeEndLabel => 'To';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String playVersesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Play $count verses',
      one: 'Play 1 verse',
    );
    return '$_temp0';
  }

  @override
  String verseRangeSubtitle(String reference) {
    return 'Continuous playback from $reference';
  }

  @override
  String addVersesChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count verses',
      one: '+1 verse',
    );
    return '$_temp0';
  }

  @override
  String get surahEndChip => 'End of surah';

  @override
  String get chooseFirstVerse => 'Choose the first verse';

  @override
  String get chooseLastVerse => 'Choose the last verse';

  @override
  String get searchSurahOrNumber => 'Search a surah or a number';

  @override
  String verseCountShort(int count) {
    return '$count v.';
  }

  @override
  String get quizLanguageNotice => 'The quiz is only in French for now.';

  @override
  String get quizProblem => 'Something went wrong. Try again in a moment.';

  @override
  String get quizTile => 'Quiz';

  @override
  String get readingGoals => 'My goals';

  @override
  String get readingGoalsSubtitle => 'Plan your Khatm';

  @override
  String get newReadingGoal => 'New goal';

  @override
  String get editReadingGoal => 'Edit goal';

  @override
  String get readingGoalsOngoing => 'Ongoing';

  @override
  String get readingGoalsPlanned => 'Planned';

  @override
  String get readingGoalsFinished => 'Finished';

  @override
  String get noReadingGoalsTitle => 'No reading goal yet';

  @override
  String get noReadingGoalsDescription =>
      'Plan a Khatm at your own pace: pick a duration and the app tells you how many pages to read each day.';

  @override
  String get noReadingGoalsInSection => 'Nothing here for now';

  @override
  String get createReadingGoal => 'Create a goal';

  @override
  String get continueReading => 'Continue reading';

  @override
  String readingProgressLabel(int validated, int total) {
    return '$validated/$total pages';
  }

  @override
  String readingValidatedOf(int validated, int total) {
    return '$validated pages read out of $total';
  }

  @override
  String percentValue(int percent) {
    return '$percent%';
  }

  @override
  String readingTodayProgress(int read, int target) {
    return 'Today: $read/$target pages';
  }

  @override
  String get readingTodayDone => 'Today\'s goal reached ✓';

  @override
  String readingRemainingToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages left today',
      one: '1 page left today',
    );
    return '$_temp0';
  }

  @override
  String readingDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String readingEndsOn(String date) {
    return 'Ends on $date';
  }

  @override
  String readingStartsOn(String date) {
    return 'Starts on $date';
  }

  @override
  String readingPaceAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages ahead',
      one: '1 page ahead',
    );
    return '$_temp0';
  }

  @override
  String readingPaceBehind(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages behind',
      one: '1 page behind',
    );
    return '$_temp0';
  }

  @override
  String get readingPaceOnTrack => 'On track';

  @override
  String get readingStatusActive => 'Active';

  @override
  String get readingStatusPaused => 'Paused';

  @override
  String get readingStatusPlanned => 'Planned';

  @override
  String get readingStatusCompleted => 'Completed';

  @override
  String get readingStatusExpired => 'Expired';

  @override
  String get readingStatusAbandoned => 'Abandoned';

  @override
  String get readingGoalFollowed => 'Followed in the Mushaf';

  @override
  String get followGoal => 'Follow this goal';

  @override
  String get renameGoal => 'Rename';

  @override
  String get changeEndDate => 'Change end date';

  @override
  String get pauseGoal => 'Pause';

  @override
  String get resumeGoal => 'Resume';

  @override
  String get abandonGoal => 'Abandon';

  @override
  String get deleteGoal => 'Delete';

  @override
  String get duplicateGoal => 'Duplicate goal';

  @override
  String get reactivateGoal => 'Reactivate';

  @override
  String get extendGoal => 'Extend';

  @override
  String get deleteGoalConfirmTitle => 'Delete this goal?';

  @override
  String get deleteGoalConfirmBody =>
      'Its progress and history will be lost. This cannot be undone.';

  @override
  String get abandonGoalConfirmTitle => 'Abandon this goal?';

  @override
  String get abandonGoalConfirmBody =>
      'Its progress is kept and you can reactivate it later.';

  @override
  String get confirm => 'Confirm';

  @override
  String get markPagesRead => 'Mark pages as read';

  @override
  String get untilPageMode => 'Up to a page';

  @override
  String get pageRangeMode => 'Page range';

  @override
  String get untilPageHint => 'Marks every unread page up to this point.';

  @override
  String get fromPageLabel => 'From page';

  @override
  String get toPageLabel => 'To page';

  @override
  String get pageFieldLabel => 'Page';

  @override
  String pagesToMarkSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages will be marked as read',
      one: '1 page will be marked as read',
      zero: 'No new page to mark',
    );
    return '$_temp0';
  }

  @override
  String pagesAlreadyRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count already read',
      one: '1 already read',
    );
    return '$_temp0';
  }

  @override
  String get markAsRead => 'Mark as read';

  @override
  String pagesMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages marked as read',
      one: '1 page marked as read',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'Undo';

  @override
  String invalidPage(int total) {
    return 'Enter a page between 1 and $total';
  }

  @override
  String get goalName => 'Goal name';

  @override
  String get goalNameHint => 'e.g. Khatm Ramadan';

  @override
  String defaultGoalName(int number) {
    return 'Khatm $number';
  }

  @override
  String get goalDuration => 'Duration';

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String daysUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String get customDuration => 'Custom';

  @override
  String get pickEndDate => 'End date';

  @override
  String get goalStartPoint => 'Starting point';

  @override
  String get startFromBeginning => 'Beginning of the Quran';

  @override
  String get startFromCurrentPage => 'Current page';

  @override
  String get startFromChosenPage => 'Chosen page';

  @override
  String get goalStartDate => 'Start date';

  @override
  String get today => 'Today';

  @override
  String get chooseDate => 'Choose a date';

  @override
  String get goalSummary => 'Summary';

  @override
  String get pagesToRead => 'Pages to read';

  @override
  String averagePerDay(String pages) {
    return 'About $pages pages per day';
  }

  @override
  String get goalCreate => 'Create the goal';

  @override
  String get goalSave => 'Save';

  @override
  String get nextStep => 'Next';

  @override
  String get homeReadingTitle => 'Reading in progress';

  @override
  String get seeAllGoals => 'All goals';

  @override
  String get chooseSurah => 'Choose a surah';

  @override
  String resumeAtPage(int page) {
    return 'Resume at page $page';
  }

  @override
  String goalDates(String start, String end) {
    return '$start → $end';
  }

  @override
  String completedOn(String date) {
    return 'Completed on $date';
  }

  @override
  String get freeReading => 'Free reading';

  @override
  String get freeReadingDescription =>
      'Browse the Mushaf without a goal. The pages you read count in “My reading”.';

  @override
  String get readingActions => 'Reading';

  @override
  String get markThisPageRead => 'Mark this page as read';

  @override
  String get unmarkThisPage => 'Remove validation';

  @override
  String get readUntilHere => 'I read until here';

  @override
  String readUntilHereConfirm(int from, int to, String goal) {
    return 'Mark pages $from to $to as read in “$goal”?';
  }

  @override
  String get readUntilHereNothing => 'Every page up to here is already read.';

  @override
  String get markSeveralPages => 'Mark several pages';

  @override
  String get viewProgress => 'View my progress';

  @override
  String get switchGoal => 'Switch goal';

  @override
  String get switchGoalSubtitle =>
      'Its last reading position will be restored.';

  @override
  String get switchToFreeReading => 'Switch to free reading';

  @override
  String get followAGoal => 'Follow a goal';

  @override
  String pageNotCounted(int page) {
    return 'Page $page not counted — read too briefly';
  }

  @override
  String pageMarkedRead(int page) {
    return 'Page $page marked as read';
  }

  @override
  String goalCompletedToast(String name) {
    return 'Alhamdulillah! “$name” is complete.';
  }

  @override
  String get readingTrackingSettings => 'Reading tracking';

  @override
  String get readingTrackingSubtitle =>
      'Automatic page validation in the Mushaf';

  @override
  String get autoTracking => 'Automatic reading tracking';

  @override
  String get autoTrackingDescription =>
      'A page counts as read, in the followed goal or in free reading, after staying on it for the minimum time. You can always mark pages by hand.';

  @override
  String get autoTrackingThreshold => 'Minimum time per page';

  @override
  String secondsShort(int count) {
    return '$count s';
  }

  @override
  String get enabled => 'Enabled';

  @override
  String get disabled => 'Disabled';

  @override
  String todayShort(int read, int target) {
    return 'Today $read/$target';
  }

  @override
  String get todayDoneShort => 'Today\'s goal reached ✓';

  @override
  String get markReadShort => 'Mark as read';

  @override
  String continuousProgressLabel(int page) {
    return 'Continuous progress up to page $page';
  }

  @override
  String get readingNotStarted => 'No page read yet';

  @override
  String todayTarget(int count) {
    return 'Target: $count pages';
  }

  @override
  String todayRead(int count) {
    return 'Read: $count pages';
  }

  @override
  String recommendedPace(String pages) {
    return 'About $pages pages per day until the end';
  }

  @override
  String get pagesSectionTitle => 'Pages';

  @override
  String get legendRead => 'Read';

  @override
  String get legendUnread => 'Unread';

  @override
  String get legendSkipped => 'Skipped';

  @override
  String get missingPages => 'Missing pages';

  @override
  String get noMissingPages => 'No skipped page.';

  @override
  String pageRangeLabel(int from, int to) {
    return 'Pages $from–$to';
  }

  @override
  String get historyTitle => 'Reading history';

  @override
  String get noPagesThatDay => 'No page';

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
  String get noValidations => 'No validation yet.';

  @override
  String get validationSourceAuto => 'automatic';

  @override
  String get validationSourceManual => 'manual';

  @override
  String get actionPage => 'Page';

  @override
  String get actionRange => 'Page range';

  @override
  String get actionReadUntil => 'Read until here';

  @override
  String get actionJuz => 'Juz';

  @override
  String get actionHizb => 'Hizb';

  @override
  String get actionSurah => 'Surah';

  @override
  String get actionUnmark => 'Validation removed';

  @override
  String get markSection => 'Mark Juz / Hizb / Surah';

  @override
  String get sectionJuz => 'Juz';

  @override
  String get sectionHizb => 'Hizb';

  @override
  String get sectionSurah => 'Surah';

  @override
  String sharedPagePrevious(int page) {
    return 'Page $page also holds the end of the previous section. Untick it if you did not read it entirely.';
  }

  @override
  String sharedPageNext(int page) {
    return 'Page $page also holds the start of the next section. Untick it if you did not read it entirely.';
  }

  @override
  String includePage(int page) {
    return 'Include page $page';
  }

  @override
  String sectionPagesSummary(String range, String count) {
    return '$range · $count';
  }

  @override
  String markSectionConfirm(String name) {
    return 'Mark $name as read';
  }

  @override
  String get statsTitle => 'My reading';

  @override
  String get statTotalPages => 'Pages read';

  @override
  String get statKhatmCompleted => 'Khatm completed';

  @override
  String get statCurrentStreak => 'Current streak';

  @override
  String get statBestStreak => 'Best streak';

  @override
  String get statAverage => 'Average per day (30 d)';

  @override
  String get statBestDay => 'Best day';

  @override
  String get statReadingTime => 'Active reading time';

  @override
  String periodDays(int count) {
    return '$count d';
  }

  @override
  String get chartTitle => 'Pages per day';

  @override
  String get statsSubtitle => 'The pages you read, day by day';

  @override
  String freePagesToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages today',
      one: '1 page today',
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
      zero: 'Nothing yet',
    );
    return '$_temp0';
  }

  @override
  String statInGoals(int count) {
    return '$count in your goals';
  }

  @override
  String statInFreeReading(int count) {
    return '$count in free reading';
  }

  @override
  String get byGoalTitle => 'By goal';

  @override
  String get completedKhatmTitle => 'Completed Khatm';

  @override
  String get noStatsYet =>
      'Read a few pages of the Mushaf and your performance will appear here.';

  @override
  String hoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String minutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String get encouragement => 'Keep going at your own pace.';

  @override
  String get reminderDaily => 'Daily reminder';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get reminderSheetHint =>
      'A reminder is sent at this time as long as the day\'s quota is not reached.';

  @override
  String get setReminder => 'Reminder';

  @override
  String get remindersGlobal => 'Reading reminders';

  @override
  String get remindersGlobalDescription =>
      'Allow reminders for the goals that ask for one. Nothing is sent once the day\'s quota is reached.';

  @override
  String get reminderPermissionDenied =>
      'Notifications are turned off for the app. Enable them in the phone settings to receive reminders.';

  @override
  String get reminderTitle => 'Your reading for today';

  @override
  String reminderBodySingle(int count, String goal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages left for “$goal”.',
      one: '1 page left for “$goal”.',
    );
    return '$_temp0';
  }

  @override
  String reminderBodyMulti(int count) {
    return '$count goals are waiting for your reading.';
  }

  @override
  String get goalCompletedTitle => 'Alhamdulillah!';

  @override
  String get goalCompletedBody =>
      'You have completed your reading of the Quran.';

  @override
  String actualDuration(String days) {
    return 'Actual duration: $days';
  }

  @override
  String get startNewKhatm => 'New Khatm';

  @override
  String get viewHistory => 'View history';

  @override
  String get readingGoalsHintTitle => 'Track your reading';

  @override
  String get readingGoalsHintBody =>
      'Create a goal to know each day how many pages to read, and validate your progress right here in the Mushaf.';

  @override
  String get later => 'Later';

  @override
  String get markPagesShort => 'Mark pages';

  @override
  String get markSectionShort => 'Mark a section';

  @override
  String statBestDayOn(String date) {
    return 'Best day · $date';
  }

  @override
  String readUntilHereConfirmSingle(int page, String goal) {
    return 'Mark page $page as read in “$goal”?';
  }

  @override
  String surahAyahCount(int count) {
    return '$count ayah';
  }

  @override
  String get totalLabel => 'Total';

  @override
  String get lastPageReadTag => 'last page read';

  @override
  String lastPageReadLabel(int page) {
    return 'Last page read: $page';
  }

  @override
  String get readUntilHereSubtitle => 'Validate every page up to this one';

  @override
  String get markSeveralPagesSubtitle => 'Up to a page, or a range';

  @override
  String get markSectionSubtitle => 'Validate by unit';

  @override
  String get viewProgressSubtitle => 'Statistics and days left';

  @override
  String get followAGoalSubtitle => 'Resume an ongoing khatm';

  @override
  String get newGoalSubtitle => 'Choose a duration and a starting point';

  @override
  String get freeReadingShort => 'Browse the Mushaf without a goal.';

  @override
  String pageOfTotal(int total) {
    return 'page of $total';
  }

  @override
  String get juzEndChip => 'End of juz';

  @override
  String get hizbEndChip => 'End of hizb';

  @override
  String pagesInRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages in range',
      one: '1 page in range',
    );
    return '$_temp0';
  }

  @override
  String get rangeInverted => 'Reversed range — no new page to mark.';

  @override
  String get customDurationLabel => 'Custom duration';

  @override
  String pagesPerDayApprox(String pages) {
    return '~$pages pages/day';
  }

  @override
  String get chooseShort => 'Choose';

  @override
  String get pickEndDateAction => 'Choose an end date';

  @override
  String get verseOfTheDay => 'Verse of the day';

  @override
  String get listenAction => 'Listen';

  @override
  String get anotherVerse => 'Another verse';

  @override
  String get ramadanGreeting => 'Ramadan Mubarak';

  @override
  String get ramadanTagline => 'The month of the Quran';

  @override
  String get ramadanTheme => 'Ramadan theme';

  @override
  String get ramadanThemeSubtitle => 'Dress the app in the colors of Ramadan';

  @override
  String ramadanDay(int day) {
    return 'Day $day of Ramadan';
  }

  @override
  String ramadanNight(int night) {
    return 'Night $night of Ramadan';
  }

  @override
  String ramadanTonight(int night) {
    return 'Tonight: night $night';
  }

  @override
  String get ramadanStartsTonight => 'Ramadan begins tonight';

  @override
  String get ramadanLastTenNights => 'The last ten nights';

  @override
  String get eidGreeting => 'Eid Mubarak';

  @override
  String get eidTagline => 'A blessed Eid to you and your loved ones';

  @override
  String get ramadanAdjustDate => 'Adjust the date';

  @override
  String get ramadanStartTitle => 'Start of your Ramadan';

  @override
  String get ramadanStartSubtitle =>
      'Which day did your community begin fasting?';

  @override
  String ramadanStartToday(String date) {
    return 'Today, $date';
  }

  @override
  String get ramadanStartOutside => 'Outside Ramadan';

  @override
  String get ramadanStartNote =>
      'The days and nights of the app follow this choice. You can change it at any time.';

  @override
  String get ramadanStartSetting => 'Start of Ramadan';

  @override
  String get ramadanStartKhatm => 'Start my Khatm';

  @override
  String get ramadanKhatmName => 'Ramadan Khatm';

  @override
  String get shareBgRamadan => 'Ramadan night';

  @override
  String get goToVerse => 'Go to verse';

  @override
  String goToVerseField(int max) {
    return 'Verse number (1 to $max)';
  }

  @override
  String goToVerseInvalid(int max) {
    return 'Enter a number between 1 and $max';
  }

  @override
  String get goToPage => 'Go to page';

  @override
  String goToPageField(int max) {
    return 'Page number (1 to $max)';
  }

  @override
  String get goToVerseConfirm => 'Go';

  @override
  String verseLabel(int number) {
    return 'Verse $number';
  }

  @override
  String get searchReferenceHint =>
      'Tip: type a reference such as 2:255 or Baqara 255 to open a verse directly.';

  @override
  String goToVerseHint(int max) {
    return 'Go to a verse (1 to $max)';
  }

  @override
  String get surahList => 'List of surahs';

  @override
  String resumedAtVerse(int number) {
    return 'Resumed at verse $number';
  }

  @override
  String get displayAndSettings => 'Display and settings';

  @override
  String get followVerses => 'Follow the recitation';

  @override
  String get stopFollowingVerses => 'Stop following';

  @override
  String get shareVideoNeedsAudio =>
      'The video needs the recitation of this surah, which is not downloaded yet. Download it now to create the video.';

  @override
  String get shareVideoCreate => 'Create the video';

  @override
  String get dailyReminderTitle => 'Your daily reminder';

  @override
  String get dailyReminderUnavailable => 'Reminder unavailable';

  @override
  String get dailyReminderInvocationsTab => 'Invocations';

  @override
  String get reminderTabReminders => 'Reminders';

  @override
  String get reminderInvocationsTitle => 'Invocations of the Quran';

  @override
  String reminderAll(int count) {
    return 'All · $count';
  }

  @override
  String get reminderEmpty => 'Nothing to show yet.';

  @override
  String get reminderListen => 'Listen';

  @override
  String get reminderStop => 'Stop';

  @override
  String get reminderTafsir => 'Wolof tafsir';

  @override
  String get reminderKeep => 'Keep';

  @override
  String get reminderKept => 'Kept';

  @override
  String get reminderShare => 'Share';

  @override
  String get reminderQuran => 'Quran';

  @override
  String get reminderClose => 'Close';

  @override
  String reminderNextHint(String theme, String reference) {
    return 'Swipe up · $theme · $reference';
  }

  @override
  String get reminderLastHint => 'That was the last card';

  @override
  String get reminderRecitationUnavailable =>
      'The recitation is not available right now. Check your connection.';

  @override
  String get reminderSeeFullVerse => 'See the full verse';

  @override
  String reminderFullVerseTitle(String reference) {
    return 'Full verse · $reference';
  }

  @override
  String reminderAlsoIn(String references) {
    return 'Also in $references';
  }

  @override
  String reminderCounter(int index, int total, String theme) {
    return '$index / $total · $theme';
  }

  @override
  String get reminderInvocationTitle => 'Invocation';

  @override
  String get reminderSwipeInvocation =>
      'Swipe for the next invocation of the theme';

  @override
  String get reminderMine => 'My reminders';

  @override
  String reminderKeptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses kept',
      one: '1 verse kept',
      zero: 'No verse kept',
    );
    return '$_temp0';
  }

  @override
  String get reminderNoFavorites =>
      'Keep a reminder or an invocation with the heart to find it here.';

  @override
  String get reminderRemove => 'Remove from My reminders';

  @override
  String get reminderTafsirTitle => 'Tafsir in Wolof';

  @override
  String get reminderTafsirHint =>
      'The tafsir first recites the verse in Arabic, then explains it in Wolof.';

  @override
  String get reminderTafsirHintWolof =>
      'The verse is explained in Wolof, without the recitation in Arabic.';

  @override
  String get reminderOpenInQuran => 'Open in the Quran';

  @override
  String get reminderShareTitle => 'Share this reminder';

  @override
  String get reminderShareInvocationTitle => 'Share this invocation';

  @override
  String get reminderShareHeader => 'A reminder from the Quran';

  @override
  String get reminderShareInvocationHeader => 'An invocation from the Quran';

  @override
  String get reminderShareImage => 'Share the image';

  @override
  String get reminderShareLinksNote =>
      'The Google Play and App Store links are added to the share message.';

  @override
  String reminderShareMessage(
    String title,
    String reference,
    String android,
    String ios,
  ) {
    return '$title · $reference\nCoran Wolof, on Android: $android\non iPhone: $ios';
  }

  @override
  String get reminderStoresLine => 'Google Play · App Store';

  @override
  String get reminderThemeSavoirEtReflexion => 'Knowledge and reflection';

  @override
  String get reminderThemeFoiEtTawhid => 'Faith and oneness';

  @override
  String get reminderThemeEsperanceEtReconfort => 'Hope';

  @override
  String get reminderThemeGratitude => 'Gratitude';

  @override
  String get reminderThemeVieEtAuDela => 'This life and the hereafter';

  @override
  String get reminderThemePriereEtAdoration => 'Prayer and worship';

  @override
  String get reminderThemeJusticeEtHonnetete => 'Justice and honesty';

  @override
  String get reminderThemePatience => 'Patience';

  @override
  String get reminderThemeParoleEtComportement => 'Speech and conduct';

  @override
  String get reminderThemeConfianceEnAllah => 'Trust in Allah';

  @override
  String get reminderThemeInvocation => 'Invocation';

  @override
  String get reminderThemeRepentir => 'Repentance';

  @override
  String get reminderThemeParentsEtFamille => 'Parents and family';

  @override
  String get reminderThemeHumilite => 'Humility';

  @override
  String get reminderThemeMisericordeEtPardon => 'Mercy and forgiveness';

  @override
  String get reminderThemeGenerosite => 'Generosity';

  @override
  String get reminderThemeProtection => 'Protection';

  @override
  String get reminderThemePardonEtMisericorde => 'Forgiveness and mercy';

  @override
  String get reminderThemeAideEtVictoire => 'Help and victory';

  @override
  String get reminderThemeGuidanceEtFermete => 'Guidance and steadfastness';

  @override
  String get reminderThemeFamilleEtDescendance => 'Family and offspring';

  @override
  String get reminderThemeMortEtAuDela => 'Death and the hereafter';

  @override
  String get reminderThemeBienIciBasEtAuDela => 'Good here and hereafter';

  @override
  String get reminderThemePatienceEtEpreuve => 'Patience and trial';

  @override
  String get reminderThemeSavoirEtSagesse => 'Knowledge and wisdom';

  @override
  String get reminderThemeParents => 'Parents';

  @override
  String get reminderThemeAcceptationDesOeuvres => 'Acceptance of deeds';

  @override
  String get homeGoals => 'Goals';

  @override
  String get startReading => 'Start reading';

  @override
  String get startReadingAction => 'Start';

  @override
  String get resumeReading => 'Resume';

  @override
  String get prayerGoalTitle => 'Understanding my prayer';

  @override
  String get prayerGoalStart =>
      'The meaning of Al-Fatiha and the last ten surahs';

  @override
  String prayerGoalProgress(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count surahs mastered out of $total',
      one: '1 surah mastered out of $total',
    );
    return '$_temp0';
  }

  @override
  String get dailyQuestionTitle => 'Question of the day';

  @override
  String get dailyQuestionWaiting => 'A new question is waiting for you';

  @override
  String get dailyQuestionDone => 'Done for today';

  @override
  String get backupTitle => 'Backup of my progress';

  @override
  String get backupSubtitle => 'A file to keep wherever you want';

  @override
  String get backupNever => 'No file yet';

  @override
  String backupLast(String date) {
    return 'Last file: $date';
  }

  @override
  String get backupExplanation =>
      'A small file with your quiz, goals, readings, bookmarks and settings. Keep it wherever you want: Drive, WhatsApp, email… Downloaded audio is not in it.';

  @override
  String get backupSave => 'Back up my progress';

  @override
  String get backupRestore => 'Restore a file';

  @override
  String get backupSaved => 'Progress backed up';

  @override
  String get backupSaveFailed => 'The file could not be created.';

  @override
  String get backupUnreadable =>
      'This file is not a backup of the app, or it is damaged. Nothing has changed.';

  @override
  String get backupNewer =>
      'This file comes from a newer version. Update the app, then try again. Nothing has changed.';

  @override
  String get backupConfirmTitle => 'Restore this file?';

  @override
  String backupFileDate(String date) {
    return 'This file, created on $date';
  }

  @override
  String backupPhoneDate(String date) {
    return 'This phone, last used on $date';
  }

  @override
  String get backupPhoneEmpty => 'This phone has no progress yet.';

  @override
  String get backupReplaces =>
      'The progress of this phone will be replaced. You will not be able to get it back.';

  @override
  String get backupOlder => 'This file is older than this phone.';

  @override
  String get backupReplaceAction => 'Replace';

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String backupGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count goals',
      one: '1 goal',
      zero: 'no goal',
    );
    return '$_temp0';
  }

  @override
  String backupBookmarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bookmarks',
      one: '1 bookmark',
      zero: 'no bookmark',
    );
    return '$_temp0';
  }

  @override
  String backupAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quiz answers',
      one: '1 quiz answer',
      zero: 'no quiz answer',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoredTitle => 'Progress restored';

  @override
  String get backupRestoredBody => 'Everything that was in the file is back.';

  @override
  String get backupFailedTitle => 'Restoration failed';

  @override
  String get backupFailedBody => 'Your progress has not changed.';

  @override
  String get correctedAudioTitle => 'Corrected audio';

  @override
  String correctedAudioOne(String surah) {
    return 'The audio of surah $surah has been corrected: some verses were not in their place.';
  }

  @override
  String correctedAudioSeveral(String surahs) {
    return 'The audio of surahs $surahs has been corrected: some verses were not in their place.';
  }

  @override
  String correctedAudioMore(String surahs, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count others',
      one: '1 other',
    );
    return 'The audio of surahs $surahs and $_temp0 has been corrected: some verses were not in their place.';
  }

  @override
  String correctedAudioLastTwo(String first, String last) {
    return '$first and $last';
  }

  @override
  String updateAudio(int megabytes) {
    return 'Update ($megabytes MB)';
  }

  @override
  String correctedAudioMark(int megabytes) {
    return 'Corrected audio · Update ($megabytes MB)';
  }

  @override
  String surahAudioUpdated(String surah) {
    return 'Audio of surah $surah updated';
  }

  @override
  String get quranAndWolof => 'Quran and Wolof';

  @override
  String get quranOnly => 'Quran only';

  @override
  String get arabicAndWolofDescription =>
      'The imam\'s recitation, then his explanation in Wolof';

  @override
  String get quranAndWolofDescription =>
      'Each verse, then its explanation in Wolof by Imam Sarr';

  @override
  String get quranOnlyDescription => 'The recitation, without explanation';

  @override
  String get recitersSection => 'Reciters';

  @override
  String get reciterWithdrawn => 'No longer offered';

  @override
  String reciterNoLongerAvailable(String name) {
    return '$name is no longer offered. You are listening to Imam Sarr again.';
  }

  @override
  String get wolofMissing =>
      'The recitation is on your phone, but not yet the explanation in Wolof of this surah.';

  @override
  String get downloadWolof => 'Download the Wolof';

  @override
  String downloadWolofSize(int megabytes) {
    return 'Download the Wolof · $megabytes MB';
  }

  @override
  String get listenInArabicThisTime => 'Listen in Arabic this time';

  @override
  String get shareVideoSound => 'Video sound';

  @override
  String get shareVideoArabicKept =>
      'The Arabic could not be removed from all these verses: it will stay in the video.';

  @override
  String get shareVideoArabicOnly => 'Video in Arabic only';

  @override
  String shareVideoVoiceNotAllowed(String name) {
    return 'Sharing a video is not allowed with the voice of $name. You can share the picture, or make the video with Imam Sarr\'s audio.';
  }

  @override
  String get shareVideoWithImamSarr => 'Video with Imam Sarr';

  @override
  String get preparingAudio => 'Preparing the audio…';

  @override
  String get mobileDataListenTitle => 'Listen without Wi-Fi';

  @override
  String mobileDataListenMessage(int megabytes) {
    return '$megabytes MB will use your mobile data.';
  }

  @override
  String get mobileDataListenNote =>
      'Above 20 MB, the app will ask you again. You can change this choice in the Quran settings.';

  @override
  String get listeningNeedsConnection =>
      'A connection is needed to hear what follows.';

  @override
  String get listeningNeedsMobileData =>
      'This audio is not on your phone yet, and Wi-Fi is not available.';

  @override
  String listeningNextOnMobileData(int megabytes) {
    return 'What follows needs $megabytes MB of mobile data.';
  }

  @override
  String get mobileDataSetting => 'Listen on mobile data';

  @override
  String get mobileDataSettingSubtitle => 'Without Wi-Fi, only ask above 20 MB';

  @override
  String get keptAudioSetting => 'Audio kept by the app';

  @override
  String get keptAudioSettingSubtitle =>
      'What you listen to stays on the phone, up to this size';

  @override
  String get keptAudioDescription =>
      'Beyond it, the audio heard the longest ago is deleted. What you downloaded yourself is never deleted.';

  @override
  String keptAudioUsed(String used, String limit) {
    return '$used of $limit';
  }

  @override
  String get keptAudioLimit => 'Maximum size';

  @override
  String keptAudioClear(String size) {
    return 'Clear ($size)';
  }

  @override
  String get keptAudioEmpty => 'Nothing to clear';

  @override
  String get keptAudioInUse => 'The audio being played is kept.';

  @override
  String megabytesShort(int count) {
    return '$count MB';
  }

  @override
  String gigabytesShort(int count) {
    return '$count GB';
  }

  @override
  String get voiceClosed =>
      'This voice is not offered for now. What is on your phone stays there.';

  @override
  String get voiceClosedQuestion =>
      'Listen with Imam Sarr this time? Your setting does not change.';

  @override
  String get listenWithImamSarr => 'Listen with Imam Sarr';

  @override
  String get recitationSourceTitle => 'Source of the recitations';

  @override
  String get keptRecitationsTitle => 'Keep the surahs you listen to?';

  @override
  String get keptRecitationsBody =>
      'They will stay on your phone, to hear them again without a connection.';

  @override
  String get keptRecitationsNote =>
      'Otherwise, a recitation you did not download yourself is deleted after seven days. You can change this in the Quran settings.';

  @override
  String get keptRecitationsYes => 'Keep them';

  @override
  String get keptRecitationsNo => 'No, thanks';

  @override
  String get keptRecitationsSetting => 'Keep the recitations you hear';

  @override
  String keptRecitationsSettingSubtitle(int megabytes) {
    return 'Otherwise they are deleted after seven days. Never more than $megabytes MB.';
  }

  @override
  String get playbackModeOffShort => 'No repeat';

  @override
  String get playbackModeRepeatOneShort => 'Repeat';

  @override
  String get playbackModeRepeatAllShort => 'Repeat all';

  @override
  String get playbackModeShuffleShort => 'Shuffle';

  @override
  String verseOfCount(int verse, int count) {
    return 'Verse $verse of $count';
  }

  @override
  String get surahIntroduction => 'Introduction';

  @override
  String get shareChooseVerses => 'Choose the verses';

  @override
  String get shareWholeSurah => 'Whole surah';

  @override
  String get shareTapToAdd => 'Touch another verse to add it.';

  @override
  String get shareTapToRemove =>
      'Touch the first or the last one to remove it.';

  @override
  String shareImageOfVerse(int verse) {
    return 'Image · verse $verse';
  }

  @override
  String get shareLengthUnknown =>
      'The length shows once the audio is on the phone.';
}
