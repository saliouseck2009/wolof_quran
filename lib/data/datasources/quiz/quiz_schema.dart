import 'package:sqflite/sqflite.dart';

/// Tables of the quiz progress, added in database version 5 ([create]);
/// the daily question picks came with version 6 ([createVersion6]).
///
/// Instants are INTEGER milliseconds UTC, like the rest of
/// `DatabaseHelper`; local days are TEXT `YYYY-MM-DD`. The sqlite of
/// Android 7 (3.9) has no UPSERT: writers use INSERT OR IGNORE then UPDATE.
class QuizSchema {
  const QuizSchema._();

  static const String sessions = 'quiz_sessions';
  static const String answers = 'quiz_answers';
  static const String reviewCards = 'quiz_review_cards';
  static const String mancheResults = 'quiz_manche_results';

  /// Shared with the reading of the Mushaf later on.
  static const String dailyActivity = 'daily_activity';

  /// The question of each day, chosen once (version 6).
  static const String dailyPicks = 'quiz_daily_picks';
  static const String audioCache = 'quiz_audio_cache';
  static const String audioDownloadQueue = 'quiz_audio_download_queue';
  static const String listeningPassages = 'quiz_listening_passages';
  static const String devineStats = 'quiz_devine_stats';
  static const String devineConfusions = 'quiz_devine_confusions';
  static const String reminderCards = 'reminder_cards';
  static const String reminderDaily = 'reminder_daily';
  static const String surahTests = 'quiz_surah_tests';
  static const String surahMedals = 'quiz_surah_medals';
  static const String discoveredVerses = 'quiz_discovered_verses';
  static const String duels = 'quiz_duels';
  static const String badges = 'quiz_badges';
  static const String mastery = 'quiz_mastery';

  static Future<void> create(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $sessions (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        ref TEXT NOT NULL,
        content_version TEXT NOT NULL,
        rules_json TEXT NOT NULL,
        params_json TEXT NOT NULL,
        items_json TEXT NOT NULL,
        queue_json TEXT NOT NULL,
        position INTEGER NOT NULL DEFAULT 0,
        streak INTEGER NOT NULL DEFAULT 0,
        pending_help_json TEXT,
        status TEXT NOT NULL,
        result_json TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        completed_at INTEGER
      )
    ''');
    // One game in progress per round (and one revision) at most.
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_quiz_sessions_in_progress
      ON $sessions (kind, ref) WHERE status = 'in_progress'
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        item_index INTEGER NOT NULL,
        attempt INTEGER NOT NULL,
        question_id TEXT NOT NULL,
        knowledge_key TEXT NOT NULL,
        game TEXT NOT NULL,
        outcome TEXT NOT NULL,
        help_json TEXT NOT NULL,
        chosen_index INTEGER NOT NULL,
        duration_ms INTEGER,
        answered_at INTEGER NOT NULL,
        local_date TEXT NOT NULL,
        UNIQUE (session_id, item_index, attempt)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quiz_answers_knowledge
      ON $answers (knowledge_key)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quiz_answers_date
      ON $answers (local_date)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $reviewCards (
        knowledge_key TEXT PRIMARY KEY,
        game TEXT NOT NULL,
        step_index INTEGER NOT NULL,
        due_date TEXT NOT NULL,
        mastered INTEGER NOT NULL DEFAULT 0,
        mastered_date TEXT,
        last_question_id TEXT,
        last_wrong_date TEXT,
        lapses INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quiz_review_cards_due
      ON $reviewCards (mastered, due_date)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $mancheResults (
        manche_id TEXT PRIMARY KEY,
        recit_id TEXT NOT NULL,
        best_stars INTEGER NOT NULL,
        last_stars INTEGER NOT NULL,
        completed_count INTEGER NOT NULL,
        first_completed_at INTEGER NOT NULL,
        last_completed_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $dailyActivity (
        local_date TEXT PRIMARY KEY,
        quiz_answers INTEGER NOT NULL DEFAULT 0,
        reading_pages INTEGER NOT NULL DEFAULT 0,
        grace_used INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await createVersion6(db);
    await createVersion7(db);
    await createVersion8(db);
    await createVersion9(db);
    await createVersion10(db);
    await createVersion11(db);
  }

  /// Added in version 6: the question chosen for each local day, kept so
  /// the home, the notification and the screen show the same one.
  static Future<void> createVersion6(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $dailyPicks (
        local_date TEXT PRIMARY KEY,
        question_id TEXT NOT NULL,
        knowledge_key TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> createVersion7(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $audioCache (
        cache_key TEXT PRIMARY KEY,
        reciter_id TEXT NOT NULL,
        bitrate_kbps INTEGER NOT NULL,
        surah INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        relative_path TEXT NOT NULL,
        bytes INTEGER NOT NULL,
        source TEXT NOT NULL,
        verified_at INTEGER NOT NULL,
        last_used_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quiz_audio_cache_last_used
      ON $audioCache (last_used_at)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $audioDownloadQueue (
        id TEXT PRIMARY KEY,
        cache_key TEXT NOT NULL,
        group_id TEXT NOT NULL,
        purpose TEXT NOT NULL,
        priority INTEGER NOT NULL,
        wifi_only INTEGER NOT NULL,
        state TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        next_attempt_at INTEGER,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        UNIQUE (cache_key, purpose, group_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quiz_audio_queue_ready
      ON $audioDownloadQueue (state, priority, next_attempt_at)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $listeningPassages (
        id TEXT PRIMARY KEY,
        surah INTEGER NOT NULL,
        start_ayah INTEGER NOT NULL,
        end_ayah INTEGER NOT NULL,
        next_ayah INTEGER,
        status TEXT NOT NULL,
        question_ids_json TEXT NOT NULL,
        content_version TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        completed_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_quiz_listening_passages_status
      ON $listeningPassages (status, created_at)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $devineStats (
        mode TEXT NOT NULL,
        level TEXT NOT NULL,
        best_score INTEGER NOT NULL DEFAULT 0,
        best_streak INTEGER NOT NULL DEFAULT 0,
        qualifying_streak INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (mode, level)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $devineConfusions (
        mode TEXT NOT NULL,
        excerpt_id TEXT NOT NULL,
        correct_surah INTEGER NOT NULL,
        chosen_surah INTEGER NOT NULL,
        wrong_count INTEGER NOT NULL DEFAULT 1,
        last_wrong_at INTEGER NOT NULL,
        PRIMARY KEY (mode, excerpt_id, chosen_surah)
      )
    ''');
  }

  /// Version 9: the surah tests, their medals and the verses discovered in
  /// them, and what a game freezes besides its rules (`context_json`).
  /// A part is known by its verses: its size can change remotely.
  static Future<void> createVersion9(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $surahTests (
        surah INTEGER NOT NULL,
        start_ayah INTEGER NOT NULL,
        end_ayah INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_score INTEGER NOT NULL DEFAULT 0,
        best_score INTEGER NOT NULL DEFAULT 0,
        question_count INTEGER NOT NULL DEFAULT 0,
        first_passed_at INTEGER,
        review_pending INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (surah, start_ayah, end_ayah)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $surahMedals (
        surah INTEGER PRIMARY KEY,
        earned_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $discoveredVerses (
        surah INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        first_seen_at INTEGER NOT NULL,
        PRIMARY KEY (surah, ayah)
      )
    ''');
    final columns = await db.rawQuery('PRAGMA table_info($sessions)');
    if (!columns.any((column) => column['name'] == 'context_json')) {
      await db.execute('ALTER TABLE $sessions ADD COLUMN context_json TEXT');
    }
  }

  /// Duels played to their end (never the first names), badges, and the
  /// duels in the activity of the day.
  static Future<void> createVersion10(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $duels (
        id TEXT PRIMARY KEY,
        played_at INTEGER NOT NULL,
        local_date TEXT NOT NULL,
        theme TEXT NOT NULL,
        question_count INTEGER NOT NULL,
        score_1 INTEGER NOT NULL,
        score_2 INTEGER NOT NULL,
        correct_1 INTEGER NOT NULL,
        correct_2 INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $badges (
        badge TEXT PRIMARY KEY,
        earned_at INTEGER NOT NULL,
        announced_at INTEGER
      )
    ''');
    final columns = await db.rawQuery('PRAGMA table_info($dailyActivity)');
    if (!columns.any((column) => column['name'] == 'duels')) {
      await db.execute(
        'ALTER TABLE $dailyActivity ADD COLUMN duels INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  /// Where the player is with each thing to know: a verse (`verset:67:3`),
  /// the number of a surah (`numero:67`). The days are local days.
  static Future<void> createVersion11(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $mastery (
        key TEXT PRIMARY KEY,
        surah INTEGER NOT NULL,
        discovered_at INTEGER,
        right_in_row INTEGER NOT NULL DEFAULT 0,
        learned_on TEXT,
        confirmed_on TEXT,
        check_step INTEGER NOT NULL DEFAULT 0,
        check_on TEXT,
        lapses INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> createVersion8(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $reminderCards (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        viewed_at INTEGER,
        kept_at INTEGER,
        daily_date TEXT,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reminder_cards_viewed
      ON $reminderCards (kind, viewed_at)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_reminder_cards_daily
      ON $reminderCards (daily_date) WHERE daily_date IS NOT NULL
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $reminderDaily (
        local_date TEXT PRIMARY KEY,
        card_id TEXT NOT NULL,
        theme TEXT NOT NULL,
        kind TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }
}
