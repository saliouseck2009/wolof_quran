import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/services.dart';
import '../models/downloaded_surah.dart';
import '../../domain/entities/bookmark.dart';
import '../../domain/entities/queued_audio_download_task.dart';
import 'quiz/quiz_schema.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  /// Also named in the backup rules of Android (`res/xml`).
  static const String fileName = 'quran_downloads.db';

  static const String downloadedSurahsTable = 'downloaded_surahs';
  static const String bookmarksTable = 'bookmarks';
  static const String downloadQueueTable = 'download_queue';
  static const String readingGoalsTable = 'reading_goals';
  static const String readingGoalPagesTable = 'reading_goal_pages';
  static const String readingValidationsTable = 'reading_validations';
  static const String readingSessionsTable = 'reading_sessions';

  /// The `goal_id` of [readingSessionsTable] for what is read without a goal
  /// (the column cannot be null).
  static const String freeReadingGoalId = '';

  /// Current schema version: 11 adds what the player masters.
  static const int schemaVersion = 11;

  DatabaseHelper._internal();

  factory DatabaseHelper() => _instance;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, fileName);

      return await openAt(databaseFactory, path);
    } catch (e) {
      // If sqflite is not available, throw a more descriptive error
      if (e is MissingPluginException) {
        throw Exception(
          'Database plugin not available. Please restart the app after installing dependencies.',
        );
      }
      rethrow;
    }
  }

  /// Opens the database at [path] with the app's schema and migrations: its
  /// own, the one of a backup file, or a test's (sqflite_common_ffi).
  static Future<Database> openAt(DatabaseFactory factory, String path) {
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _instance._createTables,
        onUpgrade: _instance._onUpgrade,
        onOpen: (db) async => QuizSchema.createVersion8(db),
      ),
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await _createDownloadedSurahsTable(db);
    await _createBookmarksTable(db);
    await _createDownloadQueueTable(db);
    await _createReadingTables(db);
    await QuizSchema.create(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createBookmarksTable(db);
    }
    if (oldVersion < 3) {
      await _createDownloadQueueTable(db);
    }
    if (oldVersion < 4) {
      await _createReadingTables(db);
    }
    if (oldVersion < 5) {
      await QuizSchema.create(db);
    }
    if (oldVersion < 6) {
      await QuizSchema.createVersion6(db);
    }
    if (oldVersion < 7) {
      await QuizSchema.createVersion7(db);
    }
    if (oldVersion < 8) {
      await QuizSchema.createVersion8(db);
    }
    if (oldVersion < 9) {
      await QuizSchema.createVersion9(db);
    }
    if (oldVersion < 10) {
      await QuizSchema.createVersion10(db);
    }
    if (oldVersion < 11) {
      await QuizSchema.createVersion11(db);
    }
  }

  /// Reading goals (Khatm tracking): goals, their validated pages, the
  /// validation journal and reading sessions.
  Future<void> _createReadingTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $readingGoalsTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        status TEXT NOT NULL,
        start_page INTEGER NOT NULL,
        total_pages INTEGER NOT NULL,
        mushaf_edition TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        paused_at TEXT,
        last_viewed_page INTEGER,
        reminder_enabled INTEGER NOT NULL DEFAULT 0,
        reminder_time TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        completed_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $readingGoalPagesTable (
        goal_id TEXT NOT NULL,
        page INTEGER NOT NULL,
        validated_at INTEGER NOT NULL,
        validation_id TEXT NOT NULL,
        PRIMARY KEY (goal_id, page)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reading_goal_pages_goal_date
      ON $readingGoalPagesTable (goal_id, validated_at)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $readingValidationsTable (
        id TEXT PRIMARY KEY,
        goal_id TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        source TEXT NOT NULL,
        action TEXT NOT NULL,
        from_page INTEGER,
        to_page INTEGER,
        pages_json TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reading_validations_goal_date
      ON $readingValidationsTable (goal_id, created_at)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $readingSessionsTable (
        id TEXT PRIMARY KEY,
        goal_id TEXT NOT NULL,
        started_at INTEGER NOT NULL,
        ended_at INTEGER,
        active_ms INTEGER NOT NULL DEFAULT 0,
        pages_viewed_json TEXT NOT NULL DEFAULT '[]'
      )
    ''');
  }

  Future<void> _createDownloadedSurahsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $downloadedSurahsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reciter_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        file_path TEXT NOT NULL,
        is_complete INTEGER NOT NULL DEFAULT 0,
        downloaded_at INTEGER NOT NULL,
        UNIQUE(reciter_id, surah_number)
      )
    ''');
  }

  Future<void> _createBookmarksTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $bookmarksTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah_number INTEGER NOT NULL,
        verse_number INTEGER NOT NULL,
        surah_name TEXT NOT NULL,
        arabic_text TEXT NOT NULL,
        translation TEXT NOT NULL,
        translation_source TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(surah_number, verse_number)
      )
    ''');
  }

  Future<void> _createDownloadQueueTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $downloadQueueTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reciter_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        status TEXT NOT NULL,
        progress REAL NOT NULL DEFAULT 0,
        attempt_count INTEGER NOT NULL DEFAULT 0,
        error TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        UNIQUE(reciter_id, surah_number)
      )
    ''');
  }

  // Insert downloaded surah
  Future<int> insertDownloadedSurah(DownloadedSurah surah) async {
    final db = await database;
    return await db.insert(downloadedSurahsTable, {
      ...surah.toMap(),
      'downloaded_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Check if surah is downloaded
  Future<bool> isSurahDownloaded(String reciterId, int surahNumber) async {
    final db = await database;
    final result = await db.query(
      downloadedSurahsTable,
      where: 'reciter_id = ? AND surah_number = ? AND is_complete = 1',
      whereArgs: [reciterId, surahNumber],
    );
    return result.isNotEmpty;
  }

  // Get downloaded surah
  Future<DownloadedSurah?> getDownloadedSurah(
    String reciterId,
    int surahNumber,
  ) async {
    final db = await database;
    final result = await db.query(
      downloadedSurahsTable,
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );

    if (result.isNotEmpty) {
      return DownloadedSurah.fromMap(result.first);
    }
    return null;
  }

  // Get all downloaded surahs for a reciter
  Future<List<DownloadedSurah>> getDownloadedSurahs(String reciterId) async {
    final db = await database;
    final result = await db.query(
      downloadedSurahsTable,
      where: 'reciter_id = ? AND is_complete = 1',
      whereArgs: [reciterId],
      orderBy: 'surah_number ASC',
    );

    return result.map((map) => DownloadedSurah.fromMap(map)).toList();
  }

  // Delete downloaded surah
  Future<int> deleteDownloadedSurah(String reciterId, int surahNumber) async {
    final db = await database;
    return await db.delete(
      downloadedSurahsTable,
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  // Update download completion status
  Future<int> updateDownloadStatus(
    String reciterId,
    int surahNumber,
    bool isComplete,
  ) async {
    final db = await database;
    return await db.update(
      downloadedSurahsTable,
      {'is_complete': isComplete ? 1 : 0},
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  // Get download statistics
  Future<Map<String, int>> getDownloadStats(String reciterId) async {
    final db = await database;
    final result = await db.rawQuery(
      '''
      SELECT 
        COUNT(*) as total_downloads,
        COUNT(CASE WHEN is_complete = 1 THEN 1 END) as completed_downloads
      FROM $downloadedSurahsTable 
      WHERE reciter_id = ?
    ''',
      [reciterId],
    );

    if (result.isNotEmpty) {
      return {
        'total': result.first['total_downloads'] as int,
        'completed': result.first['completed_downloads'] as int,
      };
    }
    return {'total': 0, 'completed': 0};
  }

  /// Writes all of [tasks], or none: an app killed here never keeps the
  /// recitation of a surah without its Wolof.
  Future<void> enqueueDownloadTasks(
    List<({String reciterId, int surahNumber})> tasks,
  ) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      for (final (index, task) in tasks.indexed) {
        // The queue goes from the oldest to the newest.
        await _enqueueDownloadTask(txn, task, now + index);
      }
    });
  }

  Future<void> _enqueueDownloadTask(
    DatabaseExecutor db,
    ({String reciterId, int surahNumber}) task,
    int now,
  ) async {
    final (:reciterId, :surahNumber) = task;
    final existing = await db.query(
      downloadQueueTable,
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
      limit: 1,
    );

    if (existing.isEmpty) {
      await db.insert(downloadQueueTable, {
        'reciter_id': reciterId,
        'surah_number': surahNumber,
        'status': QueuedAudioDownloadStatus.queued.dbValue,
        'progress': 0.0,
        'attempt_count': 0,
        'error': null,
        'created_at': now,
        'updated_at': now,
      });
      return;
    }

    final currentStatus = QueuedAudioDownloadStatusX.fromDb(
      '${existing.first['status'] ?? 'queued'}',
    );
    if (currentStatus == QueuedAudioDownloadStatus.queued ||
        currentStatus == QueuedAudioDownloadStatus.downloading) {
      return;
    }

    await db.update(
      downloadQueueTable,
      {
        'status': QueuedAudioDownloadStatus.queued.dbValue,
        'progress': 0.0,
        'attempt_count': 0,
        'error': null,
        'updated_at': now,
      },
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  Future<QueuedAudioDownloadTask?> getDownloadQueueTask(
    String reciterId,
    int surahNumber,
  ) async {
    final db = await database;
    final result = await db.query(
      downloadQueueTable,
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
      limit: 1,
    );
    if (result.isEmpty) {
      return null;
    }
    return _mapQueueTask(result.first);
  }

  Future<List<QueuedAudioDownloadTask>> getDownloadQueueTasks({
    String? reciterId,
  }) async {
    final db = await database;
    final result = await db.query(
      downloadQueueTable,
      where: reciterId == null ? null : 'reciter_id = ?',
      whereArgs: reciterId == null ? null : [reciterId],
      orderBy:
          "CASE status WHEN 'downloading' THEN 0 WHEN 'queued' THEN 1 ELSE 2 END, created_at ASC",
    );
    return result.map(_mapQueueTask).toList();
  }

  Future<QueuedAudioDownloadTask?> getNextQueuedDownloadTask() async {
    final db = await database;
    final result = await db.query(
      downloadQueueTable,
      where: 'status = ?',
      whereArgs: [QueuedAudioDownloadStatus.queued.dbValue],
      orderBy: 'created_at ASC',
      limit: 1,
    );
    if (result.isEmpty) {
      return null;
    }
    return _mapQueueTask(result.first);
  }

  Future<void> markQueueTaskAsQueued(
    String reciterId,
    int surahNumber, {
    double progress = 0,
    int? attemptCount,
    String? error,
    bool clearError = true,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final values = <String, Object?>{
      'status': QueuedAudioDownloadStatus.queued.dbValue,
      'progress': progress.clamp(0.0, 1.0),
      'updated_at': now,
    };
    if (attemptCount != null) {
      values['attempt_count'] = attemptCount;
    }
    if (clearError) {
      values['error'] = null;
    } else if (error != null) {
      values['error'] = error;
    }

    await db.update(
      downloadQueueTable,
      values,
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  Future<void> markQueueTaskAsDownloading(
    String reciterId,
    int surahNumber, {
    double progress = 0,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      downloadQueueTable,
      {
        'status': QueuedAudioDownloadStatus.downloading.dbValue,
        'progress': progress.clamp(0.0, 1.0),
        'updated_at': now,
      },
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  Future<void> updateQueueTaskProgress(
    String reciterId,
    int surahNumber,
    double progress,
  ) async {
    final db = await database;
    await db.update(
      downloadQueueTable,
      {
        'progress': progress.clamp(0.0, 1.0),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  Future<void> markQueueTaskAsFailed(
    String reciterId,
    int surahNumber, {
    required int attemptCount,
    required String? error,
  }) async {
    final db = await database;
    await db.update(
      downloadQueueTable,
      {
        'status': QueuedAudioDownloadStatus.failed.dbValue,
        'attempt_count': attemptCount,
        'progress': 0.0,
        'error': error,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  Future<void> removeQueueTask(String reciterId, int surahNumber) async {
    final db = await database;
    await db.delete(
      downloadQueueTable,
      where: 'reciter_id = ? AND surah_number = ?',
      whereArgs: [reciterId, surahNumber],
    );
  }

  Future<void> clearFailedQueueTasks({String? reciterId}) async {
    final db = await database;
    await db.delete(
      downloadQueueTable,
      where: reciterId == null ? 'status = ?' : 'status = ? AND reciter_id = ?',
      whereArgs: reciterId == null
          ? [QueuedAudioDownloadStatus.failed.dbValue]
          : [QueuedAudioDownloadStatus.failed.dbValue, reciterId],
    );
  }

  Future<void> requeueInterruptedQueueTasks() async {
    final db = await database;
    await db.update(
      downloadQueueTable,
      {
        'status': QueuedAudioDownloadStatus.queued.dbValue,
        'progress': 0.0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'status = ?',
      whereArgs: [QueuedAudioDownloadStatus.downloading.dbValue],
    );
  }

  QueuedAudioDownloadTask _mapQueueTask(Map<String, Object?> row) {
    final createdAtEpoch = row['created_at'];
    final updatedAtEpoch = row['updated_at'];
    final progressRaw = row['progress'];
    final attemptRaw = row['attempt_count'];

    return QueuedAudioDownloadTask(
      reciterId: '${row['reciter_id'] ?? ''}',
      surahNumber: row['surah_number'] as int? ?? 0,
      status: QueuedAudioDownloadStatusX.fromDb('${row['status'] ?? 'queued'}'),
      progress: progressRaw is num ? progressRaw.toDouble() : 0.0,
      attemptCount: attemptRaw is int
          ? attemptRaw
          : int.tryParse('$attemptRaw') ?? 0,
      error: row['error'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        createdAtEpoch is int
            ? createdAtEpoch
            : int.tryParse('$createdAtEpoch') ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        updatedAtEpoch is int
            ? updatedAtEpoch
            : int.tryParse('$updatedAtEpoch') ?? 0,
      ),
    );
  }

  // Bookmark operations
  Future<int> insertBookmark(BookmarkedAyah bookmark) async {
    final db = await database;
    return await db.insert(bookmarksTable, {
      'surah_number': bookmark.surahNumber,
      'verse_number': bookmark.verseNumber,
      'surah_name': bookmark.surahName,
      'arabic_text': bookmark.arabicText,
      'translation': bookmark.translation,
      'translation_source': bookmark.translationSource,
      'created_at': bookmark.createdAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> isBookmarked(int surahNumber, int verseNumber) async {
    final db = await database;
    final result = await db.query(
      bookmarksTable,
      where: 'surah_number = ? AND verse_number = ?',
      whereArgs: [surahNumber, verseNumber],
    );
    return result.isNotEmpty;
  }

  Future<int> deleteBookmark(int surahNumber, int verseNumber) async {
    final db = await database;
    return await db.delete(
      bookmarksTable,
      where: 'surah_number = ? AND verse_number = ?',
      whereArgs: [surahNumber, verseNumber],
    );
  }

  Future<List<BookmarkedAyah>> getAllBookmarks() async {
    final db = await database;
    final result = await db.query(bookmarksTable, orderBy: 'created_at DESC');

    return result
        .map(
          (map) => BookmarkedAyah(
            surahNumber: map['surah_number'] as int,
            verseNumber: map['verse_number'] as int,
            surahName: map['surah_name'] as String,
            arabicText: map['arabic_text'] as String,
            translation: map['translation'] as String,
            translationSource: map['translation_source'] as String,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              map['created_at'] as int,
            ),
          ),
        )
        .toList();
  }

  Future<int> clearAllBookmarks() async {
    final db = await database;
    return await db.delete(bookmarksTable);
  }

  Future<int> getBookmarkCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $bookmarksTable',
    );
    return result.first['count'] as int;
  }
}
