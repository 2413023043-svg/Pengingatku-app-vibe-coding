import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:alarm_task_reminder/core/utils/alarm_id_mapper.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const String _dbName = 'alarm_task_reminder.db';
  static const int _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        title TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL,
        is_enabled INTEGER NOT NULL DEFAULT 1,
        schedule_type TEXT NOT NULL,
        target_datetime TEXT,
        alarm_hour INTEGER NOT NULL,
        alarm_minute INTEGER NOT NULL,
        repeat_days TEXT NOT NULL DEFAULT '[]',
        pre_reminder_minutes TEXT NOT NULL DEFAULT '[]',
        sound_type TEXT NOT NULL DEFAULT 'default',
        sound_name TEXT NOT NULL DEFAULT 'alarm_default.wav',
        local_sound_path TEXT,
        vibrate INTEGER NOT NULL DEFAULT 1,
        snooze_minutes INTEGER NOT NULL DEFAULT 10,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE completion_logs (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        reminder_id TEXT,
        reminder_title_snapshot TEXT NOT NULL,
        category_snapshot TEXT NOT NULL,
        scheduled_at TEXT,
        completed_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'completed',
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_prefs (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // ---------------------------------------------------------------------------
  // Reminders CRUD
  // ---------------------------------------------------------------------------

  Future<List<Reminder>> getActiveReminders() async {
    final db = await database;
    final rows = await db.query(
      'reminders',
      where: 'is_deleted = 0',
      orderBy: 'alarm_hour ASC, alarm_minute ASC, created_at DESC',
    );
    return rows.map(Reminder.fromSqliteMap).toList();
  }

  Future<List<Reminder>> getAllRemindersIncludingDeleted() async {
    final db = await database;
    final rows = await db.query('reminders');
    return rows.map(Reminder.fromSqliteMap).toList();
  }

  Future<List<Reminder>> getUnsyncedReminders() async {
    final db = await database;
    final rows = await db.query(
      'reminders',
      where: 'is_synced = 0',
    );
    return rows.map(Reminder.fromSqliteMap).toList();
  }

  Future<Reminder?> getReminderById(String id) async {
    final db = await database;
    final rows = await db.query(
      'reminders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Reminder.fromSqliteMap(rows.first);
  }

  Future<Reminder?> getReminderByAlarmId(int alarmId) async {
    final reminders = await getActiveReminders();
    for (final reminder in reminders) {
      if (AlarmIdMapper.mainAlarmId(reminder.id) == alarmId) {
        return reminder;
      }
    }
    return null;
  }

  Future<void> upsertReminder(Reminder reminder) async {
    final db = await database;
    await db.insert(
      'reminders',
      reminder.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertRemindersBatch(List<Reminder> reminders) async {
    if (reminders.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final reminder in reminders) {
      batch.insert(
        'reminders',
        reminder.toSqliteMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Completion Logs CRUD
  // ---------------------------------------------------------------------------

  Future<List<CompletionLog>> getActiveLogs() async {
    final db = await database;
    final rows = await db.query(
      'completion_logs',
      where: 'is_deleted = 0',
      orderBy: 'completed_at DESC',
    );
    return rows.map(CompletionLog.fromSqliteMap).toList();
  }

  Future<List<CompletionLog>> getAllLogsIncludingDeleted() async {
    final db = await database;
    final rows = await db.query('completion_logs');
    return rows.map(CompletionLog.fromSqliteMap).toList();
  }

  Future<List<CompletionLog>> getUnsyncedLogs() async {
    final db = await database;
    final rows = await db.query(
      'completion_logs',
      where: 'is_synced = 0',
    );
    return rows.map(CompletionLog.fromSqliteMap).toList();
  }

  Future<void> upsertLog(CompletionLog log) async {
    final db = await database;
    await db.insert(
      'completion_logs',
      log.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertLogsBatch(List<CompletionLog> logs) async {
    if (logs.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final log in logs) {
      batch.insert(
        'completion_logs',
        log.toSqliteMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Session Cleanup & App Preferences
  // ---------------------------------------------------------------------------

  Future<void> clearUserDataOnLogout() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('reminders');
      await txn.delete('completion_logs');
      await txn.delete('app_prefs', where: 'key = ?', whereArgs: ['last_sync_at']);
    });
  }

  Future<void> setPref(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_prefs',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getPref(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_prefs',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }
}
