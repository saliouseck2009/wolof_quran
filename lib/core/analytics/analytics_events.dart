/// Names of the events, described in `docs/analytics.md`. A renamed event
/// starts a new series in the reports: add names, do not change them.
class AnalyticsEvents {
  const AnalyticsEvents._();

  static const surahOpen = 'surah_open';
  static const mushafSession = 'mushaf_session';

  static const audioStart = 'audio_start';
  static const audioProgress = 'audio_progress';
  static const audioSession = 'audio_session';
  static const audioSurahComplete = 'audio_surah_complete';

  static const downloadStart = 'audio_download_start';
  static const downloadSuccess = 'audio_download_success';
  static const downloadFail = 'audio_download_fail';

  static const goalCreate = 'goal_create';
  static const goalComplete = 'goal_complete';
  static const goalAbandon = 'goal_abandon';
  static const goalPause = 'goal_pause';
  static const goalReminder = 'goal_reminder';

  static const quizStart = 'quiz_start';
  static const quizComplete = 'quiz_complete';
  static const quizQuit = 'quiz_quit';

  static const search = 'quran_search';
  static const contentShare = 'content_share';
  static const supportAction = 'support_action';
  static const reminderOpen = 'reminder_open';
}

/// The surah of an event, twice. Google Analytics does not read a number as a
/// dimension in an app, so only the text can sort a report by surah.
Map<String, Object?> surahParameters(int surah) => {
  'surah': surah,
  'surah_code': 's_${'$surah'.padLeft(3, '0')}',
};

class AnalyticsUserProperties {
  const AnalyticsUserProperties._();

  static const appLanguage = 'app_language';
  static const themeMode = 'theme_mode';
  static const reciter = 'reciter';
  static const translation = 'translation';
}
