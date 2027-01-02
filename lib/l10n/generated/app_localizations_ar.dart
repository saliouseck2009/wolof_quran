// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'القرآن الولوف';

  @override
  String get welcome => 'مرحباً بكم في القرآن الولوف';

  @override
  String get quran => 'القرآن';

  @override
  String get mushaf => 'المصحف';

  @override
  String get surah => 'سورة';

  @override
  String get ayah => 'آية';

  @override
  String get play => 'تشغيل';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get stop => 'توقف';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get tajweedColoring => 'ألوان التجويد';

  @override
  String get tajweedColoringDescription =>
      'إظهار قواعد التجويد بالألوان في المصحف';

  @override
  String get dark => 'داكن';

  @override
  String get light => 'فاتح';

  @override
  String get arabic => 'العربية';

  @override
  String get french => 'الفرنسية';

  @override
  String get english => 'الإنجليزية';

  @override
  String get wolof => 'الولوف';

  @override
  String get search => 'بحث';

  @override
  String get features => 'الميزات';

  @override
  String get searchInQuran => 'البحث في القرآن';

  @override
  String get favorites => 'المفضلة';

  @override
  String bookmarksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count علامة مرجعية',
      few: '$count علامات مرجعية',
      two: 'علامتان مرجعيتان',
      one: 'علامة مرجعية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get bookmarks => 'العلامات المرجعية';

  @override
  String get recitation => 'استماع';

  @override
  String get translation => 'الترجمة';

  @override
  String get current => 'الحالي';

  @override
  String get system => 'النظام';

  @override
  String get version => 'الإصدار';

  @override
  String get support => 'الدعم';

  @override
  String get rateApp => 'قيّم التطبيق';

  @override
  String get getHelp => 'احصل على المساعدة';

  @override
  String get giveRating => 'أعط تقييمك';

  @override
  String get close => 'إغلاق';

  @override
  String get developedWithLove => 'طُور بـ ❤️ للمجتمع المسلم';

  @override
  String get surahs => 'السور';

  @override
  String get searchSurah => 'البحث عن سورة...';

  @override
  String get verses => 'آيات';

  @override
  String get revelation => 'النزول';

  @override
  String get meccan => 'مكية';

  @override
  String get medinan => 'مدنية';

  @override
  String get noSurahFound => 'لم توجد سورة';

  @override
  String get tryDifferentSearch => 'جرب مصطلح بحث مختلف';

  @override
  String get quranSettings => 'إعدادات القرآن';

  @override
  String get translationSettings => 'إعدادات الترجمة';

  @override
  String get selectTranslation => 'اختر الترجمة';

  @override
  String get currentTranslation => 'الترجمة الحالية';

  @override
  String get changeTranslation => 'تغيير الترجمة';

  @override
  String get translationDescription => 'اختر الترجمة المفضلة لآيات وسور القرآن';

  @override
  String translationUpdated(String language) {
    return 'تم تحديث الترجمة إلى $language';
  }

  @override
  String get cancel => 'إلغاء';

  @override
  String get searchQuran => 'بحث في القرآن';

  @override
  String get enterWordsToSearch => 'أدخل كلمات للبحث...';

  @override
  String get searchTheQuran => 'ابحث في القرآن';

  @override
  String get enterWordsToFindVerses => 'أدخل كلمات للعثور على آيات في القرآن';

  @override
  String get searchError => 'خطأ في البحث';

  @override
  String get noResultsFound => 'لم يتم العثور على نتائج';

  @override
  String get tryDifferentSearchTerms => 'جرّب مصطلحات بحث أخرى';

  @override
  String foundOccurrences(int occurrences, int verses) {
    return 'تم العثور على $occurrences نتيجة في $verses آية';
  }

  @override
  String get audioNotAvailable => 'الصوت غير متوفر. يرجى تحميل السورة أولاً.';

  @override
  String get checkInternetConnection =>
      'تحقق من اتصالك بالإنترنت وحاول مرة أخرى';

  @override
  String get connectionTimeout => 'انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى';

  @override
  String get audioFileNotFound => 'لم يتم العثور على ملف الصوت على الخادم';

  @override
  String get accessDeniedToAudio => 'تم رفض الوصول إلى ملف الصوت';

  @override
  String get notEnoughStorage => 'مساحة التخزين غير كافية';

  @override
  String get downloadFailed => 'فشل التحميل. يرجى المحاولة مرة أخرى';

  @override
  String surahsDownloaded(int count) {
    return '$count/114 سورة محملة';
  }

  @override
  String downloadedSurahsCount(int count) {
    return '$count / 114 محملة';
  }

  @override
  String get fullScreen => 'ملء الشاشة';

  @override
  String get downloaded => 'محملة';

  @override
  String get notDownloaded => 'غير محملة';

  @override
  String get downloading => 'جاري التحميل...';

  @override
  String downloadedSuccessfully(String surahName) {
    return 'تم تحميل $surahName بنجاح';
  }

  @override
  String downloadFailedWithError(String error) {
    return 'فشل التحميل: $error';
  }

  @override
  String get tryAgain => 'حاول مرة أخرى';

  @override
  String get dioStatus404 =>
      'الصوت لهذا الفصل غير متوفر بعد. يرجى المحاولة مرة أخرى لاحقًا.';

  @override
  String errorCheckingDownloadStatus(String error) {
    return 'خطأ في فحص حالة التحميل: $error';
  }

  @override
  String get checkFailed => 'فشل الفحص';

  @override
  String get downloadToPlay => 'تحميل للتشغيل';

  @override
  String get downloadLabel => 'تحميل';

  @override
  String get continueDownload => 'متابعة';

  @override
  String get mobileDataDownloadTitle => 'تحميل بدون Wi‑Fi';

  @override
  String get mobileDataDownloadMessage =>
      'شبكة Wi‑Fi غير متوفرة. قد يؤدي التحميل عبر بيانات الهاتف إلى استهلاك باقتك. هل تريد المتابعة؟';

  @override
  String get audioNotYetAvailable => 'صوت هذه السورة غير متاح بعد.';

  @override
  String get audioNotYetAvailableShort => 'غير متاح بعد';

  @override
  String get audioNowAvailable => 'متاح الآن';

  @override
  String get newAudioUpdatesTitle => 'تحديثات صوتية جديدة';

  @override
  String get noNewAudioUpdates => 'لا توجد تحديثات صوتية جديدة حالياً.';

  @override
  String newAudioBadge(int count) {
    return 'جديد ($count)';
  }

  @override
  String newAudioUpdatesCount(int count) {
    return '$count سورة صوتية جديدة متاحة الآن';
  }

  @override
  String get pauseSurah => 'إيقاف مؤقت للسورة';

  @override
  String get resumeSurah => 'استئناف السورة';

  @override
  String get playSurah => 'تشغيل السورة';

  @override
  String get arabicAndTranslation => 'العربية والترجمة';

  @override
  String get arabicOnly => 'العربية فقط';

  @override
  String get translationOnly => 'الترجمة فقط';

  @override
  String get fontSettings => 'إعدادات الخط';

  @override
  String get ayahFontSize => 'حجم خط الآيات';

  @override
  String get fontSizeDescription => 'تعديل حجم النص العربي في الآيات';

  @override
  String get small => 'صغير';

  @override
  String get large => 'كبير';

  @override
  String get shareAyah => 'مشاركة الآية';

  @override
  String get customizeAndShare => 'تخصيص ومشاركة';

  @override
  String get backgroundStyle => 'نمط الخلفية';

  @override
  String get displayStyle => 'نمط العرض';

  @override
  String get shareImage => 'مشاركة الصورة';

  @override
  String get shareVideo => 'مشاركة فيديو';

  @override
  String get shareCaptureFailed => 'تعذّر التقاط الصورة.';

  @override
  String get shareVideoGenerationFailed => 'فشل إنشاء الفيديو.';

  @override
  String get shareVideoUnavailableInScreenshotMode =>
      'مشاركة الفيديو غير متاحة في وضع لقطات الشاشة.';

  @override
  String get shareActionCancelled => 'تم إلغاء العملية.';

  @override
  String get shareSelectReciterForVideo => 'يرجى اختيار قارئ لإنشاء الفيديو.';

  @override
  String get shareAudioUnavailableForSurah => 'الصوت غير متوفر لهذه السورة.';

  @override
  String get shareAudioNotDownloaded =>
      'الصوت غير محمّل لهذا القارئ. حمّل الملفات ثم أعد المحاولة.';

  @override
  String get shareAudioFileMissingAyah => 'ملف الصوت غير موجود لهذه الآية.';

  @override
  String get shareAudioFileMissingDevice => 'ملف الصوت غير موجود على الجهاز.';

  @override
  String get shareDismissed => 'تم إلغاء المشاركة.';

  @override
  String get shareUnavailable => 'المشاركة غير متاحة على هذا الجهاز.';

  @override
  String shareUnexpectedError(String error) {
    return 'خطأ: $error';
  }

  @override
  String shareDefaultText(String surahName, int verseNumber) {
    return 'الإلهام اليومي - $surahName - الآية $verseNumber';
  }

  @override
  String shareDefaultTextRange(
    String surahName,
    int firstVerse,
    int lastVerse,
  ) {
    return 'الإلهام اليومي - $surahName - الآيات $firstVerse–$lastVerse';
  }

  @override
  String shareVideoTooLong(int minutes) {
    return 'الفيديو طويل جدًا (الحد الأقصى $minutes دقائق). اختر آيات أقل.';
  }

  @override
  String shareAudioMissingVerses(String verses) {
    return 'لا يوجد صوت محمّل للآيات: $verses.';
  }

  @override
  String shareVideoProgress(int current, int total) {
    return 'الآية $current من $total';
  }

  @override
  String get shareToolText => 'النص';

  @override
  String get shareToolBackground => 'الخلفية';

  @override
  String shareToolVersesRange(int first, int last) {
    return 'الآيات $first–$last';
  }

  @override
  String get shareImageShort => 'صورة';

  @override
  String get shareVideoShort => 'فيديو';

  @override
  String shareVerseLabel(int verse) {
    return 'الآية $verse';
  }

  @override
  String shareBackgroundNamed(String name) {
    return 'الخلفية · $name';
  }

  @override
  String get shareModeBoth => 'عربي + ترجمة';

  @override
  String get shareModeArabic => 'عربي';

  @override
  String get shareModeTranslation => 'ترجمة';

  @override
  String get shareBgMushaf => 'مصحفي';

  @override
  String get shareBgIvory => 'عاجي';

  @override
  String get shareBgCream => 'كريمي';

  @override
  String get shareBgSand => 'رملي';

  @override
  String get shareBgGold => 'ذهبي';

  @override
  String get shareBgSage => 'أخضر فاتح';

  @override
  String get shareBgDeepGreen => 'أخضر داكن';

  @override
  String get shareBgNight => 'ليلي';

  @override
  String get shareBgBlack => 'أسود';

  @override
  String get bookmarkAdded => 'تم إضافة الإشارة المرجعية';

  @override
  String get bookmarkRemoved => 'تم حذف الإشارة المرجعية';

  @override
  String get noBookmarksDescription =>
      'ضع إشارة مرجعية على آياتك المفضلة للوصول إليها بسهولة';

  @override
  String get clearAllBookmarks => 'مسح الكل';

  @override
  String get confirmClearBookmarks => 'مسح جميع الإشارات المرجعية؟';

  @override
  String get clearBookmarksMessage => 'لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get clear => 'مسح';

  @override
  String get explorer => 'استكشاف';

  @override
  String get errorLoadingBookmarks => 'خطأ في تحميل العلامات المرجعية';

  @override
  String get noBookmarks => 'لا توجد علامات مرجعية';

  @override
  String get allBookmarksCleared => 'تم مسح جميع العلامات المرجعية';

  @override
  String get salamAlaikum => 'السلام عليكم';

  @override
  String get homeTagline => 'اكتشف حكمة الآيات بلغة الولوف';

  @override
  String get dailyInspirationTitle => 'إلهام يومي';

  @override
  String get loadingDailyInspiration => 'جاري تحميل الإلهام اليومي...';

  @override
  String get holyQuran => 'القرآن الكريم';

  @override
  String get tapForDailyVerse => 'اضغط للحصول على آيتك اليومية من القرآن';

  @override
  String get tapAnywhereToStart => 'اضغط في أي مكان للبدء';

  @override
  String get tapToReadArabicMore => 'اضغط لقراءة العربية والمزيد';

  @override
  String get openSurah => 'افتح السورة';

  @override
  String get bookmark => 'إضافة إشارة مرجعية';

  @override
  String get bookmarked => 'مضاف إلى الإشارات المرجعية';

  @override
  String get readSurahs => 'قراءة السور';

  @override
  String get readByPage => 'قراءة صفحة بصفحة';

  @override
  String get listenAudio => 'استمع إلى الصوت';

  @override
  String get findVerses => 'ابحث عن الآيات';

  @override
  String get savedAyahs => 'الآيات المحفوظة';

  @override
  String get settingsDescription => 'خصص تجربة القراءة الخاصة بك';

  @override
  String get changeAppLanguage => 'تغيير لغة التطبيق';

  @override
  String get chooseAppTheme => 'اختيار مظهر التطبيق';

  @override
  String get managePreferences => 'إدارة التفضيلات';

  @override
  String get about => 'حول التطبيق';

  @override
  String get aboutSubtitle => 'إصدار التطبيق والمعلومات القانونية';

  @override
  String get aboutDescription =>
      'تطبيق لقراءة القرآن والاستماع إلى التلاوات باللغة الولوف.';

  @override
  String get aboutContentSourcesTitle => 'مصادر المحتوى';

  @override
  String get quranTextSourceTitle => 'مصدر نص القرآن';

  @override
  String get audioManifestSourceTitle => 'ملف توفر الصوت';

  @override
  String get tafsirAudioSourceTitle => 'مصدر صوت التفسير';

  @override
  String get tafsirAudioSourceDetails =>
      'الإمام أسان صار (السنغال، داكار، مسجد سعد بن أبي وقاص، الوحدة 21)';

  @override
  String get aboutContactTitle => 'التواصل';

  @override
  String get contactEmailLabel => 'البريد الإلكتروني';

  @override
  String get copyLabel => 'نسخ';

  @override
  String get copiedToClipboard => 'تم النسخ';

  @override
  String appVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get privacyPolicySubtitle => 'خصوصيتك تهمنا';

  @override
  String get privacyPolicyValue => 'عرض';

  @override
  String get privacyPolicyPageTitle => 'سياسة الخصوصية';

  @override
  String privacyPolicyLastUpdated(String date) {
    return 'آخر تحديث: $date';
  }

  @override
  String get privacyPolicyIntro =>
      'لا يطلب تطبيق القرآن بالولوف حساباً ولا اسماً ولا بريداً إلكترونياً. لا تُرسل إحصاءات الاستخدام إلا إذا وافقت، ويمكنك تغيير رأيك في أي وقت.';

  @override
  String get privacyPolicyLocalDataTitle => 'البيانات المخزنة على جهازك';

  @override
  String get privacyPolicyLocalDataBody =>
      '- ملفات الصوت المحملة\n- العلامات المرجعية والأهداف وتقدم القراءة\n- إجاباتك وتقدمك في المسابقة\n- تفضيلاتك: اللغة، المظهر، حجم الخط، القارئ المختار\n\nإذا كان النسخ الاحتياطي لهاتفك مفعّلًا (Google أو iCloud) فإنه يشملها أيضًا، ما عدا ملفات الصوت. ويمكنك كذلك إنشاء ملف نسخة احتياطية وحفظه حيث تشاء.';

  @override
  String get privacyPolicyInternetTitle => 'الاتصال بالإنترنت';

  @override
  String get privacyPolicyInternetBody =>
      'يستخدم التطبيق الاتصال بالإنترنت من أجل:\n\n- تحميل تلاوات القرآن ومحتوى المسابقة من GitHub وQuran Foundation وQuranicAudio؛\n- التحقق من إعداداته، ومرة في اليوم سؤال خادمنا الصغير، المستضاف لدى Cloudflare، هل سُحبت تلاوات أو تغيّرت؛\n- إرسال الإحصاءات، إذا وافقت عليها.\n\nكما هو الحال مع أي موقع، تتلقى هذه الخدمات عنوان الإنترنت الخاص بهاتفك. لا يرسل إليها التطبيق اسمًا ولا حسابًا، ولا يحتفظ خادمنا بأي شيء عن الأشخاص.';

  @override
  String get privacyPolicyPermissionsTitle => 'الأذونات';

  @override
  String get privacyPolicyPermissionsBody =>
      '- الإنترنت: لتحميل الصوت والمسابقة\n- تشغيل الصوت: لقراءة التلاوات، بما في ذلك في الخلفية\n- الإشعارات: للتذكيرات التي تفعّلها، وهي مبرمجة على هاتفك';

  @override
  String get privacyPolicyThirdPartyTitle => 'الروابط الخارجية';

  @override
  String get privacyPolicyThirdPartyBody =>
      'قد يفتح التطبيق روابط إلى خدمات أخرى. لهذه الخدمات سياسات خصوصية خاصة بها، ونحن لا نتحكم في ممارساتها.';

  @override
  String get privacyPolicyChildrenTitle => 'مناسب لجميع الأعمار';

  @override
  String get privacyPolicyChildrenBody =>
      'التطبيق مناسب لجميع الأعمار ولا يحتوي على إعلانات. بالنسبة للطفل، يجيب أحد الوالدين عن سؤال الإحصاءات؛ ودون موافقة لا يُرسل شيء.';

  @override
  String get analyticsConsentTitle => 'ساعدنا على تحسين التطبيق';

  @override
  String get analyticsConsentBody =>
      'هل توافق على إرسال إحصاءات الاستخدام وتقارير الأعطال؟ يعمل التطبيق بالطريقة نفسها إذا رفضت.';

  @override
  String get analyticsConsentCollected =>
      'ما يُرسل: الصفحات المفتوحة، والسور المقروءة أو المسموعة، والألعاب، والتنزيلات والأخطاء، مع معرّف خاص بالتطبيق ودون اسمك.';

  @override
  String get analyticsConsentNever =>
      'لا يُرسل أبداً: عمليات بحثك وأسماء أهدافك وعلاماتك المرجعية. ولا إعلانات.';

  @override
  String get analyticsConsentChange =>
      'يمكنك تغيير رأيك في أي وقت من الإعدادات.';

  @override
  String get analyticsConsentAccept => 'أوافق';

  @override
  String get analyticsConsentRefuse => 'أرفض';

  @override
  String get analyticsSetting => 'إحصاءات الاستخدام';

  @override
  String get analyticsSettingSubtitle => 'المساعدة في تحسين التطبيق';

  @override
  String get privacyPolicyAnalyticsTitle => 'الإحصاءات وتقارير الأعطال';

  @override
  String get privacyPolicyAnalyticsBody =>
      'فقط إذا وافقت، يرسل التطبيق إلى Google Firebase (Analytics وCrashlytics):\n\n- الصفحات المفتوحة، والسور المقروءة أو المسموعة، والألعاب، والتنزيلات والمشاركات؛\n- اللغة والمظهر والترجمة والقارئ المختار، مع أرقام استخدام مثل عدد الصفحات المقروءة أو نتيجة لعبة؛\n- طراز الهاتف، وإصدار النظام والتطبيق، والموقع التقريبي (البلد والمدينة) المستنتج من عنوان الإنترنت؛\n- الأخطاء والأعطال.\n\nتحمل هذه البيانات معرّفًا خاصًا بالتطبيق، دون اسمك أو بريدك الإلكتروني. وهي تُظهر استخدام تطبيق للقرآن، مما قد يوحي بديانتك، ولذلك لا يُرسل شيء دون موافقتك.\n\nتُستعمل فقط لتحسين التطبيق، ولا تُستعمل أبدًا للإعلانات. لا نبيعها ولا نعطيها لأحد: تعالجها Google لحسابنا، وأحيانًا خارج بلدك. وتُنقل مشفّرة (HTTPS).\n\nلا يُرسل أبدًا نص عمليات بحثك ولا أسماء أهدافك ولا علاماتك المرجعية.';

  @override
  String get privacyPolicyRetentionTitle => 'مدة الاحتفاظ بالبيانات وحذفها';

  @override
  String privacyPolicyRetentionBody(String email) {
    return 'تحذف Google الإحصاءات المفصّلة بعد 14 شهرًا على الأكثر من آخر استخدام لك، وتبدأ في حذف تقارير الأعطال بعد 90 يومًا. ولا يبقى بعد ذلك سوى مجاميع.\n\nيمكنك سحب موافقتك في أي وقت من الإعدادات، ثم إحصاءات الاستخدام: يتوقف الإرسال ويُمحى المعرّف من الهاتف.\n\nلطلب حذف بيانات سبق إرسالها، راسلنا على $email. حذف التطبيق يمحو ما حفظه على جهازك.';
  }

  @override
  String get privacyPolicyMessagesTitle => 'عندما تراسلنا';

  @override
  String get privacyPolicyMessagesBody =>
      'إذا أرسلت إلينا رسالة، مثلًا للإبلاغ عن خطأ، نتلقى بريدك الإلكتروني وما كتبته. نستعملهما فقط للرد عليك وتصحيح التطبيق.';

  @override
  String get privacyPolicyContactTitle => 'التواصل';

  @override
  String privacyPolicyContactBody(String email) {
    return 'لأي سؤال متعلق بهذه السياسة: $email';
  }

  @override
  String privacyPolicyPublisher(String name) {
    return 'الناشر: $name';
  }

  @override
  String get privacyPolicyAgeRating =>
      'هذا التطبيق مخصص لجميع الفئات العمرية (كل الأعمار).';

  @override
  String get privacyPolicyOnlineVersion => 'السياسة الكاملة عبر الإنترنت';

  @override
  String get quranSettingsDescription => 'خصص تجربة قراءة القرآن لديك';

  @override
  String get audioAndReciters => 'الصوت والقراء';

  @override
  String get manageRecitersAndDownloadAudio => 'اختيار قارئ وتنزيل الصوت';

  @override
  String get viewAvailableReciters => 'عرض القراء المتاحين';

  @override
  String get unknown => 'غير معروف';

  @override
  String get availableReciters => 'القراء المتاحون';

  @override
  String get errorLoadingReciters => 'خطأ في تحميل القراء';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get noRecitersAvailable => 'لا يوجد قراء متاحون';

  @override
  String get checkBackLaterReciters => 'عد لاحقاً للاطلاع على القراء المتاحين';

  @override
  String get selectReciter => 'اختر قارئًا';

  @override
  String get browseAndSelectReciterHint =>
      'اضغط على البطاقة للاستعراض • اضغط على الزر للتعيين كافتراضي';

  @override
  String get defaultReciter => 'القارئ الافتراضي';

  @override
  String get available => 'متاح';

  @override
  String selectedAsDefaultReciter(String name) {
    return 'تم اختيار $name قارئًا افتراضيًا';
  }

  @override
  String get audioDownloads => 'تنزيلات الصوت';

  @override
  String get noReciterSelected => 'لم يتم اختيار قارئ';

  @override
  String get change => 'تغيير';

  @override
  String surahAudioDeleted(String surahName) {
    return 'تم حذف صوت سورة $surahName';
  }

  @override
  String get downloadInProgress =>
      'هناك تنزيل جارٍ بالفعل. يرجى الانتظار حتى ينتهي قبل بدء آخر.';

  @override
  String get surahDownloadAlreadyInProgress => 'تنزيل هذه السورة جارٍ بالفعل.';

  @override
  String get queued => 'في الانتظار';

  @override
  String get alreadyQueued => 'هذه السورة موجودة بالفعل في قائمة التنزيل.';

  @override
  String get retryDownload => 'إعادة محاولة التنزيل';

  @override
  String get deleteAudioLabel => 'حذف الصوت';

  @override
  String get confirmDeleteSurahAudioTitle => 'حذف الصوت؟';

  @override
  String confirmDeleteSurahAudioMessage(String surahName) {
    return 'هل أنت متأكد من رغبتك في حذف صوت سورة $surahName؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get delete => 'حذف';

  @override
  String get downloadFailedShort => 'فشل التنزيل';

  @override
  String queuePositionLabel(int position) {
    return 'في الانتظار (#$position)';
  }

  @override
  String get playbackModeOff => 'وضع التشغيل: إيقاف عند النهاية';

  @override
  String get playbackModeRepeatOne => 'وضع التشغيل: تكرار المقطع الحالي';

  @override
  String get playbackModeRepeatAll => 'وضع التشغيل: تكرار القائمة';

  @override
  String get playbackModeShuffle => 'وضع التشغيل: عشوائي';

  @override
  String get selectSurah => 'اختر سورة';

  @override
  String pageNumberLabel(int page) {
    return 'الصفحة $page';
  }

  @override
  String get shareGeneratingVideo => 'جارٍ إنشاء الفيديو...';

  @override
  String get sharePreparingContent => 'جارٍ تحضير محتوى المشاركة...';

  @override
  String get previousVerse => 'الآية السابقة';

  @override
  String get nextVerse => 'الآية التالية';

  @override
  String juzLabel(int juz) {
    return 'الجزء $juz';
  }

  @override
  String hizbFull(int n) {
    return 'حزب $n';
  }

  @override
  String hizbOneQuarter(int n) {
    return 'ربع حزب $n';
  }

  @override
  String hizbHalf(int n) {
    return 'نصف حزب $n';
  }

  @override
  String get nowPlaying => 'قيد التشغيل';

  @override
  String get collapsePlayer => 'تصغير';

  @override
  String get previousSurah => 'السابق';

  @override
  String get nextSurah => 'التالي';

  @override
  String get rewind10s => '10 ثوانٍ للخلف';

  @override
  String get forward10s => '10 ثوانٍ للأمام';

  @override
  String hizbThreeQuarter(int n) {
    return 'ثلاثة أرباع حزب $n';
  }

  @override
  String get supportProject => 'دعم المشروع';

  @override
  String get supportSubtitle => 'ساهم في استمرارية التطبيق';

  @override
  String get supportPageTitle => 'دعم القرآن بالولوف';

  @override
  String get supportUnavailableOnIosTitle => 'الدعم غير متاح على iOS';

  @override
  String get supportUnavailableOnIosBody =>
      'للالتزام بسياسات App Store، تم تعطيل قسم الدعم هذا حالياً على iOS.';

  @override
  String get supportIosWebBody =>
      'جميع المعلومات لدعم المشروع متوفرة على صفحتنا على الويب، التي تُفتح في Safari.';

  @override
  String get supportOpenWebPage => 'فتح صفحة الدعم';

  @override
  String get supportAppleBody =>
      'مساهمتك عبر Apple تساعد على إبقاء التطبيق مجانيًا.';

  @override
  String supportContribute(String price) {
    return 'المساهمة بـ $price';
  }

  @override
  String get supportProcessing => 'جارٍ المعالجة…';

  @override
  String get supportSecurePayment => 'تتم معالجة الدفع بشكل آمن عبر Apple.';

  @override
  String get supportThankYouTitle => 'شكرًا لدعمك!';

  @override
  String get supportThankYouBody =>
      'مساهمتك تساعد على إبقاء تطبيق القرآن بالولوف مجانيًا للجميع. مشاركة التطبيق مع أحبّتك طريقة رائعة أخرى لدعمه.';

  @override
  String get supportShareApp => 'مشاركة التطبيق';

  @override
  String get shareAppSubtitle => 'عرّف به أحد أقاربك';

  @override
  String get shareAppValue => 'إرسال الرابط';

  @override
  String get supportShareText =>
      'أستخدم تطبيق القرآن بالولوف لقراءة القرآن والاستماع إليه مع الترجمة بالولوف. جرّبه!';

  @override
  String get supportContributeAgain => 'المساهمة مرة أخرى';

  @override
  String get supportIapUnavailable =>
      'المشتريات داخل التطبيق غير متاحة على هذا الجهاز.';

  @override
  String get supportProductUnavailable =>
      'المساهمة غير متاحة مؤقتًا. يرجى المحاولة لاحقًا.';

  @override
  String get supportPaymentFailed => 'تعذر إتمام الدفع.';

  @override
  String get payWithWave => 'Wave';

  @override
  String get piSpiPayment => 'PI SPI';

  @override
  String get copyId => 'نسخ المعرّف';

  @override
  String get supportValue => 'جزاكم الله خيرًا';

  @override
  String get wolofOnly => 'الولوفية فقط';

  @override
  String get arabicAndWolof => 'العربية والولوفية';

  @override
  String get wolofOnlyDescription =>
      'الاستماع إلى الترجمة دون التلاوة بالعربية';

  @override
  String get changeAudioContent => 'تغيير ما تستمع إليه';

  @override
  String get playThisVerse => 'هذه الآية';

  @override
  String playVersesCountWolof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تشغيل $count آية بالولوفية',
      few: 'تشغيل $count آيات بالولوفية',
      two: 'تشغيل آيتين بالولوفية',
      one: 'تشغيل آية واحدة بالولوفية',
    );
    return '$_temp0';
  }

  @override
  String get playVerseRange => 'تشغيل عدة آيات';

  @override
  String get playUntilSurahEnd => 'حتى النهاية';

  @override
  String get customVerseRange => 'مخصص';

  @override
  String get rangeStartLabel => 'من';

  @override
  String get rangeEndLabel => 'إلى';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية',
      few: '$count آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String playVersesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تشغيل $count آية',
      few: 'تشغيل $count آيات',
      two: 'تشغيل آيتين',
      one: 'تشغيل آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String verseRangeSubtitle(String reference) {
    return 'تشغيل متواصل بدءًا من $reference';
  }

  @override
  String addVersesChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count آية',
      few: '+$count آيات',
      two: '+آيتان',
      one: '+آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get surahEndChip => 'نهاية السورة';

  @override
  String get chooseFirstVerse => 'اختر الآية الأولى';

  @override
  String get chooseLastVerse => 'اختر الآية الأخيرة';

  @override
  String get searchSurahOrNumber => 'ابحث عن سورة أو رقم';

  @override
  String verseCountShort(int count) {
    return '$count آية';
  }

  @override
  String get quizLanguageNotice =>
      'الاختبار غير متاح بالعربية حاليًا، ويُعرض بالفرنسية.';

  @override
  String get quizProblem => 'حدث خطأ ما. أعد المحاولة بعد قليل.';

  @override
  String get quizTile => 'اختبار';

  @override
  String get readingGoals => 'أهدافي';

  @override
  String get readingGoalsSubtitle => 'خطّط لختمتك';

  @override
  String get newReadingGoal => 'هدف جديد';

  @override
  String get editReadingGoal => 'تعديل الهدف';

  @override
  String get readingGoalsOngoing => 'جارية';

  @override
  String get readingGoalsPlanned => 'مخطّطة';

  @override
  String get readingGoalsFinished => 'منتهية';

  @override
  String get noReadingGoalsTitle => 'لا يوجد هدف قراءة بعد';

  @override
  String get noReadingGoalsDescription =>
      'خطّط لختمة على وتيرتك: اختر مدة ويخبرك التطبيق بعدد الصفحات التي تقرؤها كل يوم.';

  @override
  String get noReadingGoalsInSection => 'لا شيء هنا حاليًا';

  @override
  String get createReadingGoal => 'إنشاء هدف';

  @override
  String get continueReading => 'متابعة القراءة';

  @override
  String readingProgressLabel(int validated, int total) {
    return '$validated/$total صفحة';
  }

  @override
  String readingValidatedOf(int validated, int total) {
    return '$validated صفحة مقروءة من $total';
  }

  @override
  String percentValue(int percent) {
    return '$percent٪';
  }

  @override
  String readingTodayProgress(int read, int target) {
    return 'اليوم: $read/$target صفحة';
  }

  @override
  String get readingTodayDone => 'تحقّق هدف اليوم ✓';

  @override
  String readingRemainingToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقيت $count صفحة لليوم',
      few: 'بقيت $count صفحات لليوم',
      two: 'بقيت صفحتان لليوم',
      one: 'بقيت صفحة واحدة لليوم',
    );
    return '$_temp0';
  }

  @override
  String readingDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يومًا متبقيًا',
      few: '$count أيام متبقية',
      two: 'يومان متبقيان',
      one: 'يوم واحد متبقٍ',
    );
    return '$_temp0';
  }

  @override
  String readingEndsOn(String date) {
    return 'ينتهي في $date';
  }

  @override
  String readingStartsOn(String date) {
    return 'يبدأ في $date';
  }

  @override
  String readingPaceAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متقدم بـ $count صفحة',
      few: 'متقدم بـ $count صفحات',
      two: 'متقدم بصفحتين',
      one: 'متقدم بصفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String readingPaceBehind(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخر بـ $count صفحة',
      few: 'متأخر بـ $count صفحات',
      two: 'متأخر بصفحتين',
      one: 'متأخر بصفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get readingPaceOnTrack => 'في الموعد';

  @override
  String get readingStatusActive => 'نشط';

  @override
  String get readingStatusPaused => 'متوقف مؤقتًا';

  @override
  String get readingStatusPlanned => 'مخطّط';

  @override
  String get readingStatusCompleted => 'مكتمل';

  @override
  String get readingStatusExpired => 'منتهي الصلاحية';

  @override
  String get readingStatusAbandoned => 'متروك';

  @override
  String get readingGoalFollowed => 'متابَع في المصحف';

  @override
  String get followGoal => 'متابعة هذا الهدف';

  @override
  String get renameGoal => 'إعادة التسمية';

  @override
  String get changeEndDate => 'تغيير تاريخ الانتهاء';

  @override
  String get pauseGoal => 'إيقاف مؤقت';

  @override
  String get resumeGoal => 'استئناف';

  @override
  String get abandonGoal => 'ترك الهدف';

  @override
  String get deleteGoal => 'حذف';

  @override
  String get duplicateGoal => 'تكرار الهدف';

  @override
  String get reactivateGoal => 'إعادة التفعيل';

  @override
  String get extendGoal => 'تمديد';

  @override
  String get deleteGoalConfirmTitle => 'حذف هذا الهدف؟';

  @override
  String get deleteGoalConfirmBody =>
      'سيُفقد تقدمه وسجله. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get abandonGoalConfirmTitle => 'ترك هذا الهدف؟';

  @override
  String get abandonGoalConfirmBody =>
      'يُحفظ تقدمه ويمكنك إعادة تفعيله لاحقًا.';

  @override
  String get confirm => 'تأكيد';

  @override
  String get markPagesRead => 'تحديد صفحات كمقروءة';

  @override
  String get untilPageMode => 'حتى صفحة';

  @override
  String get pageRangeMode => 'نطاق صفحات';

  @override
  String get untilPageHint => 'يحدد كل الصفحات غير المقروءة حتى هذه النقطة.';

  @override
  String get fromPageLabel => 'من الصفحة';

  @override
  String get toPageLabel => 'إلى الصفحة';

  @override
  String get pageFieldLabel => 'الصفحة';

  @override
  String pagesToMarkSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُحدد $count صفحة كمقروءة',
      few: 'ستُحدد $count صفحات كمقروءة',
      two: 'ستُحدد صفحتان كمقروءتين',
      one: 'ستُحدد صفحة واحدة كمقروءة',
      zero: 'لا توجد صفحة جديدة للتحديد',
    );
    return '$_temp0';
  }

  @override
  String pagesAlreadyRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقروءة سابقًا',
      few: '$count مقروءة سابقًا',
      two: 'اثنتان مقروءتان سابقًا',
      one: 'واحدة مقروءة سابقًا',
    );
    return '$_temp0';
  }

  @override
  String get markAsRead => 'تحديد كمقروءة';

  @override
  String pagesMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُددت $count صفحة كمقروءة',
      few: 'حُددت $count صفحات كمقروءة',
      two: 'حُددت صفحتان كمقروءتين',
      one: 'حُددت صفحة واحدة كمقروءة',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'تراجع';

  @override
  String invalidPage(int total) {
    return 'أدخل صفحة بين 1 و $total';
  }

  @override
  String get goalName => 'اسم الهدف';

  @override
  String get goalNameHint => 'مثال: ختمة رمضان';

  @override
  String defaultGoalName(int number) {
    return 'ختمة $number';
  }

  @override
  String get goalDuration => 'المدة';

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String daysUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يومًا',
      few: 'أيام',
      two: 'يومان',
      one: 'يوم',
    );
    return '$_temp0';
  }

  @override
  String get customDuration => 'مخصصة';

  @override
  String get pickEndDate => 'تاريخ الانتهاء';

  @override
  String get goalStartPoint => 'نقطة البداية';

  @override
  String get startFromBeginning => 'بداية القرآن';

  @override
  String get startFromCurrentPage => 'الصفحة الحالية';

  @override
  String get startFromChosenPage => 'صفحة مختارة';

  @override
  String get goalStartDate => 'تاريخ البدء';

  @override
  String get today => 'اليوم';

  @override
  String get chooseDate => 'اختيار تاريخ';

  @override
  String get goalSummary => 'الملخص';

  @override
  String get pagesToRead => 'الصفحات المطلوب قراءتها';

  @override
  String averagePerDay(String pages) {
    return 'حوالي $pages صفحة في اليوم';
  }

  @override
  String get goalCreate => 'إنشاء الهدف';

  @override
  String get goalSave => 'حفظ';

  @override
  String get nextStep => 'التالي';

  @override
  String get homeReadingTitle => 'قراءة جارية';

  @override
  String get seeAllGoals => 'كل الأهداف';

  @override
  String get chooseSurah => 'اختيار سورة';

  @override
  String resumeAtPage(int page) {
    return 'المتابعة من الصفحة $page';
  }

  @override
  String goalDates(String start, String end) {
    return '$start ← $end';
  }

  @override
  String completedOn(String date) {
    return 'اكتمل في $date';
  }

  @override
  String get freeReading => 'قراءة حرة';

  @override
  String get freeReadingDescription =>
      'تصفّح المصحف دون هدف. الصفحات التي تقرؤها تُحتسب في «قراءتي».';

  @override
  String get readingActions => 'القراءة';

  @override
  String get markThisPageRead => 'تحديد هذه الصفحة كمقروءة';

  @override
  String get unmarkThisPage => 'إلغاء التحديد';

  @override
  String get readUntilHere => 'قرأت حتى هنا';

  @override
  String readUntilHereConfirm(int from, int to, String goal) {
    return 'تحديد الصفحات من $from إلى $to كمقروءة في «$goal»؟';
  }

  @override
  String get readUntilHereNothing => 'كل الصفحات حتى هنا مقروءة بالفعل.';

  @override
  String get markSeveralPages => 'تحديد عدة صفحات';

  @override
  String get viewProgress => 'عرض تقدمي';

  @override
  String get switchGoal => 'تغيير الهدف';

  @override
  String get switchGoalSubtitle => 'ستُستعاد آخر موضع قراءة له.';

  @override
  String get switchToFreeReading => 'الانتقال إلى القراءة الحرة';

  @override
  String get followAGoal => 'متابعة هدف';

  @override
  String pageNotCounted(int page) {
    return 'لم تُحتسب الصفحة $page — قراءة قصيرة جدًا';
  }

  @override
  String pageMarkedRead(int page) {
    return 'حُددت الصفحة $page كمقروءة';
  }

  @override
  String goalCompletedToast(String name) {
    return 'الحمد لله! اكتمل «$name».';
  }

  @override
  String get readingTrackingSettings => 'تتبع القراءة';

  @override
  String get readingTrackingSubtitle => 'التحقق التلقائي من الصفحات في المصحف';

  @override
  String get autoTracking => 'تتبع القراءة التلقائي';

  @override
  String get autoTrackingDescription =>
      'تُحتسب الصفحة مقروءة، في الهدف المتابَع أو في القراءة الحرة، بعد عرضها لمدة دنيا. يمكنك دائمًا تحديد الصفحات يدويًا.';

  @override
  String get autoTrackingThreshold => 'الحد الأدنى للوقت لكل صفحة';

  @override
  String secondsShort(int count) {
    return '$count ث';
  }

  @override
  String get enabled => 'مفعّل';

  @override
  String get disabled => 'معطّل';

  @override
  String todayShort(int read, int target) {
    return 'اليوم $read/$target';
  }

  @override
  String get todayDoneShort => 'تحقّق هدف اليوم ✓';

  @override
  String get markReadShort => 'تحديد كمقروءة';

  @override
  String continuousProgressLabel(int page) {
    return 'تقدم متواصل حتى الصفحة $page';
  }

  @override
  String get readingNotStarted => 'لم تُقرأ أي صفحة بعد';

  @override
  String todayTarget(int count) {
    return 'الهدف: $count صفحة';
  }

  @override
  String todayRead(int count) {
    return 'المقروء: $count صفحة';
  }

  @override
  String recommendedPace(String pages) {
    return 'حوالي $pages صفحة في اليوم حتى النهاية';
  }

  @override
  String get pagesSectionTitle => 'الصفحات';

  @override
  String get legendRead => 'مقروءة';

  @override
  String get legendUnread => 'غير مقروءة';

  @override
  String get legendSkipped => 'متخطاة';

  @override
  String get missingPages => 'الصفحات الناقصة';

  @override
  String get noMissingPages => 'لا توجد صفحة متخطاة.';

  @override
  String pageRangeLabel(int from, int to) {
    return 'الصفحات $from–$to';
  }

  @override
  String get historyTitle => 'سجل القراءة';

  @override
  String get noPagesThatDay => 'لا صفحات';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get journalTitle => 'عمليات التحقق';

  @override
  String get noValidations => 'لا يوجد تحقق بعد.';

  @override
  String get validationSourceAuto => 'تلقائي';

  @override
  String get validationSourceManual => 'يدوي';

  @override
  String get actionPage => 'صفحة';

  @override
  String get actionRange => 'نطاق صفحات';

  @override
  String get actionReadUntil => 'قرأت حتى هنا';

  @override
  String get actionJuz => 'جزء';

  @override
  String get actionHizb => 'حزب';

  @override
  String get actionSurah => 'سورة';

  @override
  String get actionUnmark => 'أُلغي التحديد';

  @override
  String get markSection => 'تحديد جزء / حزب / سورة';

  @override
  String get sectionJuz => 'جزء';

  @override
  String get sectionHizb => 'حزب';

  @override
  String get sectionSurah => 'سورة';

  @override
  String sharedPagePrevious(int page) {
    return 'الصفحة $page تحتوي أيضًا على نهاية القسم السابق. ألغِ تحديدها إن لم تقرأها كاملة.';
  }

  @override
  String sharedPageNext(int page) {
    return 'الصفحة $page تحتوي أيضًا على بداية القسم التالي. ألغِ تحديدها إن لم تقرأها كاملة.';
  }

  @override
  String includePage(int page) {
    return 'تضمين الصفحة $page';
  }

  @override
  String sectionPagesSummary(String range, String count) {
    return '$range · $count';
  }

  @override
  String markSectionConfirm(String name) {
    return 'تحديد $name كمقروء';
  }

  @override
  String get statsTitle => 'قراءتي';

  @override
  String get statTotalPages => 'الصفحات المقروءة';

  @override
  String get statKhatmCompleted => 'الختمات المكتملة';

  @override
  String get statCurrentStreak => 'السلسلة الحالية';

  @override
  String get statBestStreak => 'أفضل سلسلة';

  @override
  String get statAverage => 'المعدل اليومي (30 يومًا)';

  @override
  String get statBestDay => 'أفضل يوم';

  @override
  String get statReadingTime => 'وقت القراءة الفعلي';

  @override
  String periodDays(int count) {
    return '$count ي';
  }

  @override
  String get chartTitle => 'الصفحات في اليوم';

  @override
  String get statsSubtitle => 'صفحاتك المقروءة يومًا بعد يوم';

  @override
  String freePagesToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة اليوم',
      few: '$count صفحات اليوم',
      two: 'صفحتان اليوم',
      one: 'صفحة واحدة اليوم',
    );
    return '$_temp0';
  }

  @override
  String statTodayPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
      zero: 'لا شيء حتى الآن',
    );
    return '$_temp0';
  }

  @override
  String statInGoals(int count) {
    return '$count في أهدافك';
  }

  @override
  String statInFreeReading(int count) {
    return '$count في القراءة الحرة';
  }

  @override
  String get byGoalTitle => 'حسب الهدف';

  @override
  String get completedKhatmTitle => 'الختمات المكتملة';

  @override
  String get noStatsYet => 'اقرأ بعض صفحات المصحف وسيظهر أداؤك هنا.';

  @override
  String hoursMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String minutesOnly(int minutes) {
    return '$minutes د';
  }

  @override
  String get encouragement => 'واصل على وتيرتك.';

  @override
  String get reminderDaily => 'تذكير يومي';

  @override
  String get reminderTime => 'وقت التذكير';

  @override
  String get reminderSheetHint =>
      'يُرسل تذكير في هذا الوقت ما لم يتحقق هدف اليوم.';

  @override
  String get setReminder => 'تذكير';

  @override
  String get remindersGlobal => 'تذكيرات القراءة';

  @override
  String get remindersGlobalDescription =>
      'السماح بالتذكيرات للأهداف التي تطلبها. لا يُرسل شيء بعد تحقق هدف اليوم.';

  @override
  String get reminderPermissionDenied =>
      'الإشعارات معطّلة للتطبيق. فعّلها في إعدادات الهاتف لتلقي التذكيرات.';

  @override
  String get reminderTitle => 'قراءتك لليوم';

  @override
  String reminderBodySingle(int count, String goal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقيت $count صفحة لـ «$goal».',
      few: 'بقيت $count صفحات لـ «$goal».',
      two: 'بقيت صفحتان لـ «$goal».',
      one: 'بقيت صفحة واحدة لـ «$goal».',
    );
    return '$_temp0';
  }

  @override
  String reminderBodyMulti(int count) {
    return '$count أهداف بانتظار قراءتك.';
  }

  @override
  String get goalCompletedTitle => 'الحمد لله!';

  @override
  String get goalCompletedBody => 'لقد أتممت ختمتك للقرآن الكريم.';

  @override
  String actualDuration(String days) {
    return 'المدة الفعلية: $days';
  }

  @override
  String get startNewKhatm => 'ختمة جديدة';

  @override
  String get viewHistory => 'عرض السجل';

  @override
  String get readingGoalsHintTitle => 'تابع قراءتك';

  @override
  String get readingGoalsHintBody =>
      'أنشئ هدفًا لتعرف كل يوم عدد الصفحات التي تقرؤها، وتحقق من تقدمك مباشرة في المصحف.';

  @override
  String get later => 'لاحقًا';

  @override
  String get markPagesShort => 'تحديد صفحات';

  @override
  String get markSectionShort => 'تحديد قسم';

  @override
  String statBestDayOn(String date) {
    return 'أفضل يوم · $date';
  }

  @override
  String readUntilHereConfirmSingle(int page, String goal) {
    return 'تحديد الصفحة $page كمقروءة في «$goal»؟';
  }

  @override
  String surahAyahCount(int count) {
    return '$count آية';
  }

  @override
  String get totalLabel => 'الإجمالي';

  @override
  String get lastPageReadTag => 'آخر صفحة مقروءة';

  @override
  String lastPageReadLabel(int page) {
    return 'آخر صفحة مقروءة: $page';
  }

  @override
  String get readUntilHereSubtitle => 'تحديد كل الصفحات حتى هذه الصفحة';

  @override
  String get markSeveralPagesSubtitle => 'حتى صفحة أو نطاق';

  @override
  String get markSectionSubtitle => 'تحديد حسب الوحدة';

  @override
  String get viewProgressSubtitle => 'الإحصاءات والأيام المتبقية';

  @override
  String get followAGoalSubtitle => 'استئناف ختمة جارية';

  @override
  String get newGoalSubtitle => 'اختيار مدة ونقطة بداية';

  @override
  String get freeReadingShort => 'تصفّح المصحف دون هدف.';

  @override
  String pageOfTotal(int total) {
    return 'صفحة من $total';
  }

  @override
  String get juzEndChip => 'نهاية الجزء';

  @override
  String get hizbEndChip => 'نهاية الحزب';

  @override
  String pagesInRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة في النطاق',
      one: 'صفحة واحدة في النطاق',
    );
    return '$_temp0';
  }

  @override
  String get rangeInverted => 'نطاق معكوس — لا صفحات جديدة للتحديد.';

  @override
  String get customDurationLabel => 'مدة مخصصة';

  @override
  String pagesPerDayApprox(String pages) {
    return '~$pages صفحة/يوم';
  }

  @override
  String get chooseShort => 'اختيار';

  @override
  String get pickEndDateAction => 'اختيار تاريخ الانتهاء';

  @override
  String get verseOfTheDay => 'آية اليوم';

  @override
  String get listenAction => 'استمع';

  @override
  String get anotherVerse => 'آية أخرى';

  @override
  String get ramadanGreeting => 'رمضان مبارك';

  @override
  String get ramadanTagline => 'شهر القرآن';

  @override
  String get ramadanTheme => 'مظهر رمضان';

  @override
  String get ramadanThemeSubtitle => 'تزيين التطبيق بألوان رمضان';

  @override
  String ramadanDay(int day) {
    return 'اليوم $day من رمضان';
  }

  @override
  String ramadanNight(int night) {
    return 'الليلة $night من رمضان';
  }

  @override
  String ramadanTonight(int night) {
    return 'هذا المساء: الليلة $night';
  }

  @override
  String get ramadanStartsTonight => 'يبدأ رمضان هذا المساء';

  @override
  String get ramadanLastTenNights => 'العشر الأواخر';

  @override
  String get eidGreeting => 'عيد مبارك';

  @override
  String get eidTagline => 'كل عام وأنتم بخير';

  @override
  String get ramadanAdjustDate => 'تعديل التاريخ';

  @override
  String get ramadanStartTitle => 'بداية رمضان لديك';

  @override
  String get ramadanStartSubtitle => 'في أي يوم بدأت جماعتك الصيام؟';

  @override
  String ramadanStartToday(String date) {
    return 'اليوم، $date';
  }

  @override
  String get ramadanStartOutside => 'خارج رمضان';

  @override
  String get ramadanStartNote =>
      'تتبع أيام التطبيق ولياليه هذا الاختيار. يمكنك تغييره في أي وقت.';

  @override
  String get ramadanStartSetting => 'بداية رمضان';

  @override
  String get ramadanStartKhatm => 'ابدأ ختمتي';

  @override
  String get ramadanKhatmName => 'ختمة رمضان';

  @override
  String get shareBgRamadan => 'ليلة رمضان';

  @override
  String get goToVerse => 'الانتقال إلى آية';

  @override
  String goToVerseField(int max) {
    return 'رقم الآية (من 1 إلى $max)';
  }

  @override
  String goToVerseInvalid(int max) {
    return 'أدخل رقمًا بين 1 و$max';
  }

  @override
  String get goToPage => 'الانتقال إلى صفحة';

  @override
  String goToPageField(int max) {
    return 'رقم الصفحة (من 1 إلى $max)';
  }

  @override
  String get goToVerseConfirm => 'انتقال';

  @override
  String verseLabel(int number) {
    return 'الآية $number';
  }

  @override
  String get searchReferenceHint =>
      'نصيحة: اكتب مرجعًا مثل 2:255 أو البقرة 255 لفتح الآية مباشرة.';

  @override
  String goToVerseHint(int max) {
    return 'الانتقال إلى آية (من 1 إلى $max)';
  }

  @override
  String get surahList => 'قائمة السور';

  @override
  String resumedAtVerse(int number) {
    return 'متابعة القراءة من الآية $number';
  }

  @override
  String get displayAndSettings => 'العرض والإعدادات';

  @override
  String get followVerses => 'تتبّع التلاوة';

  @override
  String get stopFollowingVerses => 'إيقاف التتبّع';

  @override
  String get shareVideoNeedsAudio =>
      'يحتاج الفيديو إلى تلاوة هذه السورة، وهي غير محمّلة بعد. حمّلها الآن لإنشاء الفيديو.';

  @override
  String get shareVideoCreate => 'إنشاء الفيديو';

  @override
  String get dailyReminderTitle => 'تذكيرك اليومي';

  @override
  String get dailyReminderUnavailable => 'التذكير غير متاح';

  @override
  String get dailyReminderInvocationsTab => 'أدعية قرآنية';

  @override
  String get reminderTabReminders => 'تذكيرات';

  @override
  String get reminderInvocationsTitle => 'أدعية من القرآن';

  @override
  String reminderAll(int count) {
    return 'الكل · $count';
  }

  @override
  String get reminderEmpty => 'لا شيء للعرض حاليًا.';

  @override
  String get reminderListen => 'استمع';

  @override
  String get reminderStop => 'إيقاف';

  @override
  String get reminderTafsir => 'تفسير ولوفي';

  @override
  String get reminderKeep => 'احفظ';

  @override
  String get reminderKept => 'محفوظ';

  @override
  String get reminderShare => 'شارك';

  @override
  String get reminderQuran => 'المصحف';

  @override
  String get reminderClose => 'إغلاق';

  @override
  String reminderNextHint(String theme, String reference) {
    return 'اسحب للأعلى · $theme · $reference';
  }

  @override
  String get reminderLastHint => 'هذه آخر بطاقة';

  @override
  String get reminderRecitationUnavailable =>
      'التلاوة غير متاحة حاليًا. تحقّق من الاتصال.';

  @override
  String get reminderSeeFullVerse => 'عرض الآية كاملة';

  @override
  String reminderFullVerseTitle(String reference) {
    return 'الآية كاملة · $reference';
  }

  @override
  String reminderAlsoIn(String references) {
    return 'وأيضًا في $references';
  }

  @override
  String reminderCounter(int index, int total, String theme) {
    return '$index / $total · $theme';
  }

  @override
  String get reminderInvocationTitle => 'دعاء';

  @override
  String get reminderSwipeInvocation => 'اسحب للدعاء التالي في الموضوع';

  @override
  String get reminderMine => 'تذكيراتي';

  @override
  String reminderKeptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية محفوظة',
      few: '$count آيات محفوظة',
      two: 'آيتان محفوظتان',
      one: 'آية محفوظة',
      zero: 'لا آيات محفوظة',
    );
    return '$_temp0';
  }

  @override
  String get reminderNoFavorites => 'احفظ تذكيرًا أو دعاءً بالقلب لتجده هنا.';

  @override
  String get reminderRemove => 'إزالة من تذكيراتي';

  @override
  String get reminderTafsirTitle => 'التفسير بالولوفية';

  @override
  String get reminderTafsirHint =>
      'يتلو التفسير الآية بالعربية أولًا ثم يشرحها بالولوفية.';

  @override
  String get reminderTafsirHintWolof =>
      'شرح الآية بالولوفية دون التلاوة بالعربية.';

  @override
  String get reminderOpenInQuran => 'افتح في المصحف';

  @override
  String get reminderShareTitle => 'شارك هذا التذكير';

  @override
  String get reminderShareInvocationTitle => 'شارك هذا الدعاء';

  @override
  String get reminderShareHeader => 'تذكير من القرآن';

  @override
  String get reminderShareInvocationHeader => 'دعاء من القرآن';

  @override
  String get reminderShareImage => 'شارك الصورة';

  @override
  String get reminderShareLinksNote =>
      'تُضاف روابط Google Play وApp Store إلى رسالة المشاركة.';

  @override
  String reminderShareMessage(
    String title,
    String reference,
    String android,
    String ios,
  ) {
    return '$title · $reference\nتطبيق Coran Wolof على أندرويد: $android\nعلى آيفون: $ios';
  }

  @override
  String get reminderStoresLine => 'Google Play · App Store';

  @override
  String get reminderThemeSavoirEtReflexion => 'العلم والتفكّر';

  @override
  String get reminderThemeFoiEtTawhid => 'الإيمان والتوحيد';

  @override
  String get reminderThemeEsperanceEtReconfort => 'الرجاء والطمأنينة';

  @override
  String get reminderThemeGratitude => 'الشكر';

  @override
  String get reminderThemeVieEtAuDela => 'الدنيا والآخرة';

  @override
  String get reminderThemePriereEtAdoration => 'الصلاة والعبادة';

  @override
  String get reminderThemeJusticeEtHonnetete => 'العدل والأمانة';

  @override
  String get reminderThemePatience => 'الصبر';

  @override
  String get reminderThemeParoleEtComportement => 'القول والسلوك';

  @override
  String get reminderThemeConfianceEnAllah => 'التوكّل على الله';

  @override
  String get reminderThemeInvocation => 'الدعاء';

  @override
  String get reminderThemeRepentir => 'التوبة';

  @override
  String get reminderThemeParentsEtFamille => 'الوالدان والأسرة';

  @override
  String get reminderThemeHumilite => 'التواضع';

  @override
  String get reminderThemeMisericordeEtPardon => 'الرحمة والمغفرة';

  @override
  String get reminderThemeGenerosite => 'الكرم والإنفاق';

  @override
  String get reminderThemeProtection => 'الحماية';

  @override
  String get reminderThemePardonEtMisericorde => 'المغفرة والرحمة';

  @override
  String get reminderThemeAideEtVictoire => 'العون والنصر';

  @override
  String get reminderThemeGuidanceEtFermete => 'الهداية والثبات';

  @override
  String get reminderThemeFamilleEtDescendance => 'الأسرة والذرية';

  @override
  String get reminderThemeMortEtAuDela => 'الموت والآخرة';

  @override
  String get reminderThemeBienIciBasEtAuDela => 'خير الدنيا والآخرة';

  @override
  String get reminderThemePatienceEtEpreuve => 'الصبر والابتلاء';

  @override
  String get reminderThemeSavoirEtSagesse => 'العلم والحكمة';

  @override
  String get reminderThemeParents => 'الوالدان';

  @override
  String get reminderThemeAcceptationDesOeuvres => 'قبول الأعمال';

  @override
  String get homeGoals => 'الأهداف';

  @override
  String get startReading => 'ابدأ القراءة';

  @override
  String get startReadingAction => 'ابدأ';

  @override
  String get resumeReading => 'متابعة';

  @override
  String get prayerGoalTitle => 'أفهم صلاتي';

  @override
  String get prayerGoalStart => 'معاني الفاتحة وآخر عشر سور';

  @override
  String prayerGoalProgress(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أتقنت $count سورة من $total',
      few: 'أتقنت $count سور من $total',
      two: 'أتقنت سورتين من $total',
      one: 'أتقنت سورة واحدة من $total',
    );
    return '$_temp0';
  }

  @override
  String get dailyQuestionTitle => 'سؤال اليوم';

  @override
  String get dailyQuestionWaiting => 'سؤال جديد في انتظارك';

  @override
  String get dailyQuestionDone => 'أجبت عن سؤال اليوم';

  @override
  String get backupTitle => 'نسخة احتياطية من تقدمي';

  @override
  String get backupSubtitle => 'ملف تحفظه حيث تشاء';

  @override
  String get backupNever => 'لا يوجد ملف بعد';

  @override
  String backupLast(String date) {
    return 'آخر ملف: $date';
  }

  @override
  String get backupExplanation =>
      'ملف صغير فيه مسابقتك وأهدافك وقراءاتك وعلاماتك المرجعية وإعداداتك. احفظه حيث تشاء: Drive أو واتساب أو البريد… لا يحتوي على الصوت المحمّل.';

  @override
  String get backupSave => 'حفظ تقدمي';

  @override
  String get backupRestore => 'استعادة ملف';

  @override
  String get backupSaved => 'تم حفظ تقدمك';

  @override
  String get backupSaveFailed => 'تعذر إنشاء الملف.';

  @override
  String get backupUnreadable =>
      'هذا الملف ليس نسخة احتياطية من التطبيق، أو أنه تالف. لم يتغير شيء.';

  @override
  String get backupNewer =>
      'هذا الملف من إصدار أحدث. حدّث التطبيق ثم حاول مجددًا. لم يتغير شيء.';

  @override
  String get backupConfirmTitle => 'هل تريد استعادة هذا الملف؟';

  @override
  String backupFileDate(String date) {
    return 'هذا الملف، أُنشئ في $date';
  }

  @override
  String backupPhoneDate(String date) {
    return 'هذا الهاتف، آخر استخدام في $date';
  }

  @override
  String get backupPhoneEmpty => 'لا يوجد تقدم على هذا الهاتف بعد.';

  @override
  String get backupReplaces =>
      'سيُستبدل تقدم هذا الهاتف، ولن تتمكن من استرجاعه.';

  @override
  String get backupOlder => 'هذا الملف أقدم مما على هذا الهاتف.';

  @override
  String get backupReplaceAction => 'استبدال';

  @override
  String get backupRestoreAction => 'استعادة';

  @override
  String backupGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count هدفًا',
      few: '$count أهداف',
      two: 'هدفان',
      one: 'هدف واحد',
      zero: 'لا أهداف',
    );
    return '$_temp0';
  }

  @override
  String backupBookmarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count علامة مرجعية',
      few: '$count علامات مرجعية',
      two: 'علامتان مرجعيتان',
      one: 'علامة مرجعية واحدة',
      zero: 'لا علامات مرجعية',
    );
    return '$_temp0';
  }

  @override
  String backupAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إجابة في المسابقة',
      few: '$count إجابات في المسابقة',
      two: 'إجابتان في المسابقة',
      one: 'إجابة واحدة في المسابقة',
      zero: 'لا إجابات في المسابقة',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoredTitle => 'تمت استعادة تقدمك';

  @override
  String get backupRestoredBody => 'عاد كل ما كان في الملف.';

  @override
  String get backupFailedTitle => 'تعذرت الاستعادة';

  @override
  String get backupFailedBody => 'لم يتغير تقدمك.';

  @override
  String get correctedAudioTitle => 'تم تصحيح الصوت';

  @override
  String correctedAudioOne(String surah) {
    return 'تم تصحيح صوت سورة $surah: لم تكن بعض الآيات في مكانها.';
  }

  @override
  String correctedAudioSeveral(String surahs) {
    return 'تم تصحيح صوت السور $surahs: لم تكن بعض الآيات في مكانها.';
  }

  @override
  String correctedAudioMore(String surahs, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سورة أخرى',
      few: '$count سور أخرى',
      two: 'سورتين أخريين',
      one: 'سورة أخرى',
    );
    return 'تم تصحيح صوت السور $surahs و$_temp0: لم تكن بعض الآيات في مكانها.';
  }

  @override
  String correctedAudioLastTwo(String first, String last) {
    return '$first و$last';
  }

  @override
  String updateAudio(int megabytes) {
    return 'تحديث ($megabytes ميغابايت)';
  }

  @override
  String correctedAudioMark(int megabytes) {
    return 'تم تصحيح الصوت · تحديث ($megabytes ميغابايت)';
  }

  @override
  String surahAudioUpdated(String surah) {
    return 'تم تحديث صوت سورة $surah';
  }

  @override
  String get quranAndWolof => 'القرآن والولوفية';

  @override
  String get quranOnly => 'القرآن فقط';

  @override
  String get arabicAndWolofDescription => 'تلاوة الإمام ثم شرحه بالولوفية';

  @override
  String get quranAndWolofDescription =>
      'كل آية ثم شرحها بالولوفية بصوت الإمام سار';

  @override
  String get quranOnlyDescription => 'التلاوة دون شرح';

  @override
  String get recitersSection => 'القراء';

  @override
  String get reciterWithdrawn => 'لم يعد متاحًا';

  @override
  String reciterNoLongerAvailable(String name) {
    return 'لم يعد $name متاحًا. عدت إلى الاستماع إلى الإمام سار.';
  }

  @override
  String get wolofMissing =>
      'التلاوة موجودة على هاتفك، لكن شرح هذه السورة بالولوفية لم يُحمّل بعد.';

  @override
  String get downloadWolof => 'تنزيل الولوفية';

  @override
  String downloadWolofSize(int megabytes) {
    return 'تنزيل الولوفية · $megabytes ميغابايت';
  }

  @override
  String get listenInArabicThisTime => 'الاستماع بالعربية هذه المرة';

  @override
  String get shareVideoSound => 'صوت الفيديو';

  @override
  String get shareVideoArabicKept =>
      'تعذّر حذف العربية من بعض هذه الآيات، وستبقى في الفيديو.';

  @override
  String get shareVideoArabicOnly => 'فيديو بالعربية فقط';

  @override
  String shareVideoVoiceNotAllowed(String name) {
    return 'لا يُسمح بمشاركة فيديو بصوت $name. يمكنك مشاركة الصورة، أو إنشاء الفيديو بصوت الإمام سار.';
  }

  @override
  String get shareVideoWithImamSarr => 'فيديو بصوت الإمام سار';

  @override
  String get preparingAudio => 'جارٍ تحضير الصوت…';

  @override
  String get mobileDataListenTitle => 'الاستماع بدون واي فاي';

  @override
  String mobileDataListenMessage(int megabytes) {
    return 'سيُستهلك $megabytes ميغابايت من بيانات الهاتف.';
  }

  @override
  String get mobileDataListenNote =>
      'فوق 20 ميغابايت سيسألك التطبيق من جديد. يمكنك تغيير هذا الاختيار في إعدادات القرآن.';

  @override
  String get listeningNeedsConnection => 'يلزم الاتصال بالإنترنت لسماع ما يلي.';

  @override
  String get listeningNeedsMobileData =>
      'هذا الصوت غير موجود بعد على هاتفك، والواي فاي غير متاح.';

  @override
  String listeningNextOnMobileData(int megabytes) {
    return 'ما يلي يحتاج $megabytes ميغابايت من بيانات الهاتف.';
  }

  @override
  String get mobileDataSetting => 'الاستماع عبر بيانات الهاتف';

  @override
  String get mobileDataSettingSubtitle =>
      'بدون واي فاي، السؤال فقط فوق 20 ميغابايت';

  @override
  String get keptAudioSetting => 'الصوتيات المحفوظة تلقائيًا';

  @override
  String get keptAudioSettingSubtitle =>
      'ما تستمع إليه يبقى في الهاتف حتى هذا الحجم';

  @override
  String get keptAudioDescription =>
      'بعد ذلك تُحذف الصوتيات الأقدم استماعًا. أما ما قمت بتنزيله بنفسك فلا يُحذف أبدًا.';

  @override
  String keptAudioUsed(String used, String limit) {
    return '$used من $limit';
  }

  @override
  String get keptAudioLimit => 'الحجم الأقصى';

  @override
  String keptAudioClear(String size) {
    return 'إفراغ ($size)';
  }

  @override
  String get keptAudioEmpty => 'لا شيء لإفراغه';

  @override
  String get keptAudioInUse => 'يُحتفظ بالصوت الجاري الاستماع إليه.';

  @override
  String megabytesShort(int count) {
    return '$count ميغابايت';
  }

  @override
  String gigabytesShort(int count) {
    return '$count غيغابايت';
  }

  @override
  String get voiceClosed =>
      'هذا الصوت غير متاح حاليًا. ما هو موجود في هاتفك يبقى فيه.';

  @override
  String get voiceClosedQuestion =>
      'هل تريد الاستماع مع الإمام سار هذه المرة؟ لن يتغير إعدادك.';

  @override
  String get listenWithImamSarr => 'الاستماع مع الإمام سار';

  @override
  String get recitationSourceTitle => 'مصدر التلاوات';

  @override
  String get keptRecitationsTitle =>
      'هل تريد الاحتفاظ بالسور التي تستمع إليها؟';

  @override
  String get keptRecitationsBody =>
      'ستبقى في هاتفك لتستمع إليها مرة أخرى دون اتصال.';

  @override
  String get keptRecitationsNote =>
      'وإلا تُحذف بعد سبعة أيام كل تلاوة لم تقم بتنزيلها بنفسك. يمكنك تغيير هذا الاختيار في إعدادات القرآن.';

  @override
  String get keptRecitationsYes => 'احتفظ بها';

  @override
  String get keptRecitationsNo => 'لا، شكرًا';

  @override
  String get keptRecitationsSetting => 'الاحتفاظ بالتلاوات المسموعة';

  @override
  String keptRecitationsSettingSubtitle(int megabytes) {
    return 'وإلا تُحذف بعد سبعة أيام. لا تتجاوز أبدًا $megabytes ميغابايت.';
  }

  @override
  String get playbackModeOffShort => 'بدون تكرار';

  @override
  String get playbackModeRepeatOneShort => 'تكرار';

  @override
  String get playbackModeRepeatAllShort => 'تكرار الكل';

  @override
  String get playbackModeShuffleShort => 'عشوائي';

  @override
  String verseOfCount(int verse, int count) {
    return 'الآية $verse من $count';
  }

  @override
  String get surahIntroduction => 'المقدمة';

  @override
  String get shareChooseVerses => 'اختيار الآيات';

  @override
  String get shareWholeSurah => 'السورة كاملة';

  @override
  String get shareTapToAdd => 'المس آية أخرى لإضافتها.';

  @override
  String get shareTapToRemove => 'المس أول آية أو آخرها لإزالتها.';

  @override
  String shareImageOfVerse(int verse) {
    return 'صورة · الآية $verse';
  }

  @override
  String get shareLengthUnknown => 'تظهر المدة عندما يكون الصوت على الهاتف.';
}
