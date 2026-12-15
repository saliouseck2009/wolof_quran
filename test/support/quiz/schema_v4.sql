-- Schema of quran_downloads.db at version 4, frozen on 15/12/2026 from
-- lib/data/datasources/database_helper.dart (before the quiz tables).
-- Used by the v4 -> v5 migration test.

CREATE TABLE IF NOT EXISTS reading_goals (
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
  );

CREATE TABLE IF NOT EXISTS reading_goal_pages (
  goal_id TEXT NOT NULL,
  page INTEGER NOT NULL,
  validated_at INTEGER NOT NULL,
  validation_id TEXT NOT NULL,
  PRIMARY KEY (goal_id, page)
  );

CREATE INDEX IF NOT EXISTS idx_reading_goal_pages_goal_date
  ON reading_goal_pages (goal_id, validated_at);

CREATE TABLE IF NOT EXISTS reading_validations (
  id TEXT PRIMARY KEY,
  goal_id TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  source TEXT NOT NULL,
  action TEXT NOT NULL,
  from_page INTEGER,
  to_page INTEGER,
  pages_json TEXT NOT NULL
  );

CREATE INDEX IF NOT EXISTS idx_reading_validations_goal_date
  ON reading_validations (goal_id, created_at);

CREATE TABLE IF NOT EXISTS reading_sessions (
  id TEXT PRIMARY KEY,
  goal_id TEXT NOT NULL,
  started_at INTEGER NOT NULL,
  ended_at INTEGER,
  active_ms INTEGER NOT NULL DEFAULT 0,
  pages_viewed_json TEXT NOT NULL DEFAULT '[]'
  );

CREATE TABLE IF NOT EXISTS downloaded_surahs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  reciter_id TEXT NOT NULL,
  surah_number INTEGER NOT NULL,
  file_path TEXT NOT NULL,
  is_complete INTEGER NOT NULL DEFAULT 0,
  downloaded_at INTEGER NOT NULL,
  UNIQUE(reciter_id, surah_number)
  );

CREATE TABLE IF NOT EXISTS bookmarks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  surah_number INTEGER NOT NULL,
  verse_number INTEGER NOT NULL,
  surah_name TEXT NOT NULL,
  arabic_text TEXT NOT NULL,
  translation TEXT NOT NULL,
  translation_source TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  UNIQUE(surah_number, verse_number)
  );

CREATE TABLE IF NOT EXISTS download_queue (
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
  );
