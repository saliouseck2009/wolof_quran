import '../database_helper.dart';
import '../quiz/quiz_schema.dart';

/// What a backup file takes. Every table is in one of the two lists (a test
/// checks it): a new one must be sorted when it is created.
abstract final class BackupContents {
  static const List<String> tables = [
    DatabaseHelper.bookmarksTable,
    DatabaseHelper.readingGoalsTable,
    DatabaseHelper.readingGoalPagesTable,
    DatabaseHelper.readingValidationsTable,
    DatabaseHelper.readingSessionsTable,
    QuizSchema.sessions,
    QuizSchema.answers,
    QuizSchema.reviewCards,
    QuizSchema.mancheResults,
    QuizSchema.dailyActivity,
    QuizSchema.dailyPicks,
    QuizSchema.listeningPassages,
    QuizSchema.devineStats,
    QuizSchema.devineConfusions,
    QuizSchema.reminderCards,
    QuizSchema.reminderDaily,
    QuizSchema.surahTests,
    QuizSchema.surahMedals,
    QuizSchema.discoveredVerses,
    QuizSchema.duels,
    QuizSchema.badges,
    QuizSchema.mastery,
  ];

  /// They describe files that are on this phone only.
  static const List<String> deviceTables = [
    DatabaseHelper.downloadedSurahsTable,
    DatabaseHelper.downloadQueueTable,
    QuizSchema.audioCache,
    QuizSchema.audioDownloadQueue,
  ];

  /// The settings, with their type: a file is not trusted to have the right
  /// one. Left out: what the phone downloaded, the caches, and the consent
  /// to the statistics, given on each phone.
  static const Map<String, Type> settings = {
    'app_language': String,
    'selected_theme_mode': int,
    'selected_quran_translation': int,
    'selected_reciter_id': String,
    'ayah_font_size': double,
    'audio_playback_mode': String,
    'audio_reciter_modes': List<String>,
    'audio_first_recordings': bool,
    'mushaf_theme': int,
    'mushaf_tajweed_enabled': bool,
    'mushaf_long_press_hint_seen': bool,
    'mushaf_last_read_page': int,
    'surah_last_place': String,
    'reading_goals_hint_seen': bool,
    'reading_active_goal_id': String,
    'reading_reminders_enabled': bool,
    'reading_auto_tracking_enabled': bool,
    'reading_auto_tracking_threshold_seconds': int,
    'quiz_reminder_enabled': bool,
    'quiz_reminder_moment': String,
    'quiz_reminder_minutes': int,
    'quiz_reminder_offered': bool,
    'quiz_vibrations': bool,
    'quiz_sounds': bool,
    'quiz_helps': bool,
    'keep_listened_recitations': bool,
    'quiz_medals_seen': List<String>,
    'quiz_challenge_timer': bool,
    'quiz_duel_names': List<String>,
  };
}
