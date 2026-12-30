import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('fr'),
    Locale('ar'),
    Locale('en'),
  ];

  /// The title of the application
  ///
  /// In en, this message translates to:
  /// **'Wolof Quran'**
  String get appTitle;

  /// Welcome message on home page
  ///
  /// In en, this message translates to:
  /// **'Welcome to Wolof Quran'**
  String get welcome;

  /// Quran text
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get quran;

  /// Mushaf reader title
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get mushaf;

  /// Surah text
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get surah;

  /// Ayah/Verse text
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get ayah;

  /// Play button text
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Pause button text
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Stop button text
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// Settings page title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Language setting
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Theme setting
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// Label for tajweed coloring toggle in mushaf settings
  ///
  /// In en, this message translates to:
  /// **'Tajweed coloring'**
  String get tajweedColoring;

  /// Subtitle for tajweed coloring toggle in mushaf settings
  ///
  /// In en, this message translates to:
  /// **'Show colored tajweed rules in the Mushaf'**
  String get tajweedColoringDescription;

  /// Dark theme
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// Light theme
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// Arabic language
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// French language
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get french;

  /// English language
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// Wolof language
  ///
  /// In en, this message translates to:
  /// **'Wolof'**
  String get wolof;

  /// Search text
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Home quick actions section title
  ///
  /// In en, this message translates to:
  /// **'Features'**
  String get features;

  /// Search in Quran placeholder
  ///
  /// In en, this message translates to:
  /// **'Search in Quran'**
  String get searchInQuran;

  /// Favorites text
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// How many verses are bookmarked
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bookmark} other{{count} bookmarks}}'**
  String bookmarksCount(int count);

  /// Bookmarks text
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// Recitation text
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get recitation;

  /// Translation text
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translation;

  /// Current selection indicator
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// System theme option
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// Version text
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// Support text
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// Rate app text
  ///
  /// In en, this message translates to:
  /// **'Rate App'**
  String get rateApp;

  /// Get help subtitle
  ///
  /// In en, this message translates to:
  /// **'Get help'**
  String get getHelp;

  /// Give rating subtitle
  ///
  /// In en, this message translates to:
  /// **'Give your rating'**
  String get giveRating;

  /// Close button text
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// About app description
  ///
  /// In en, this message translates to:
  /// **'Developed with ❤️ for the Muslim community'**
  String get developedWithLove;

  /// Surahs page title
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get surahs;

  /// Search surah placeholder
  ///
  /// In en, this message translates to:
  /// **'Search surah...'**
  String get searchSurah;

  /// Verses count text
  ///
  /// In en, this message translates to:
  /// **'verses'**
  String get verses;

  /// Revelation type
  ///
  /// In en, this message translates to:
  /// **'Revelation'**
  String get revelation;

  /// Meccan revelation type
  ///
  /// In en, this message translates to:
  /// **'Meccan'**
  String get meccan;

  /// Medinan revelation type
  ///
  /// In en, this message translates to:
  /// **'Medinan'**
  String get medinan;

  /// No search results message
  ///
  /// In en, this message translates to:
  /// **'No surah found'**
  String get noSurahFound;

  /// No search results subtitle
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get tryDifferentSearch;

  /// Quran Settings page title
  ///
  /// In en, this message translates to:
  /// **'Quran Settings'**
  String get quranSettings;

  /// Translation settings section title
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translationSettings;

  /// Translation selection modal title
  ///
  /// In en, this message translates to:
  /// **'Select Translation'**
  String get selectTranslation;

  /// Current translation label
  ///
  /// In en, this message translates to:
  /// **'Current Translation'**
  String get currentTranslation;

  /// Change translation button text
  ///
  /// In en, this message translates to:
  /// **'Change Translation'**
  String get changeTranslation;

  /// Translation settings description
  ///
  /// In en, this message translates to:
  /// **'Choose your preferred translation for Quran verses and chapters'**
  String get translationDescription;

  /// Translation update confirmation message
  ///
  /// In en, this message translates to:
  /// **'Translation updated to {language}'**
  String translationUpdated(String language);

  /// Cancel button text
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Search page title
  ///
  /// In en, this message translates to:
  /// **'Search Quran'**
  String get searchQuran;

  /// Search input placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter words to search...'**
  String get enterWordsToSearch;

  /// Initial search state title
  ///
  /// In en, this message translates to:
  /// **'Search the Quran'**
  String get searchTheQuran;

  /// Initial search state subtitle
  ///
  /// In en, this message translates to:
  /// **'Enter words to find verses in the Quran'**
  String get enterWordsToFindVerses;

  /// Search error title
  ///
  /// In en, this message translates to:
  /// **'Search Error'**
  String get searchError;

  /// No search results title
  ///
  /// In en, this message translates to:
  /// **'No Results Found'**
  String get noResultsFound;

  /// No search results subtitle
  ///
  /// In en, this message translates to:
  /// **'Try different search terms'**
  String get tryDifferentSearchTerms;

  /// Search results count
  ///
  /// In en, this message translates to:
  /// **'{occurrences, plural, =1{1 occurrence} other{{occurrences} occurrences}} in {verses, plural, =1{1 verse} other{{verses} verses}}'**
  String foundOccurrences(int occurrences, int verses);

  /// Message shown when audio is not downloaded
  ///
  /// In en, this message translates to:
  /// **'Audio not available. Please download the surah first.'**
  String get audioNotAvailable;

  /// Error message for connection issues
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again'**
  String get checkInternetConnection;

  /// Error message for timeout issues
  ///
  /// In en, this message translates to:
  /// **'Connection timeout. Please try again'**
  String get connectionTimeout;

  /// Error message when audio file is not found
  ///
  /// In en, this message translates to:
  /// **'Audio file not found on server'**
  String get audioFileNotFound;

  /// Error message for access denied
  ///
  /// In en, this message translates to:
  /// **'Access denied to audio file'**
  String get accessDeniedToAudio;

  /// Error message for insufficient storage
  ///
  /// In en, this message translates to:
  /// **'Not enough storage space available'**
  String get notEnoughStorage;

  /// Generic download failure message
  ///
  /// In en, this message translates to:
  /// **'Download failed. Please try again'**
  String get downloadFailed;

  /// Status text showing downloaded surahs count
  ///
  /// In en, this message translates to:
  /// **'{count}/114 Surahs Downloaded'**
  String surahsDownloaded(int count);

  /// How many surahs of the reciter are downloaded
  ///
  /// In en, this message translates to:
  /// **'{count} / 114 downloaded'**
  String downloadedSurahsCount(int count);

  /// Tooltip of the button that opens the full screen player
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullScreen;

  /// Status text for downloaded content
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// Status text for not downloaded content
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get notDownloaded;

  /// Status text during download
  ///
  /// In en, this message translates to:
  /// **'Downloading...'**
  String get downloading;

  /// Success message after download completion
  ///
  /// In en, this message translates to:
  /// **'{surahName} downloaded successfully'**
  String downloadedSuccessfully(String surahName);

  /// Download failure message with specific error
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String downloadFailedWithError(String error);

  /// Button text to retry an action
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgain;

  /// Specific error message returned when Dio throws on status code 404
  ///
  /// In en, this message translates to:
  /// **'Audio for this chapter is not yet available. Please try again later.'**
  String get dioStatus404;

  /// Error message when checking download status fails
  ///
  /// In en, this message translates to:
  /// **'Error checking download status: {error}'**
  String errorCheckingDownloadStatus(String error);

  /// Generic check failure message
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get checkFailed;

  /// Button text to download content before playing
  ///
  /// In en, this message translates to:
  /// **'Download to play'**
  String get downloadToPlay;

  /// Short download button label
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadLabel;

  /// Continue button label for mobile data warning
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueDownload;

  /// Title for mobile data warning before downloading
  ///
  /// In en, this message translates to:
  /// **'Download without Wi-Fi'**
  String get mobileDataDownloadTitle;

  /// Message shown when user starts a download without Wi-Fi
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi is not available. Downloading with mobile data may consume your data plan. Do you want to continue?'**
  String get mobileDataDownloadMessage;

  /// Shown when a surah is not present in the remote manifest yet
  ///
  /// In en, this message translates to:
  /// **'Audio for this surah is not yet available.'**
  String get audioNotYetAvailable;

  /// Compact label for unavailable audio
  ///
  /// In en, this message translates to:
  /// **'Not yet available'**
  String get audioNotYetAvailableShort;

  /// Short helper text for newly available audio
  ///
  /// In en, this message translates to:
  /// **'Now available'**
  String get audioNowAvailable;

  /// Title for page listing new audio updates
  ///
  /// In en, this message translates to:
  /// **'New Audio Updates'**
  String get newAudioUpdatesTitle;

  /// Empty state for new audio updates page
  ///
  /// In en, this message translates to:
  /// **'No new audio updates right now.'**
  String get noNewAudioUpdates;

  /// Badge showing unread new audio count
  ///
  /// In en, this message translates to:
  /// **'New ({count})'**
  String newAudioBadge(int count);

  /// Summary text of newly available surahs count
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new surah now available} other{{count} new surahs now available}}'**
  String newAudioUpdatesCount(int count);

  /// Button text to pause surah playback
  ///
  /// In en, this message translates to:
  /// **'Pause Surah'**
  String get pauseSurah;

  /// Button text to resume surah playback
  ///
  /// In en, this message translates to:
  /// **'Resume Surah'**
  String get resumeSurah;

  /// Button text to play surah
  ///
  /// In en, this message translates to:
  /// **'Play Surah'**
  String get playSurah;

  /// Display mode showing both Arabic and translation
  ///
  /// In en, this message translates to:
  /// **'Arabic & Translation'**
  String get arabicAndTranslation;

  /// Display mode showing only Arabic text
  ///
  /// In en, this message translates to:
  /// **'Arabic Only'**
  String get arabicOnly;

  /// Display mode showing only translation
  ///
  /// In en, this message translates to:
  /// **'Translation Only'**
  String get translationOnly;

  /// Font settings section title
  ///
  /// In en, this message translates to:
  /// **'Font Settings'**
  String get fontSettings;

  /// Setting for ayah font size
  ///
  /// In en, this message translates to:
  /// **'Ayah Font Size'**
  String get ayahFontSize;

  /// Description for font size setting
  ///
  /// In en, this message translates to:
  /// **'Adjust the size of Arabic text in verses'**
  String get fontSizeDescription;

  /// Small font size label
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get small;

  /// Large font size label
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get large;

  /// Share ayah button text
  ///
  /// In en, this message translates to:
  /// **'Share Ayah'**
  String get shareAyah;

  /// Modal title for customizing ayah before sharing
  ///
  /// In en, this message translates to:
  /// **'Customize & Share'**
  String get customizeAndShare;

  /// Background color selection section title
  ///
  /// In en, this message translates to:
  /// **'Background Style'**
  String get backgroundStyle;

  /// Display mode selection section title
  ///
  /// In en, this message translates to:
  /// **'Display Style'**
  String get displayStyle;

  /// Final share button text
  ///
  /// In en, this message translates to:
  /// **'Share Image'**
  String get shareImage;

  /// Share video button text
  ///
  /// In en, this message translates to:
  /// **'Share Video'**
  String get shareVideo;

  /// Error shown when screenshot capture fails
  ///
  /// In en, this message translates to:
  /// **'Could not capture the image.'**
  String get shareCaptureFailed;

  /// Error shown when video creation fails
  ///
  /// In en, this message translates to:
  /// **'Failed to generate video.'**
  String get shareVideoGenerationFailed;

  /// Message shown when video sharing is disabled for simulator screenshot mode
  ///
  /// In en, this message translates to:
  /// **'Video sharing is unavailable in screenshot mode.'**
  String get shareVideoUnavailableInScreenshotMode;

  /// Message shown when user cancels a share action
  ///
  /// In en, this message translates to:
  /// **'Action cancelled.'**
  String get shareActionCancelled;

  /// Prompt to select a reciter before creating a video
  ///
  /// In en, this message translates to:
  /// **'Please select a reciter to generate the video.'**
  String get shareSelectReciterForVideo;

  /// Message when audio isn't available for the surah
  ///
  /// In en, this message translates to:
  /// **'Audio unavailable for this surah.'**
  String get shareAudioUnavailableForSurah;

  /// Message when audio for the reciter is missing
  ///
  /// In en, this message translates to:
  /// **'Audio not downloaded for this reciter. Download the audios then try again.'**
  String get shareAudioNotDownloaded;

  /// Message when specific ayah audio file is missing
  ///
  /// In en, this message translates to:
  /// **'Audio file not found for this ayah.'**
  String get shareAudioFileMissingAyah;

  /// Message when expected audio file doesn't exist on device
  ///
  /// In en, this message translates to:
  /// **'Audio file missing on the device.'**
  String get shareAudioFileMissingDevice;

  /// Message when share sheet is dismissed
  ///
  /// In en, this message translates to:
  /// **'Share cancelled.'**
  String get shareDismissed;

  /// Message when sharing is not supported
  ///
  /// In en, this message translates to:
  /// **'Sharing unavailable on this device.'**
  String get shareUnavailable;

  /// Unexpected error while sharing
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String shareUnexpectedError(String error);

  /// Default text shared alongside exported ayah
  ///
  /// In en, this message translates to:
  /// **'Daily Inspiration - {surahName} - Verse {verseNumber}'**
  String shareDefaultText(String surahName, int verseNumber);

  /// Default text shared alongside a video of several verses
  ///
  /// In en, this message translates to:
  /// **'Daily Inspiration - {surahName} - Verses {firstVerse}–{lastVerse}'**
  String shareDefaultTextRange(String surahName, int firstVerse, int lastVerse);

  /// Shown when the chosen verses make a video over the limit
  ///
  /// In en, this message translates to:
  /// **'Video too long (maximum {minutes} min). Pick fewer verses.'**
  String shareVideoTooLong(int minutes);

  /// Verses of the range without a downloaded audio file
  ///
  /// In en, this message translates to:
  /// **'No downloaded audio for verses: {verses}.'**
  String shareAudioMissingVerses(String verses);

  /// Progress of the video generation, verse by verse
  ///
  /// In en, this message translates to:
  /// **'Verse {current} of {total}'**
  String shareVideoProgress(int current, int total);

  /// Share sheet tool that picks what the card shows: Arabic, translation or both
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get shareToolText;

  /// Share sheet tool that picks the background of the card
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get shareToolBackground;

  /// Share sheet tool label when several verses are selected
  ///
  /// In en, this message translates to:
  /// **'Verses {first}–{last}'**
  String shareToolVersesRange(int first, int last);

  /// Short label of the button that shares the card as an image
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get shareImageShort;

  /// Short label of the button that shares the verses as a video
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get shareVideoShort;

  /// Verse shown on the share card, under the sheet title
  ///
  /// In en, this message translates to:
  /// **'Verse {verse}'**
  String shareVerseLabel(int verse);

  /// Name of the selected card background
  ///
  /// In en, this message translates to:
  /// **'Background · {name}'**
  String shareBackgroundNamed(String name);

  /// Short label: the card shows the Arabic text and its translation
  ///
  /// In en, this message translates to:
  /// **'Arabic + translation'**
  String get shareModeBoth;

  /// Short label: the card shows the Arabic text only
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get shareModeArabic;

  /// Short label: the card shows the translation only
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get shareModeTranslation;

  /// Card background taken from the reader's Mushaf theme
  ///
  /// In en, this message translates to:
  /// **'My Mushaf'**
  String get shareBgMushaf;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Ivory'**
  String get shareBgIvory;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get shareBgCream;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Sand'**
  String get shareBgSand;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get shareBgGold;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get shareBgSage;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Deep green'**
  String get shareBgDeepGreen;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get shareBgNight;

  /// Card background name
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get shareBgBlack;

  /// Confirmation message when bookmark is added
  ///
  /// In en, this message translates to:
  /// **'Bookmark added'**
  String get bookmarkAdded;

  /// Confirmation message when bookmark is removed
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get bookmarkRemoved;

  /// Description for empty bookmarks state
  ///
  /// In en, this message translates to:
  /// **'Bookmark your favorite verses to access them easily'**
  String get noBookmarksDescription;

  /// Button to clear all bookmarks
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAllBookmarks;

  /// Confirmation dialog title for clearing bookmarks
  ///
  /// In en, this message translates to:
  /// **'Clear all bookmarks?'**
  String get confirmClearBookmarks;

  /// Warning message for clearing bookmarks
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get clearBookmarksMessage;

  /// Clear button text
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// Title for the explorer/search page
  ///
  /// In en, this message translates to:
  /// **'Explorer'**
  String get explorer;

  /// Error message when bookmarks fail to load
  ///
  /// In en, this message translates to:
  /// **'Error loading bookmarks'**
  String get errorLoadingBookmarks;

  /// Title for empty bookmarks state
  ///
  /// In en, this message translates to:
  /// **'No Bookmarks'**
  String get noBookmarks;

  /// Success message when all bookmarks are cleared
  ///
  /// In en, this message translates to:
  /// **'All bookmarks cleared'**
  String get allBookmarksCleared;

  /// Greeting shown on home header
  ///
  /// In en, this message translates to:
  /// **'As-salamu alaykum'**
  String get salamAlaikum;

  /// Home page tagline describing the app
  ///
  /// In en, this message translates to:
  /// **'Discover the wisdom of verses in Wolof'**
  String get homeTagline;

  /// Title for daily inspiration card
  ///
  /// In en, this message translates to:
  /// **'Daily Inspiration'**
  String get dailyInspirationTitle;

  /// Loading message for daily inspiration section
  ///
  /// In en, this message translates to:
  /// **'Loading daily inspiration...'**
  String get loadingDailyInspiration;

  /// Arabic title label for Quran
  ///
  /// In en, this message translates to:
  /// **'The Holy Quran'**
  String get holyQuran;

  /// Subtitle encouraging user to get daily verse
  ///
  /// In en, this message translates to:
  /// **'Tap to get your daily verse from the Quran'**
  String get tapForDailyVerse;

  /// Hint to start daily inspiration
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to start'**
  String get tapAnywhereToStart;

  /// Hint to expand daily inspiration for Arabic text
  ///
  /// In en, this message translates to:
  /// **'Tap to read Arabic & more'**
  String get tapToReadArabicMore;

  /// Button to open surah detail
  ///
  /// In en, this message translates to:
  /// **'Open Surah'**
  String get openSurah;

  /// Bookmark button label
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// State indicating ayah is bookmarked
  ///
  /// In en, this message translates to:
  /// **'Bookmarked'**
  String get bookmarked;

  /// Subtitle for surah list action
  ///
  /// In en, this message translates to:
  /// **'Read Surahs'**
  String get readSurahs;

  /// Subtitle for mushaf home action
  ///
  /// In en, this message translates to:
  /// **'Read page by page'**
  String get readByPage;

  /// Subtitle for audio recitation action
  ///
  /// In en, this message translates to:
  /// **'Listen Audio'**
  String get listenAudio;

  /// Subtitle for search action
  ///
  /// In en, this message translates to:
  /// **'Find Verses'**
  String get findVerses;

  /// Subtitle for bookmarks action
  ///
  /// In en, this message translates to:
  /// **'Saved Ayahs'**
  String get savedAyahs;

  /// Header subtitle on settings page
  ///
  /// In en, this message translates to:
  /// **'Customize your reading experience'**
  String get settingsDescription;

  /// Subtitle for language setting
  ///
  /// In en, this message translates to:
  /// **'Change the app language'**
  String get changeAppLanguage;

  /// Subtitle for theme setting
  ///
  /// In en, this message translates to:
  /// **'Choose the app theme'**
  String get chooseAppTheme;

  /// Value text for Quran settings menu item
  ///
  /// In en, this message translates to:
  /// **'Manage preferences'**
  String get managePreferences;

  /// About menu title
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// About menu subtitle
  ///
  /// In en, this message translates to:
  /// **'App version and legal information'**
  String get aboutSubtitle;

  /// About dialog description
  ///
  /// In en, this message translates to:
  /// **'An app to read the Quran and listen to translation in Wolof.'**
  String get aboutDescription;

  /// Section title for content attribution sources
  ///
  /// In en, this message translates to:
  /// **'Content Sources'**
  String get aboutContentSourcesTitle;

  /// Label for Quran text source URL
  ///
  /// In en, this message translates to:
  /// **'Quran text source'**
  String get quranTextSourceTitle;

  /// Label for remote audio availability manifest source
  ///
  /// In en, this message translates to:
  /// **'Audio availability manifest'**
  String get audioManifestSourceTitle;

  /// Label for tafsir audio attribution
  ///
  /// In en, this message translates to:
  /// **'Tafsir audio source'**
  String get tafsirAudioSourceTitle;

  /// Attribution details for tafsir audio source
  ///
  /// In en, this message translates to:
  /// **'Imam Assane Sarr (Senegal, Dakar, Mosque Saad Ibn Abi Waqqas, Unite 21)'**
  String get tafsirAudioSourceDetails;

  /// Section title for contact information
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get aboutContactTitle;

  /// Label for contact email row
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get contactEmailLabel;

  /// Tooltip/label for copy action
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyLabel;

  /// Snackbar message when text is copied
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// App version label with number
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String appVersion(String version);

  /// Settings menu title
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// Settings menu subtitle
  ///
  /// In en, this message translates to:
  /// **'Your privacy matters'**
  String get privacyPolicySubtitle;

  /// Value label
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get privacyPolicyValue;

  /// Page title
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyPageTitle;

  /// Last updated label
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String privacyPolicyLastUpdated(String date);

  /// Intro text
  ///
  /// In en, this message translates to:
  /// **'Wolof Quran asks for no account, name or email address. Usage statistics are only sent if you agree, and you can change your mind at any time.'**
  String get privacyPolicyIntro;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Data stored on your device'**
  String get privacyPolicyLocalDataTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'- Downloaded audio files\n- Bookmarks, goals and reading progress\n- Your quiz answers and progress\n- Your preferences: language, theme, font size, selected reciter\n\nIf the backup of your phone is on (Google or iCloud), it also holds them, except the audio files. You can also create a backup file and keep it wherever you want.'**
  String get privacyPolicyLocalDataBody;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Internet access'**
  String get privacyPolicyInternetTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'The app uses an internet connection to:\n\n- download Quran recitations and the quiz content, from GitHub, Quran Foundation and QuranicAudio;\n- check its settings and, once a day, ask our small server, hosted by Cloudflare, whether recitations were removed or changed;\n- send statistics, if you agreed to them.\n\nAs with any website, these services receive the internet address of your phone. The app sends them no name and no account, and our server keeps nothing about people.'**
  String get privacyPolicyInternetBody;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get privacyPolicyPermissionsTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'- Internet: to download the audio and the quiz\n- Audio playback: to play recitations, including in the background\n- Notifications: for the reminders you turn on, scheduled on your phone'**
  String get privacyPolicyPermissionsBody;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'External links'**
  String get privacyPolicyThirdPartyTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'The app may open links to other services. They have their own privacy policies, and we do not control their practices.'**
  String get privacyPolicyThirdPartyBody;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Suitable for all ages'**
  String get privacyPolicyChildrenTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'The app is suitable for all ages and has no advertising. For a child, a parent should answer the question about statistics; without agreement, nothing is sent.'**
  String get privacyPolicyChildrenBody;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Help us improve the app'**
  String get analyticsConsentTitle;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Do you agree to send usage statistics and crash reports? The app works the same way if you decline.'**
  String get analyticsConsentBody;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'What is sent: pages opened, surahs read or listened to, games played, downloads and errors, with an identifier specific to the app, without your name.'**
  String get analyticsConsentCollected;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Never sent: your searches, the names of your goals and your bookmarks. No advertising.'**
  String get analyticsConsentNever;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'You can change your mind at any time in the settings.'**
  String get analyticsConsentChange;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get analyticsConsentAccept;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'I decline'**
  String get analyticsConsentRefuse;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Usage statistics'**
  String get analyticsSetting;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Help improve the app'**
  String get analyticsSettingSubtitle;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Statistics and crash reports'**
  String get privacyPolicyAnalyticsTitle;

  /// Usage statistics: question, setting and policy
  ///
  /// In en, this message translates to:
  /// **'Only if you agree, the app sends to Google Firebase (Analytics and Crashlytics):\n\n- pages opened, surahs read or listened to, games played, downloads and shares;\n- the chosen language, theme, translation and reciter, and usage figures such as the number of pages read or the score of a game;\n- the phone model, the system and app versions, and the approximate location (country and city), derived from the internet address;\n- errors and crashes.\n\nThis data carries an identifier specific to the app, without your name or email address. It shows the use of a Quran app, which may suggest your religion: that is why nothing is sent without your agreement.\n\nIt is only used to improve the app, never for advertising. We do not sell it or give it to anyone: Google processes it for us, sometimes outside your country. It is encrypted in transit (HTTPS).\n\nThe text of your searches, the names of your goals and your bookmarks are never sent.'**
  String get privacyPolicyAnalyticsBody;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Data retention and deletion'**
  String get privacyPolicyRetentionTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'Google deletes detailed statistics at most 14 months after you last used the app, and starts deleting crash reports after 90 days. Only totals remain after that.\n\nYou can withdraw your agreement at any time in Settings, then Usage statistics: sending stops and the identifier is erased from the phone.\n\nTo ask for the deletion of data already sent, write to {email}. Deleting the app erases what it stored on your device.'**
  String privacyPolicyRetentionBody(String email);

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'When you write to us'**
  String get privacyPolicyMessagesTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'If you send us a message, for example with “Signaler une erreur” (report a mistake), we receive your email address and what you wrote. We only use them to answer you and to correct the app.'**
  String get privacyPolicyMessagesBody;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyPolicyContactTitle;

  /// Section body
  ///
  /// In en, this message translates to:
  /// **'For any question regarding this policy: {email}'**
  String privacyPolicyContactBody(String email);

  /// Publisher legal name
  ///
  /// In en, this message translates to:
  /// **'Publisher: {name}'**
  String privacyPolicyPublisher(String name);

  /// Age rating statement
  ///
  /// In en, this message translates to:
  /// **'This app is rated for all audiences (all ages).'**
  String get privacyPolicyAgeRating;

  /// Link label for online privacy policy
  ///
  /// In en, this message translates to:
  /// **'Full policy online'**
  String get privacyPolicyOnlineVersion;

  /// Header subtitle on Quran settings page
  ///
  /// In en, this message translates to:
  /// **'Customize your Quran reading experience'**
  String get quranSettingsDescription;

  /// Menu title for audio and tafsir authors
  ///
  /// In en, this message translates to:
  /// **'Audio & Reciters'**
  String get audioAndReciters;

  /// Subtitle for audio and tafsir authors menu item
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter and download audio'**
  String get manageRecitersAndDownloadAudio;

  /// Value text for audio and tafsir authors item
  ///
  /// In en, this message translates to:
  /// **'View available reciters'**
  String get viewAvailableReciters;

  /// Fallback text when value is unknown
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// Title for tafsir author list page
  ///
  /// In en, this message translates to:
  /// **'Available Reciters'**
  String get availableReciters;

  /// Headline for tafsir author loading error
  ///
  /// In en, this message translates to:
  /// **'Error loading reciters'**
  String get errorLoadingReciters;

  /// Retry button label
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Headline when no tafsir authors found
  ///
  /// In en, this message translates to:
  /// **'No reciters available'**
  String get noRecitersAvailable;

  /// Subtitle when no tafsir authors available
  ///
  /// In en, this message translates to:
  /// **'Check back later for available reciters'**
  String get checkBackLaterReciters;

  /// Action to select a tafsir author
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter'**
  String get selectReciter;

  /// Hint text for tafsir author selection
  ///
  /// In en, this message translates to:
  /// **'Tap card to browse • Tap select button to choose default'**
  String get browseAndSelectReciterHint;

  /// Badge for currently selected tafsir author
  ///
  /// In en, this message translates to:
  /// **'Default reciter'**
  String get defaultReciter;

  /// Badge for available reciter
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// Snackbar when user selects a tafsir author
  ///
  /// In en, this message translates to:
  /// **'{name} is now the default reciter'**
  String selectedAsDefaultReciter(String name);

  /// Title for surah audio downloads page
  ///
  /// In en, this message translates to:
  /// **'Audio Downloads'**
  String get audioDownloads;

  /// Message when no tafsir author chosen
  ///
  /// In en, this message translates to:
  /// **'No reciter selected'**
  String get noReciterSelected;

  /// Generic change button label
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// Confirmation after deleting downloaded surah audio
  ///
  /// In en, this message translates to:
  /// **'{surahName} audio removed'**
  String surahAudioDeleted(String surahName);

  /// Shown when user tries to start a second download while one is active
  ///
  /// In en, this message translates to:
  /// **'Another download is already in progress. Please wait for it to finish.'**
  String get downloadInProgress;

  /// Shown when user tries to download the same surah while its download is in progress
  ///
  /// In en, this message translates to:
  /// **'This surah is already being downloaded.'**
  String get surahDownloadAlreadyInProgress;

  /// Label shown when a surah download is queued
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get queued;

  /// Snackbar shown when user tries to queue an already queued surah
  ///
  /// In en, this message translates to:
  /// **'This surah is already in the download queue.'**
  String get alreadyQueued;

  /// Tooltip or action label to retry a failed download
  ///
  /// In en, this message translates to:
  /// **'Retry download'**
  String get retryDownload;

  /// Tooltip or action label to delete a downloaded surah audio
  ///
  /// In en, this message translates to:
  /// **'Delete audio'**
  String get deleteAudioLabel;

  /// Title of the confirmation dialog when deleting a surah audio
  ///
  /// In en, this message translates to:
  /// **'Delete audio?'**
  String get confirmDeleteSurahAudioTitle;

  /// Body of the confirmation dialog when deleting a surah audio
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the audio for {surahName}? This action cannot be undone.'**
  String confirmDeleteSurahAudioMessage(String surahName);

  /// Label for the delete confirm button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Short generic message for failed queued download
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailedShort;

  /// Tooltip with queue position for a pending surah download
  ///
  /// In en, this message translates to:
  /// **'Queued (#{position})'**
  String queuePositionLabel(int position);

  /// Tooltip for playback mode button when looping is disabled
  ///
  /// In en, this message translates to:
  /// **'Playback mode: Off'**
  String get playbackModeOff;

  /// Tooltip for playback mode button when repeating the current track
  ///
  /// In en, this message translates to:
  /// **'Playback mode: Repeat one'**
  String get playbackModeRepeatOne;

  /// Tooltip for playback mode button when repeating the queue
  ///
  /// In en, this message translates to:
  /// **'Playback mode: Repeat all'**
  String get playbackModeRepeatAll;

  /// Tooltip for playback mode button when shuffle is active
  ///
  /// In en, this message translates to:
  /// **'Playback mode: Shuffle'**
  String get playbackModeShuffle;

  /// Title for mushaf surah picker
  ///
  /// In en, this message translates to:
  /// **'Select a surah'**
  String get selectSurah;

  /// Mushaf page number label
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageNumberLabel(int page);

  /// Loading text while a share video is being generated
  ///
  /// In en, this message translates to:
  /// **'Generating video...'**
  String get shareGeneratingVideo;

  /// Loading text while share content is being prepared
  ///
  /// In en, this message translates to:
  /// **'Preparing share content...'**
  String get sharePreparingContent;

  /// Tooltip for the previous verse navigation button
  ///
  /// In en, this message translates to:
  /// **'Previous verse'**
  String get previousVerse;

  /// Tooltip for the next verse navigation button
  ///
  /// In en, this message translates to:
  /// **'Next verse'**
  String get nextVerse;

  /// Juz number label shown in the mushaf app bar
  ///
  /// In en, this message translates to:
  /// **'Juz {juz}'**
  String juzLabel(int juz);

  /// Full hizb label shown in the mushaf bottom bar
  ///
  /// In en, this message translates to:
  /// **'Hizb {n}'**
  String hizbFull(int n);

  /// Quarter hizb label shown in the mushaf bottom bar
  ///
  /// In en, this message translates to:
  /// **'1/4 Hizb {n}'**
  String hizbOneQuarter(int n);

  /// Half hizb label shown in the mushaf bottom bar
  ///
  /// In en, this message translates to:
  /// **'1/2 Hizb {n}'**
  String hizbHalf(int n);

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlaying;

  /// No description provided for @collapsePlayer.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapsePlayer;

  /// No description provided for @previousSurah.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousSurah;

  /// No description provided for @nextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextSurah;

  /// No description provided for @rewind10s.
  ///
  /// In en, this message translates to:
  /// **'Rewind 10s'**
  String get rewind10s;

  /// No description provided for @forward10s.
  ///
  /// In en, this message translates to:
  /// **'Forward 10s'**
  String get forward10s;

  /// Three-quarter hizb label shown in the mushaf bottom bar
  ///
  /// In en, this message translates to:
  /// **'3/4 Hizb {n}'**
  String hizbThreeQuarter(int n);

  /// Settings menu item title for support page
  ///
  /// In en, this message translates to:
  /// **'Support the project'**
  String get supportProject;

  /// Settings menu item subtitle for support page
  ///
  /// In en, this message translates to:
  /// **'Help keep the app free and growing'**
  String get supportSubtitle;

  /// Title of the support/donation page
  ///
  /// In en, this message translates to:
  /// **'Support Wolof Quran'**
  String get supportPageTitle;

  /// Title shown on iOS while the Apple contribution is off
  ///
  /// In en, this message translates to:
  /// **'Support is unavailable on iOS'**
  String get supportUnavailableOnIosTitle;

  /// Body text shown on iOS while the Apple contribution is off
  ///
  /// In en, this message translates to:
  /// **'To comply with App Store policies, this support section is currently disabled on iOS.'**
  String get supportUnavailableOnIosBody;

  /// Body text shown on iOS above the button that opens the external support web page
  ///
  /// In en, this message translates to:
  /// **'All the information to support the project is on our web page, which opens in Safari.'**
  String get supportIosWebBody;

  /// Button label on iOS that opens the external support web page in Safari
  ///
  /// In en, this message translates to:
  /// **'Open the support page'**
  String get supportOpenWebPage;

  /// Body text of the iOS support page (in-app purchase)
  ///
  /// In en, this message translates to:
  /// **'Your contribution through Apple helps keep the app free.'**
  String get supportAppleBody;

  /// Purchase button on the iOS support page
  ///
  /// In en, this message translates to:
  /// **'Contribute {price}'**
  String supportContribute(String price);

  /// Purchase button label while the payment is in progress
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get supportProcessing;

  /// Footer under the purchase button on iOS
  ///
  /// In en, this message translates to:
  /// **'Payment securely processed by Apple.'**
  String get supportSecurePayment;

  /// Title of the thank-you view after a successful contribution
  ///
  /// In en, this message translates to:
  /// **'Thank you for your support!'**
  String get supportThankYouTitle;

  /// Body of the thank-you view after a successful contribution
  ///
  /// In en, this message translates to:
  /// **'Your contribution helps keep Wolof Quran free for everyone. Sharing the app with your loved ones is another great way to support it.'**
  String get supportThankYouBody;

  /// Shares the app: row of the settings, button on the thank-you view
  ///
  /// In en, this message translates to:
  /// **'Share the app'**
  String get supportShareApp;

  /// Subtitle of the row that shares the app, in the settings
  ///
  /// In en, this message translates to:
  /// **'Help someone close to you discover it'**
  String get shareAppSubtitle;

  /// What the row that shares the app does
  ///
  /// In en, this message translates to:
  /// **'Send the link'**
  String get shareAppValue;

  /// Text shared with the link to download the app
  ///
  /// In en, this message translates to:
  /// **'I use Wolof Quran to read and listen to the Quran with Wolof translation. Give it a try!'**
  String get supportShareText;

  /// Link on the thank-you view returning to the purchase button
  ///
  /// In en, this message translates to:
  /// **'Contribute again'**
  String get supportContributeAgain;

  /// Error when the store is not available
  ///
  /// In en, this message translates to:
  /// **'In-app purchases are not available on this device.'**
  String get supportIapUnavailable;

  /// Error when the product could not be loaded
  ///
  /// In en, this message translates to:
  /// **'The contribution is temporarily unavailable. Please try again later.'**
  String get supportProductUnavailable;

  /// Error when the purchase fails or is cancelled by the store
  ///
  /// In en, this message translates to:
  /// **'The payment could not be completed.'**
  String get supportPaymentFailed;

  /// Title for Wave payment section
  ///
  /// In en, this message translates to:
  /// **'Wave'**
  String get payWithWave;

  /// Title for PI SPI payment section
  ///
  /// In en, this message translates to:
  /// **'PI SPI'**
  String get piSpiPayment;

  /// Button label to copy PI SPI identifier
  ///
  /// In en, this message translates to:
  /// **'Copy ID'**
  String get copyId;

  /// Short value text shown on the support settings card
  ///
  /// In en, this message translates to:
  /// **'Jazaakumullaahu khairan'**
  String get supportValue;

  /// Audio without the recitation in Arabic: setting of a reciter, and label in the players
  ///
  /// In en, this message translates to:
  /// **'Wolof only'**
  String get wolofOnly;

  /// Audio with the recitation in Arabic, then its translation in Wolof
  ///
  /// In en, this message translates to:
  /// **'Arabic and Wolof'**
  String get arabicAndWolof;

  /// Explanation under the Wolof only setting
  ///
  /// In en, this message translates to:
  /// **'Listen to the translation without the recitation in Arabic'**
  String get wolofOnlyDescription;

  /// Tooltip of the button of the full-screen player
  ///
  /// In en, this message translates to:
  /// **'Change what you hear'**
  String get changeAudioContent;

  /// Option to play only the chosen verse
  ///
  /// In en, this message translates to:
  /// **'This verse'**
  String get playThisVerse;

  /// Button starting playback of a verse range, in Wolof only
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play 1 verse in Wolof} other{Play {count} verses in Wolof}}'**
  String playVersesCountWolof(int count);

  /// Tooltip and title of the sheet to play a range of verses
  ///
  /// In en, this message translates to:
  /// **'Play multiple verses'**
  String get playVerseRange;

  /// Default verse range option: from the current verse to the last verse of the surah
  ///
  /// In en, this message translates to:
  /// **'Until the end'**
  String get playUntilSurahEnd;

  /// Verse range option letting the user pick the first and last verse
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customVerseRange;

  /// Label above the first verse pickers of a verse range
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get rangeStartLabel;

  /// Label above the last verse pickers of a verse range
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get rangeEndLabel;

  /// Number of verses in a verse range
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse} other{{count} verses}}'**
  String versesCount(int count);

  /// Button starting playback of a verse range
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Play 1 verse} other{Play {count} verses}}'**
  String playVersesCount(int count);

  /// Subtitle of the verse range sheet
  ///
  /// In en, this message translates to:
  /// **'Continuous playback from {reference}'**
  String verseRangeSubtitle(String reference);

  /// Quick choice extending a custom verse range
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 verse} other{+{count} verses}}'**
  String addVersesChip(int count);

  /// Quick choice ending a custom verse range at the end of the surah
  ///
  /// In en, this message translates to:
  /// **'End of surah'**
  String get surahEndChip;

  /// Title of the picker for the first verse of a range
  ///
  /// In en, this message translates to:
  /// **'Choose the first verse'**
  String get chooseFirstVerse;

  /// Title of the picker for the last verse of a range
  ///
  /// In en, this message translates to:
  /// **'Choose the last verse'**
  String get chooseLastVerse;

  /// Hint of the surah search field in the verse range picker
  ///
  /// In en, this message translates to:
  /// **'Search a surah or a number'**
  String get searchSurahOrNumber;

  /// Abbreviated verse count of a surah
  ///
  /// In en, this message translates to:
  /// **'{count} v.'**
  String verseCountShort(int count);

  /// At the top of the quiz, when the app is in a language the quiz does not have yet
  ///
  /// In en, this message translates to:
  /// **'The quiz is only in French for now.'**
  String get quizLanguageNotice;

  /// In place of a quiz page that could not open, or when an answer could not be saved
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again in a moment.'**
  String get quizProblem;

  /// Home tile that opens the quiz
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get quizTile;

  /// Title of the reading goals screen and home tile
  ///
  /// In en, this message translates to:
  /// **'My goals'**
  String get readingGoals;

  /// Subtitle of the reading goals home tile
  ///
  /// In en, this message translates to:
  /// **'Plan your Khatm'**
  String get readingGoalsSubtitle;

  /// Button and title to create a reading goal
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get newReadingGoal;

  /// Title when editing a reading goal
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editReadingGoal;

  /// Tab listing goals currently being read
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get readingGoalsOngoing;

  /// Tab listing goals that start later
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get readingGoalsPlanned;

  /// Tab listing completed and abandoned goals
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get readingGoalsFinished;

  /// Empty state title of the reading goals screen
  ///
  /// In en, this message translates to:
  /// **'No reading goal yet'**
  String get noReadingGoalsTitle;

  /// Empty state description of the reading goals screen
  ///
  /// In en, this message translates to:
  /// **'Plan a Khatm at your own pace: pick a duration and the app tells you how many pages to read each day.'**
  String get noReadingGoalsDescription;

  /// Empty state of a reading goals tab
  ///
  /// In en, this message translates to:
  /// **'Nothing here for now'**
  String get noReadingGoalsInSection;

  /// Call to action creating the first reading goal
  ///
  /// In en, this message translates to:
  /// **'Create a goal'**
  String get createReadingGoal;

  /// Opens the mushaf at the next page of a goal
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// Short progress of a goal
  ///
  /// In en, this message translates to:
  /// **'{validated}/{total} pages'**
  String readingProgressLabel(int validated, int total);

  /// Long progress of a goal
  ///
  /// In en, this message translates to:
  /// **'{validated} pages read out of {total}'**
  String readingValidatedOf(int validated, int total);

  /// A percentage
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String percentValue(int percent);

  /// Pages read today against the daily target
  ///
  /// In en, this message translates to:
  /// **'Today: {read}/{target} pages'**
  String readingTodayProgress(int read, int target);

  /// Shown when the daily target is met
  ///
  /// In en, this message translates to:
  /// **'Today\'s goal reached ✓'**
  String get readingTodayDone;

  /// Pages still to read to meet today's target
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page left today} other{{count} pages left today}}'**
  String readingRemainingToday(int count);

  /// Days until the goal end date, today included
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String readingDaysLeft(int count);

  /// End date of a goal
  ///
  /// In en, this message translates to:
  /// **'Ends on {date}'**
  String readingEndsOn(String date);

  /// Start date of a planned goal
  ///
  /// In en, this message translates to:
  /// **'Starts on {date}'**
  String readingStartsOn(String date);

  /// Pages read beyond the planned pace
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page ahead} other{{count} pages ahead}}'**
  String readingPaceAhead(int count);

  /// Pages missing compared to the planned pace
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page behind} other{{count} pages behind}}'**
  String readingPaceBehind(int count);

  /// Progress matches the planned pace
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get readingPaceOnTrack;

  /// Goal status
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get readingStatusActive;

  /// Goal status
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get readingStatusPaused;

  /// Goal status
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get readingStatusPlanned;

  /// Goal status
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get readingStatusCompleted;

  /// Goal status: end date passed without completion
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get readingStatusExpired;

  /// Goal status
  ///
  /// In en, this message translates to:
  /// **'Abandoned'**
  String get readingStatusAbandoned;

  /// Badge of the goal tracked while reading
  ///
  /// In en, this message translates to:
  /// **'Followed in the Mushaf'**
  String get readingGoalFollowed;

  /// Makes a goal the one tracked in the mushaf
  ///
  /// In en, this message translates to:
  /// **'Follow this goal'**
  String get followGoal;

  /// Goal menu action
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameGoal;

  /// Goal menu action
  ///
  /// In en, this message translates to:
  /// **'Change end date'**
  String get changeEndDate;

  /// Goal menu action
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseGoal;

  /// Goal menu action
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeGoal;

  /// Goal menu action
  ///
  /// In en, this message translates to:
  /// **'Abandon'**
  String get abandonGoal;

  /// Goal menu action
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteGoal;

  /// Goal menu action creating a goal with the same settings
  ///
  /// In en, this message translates to:
  /// **'Duplicate goal'**
  String get duplicateGoal;

  /// Goal menu action for a finished goal
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivateGoal;

  /// Action on an expired goal to pick a new end date
  ///
  /// In en, this message translates to:
  /// **'Extend'**
  String get extendGoal;

  /// Confirmation dialog title
  ///
  /// In en, this message translates to:
  /// **'Delete this goal?'**
  String get deleteGoalConfirmTitle;

  /// Confirmation dialog body
  ///
  /// In en, this message translates to:
  /// **'Its progress and history will be lost. This cannot be undone.'**
  String get deleteGoalConfirmBody;

  /// Confirmation dialog title
  ///
  /// In en, this message translates to:
  /// **'Abandon this goal?'**
  String get abandonGoalConfirmTitle;

  /// Confirmation dialog body
  ///
  /// In en, this message translates to:
  /// **'Its progress is kept and you can reactivate it later.'**
  String get abandonGoalConfirmBody;

  /// Generic confirmation button
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Title of the sheet validating pages read elsewhere
  ///
  /// In en, this message translates to:
  /// **'Mark pages as read'**
  String get markPagesRead;

  /// Mark pages mode: everything up to a page
  ///
  /// In en, this message translates to:
  /// **'Up to a page'**
  String get untilPageMode;

  /// Mark pages mode: from one page to another
  ///
  /// In en, this message translates to:
  /// **'Page range'**
  String get pageRangeMode;

  /// Explanation under the until-page mode
  ///
  /// In en, this message translates to:
  /// **'Marks every unread page up to this point.'**
  String get untilPageHint;

  /// Label of the first page field
  ///
  /// In en, this message translates to:
  /// **'From page'**
  String get fromPageLabel;

  /// Label of the last page field
  ///
  /// In en, this message translates to:
  /// **'To page'**
  String get toPageLabel;

  /// Label of a page number field
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get pageFieldLabel;

  /// Preview before confirming a manual validation
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new page to mark} =1{1 page will be marked as read} other{{count} pages will be marked as read}}'**
  String pagesToMarkSummary(int count);

  /// Pages of the selection that are already validated
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 already read} other{{count} already read}}'**
  String pagesAlreadyRead(int count);

  /// Confirms a manual validation
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markAsRead;

  /// Snackbar after a manual validation
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page marked as read} other{{count} pages marked as read}}'**
  String pagesMarked(int count);

  /// Snackbar action reverting the last validation
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Validation error of a page field
  ///
  /// In en, this message translates to:
  /// **'Enter a page between 1 and {total}'**
  String invalidPage(int total);

  /// Label of the goal name field
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get goalName;

  /// Hint of the goal name field
  ///
  /// In en, this message translates to:
  /// **'e.g. Khatm Ramadan'**
  String get goalNameHint;

  /// Name suggested for a new goal
  ///
  /// In en, this message translates to:
  /// **'Khatm {number}'**
  String defaultGoalName(int number);

  /// Section of the goal form
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get goalDuration;

  /// Duration chip
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String durationDays(int count);

  /// Unit shown next to a large day count in the custom duration card
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day} other{days}}'**
  String daysUnit(int count);

  /// Duration chip opening a number field
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customDuration;

  /// Duration chip opening a date picker
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get pickEndDate;

  /// Section of the goal form
  ///
  /// In en, this message translates to:
  /// **'Starting point'**
  String get goalStartPoint;

  /// Starting point option
  ///
  /// In en, this message translates to:
  /// **'Beginning of the Quran'**
  String get startFromBeginning;

  /// Starting point option: last page opened in the mushaf
  ///
  /// In en, this message translates to:
  /// **'Current page'**
  String get startFromCurrentPage;

  /// Starting point option
  ///
  /// In en, this message translates to:
  /// **'Chosen page'**
  String get startFromChosenPage;

  /// Section of the goal form
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get goalStartDate;

  /// Start date option
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Opens a date picker
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get chooseDate;

  /// Title of the recap step
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get goalSummary;

  /// Recap row
  ///
  /// In en, this message translates to:
  /// **'Pages to read'**
  String get pagesToRead;

  /// Recap row
  ///
  /// In en, this message translates to:
  /// **'About {pages} pages per day'**
  String averagePerDay(String pages);

  /// Final button of the creation form
  ///
  /// In en, this message translates to:
  /// **'Create the goal'**
  String get goalCreate;

  /// Final button of the edit form
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get goalSave;

  /// Goes from the form to the recap
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextStep;

  /// Header of the home card showing the followed goal
  ///
  /// In en, this message translates to:
  /// **'Reading in progress'**
  String get homeReadingTitle;

  /// Link from the home card to the goals screen
  ///
  /// In en, this message translates to:
  /// **'All goals'**
  String get seeAllGoals;

  /// Title of the surah picker used to pick a page
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get chooseSurah;

  /// Next page to read in a goal
  ///
  /// In en, this message translates to:
  /// **'Resume at page {page}'**
  String resumeAtPage(int page);

  /// Start and end dates of a goal
  ///
  /// In en, this message translates to:
  /// **'{start} → {end}'**
  String goalDates(String start, String end);

  /// Completion date of a goal
  ///
  /// In en, this message translates to:
  /// **'Completed on {date}'**
  String completedOn(String date);

  /// Mushaf mode where no goal is tracked
  ///
  /// In en, this message translates to:
  /// **'Free reading'**
  String get freeReading;

  /// Subtitle of the free reading option
  ///
  /// In en, this message translates to:
  /// **'Browse the Mushaf without a goal. The pages you read count in “My reading”.'**
  String get freeReadingDescription;

  /// Title of the Mushaf reading actions sheet
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get readingActions;

  /// Mushaf action
  ///
  /// In en, this message translates to:
  /// **'Mark this page as read'**
  String get markThisPageRead;

  /// Mushaf action on an already validated page
  ///
  /// In en, this message translates to:
  /// **'Remove validation'**
  String get unmarkThisPage;

  /// Mushaf action validating every unread page up to the current one
  ///
  /// In en, this message translates to:
  /// **'I read until here'**
  String get readUntilHere;

  /// Confirmation of the read-until-here action
  ///
  /// In en, this message translates to:
  /// **'Mark pages {from} to {to} as read in “{goal}”?'**
  String readUntilHereConfirm(int from, int to, String goal);

  /// Shown when read-until-here has nothing to add
  ///
  /// In en, this message translates to:
  /// **'Every page up to here is already read.'**
  String get readUntilHereNothing;

  /// Mushaf action opening the page range sheet
  ///
  /// In en, this message translates to:
  /// **'Mark several pages'**
  String get markSeveralPages;

  /// Mushaf action opening the goals screen
  ///
  /// In en, this message translates to:
  /// **'View my progress'**
  String get viewProgress;

  /// Mushaf action opening the goal switcher
  ///
  /// In en, this message translates to:
  /// **'Switch goal'**
  String get switchGoal;

  /// Subtitle of the goal switcher sheet
  ///
  /// In en, this message translates to:
  /// **'Its last reading position will be restored.'**
  String get switchGoalSubtitle;

  /// Mushaf action leaving the tracked goal
  ///
  /// In en, this message translates to:
  /// **'Switch to free reading'**
  String get switchToFreeReading;

  /// Mushaf action from free reading
  ///
  /// In en, this message translates to:
  /// **'Follow a goal'**
  String get followAGoal;

  /// Snackbar when a page was left before the tracking threshold
  ///
  /// In en, this message translates to:
  /// **'Page {page} not counted — read too briefly'**
  String pageNotCounted(int page);

  /// Snackbar after a manual single page validation
  ///
  /// In en, this message translates to:
  /// **'Page {page} marked as read'**
  String pageMarkedRead(int page);

  /// Snackbar when a goal reaches 100%
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah! “{name}” is complete.'**
  String goalCompletedToast(String name);

  /// Settings entry
  ///
  /// In en, this message translates to:
  /// **'Reading tracking'**
  String get readingTrackingSettings;

  /// Settings entry subtitle
  ///
  /// In en, this message translates to:
  /// **'Automatic page validation in the Mushaf'**
  String get readingTrackingSubtitle;

  /// Toggle label
  ///
  /// In en, this message translates to:
  /// **'Automatic reading tracking'**
  String get autoTracking;

  /// Toggle description
  ///
  /// In en, this message translates to:
  /// **'A page counts as read, in the followed goal or in free reading, after staying on it for the minimum time. You can always mark pages by hand.'**
  String get autoTrackingDescription;

  /// Threshold section label
  ///
  /// In en, this message translates to:
  /// **'Minimum time per page'**
  String get autoTrackingThreshold;

  /// Seconds, abbreviated
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String secondsShort(int count);

  /// Setting value
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// Setting value
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// Compact daily quota in the Mushaf bottom bar
  ///
  /// In en, this message translates to:
  /// **'Today {read}/{target}'**
  String todayShort(int read, int target);

  /// Compact daily quota reached, Mushaf bottom bar
  ///
  /// In en, this message translates to:
  /// **'Today\'s goal reached ✓'**
  String get todayDoneShort;

  /// Short snackbar action validating one page
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markReadShort;

  /// Pages read in a row from the goal start
  ///
  /// In en, this message translates to:
  /// **'Continuous progress up to page {page}'**
  String continuousProgressLabel(int page);

  /// Detail header when nothing is validated
  ///
  /// In en, this message translates to:
  /// **'No page read yet'**
  String get readingNotStarted;

  /// Detail today card
  ///
  /// In en, this message translates to:
  /// **'Target: {count} pages'**
  String todayTarget(int count);

  /// Detail today card
  ///
  /// In en, this message translates to:
  /// **'Read: {count} pages'**
  String todayRead(int count);

  /// Detail today card
  ///
  /// In en, this message translates to:
  /// **'About {pages} pages per day until the end'**
  String recommendedPace(String pages);

  /// Title of the pages map
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pagesSectionTitle;

  /// Pages map legend
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get legendRead;

  /// Pages map legend
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get legendUnread;

  /// Pages map legend: unread page before a read one
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get legendSkipped;

  /// Detail section listing skipped pages
  ///
  /// In en, this message translates to:
  /// **'Missing pages'**
  String get missingPages;

  /// Detail section when there is no gap
  ///
  /// In en, this message translates to:
  /// **'No skipped page.'**
  String get noMissingPages;

  /// A page range
  ///
  /// In en, this message translates to:
  /// **'Pages {from}–{to}'**
  String pageRangeLabel(int from, int to);

  /// Detail section: pages per day
  ///
  /// In en, this message translates to:
  /// **'Reading history'**
  String get historyTitle;

  /// History row with nothing read
  ///
  /// In en, this message translates to:
  /// **'No page'**
  String get noPagesThatDay;

  /// Number of pages
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pagesCount(int count);

  /// Detail section: validation journal
  ///
  /// In en, this message translates to:
  /// **'Validations'**
  String get journalTitle;

  /// Empty journal
  ///
  /// In en, this message translates to:
  /// **'No validation yet.'**
  String get noValidations;

  /// Journal entry source
  ///
  /// In en, this message translates to:
  /// **'automatic'**
  String get validationSourceAuto;

  /// Journal entry source
  ///
  /// In en, this message translates to:
  /// **'manual'**
  String get validationSourceManual;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get actionPage;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Page range'**
  String get actionRange;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Read until here'**
  String get actionReadUntil;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get actionJuz;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get actionHizb;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get actionSurah;

  /// Journal action
  ///
  /// In en, this message translates to:
  /// **'Validation removed'**
  String get actionUnmark;

  /// Opens the section sheet
  ///
  /// In en, this message translates to:
  /// **'Mark Juz / Hizb / Surah'**
  String get markSection;

  /// Section type
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get sectionJuz;

  /// Section type
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get sectionHizb;

  /// Section type
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get sectionSurah;

  /// Shared boundary page note
  ///
  /// In en, this message translates to:
  /// **'Page {page} also holds the end of the previous section. Untick it if you did not read it entirely.'**
  String sharedPagePrevious(int page);

  /// Shared boundary page note
  ///
  /// In en, this message translates to:
  /// **'Page {page} also holds the start of the next section. Untick it if you did not read it entirely.'**
  String sharedPageNext(int page);

  /// Checkbox for a shared page
  ///
  /// In en, this message translates to:
  /// **'Include page {page}'**
  String includePage(int page);

  /// Range and page count of a section
  ///
  /// In en, this message translates to:
  /// **'{range} · {count}'**
  String sectionPagesSummary(String range, String count);

  /// Confirm button of the section sheet
  ///
  /// In en, this message translates to:
  /// **'Mark {name} as read'**
  String markSectionConfirm(String name);

  /// Stats page title
  ///
  /// In en, this message translates to:
  /// **'My reading'**
  String get statsTitle;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Pages read'**
  String get statTotalPages;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Khatm completed'**
  String get statKhatmCompleted;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get statCurrentStreak;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Best streak'**
  String get statBestStreak;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Average per day (30 d)'**
  String get statAverage;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Best day'**
  String get statBestDay;

  /// Stats tile
  ///
  /// In en, this message translates to:
  /// **'Active reading time'**
  String get statReadingTime;

  /// Chart period chip
  ///
  /// In en, this message translates to:
  /// **'{count} d'**
  String periodDays(int count);

  /// Chart title
  ///
  /// In en, this message translates to:
  /// **'Pages per day'**
  String get chartTitle;

  /// Under the link to the reading figures, in the Mushaf
  ///
  /// In en, this message translates to:
  /// **'The pages you read, day by day'**
  String get statsSubtitle;

  /// Pages read today without a goal, in the Mushaf
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page today} other{{count} pages today}}'**
  String freePagesToday(int count);

  /// Pages read today, goals and free reading
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing yet} =1{1 page} other{{count} pages}}'**
  String statTodayPages(int count);

  /// Pages of the day read in the goals
  ///
  /// In en, this message translates to:
  /// **'{count} in your goals'**
  String statInGoals(int count);

  /// Pages of the day read without a goal
  ///
  /// In en, this message translates to:
  /// **'{count} in free reading'**
  String statInFreeReading(int count);

  /// Stats section
  ///
  /// In en, this message translates to:
  /// **'By goal'**
  String get byGoalTitle;

  /// Stats section
  ///
  /// In en, this message translates to:
  /// **'Completed Khatm'**
  String get completedKhatmTitle;

  /// Stats empty state
  ///
  /// In en, this message translates to:
  /// **'Read a few pages of the Mushaf and your performance will appear here.'**
  String get noStatsYet;

  /// Duration
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String hoursMinutes(int hours, int minutes);

  /// Duration
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesOnly(int minutes);

  /// Neutral closing line of the stats page
  ///
  /// In en, this message translates to:
  /// **'Keep going at your own pace.'**
  String get encouragement;

  /// Per-goal reminder toggle
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get reminderDaily;

  /// Per-goal reminder time
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// Explanation under the per-goal reminder settings
  ///
  /// In en, this message translates to:
  /// **'A reminder is sent at this time as long as the day\'s quota is not reached.'**
  String get reminderSheetHint;

  /// Goal menu action opening the reminder settings
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get setReminder;

  /// Global reminders toggle
  ///
  /// In en, this message translates to:
  /// **'Reading reminders'**
  String get remindersGlobal;

  /// Global reminders toggle description
  ///
  /// In en, this message translates to:
  /// **'Allow reminders for the goals that ask for one. Nothing is sent once the day\'s quota is reached.'**
  String get remindersGlobalDescription;

  /// Shown when the notification permission is refused
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for the app. Enable them in the phone settings to receive reminders.'**
  String get reminderPermissionDenied;

  /// Notification title
  ///
  /// In en, this message translates to:
  /// **'Your reading for today'**
  String get reminderTitle;

  /// Notification body for one goal
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page left for “{goal}”.} other{{count} pages left for “{goal}”.}}'**
  String reminderBodySingle(int count, String goal);

  /// Notification body when several goals share the time
  ///
  /// In en, this message translates to:
  /// **'{count} goals are waiting for your reading.'**
  String reminderBodyMulti(int count);

  /// Completion sheet title
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah!'**
  String get goalCompletedTitle;

  /// Completion sheet body
  ///
  /// In en, this message translates to:
  /// **'You have completed your reading of the Quran.'**
  String get goalCompletedBody;

  /// Completion sheet row
  ///
  /// In en, this message translates to:
  /// **'Actual duration: {days}'**
  String actualDuration(String days);

  /// Completion sheet action
  ///
  /// In en, this message translates to:
  /// **'New Khatm'**
  String get startNewKhatm;

  /// Completion sheet action
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get viewHistory;

  /// One-time hint title in the Mushaf
  ///
  /// In en, this message translates to:
  /// **'Track your reading'**
  String get readingGoalsHintTitle;

  /// One-time hint body
  ///
  /// In en, this message translates to:
  /// **'Create a goal to know each day how many pages to read, and validate your progress right here in the Mushaf.'**
  String get readingGoalsHintBody;

  /// Dismisses the hint
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// Short button label opening the mark pages sheet
  ///
  /// In en, this message translates to:
  /// **'Mark pages'**
  String get markPagesShort;

  /// Short button label opening the section sheet
  ///
  /// In en, this message translates to:
  /// **'Mark a section'**
  String get markSectionShort;

  /// Stats tile label with the date
  ///
  /// In en, this message translates to:
  /// **'Best day · {date}'**
  String statBestDayOn(String date);

  /// Read-until-here confirmation for one page
  ///
  /// In en, this message translates to:
  /// **'Mark page {page} as read in “{goal}”?'**
  String readUntilHereConfirmSingle(int page, String goal);

  /// Verse count next to a surah name
  ///
  /// In en, this message translates to:
  /// **'{count} ayah'**
  String surahAyahCount(int count);

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalLabel;

  /// No description provided for @lastPageReadTag.
  ///
  /// In en, this message translates to:
  /// **'last page read'**
  String get lastPageReadTag;

  /// Subtitle of the mark pages sheet
  ///
  /// In en, this message translates to:
  /// **'Last page read: {page}'**
  String lastPageReadLabel(int page);

  /// No description provided for @readUntilHereSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Validate every page up to this one'**
  String get readUntilHereSubtitle;

  /// No description provided for @markSeveralPagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Up to a page, or a range'**
  String get markSeveralPagesSubtitle;

  /// No description provided for @markSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Validate by unit'**
  String get markSectionSubtitle;

  /// No description provided for @viewProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics and days left'**
  String get viewProgressSubtitle;

  /// No description provided for @followAGoalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Resume an ongoing khatm'**
  String get followAGoalSubtitle;

  /// No description provided for @newGoalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a duration and a starting point'**
  String get newGoalSubtitle;

  /// No description provided for @freeReadingShort.
  ///
  /// In en, this message translates to:
  /// **'Browse the Mushaf without a goal.'**
  String get freeReadingShort;

  /// Shown next to the big page number
  ///
  /// In en, this message translates to:
  /// **'page of {total}'**
  String pageOfTotal(int total);

  /// No description provided for @juzEndChip.
  ///
  /// In en, this message translates to:
  /// **'End of juz'**
  String get juzEndChip;

  /// No description provided for @hizbEndChip.
  ///
  /// In en, this message translates to:
  /// **'End of hizb'**
  String get hizbEndChip;

  /// Size of the selected page range
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page in range} other{{count} pages in range}}'**
  String pagesInRange(int count);

  /// No description provided for @rangeInverted.
  ///
  /// In en, this message translates to:
  /// **'Reversed range — no new page to mark.'**
  String get rangeInverted;

  /// No description provided for @customDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom duration'**
  String get customDurationLabel;

  /// Average pages per day, short
  ///
  /// In en, this message translates to:
  /// **'~{pages} pages/day'**
  String pagesPerDayApprox(String pages);

  /// No description provided for @chooseShort.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get chooseShort;

  /// No description provided for @pickEndDateAction.
  ///
  /// In en, this message translates to:
  /// **'Choose an end date'**
  String get pickEndDateAction;

  /// Label of the home card showing a random verse
  ///
  /// In en, this message translates to:
  /// **'Verse of the day'**
  String get verseOfTheDay;

  /// Short button label that plays a verse
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listenAction;

  /// Tooltip of the button that draws another verse of the day
  ///
  /// In en, this message translates to:
  /// **'Another verse'**
  String get anotherVerse;

  /// Greeting on the home banner shown during Ramadan
  ///
  /// In en, this message translates to:
  /// **'Ramadan Mubarak'**
  String get ramadanGreeting;

  /// Line under the Ramadan greeting on the home banner
  ///
  /// In en, this message translates to:
  /// **'The month of the Quran'**
  String get ramadanTagline;

  /// Settings switch shown during Ramadan to keep or leave the seasonal look
  ///
  /// In en, this message translates to:
  /// **'Ramadan theme'**
  String get ramadanTheme;

  /// Explains the Ramadan theme switch in the settings
  ///
  /// In en, this message translates to:
  /// **'Dress the app in the colors of Ramadan'**
  String get ramadanThemeSubtitle;

  /// Banner line during the daytime of a day of fasting
  ///
  /// In en, this message translates to:
  /// **'Day {day} of Ramadan'**
  String ramadanDay(int day);

  /// Banner line between nightfall and dawn; night N starts on the evening of day N-1
  ///
  /// In en, this message translates to:
  /// **'Night {night} of Ramadan'**
  String ramadanNight(int night);

  /// Banner line during the day before an odd night of the last ten
  ///
  /// In en, this message translates to:
  /// **'Tonight: night {night}'**
  String ramadanTonight(int night);

  /// Banner line on the eve of Ramadan
  ///
  /// In en, this message translates to:
  /// **'Ramadan begins tonight'**
  String get ramadanStartsTonight;

  /// Banner tagline from the 21st night
  ///
  /// In en, this message translates to:
  /// **'The last ten nights'**
  String get ramadanLastTenNights;

  /// Banner greeting during the Korité (Eid al-Fitr)
  ///
  /// In en, this message translates to:
  /// **'Eid Mubarak'**
  String get eidGreeting;

  /// Banner tagline during the Korité
  ///
  /// In en, this message translates to:
  /// **'A blessed Eid to you and your loved ones'**
  String get eidTagline;

  /// Button of the Ramadan banner that opens the choice of the first day of fasting
  ///
  /// In en, this message translates to:
  /// **'Adjust the date'**
  String get ramadanAdjustDate;

  /// Title of the sheet where the user picks their first day of fasting
  ///
  /// In en, this message translates to:
  /// **'Start of your Ramadan'**
  String get ramadanStartTitle;

  /// Question under the title of the sheet where the user picks their first day of fasting
  ///
  /// In en, this message translates to:
  /// **'Which day did your community begin fasting?'**
  String get ramadanStartSubtitle;

  /// Line of the start sheet preview above what today becomes with the start chosen
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String ramadanStartToday(String date);

  /// Start sheet preview when today falls outside the month with the start chosen
  ///
  /// In en, this message translates to:
  /// **'Outside Ramadan'**
  String get ramadanStartOutside;

  /// Note under the preview of the start sheet
  ///
  /// In en, this message translates to:
  /// **'The days and nights of the app follow this choice. You can change it at any time.'**
  String get ramadanStartNote;

  /// Settings row opening the choice of the first day of fasting
  ///
  /// In en, this message translates to:
  /// **'Start of Ramadan'**
  String get ramadanStartSetting;

  /// Button of the Ramadan banner opening a reading goal prefilled to finish the Quran by the end of the month
  ///
  /// In en, this message translates to:
  /// **'Start my Khatm'**
  String get ramadanStartKhatm;

  /// Default name of the reading goal created from the Ramadan banner
  ///
  /// In en, this message translates to:
  /// **'Ramadan Khatm'**
  String get ramadanKhatmName;

  /// Share card background offered first during Ramadan: the night sky of the season
  ///
  /// In en, this message translates to:
  /// **'Ramadan night'**
  String get shareBgRamadan;

  /// Button and dialog title: jump straight to a verse number in the open surah
  ///
  /// In en, this message translates to:
  /// **'Go to verse'**
  String get goToVerse;

  /// Label of the verse number field in the go-to-verse dialog
  ///
  /// In en, this message translates to:
  /// **'Verse number (1 to {max})'**
  String goToVerseField(int max);

  /// Error under the verse number field
  ///
  /// In en, this message translates to:
  /// **'Enter a number between 1 and {max}'**
  String goToVerseInvalid(int max);

  /// Title of the dialog opened from the page number of the Mushaf
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get goToPage;

  /// Label of the page number field in the go-to-page dialog
  ///
  /// In en, this message translates to:
  /// **'Page number (1 to {max})'**
  String goToPageField(int max);

  /// Confirm button of the go-to-verse dialog
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get goToVerseConfirm;

  /// A single verse, as in a search shortcut to it
  ///
  /// In en, this message translates to:
  /// **'Verse {number}'**
  String verseLabel(int number);

  /// Hint on the empty search screen explaining verse references
  ///
  /// In en, this message translates to:
  /// **'Tip: type a reference such as 2:255 or Baqara 255 to open a verse directly.'**
  String get searchReferenceHint;

  /// Tappable field in the surah header that opens the go-to-verse dialog
  ///
  /// In en, this message translates to:
  /// **'Go to a verse (1 to {max})'**
  String goToVerseHint(int max);

  /// Button of a surah page: goes to the list of surahs
  ///
  /// In en, this message translates to:
  /// **'List of surahs'**
  String get surahList;

  /// Message when the surahs menu opens the surah where the reading stopped
  ///
  /// In en, this message translates to:
  /// **'Resumed at verse {number}'**
  String resumedAtVerse(int number);

  /// Button of a surah page: opens the menu with the display modes and the Quran settings
  ///
  /// In en, this message translates to:
  /// **'Display and settings'**
  String get displayAndSettings;

  /// Button of a surah page while it is heard: brings each verse on screen as it is recited
  ///
  /// In en, this message translates to:
  /// **'Follow the recitation'**
  String get followVerses;

  /// Button of a surah page while it is heard: the page no longer moves by itself
  ///
  /// In en, this message translates to:
  /// **'Stop following'**
  String get stopFollowingVerses;

  /// Download prompt shown when sharing a verse video without the surah audio on the device
  ///
  /// In en, this message translates to:
  /// **'The video needs the recitation of this surah, which is not downloaded yet. Download it now to create the video.'**
  String get shareVideoNeedsAudio;

  /// Button once the surah audio is downloaded: goes on to build the verse video
  ///
  /// In en, this message translates to:
  /// **'Create the video'**
  String get shareVideoCreate;

  /// No description provided for @dailyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Your daily reminder'**
  String get dailyReminderTitle;

  /// No description provided for @dailyReminderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminder unavailable'**
  String get dailyReminderUnavailable;

  /// No description provided for @dailyReminderInvocationsTab.
  ///
  /// In en, this message translates to:
  /// **'Invocations'**
  String get dailyReminderInvocationsTab;

  /// Tab of the reminder feed listing the reminders
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderTabReminders;

  /// Title of the list of invocations
  ///
  /// In en, this message translates to:
  /// **'Invocations of the Quran'**
  String get reminderInvocationsTitle;

  /// Filter chip showing every invocation, with their number
  ///
  /// In en, this message translates to:
  /// **'All · {count}'**
  String reminderAll(int count);

  /// Empty state of the reminder feed or list
  ///
  /// In en, this message translates to:
  /// **'Nothing to show yet.'**
  String get reminderEmpty;

  /// Button playing the recitation of the reminder verses
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get reminderListen;

  /// Button stopping the recitation of the reminder
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get reminderStop;

  /// Button opening the Wolof tafsir of the reminder verses
  ///
  /// In en, this message translates to:
  /// **'Wolof tafsir'**
  String get reminderTafsir;

  /// Action keeping a reminder or invocation in My reminders
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get reminderKeep;

  /// State of a kept reminder; tapping removes it
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get reminderKept;

  /// Action sharing a reminder as an image
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reminderShare;

  /// Action opening the verse in the Quran reader
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get reminderQuran;

  /// Close button of the reminder feed
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reminderClose;

  /// Hint at the bottom of a reminder card announcing the next card
  ///
  /// In en, this message translates to:
  /// **'Swipe up · {theme} · {reference}'**
  String reminderNextHint(String theme, String reference);

  /// Hint at the bottom of the last reminder card
  ///
  /// In en, this message translates to:
  /// **'That was the last card'**
  String get reminderLastHint;

  /// Message when the recitation of a reminder cannot be downloaded
  ///
  /// In en, this message translates to:
  /// **'The recitation is not available right now. Check your connection.'**
  String get reminderRecitationUnavailable;

  /// Button on an invocation that is only part of its verse
  ///
  /// In en, this message translates to:
  /// **'See the full verse'**
  String get reminderSeeFullVerse;

  /// Title of the sheet showing the whole verse of an invocation
  ///
  /// In en, this message translates to:
  /// **'Full verse · {reference}'**
  String reminderFullVerseTitle(String reference);

  /// Other places of the same invocation
  ///
  /// In en, this message translates to:
  /// **'Also in {references}'**
  String reminderAlsoIn(String references);

  /// Position of an invocation within its theme
  ///
  /// In en, this message translates to:
  /// **'{index} / {total} · {theme}'**
  String reminderCounter(int index, int total, String theme);

  /// Title of the screen showing one invocation
  ///
  /// In en, this message translates to:
  /// **'Invocation'**
  String get reminderInvocationTitle;

  /// Hint at the bottom of an invocation card
  ///
  /// In en, this message translates to:
  /// **'Swipe for the next invocation of the theme'**
  String get reminderSwipeInvocation;

  /// Title of the list of kept reminders and invocations
  ///
  /// In en, this message translates to:
  /// **'My reminders'**
  String get reminderMine;

  /// Number of kept reminders and invocations
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No verse kept} =1{1 verse kept} other{{count} verses kept}}'**
  String reminderKeptCount(int count);

  /// Empty state of My reminders
  ///
  /// In en, this message translates to:
  /// **'Keep a reminder or an invocation with the heart to find it here.'**
  String get reminderNoFavorites;

  /// Action removing a kept card
  ///
  /// In en, this message translates to:
  /// **'Remove from My reminders'**
  String get reminderRemove;

  /// Title of the tafsir sheet of a reminder
  ///
  /// In en, this message translates to:
  /// **'Tafsir in Wolof'**
  String get reminderTafsirTitle;

  /// Explanation in the tafsir sheet
  ///
  /// In en, this message translates to:
  /// **'The tafsir first recites the verse in Arabic, then explains it in Wolof.'**
  String get reminderTafsirHint;

  /// Explanation in the tafsir sheet when the reciter is heard in Wolof only
  ///
  /// In en, this message translates to:
  /// **'The verse is explained in Wolof, without the recitation in Arabic.'**
  String get reminderTafsirHintWolof;

  /// Button opening the verses in the Quran reader
  ///
  /// In en, this message translates to:
  /// **'Open in the Quran'**
  String get reminderOpenInQuran;

  /// Title of the share screen of a reminder
  ///
  /// In en, this message translates to:
  /// **'Share this reminder'**
  String get reminderShareTitle;

  /// Title of the share screen of an invocation
  ///
  /// In en, this message translates to:
  /// **'Share this invocation'**
  String get reminderShareInvocationTitle;

  /// Header of the shared reminder image
  ///
  /// In en, this message translates to:
  /// **'A reminder from the Quran'**
  String get reminderShareHeader;

  /// Header of the shared invocation image
  ///
  /// In en, this message translates to:
  /// **'An invocation from the Quran'**
  String get reminderShareInvocationHeader;

  /// Button sharing the reminder image
  ///
  /// In en, this message translates to:
  /// **'Share the image'**
  String get reminderShareImage;

  /// Note under the share preview
  ///
  /// In en, this message translates to:
  /// **'The Google Play and App Store links are added to the share message.'**
  String get reminderShareLinksNote;

  /// Text sent with the shared reminder image
  ///
  /// In en, this message translates to:
  /// **'{title} · {reference}\nCoran Wolof, on Android: {android}\non iPhone: {ios}'**
  String reminderShareMessage(
    String title,
    String reference,
    String android,
    String ios,
  );

  /// Store names under the app name on the shared image
  ///
  /// In en, this message translates to:
  /// **'Google Play · App Store'**
  String get reminderStoresLine;

  /// Label of the reminder theme `savoir_et_reflexion`
  ///
  /// In en, this message translates to:
  /// **'Knowledge and reflection'**
  String get reminderThemeSavoirEtReflexion;

  /// Label of the reminder theme `foi_et_tawhid`
  ///
  /// In en, this message translates to:
  /// **'Faith and oneness'**
  String get reminderThemeFoiEtTawhid;

  /// Label of the reminder theme `esperance_et_reconfort`
  ///
  /// In en, this message translates to:
  /// **'Hope'**
  String get reminderThemeEsperanceEtReconfort;

  /// Label of the reminder theme `gratitude`
  ///
  /// In en, this message translates to:
  /// **'Gratitude'**
  String get reminderThemeGratitude;

  /// Label of the reminder theme `vie_et_au_dela`
  ///
  /// In en, this message translates to:
  /// **'This life and the hereafter'**
  String get reminderThemeVieEtAuDela;

  /// Label of the reminder theme `priere_et_adoration`
  ///
  /// In en, this message translates to:
  /// **'Prayer and worship'**
  String get reminderThemePriereEtAdoration;

  /// Label of the reminder theme `justice_et_honnetete`
  ///
  /// In en, this message translates to:
  /// **'Justice and honesty'**
  String get reminderThemeJusticeEtHonnetete;

  /// Label of the reminder theme `patience`
  ///
  /// In en, this message translates to:
  /// **'Patience'**
  String get reminderThemePatience;

  /// Label of the reminder theme `parole_et_comportement`
  ///
  /// In en, this message translates to:
  /// **'Speech and conduct'**
  String get reminderThemeParoleEtComportement;

  /// Label of the reminder theme `confiance_en_allah`
  ///
  /// In en, this message translates to:
  /// **'Trust in Allah'**
  String get reminderThemeConfianceEnAllah;

  /// Label of the reminder theme `invocation`
  ///
  /// In en, this message translates to:
  /// **'Invocation'**
  String get reminderThemeInvocation;

  /// Label of the reminder theme `repentir`
  ///
  /// In en, this message translates to:
  /// **'Repentance'**
  String get reminderThemeRepentir;

  /// Label of the reminder theme `parents_et_famille`
  ///
  /// In en, this message translates to:
  /// **'Parents and family'**
  String get reminderThemeParentsEtFamille;

  /// Label of the reminder theme `humilite`
  ///
  /// In en, this message translates to:
  /// **'Humility'**
  String get reminderThemeHumilite;

  /// Label of the reminder theme `misericorde_et_pardon`
  ///
  /// In en, this message translates to:
  /// **'Mercy and forgiveness'**
  String get reminderThemeMisericordeEtPardon;

  /// Label of the reminder theme `generosite`
  ///
  /// In en, this message translates to:
  /// **'Generosity'**
  String get reminderThemeGenerosite;

  /// Label of the reminder theme `protection`
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get reminderThemeProtection;

  /// Label of the reminder theme `pardon_et_misericorde`
  ///
  /// In en, this message translates to:
  /// **'Forgiveness and mercy'**
  String get reminderThemePardonEtMisericorde;

  /// Label of the reminder theme `aide_et_victoire`
  ///
  /// In en, this message translates to:
  /// **'Help and victory'**
  String get reminderThemeAideEtVictoire;

  /// Label of the reminder theme `guidance_et_fermete`
  ///
  /// In en, this message translates to:
  /// **'Guidance and steadfastness'**
  String get reminderThemeGuidanceEtFermete;

  /// Label of the reminder theme `famille_et_descendance`
  ///
  /// In en, this message translates to:
  /// **'Family and offspring'**
  String get reminderThemeFamilleEtDescendance;

  /// Label of the reminder theme `mort_et_au_dela`
  ///
  /// In en, this message translates to:
  /// **'Death and the hereafter'**
  String get reminderThemeMortEtAuDela;

  /// Label of the reminder theme `bien_ici_bas_et_au_dela`
  ///
  /// In en, this message translates to:
  /// **'Good here and hereafter'**
  String get reminderThemeBienIciBasEtAuDela;

  /// Label of the reminder theme `patience_et_epreuve`
  ///
  /// In en, this message translates to:
  /// **'Patience and trial'**
  String get reminderThemePatienceEtEpreuve;

  /// Label of the reminder theme `savoir_et_sagesse`
  ///
  /// In en, this message translates to:
  /// **'Knowledge and wisdom'**
  String get reminderThemeSavoirEtSagesse;

  /// Label of the reminder theme `parents`
  ///
  /// In en, this message translates to:
  /// **'Parents'**
  String get reminderThemeParents;

  /// Label of the reminder theme `acceptation_des_oeuvres`
  ///
  /// In en, this message translates to:
  /// **'Acceptance of deeds'**
  String get reminderThemeAcceptationDesOeuvres;

  /// Name of the reading goals in the home menu, under its icon
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get homeGoals;

  /// Small label of the home reading card before the first page
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get startReading;

  /// Button of the home reading card before the first page
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startReadingAction;

  /// Button of the home reading card: reopens the mushaf where the reading stopped
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeReading;

  /// Title of the home card shown during Ramadan: learning the meaning of the surahs recited in prayer
  ///
  /// In en, this message translates to:
  /// **'Understanding my prayer'**
  String get prayerGoalTitle;

  /// Under the title of the prayer card while no surah is mastered
  ///
  /// In en, this message translates to:
  /// **'The meaning of Al-Fatiha and the last ten surahs'**
  String get prayerGoalStart;

  /// Under the title of the prayer card once a surah is mastered
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 surah mastered out of {total}} other{{count} surahs mastered out of {total}}}'**
  String prayerGoalProgress(int count, int total);

  /// Title of the home card that opens the quiz question of the day
  ///
  /// In en, this message translates to:
  /// **'Question of the day'**
  String get dailyQuestionTitle;

  /// Under the question of the day card while it is not answered
  ///
  /// In en, this message translates to:
  /// **'A new question is waiting for you'**
  String get dailyQuestionWaiting;

  /// Under the question of the day card once it is answered
  ///
  /// In en, this message translates to:
  /// **'Done for today'**
  String get dailyQuestionDone;

  /// Settings entry and title of the backup sheet
  ///
  /// In en, this message translates to:
  /// **'Backup of my progress'**
  String get backupTitle;

  /// Under the backup settings entry
  ///
  /// In en, this message translates to:
  /// **'A file to keep wherever you want'**
  String get backupSubtitle;

  /// Value of the backup entry before the first file
  ///
  /// In en, this message translates to:
  /// **'No file yet'**
  String get backupNever;

  /// Value of the backup entry: when the last file was created
  ///
  /// In en, this message translates to:
  /// **'Last file: {date}'**
  String backupLast(String date);

  /// Explains the backup file
  ///
  /// In en, this message translates to:
  /// **'A small file with your quiz, goals, readings, bookmarks and settings. Keep it wherever you want: Drive, WhatsApp, email… Downloaded audio is not in it.'**
  String get backupExplanation;

  /// Button that creates the backup file
  ///
  /// In en, this message translates to:
  /// **'Back up my progress'**
  String get backupSave;

  /// Button that picks a backup file
  ///
  /// In en, this message translates to:
  /// **'Restore a file'**
  String get backupRestore;

  /// Shown once the file was sent somewhere
  ///
  /// In en, this message translates to:
  /// **'Progress backed up'**
  String get backupSaved;

  /// The backup file could not be created
  ///
  /// In en, this message translates to:
  /// **'The file could not be created.'**
  String get backupSaveFailed;

  /// The chosen file cannot be read
  ///
  /// In en, this message translates to:
  /// **'This file is not a backup of the app, or it is damaged. Nothing has changed.'**
  String get backupUnreadable;

  /// The chosen file was made by a later version of the app
  ///
  /// In en, this message translates to:
  /// **'This file comes from a newer version. Update the app, then try again. Nothing has changed.'**
  String get backupNewer;

  /// Title of the confirmation before a restoration
  ///
  /// In en, this message translates to:
  /// **'Restore this file?'**
  String get backupConfirmTitle;

  /// Confirmation: date of the file
  ///
  /// In en, this message translates to:
  /// **'This file, created on {date}'**
  String backupFileDate(String date);

  /// Confirmation: last activity on this phone
  ///
  /// In en, this message translates to:
  /// **'This phone, last used on {date}'**
  String backupPhoneDate(String date);

  /// Confirmation: nothing would be lost
  ///
  /// In en, this message translates to:
  /// **'This phone has no progress yet.'**
  String get backupPhoneEmpty;

  /// Confirmation: what will be lost
  ///
  /// In en, this message translates to:
  /// **'The progress of this phone will be replaced. You will not be able to get it back.'**
  String get backupReplaces;

  /// Confirmation: the file is older than the last activity
  ///
  /// In en, this message translates to:
  /// **'This file is older than this phone.'**
  String get backupOlder;

  /// Confirms a restoration that replaces a progress
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get backupReplaceAction;

  /// Confirms a restoration on a phone without progress
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// Reading goals in a backup
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no goal} =1{1 goal} other{{count} goals}}'**
  String backupGoals(int count);

  /// Bookmarks in a backup
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no bookmark} =1{1 bookmark} other{{count} bookmarks}}'**
  String backupBookmarks(int count);

  /// Quiz answers in a backup
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no quiz answer} =1{1 quiz answer} other{{count} quiz answers}}'**
  String backupAnswers(int count);

  /// Shown after a restoration
  ///
  /// In en, this message translates to:
  /// **'Progress restored'**
  String get backupRestoredTitle;

  /// Shown after a restoration
  ///
  /// In en, this message translates to:
  /// **'Everything that was in the file is back.'**
  String get backupRestoredBody;

  /// The restoration failed
  ///
  /// In en, this message translates to:
  /// **'Restoration failed'**
  String get backupFailedTitle;

  /// The restoration failed and nothing changed
  ///
  /// In en, this message translates to:
  /// **'Your progress has not changed.'**
  String get backupFailedBody;

  /// Title of the message about corrected surah audios
  ///
  /// In en, this message translates to:
  /// **'Corrected audio'**
  String get correctedAudioTitle;

  /// Message, one downloaded surah was corrected
  ///
  /// In en, this message translates to:
  /// **'The audio of surah {surah} has been corrected: some verses were not in their place.'**
  String correctedAudioOne(String surah);

  /// Message, two or three downloaded surahs were corrected
  ///
  /// In en, this message translates to:
  /// **'The audio of surahs {surahs} has been corrected: some verses were not in their place.'**
  String correctedAudioSeveral(String surahs);

  /// Message, more than three surahs: three names, then how many others
  ///
  /// In en, this message translates to:
  /// **'The audio of surahs {surahs} and {count, plural, =1{1 other} other{{count} others}} has been corrected: some verses were not in their place.'**
  String correctedAudioMore(String surahs, int count);

  /// Joins the last name of a list to the others
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String correctedAudioLastTwo(String first, String last);

  /// Button: downloads the corrected audios, with their size
  ///
  /// In en, this message translates to:
  /// **'Update ({megabytes} MB)'**
  String updateAudio(int megabytes);

  /// Under a surah whose audio was corrected
  ///
  /// In en, this message translates to:
  /// **'Corrected audio · Update ({megabytes} MB)'**
  String correctedAudioMark(int megabytes);

  /// The corrected audio of a surah is on the phone
  ///
  /// In en, this message translates to:
  /// **'Audio of surah {surah} updated'**
  String surahAudioUpdated(String surah);

  /// No description provided for @quranAndWolof.
  ///
  /// In en, this message translates to:
  /// **'Quran and Wolof'**
  String get quranAndWolof;

  /// No description provided for @quranOnly.
  ///
  /// In en, this message translates to:
  /// **'Quran only'**
  String get quranOnly;

  /// No description provided for @arabicAndWolofDescription.
  ///
  /// In en, this message translates to:
  /// **'The imam\'s recitation, then his explanation in Wolof'**
  String get arabicAndWolofDescription;

  /// No description provided for @quranAndWolofDescription.
  ///
  /// In en, this message translates to:
  /// **'Each verse, then its explanation in Wolof by Imam Sarr'**
  String get quranAndWolofDescription;

  /// No description provided for @quranOnlyDescription.
  ///
  /// In en, this message translates to:
  /// **'The recitation, without explanation'**
  String get quranOnlyDescription;

  /// No description provided for @recitersSection.
  ///
  /// In en, this message translates to:
  /// **'Reciters'**
  String get recitersSection;

  /// No description provided for @reciterWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'No longer offered'**
  String get reciterWithdrawn;

  /// No description provided for @reciterNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'{name} is no longer offered. You are listening to Imam Sarr again.'**
  String reciterNoLongerAvailable(String name);

  /// No description provided for @wolofMissing.
  ///
  /// In en, this message translates to:
  /// **'The recitation is on your phone, but not yet the explanation in Wolof of this surah.'**
  String get wolofMissing;

  /// No description provided for @downloadWolof.
  ///
  /// In en, this message translates to:
  /// **'Download the Wolof'**
  String get downloadWolof;

  /// No description provided for @downloadWolofSize.
  ///
  /// In en, this message translates to:
  /// **'Download the Wolof · {megabytes} MB'**
  String downloadWolofSize(int megabytes);

  /// No description provided for @listenInArabicThisTime.
  ///
  /// In en, this message translates to:
  /// **'Listen in Arabic this time'**
  String get listenInArabicThisTime;

  /// Share sheet: what is heard in the video, before the choice between Arabic and Wolof, or one of them
  ///
  /// In en, this message translates to:
  /// **'Video sound'**
  String get shareVideoSound;

  /// No description provided for @shareVideoArabicKept.
  ///
  /// In en, this message translates to:
  /// **'The Arabic could not be removed from all these verses: it will stay in the video.'**
  String get shareVideoArabicKept;

  /// No description provided for @shareVideoArabicOnly.
  ///
  /// In en, this message translates to:
  /// **'Video in Arabic only'**
  String get shareVideoArabicOnly;

  /// No description provided for @shareVideoVoiceNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Sharing a video is not allowed with the voice of {name}. You can share the picture, or make the video with Imam Sarr\'s audio.'**
  String shareVideoVoiceNotAllowed(String name);

  /// No description provided for @shareVideoWithImamSarr.
  ///
  /// In en, this message translates to:
  /// **'Video with Imam Sarr'**
  String get shareVideoWithImamSarr;

  /// No description provided for @preparingAudio.
  ///
  /// In en, this message translates to:
  /// **'Preparing the audio…'**
  String get preparingAudio;

  /// No description provided for @mobileDataListenTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen without Wi-Fi'**
  String get mobileDataListenTitle;

  /// No description provided for @mobileDataListenMessage.
  ///
  /// In en, this message translates to:
  /// **'{megabytes} MB will use your mobile data.'**
  String mobileDataListenMessage(int megabytes);

  /// No description provided for @mobileDataListenNote.
  ///
  /// In en, this message translates to:
  /// **'Above 20 MB, the app will ask you again. You can change this choice in the Quran settings.'**
  String get mobileDataListenNote;

  /// No description provided for @listeningNeedsConnection.
  ///
  /// In en, this message translates to:
  /// **'A connection is needed to hear what follows.'**
  String get listeningNeedsConnection;

  /// No description provided for @listeningNeedsMobileData.
  ///
  /// In en, this message translates to:
  /// **'This audio is not on your phone yet, and Wi-Fi is not available.'**
  String get listeningNeedsMobileData;

  /// No description provided for @listeningNextOnMobileData.
  ///
  /// In en, this message translates to:
  /// **'What follows needs {megabytes} MB of mobile data.'**
  String listeningNextOnMobileData(int megabytes);

  /// No description provided for @mobileDataSetting.
  ///
  /// In en, this message translates to:
  /// **'Listen on mobile data'**
  String get mobileDataSetting;

  /// No description provided for @mobileDataSettingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Without Wi-Fi, only ask above 20 MB'**
  String get mobileDataSettingSubtitle;

  /// No description provided for @keptAudioSetting.
  ///
  /// In en, this message translates to:
  /// **'Audio kept by the app'**
  String get keptAudioSetting;

  /// No description provided for @keptAudioSettingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What you listen to stays on the phone, up to this size'**
  String get keptAudioSettingSubtitle;

  /// No description provided for @keptAudioDescription.
  ///
  /// In en, this message translates to:
  /// **'Beyond it, the audio heard the longest ago is deleted. What you downloaded yourself is never deleted.'**
  String get keptAudioDescription;

  /// No description provided for @keptAudioUsed.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit}'**
  String keptAudioUsed(String used, String limit);

  /// No description provided for @keptAudioLimit.
  ///
  /// In en, this message translates to:
  /// **'Maximum size'**
  String get keptAudioLimit;

  /// No description provided for @keptAudioClear.
  ///
  /// In en, this message translates to:
  /// **'Clear ({size})'**
  String keptAudioClear(String size);

  /// No description provided for @keptAudioEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to clear'**
  String get keptAudioEmpty;

  /// No description provided for @keptAudioInUse.
  ///
  /// In en, this message translates to:
  /// **'The audio being played is kept.'**
  String get keptAudioInUse;

  /// No description provided for @megabytesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} MB'**
  String megabytesShort(int count);

  /// No description provided for @gigabytesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} GB'**
  String gigabytesShort(int count);

  /// No description provided for @voiceClosed.
  ///
  /// In en, this message translates to:
  /// **'This voice is not offered for now. What is on your phone stays there.'**
  String get voiceClosed;

  /// No description provided for @voiceClosedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Listen with Imam Sarr this time? Your setting does not change.'**
  String get voiceClosedQuestion;

  /// No description provided for @listenWithImamSarr.
  ///
  /// In en, this message translates to:
  /// **'Listen with Imam Sarr'**
  String get listenWithImamSarr;

  /// No description provided for @recitationSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Source of the recitations'**
  String get recitationSourceTitle;

  /// No description provided for @keptRecitationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the surahs you listen to?'**
  String get keptRecitationsTitle;

  /// No description provided for @keptRecitationsBody.
  ///
  /// In en, this message translates to:
  /// **'They will stay on your phone, to hear them again without a connection.'**
  String get keptRecitationsBody;

  /// No description provided for @keptRecitationsNote.
  ///
  /// In en, this message translates to:
  /// **'Otherwise, a recitation you did not download yourself is deleted after seven days. You can change this in the Quran settings.'**
  String get keptRecitationsNote;

  /// No description provided for @keptRecitationsYes.
  ///
  /// In en, this message translates to:
  /// **'Keep them'**
  String get keptRecitationsYes;

  /// No description provided for @keptRecitationsNo.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get keptRecitationsNo;

  /// No description provided for @keptRecitationsSetting.
  ///
  /// In en, this message translates to:
  /// **'Keep the recitations you hear'**
  String get keptRecitationsSetting;

  /// No description provided for @keptRecitationsSettingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Otherwise they are deleted after seven days. Never more than {megabytes} MB.'**
  String keptRecitationsSettingSubtitle(int megabytes);

  /// Button of the player: the playback stops at the end
  ///
  /// In en, this message translates to:
  /// **'No repeat'**
  String get playbackModeOffShort;

  /// Button of the player: the same surah plays again
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get playbackModeRepeatOneShort;

  /// Button of the player: the surahs follow each other, then start again
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get playbackModeRepeatAllShort;

  /// Button of the player: the surahs come in any order
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get playbackModeShuffleShort;

  /// Where the player is in the surah
  ///
  /// In en, this message translates to:
  /// **'Verse {verse} of {count}'**
  String verseOfCount(int verse, int count);

  /// In place of the verse, while the introduction of a surah is heard
  ///
  /// In en, this message translates to:
  /// **'Introduction'**
  String get surahIntroduction;

  /// Under the title of the share sheet, while verses are picked
  ///
  /// In en, this message translates to:
  /// **'Choose the verses'**
  String get shareChooseVerses;

  /// Picks every verse of the surah
  ///
  /// In en, this message translates to:
  /// **'Whole surah'**
  String get shareWholeSurah;

  /// Hint with one verse picked
  ///
  /// In en, this message translates to:
  /// **'Touch another verse to add it.'**
  String get shareTapToAdd;

  /// Hint with several verses picked
  ///
  /// In en, this message translates to:
  /// **'Touch the first or the last one to remove it.'**
  String get shareTapToRemove;

  /// Share button: the image holds one verse of the range
  ///
  /// In en, this message translates to:
  /// **'Image · verse {verse}'**
  String shareImageOfVerse(int verse);

  /// Instead of the limits of the video, while its length is not known
  ///
  /// In en, this message translates to:
  /// **'The length shows once the audio is on the phone.'**
  String get shareLengthUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
