import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:alarm_task_reminder/data/local/local_database.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/data/remote/supabase_service.dart';

class SyncResult {
  const SyncResult({
    required this.pushedReminders,
    required this.pulledReminders,
    required this.pushedLogs,
    required this.pulledLogs,
    required this.syncedAt,
  });

  final int pushedReminders;
  final int pulledReminders;
  final int pushedLogs;
  final int pulledLogs;
  final DateTime syncedAt;
}

class SyncService {
  SyncService({
    LocalDatabase? localDb,
    SupabaseService? remote,
  })  : _localDb = localDb ?? LocalDatabase.instance,
        _remote = remote ?? SupabaseService.instance;

  final LocalDatabase _localDb;
  final SupabaseService _remote;

  Future<bool> hasNetworkConnection() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Menjalankan sinkronisasi dua arah:
  /// 1. Mengunggah seluruh data lokal yang belum tersinkronisasi (termasuk data Guest).
  /// 2. Menarik data dari Supabase dan menerapkan aturan Last-Write-Wins (`updated_at`).
  Future<SyncResult?> syncNow() async {
    final user = _remote.currentUser;
    if (!_remote.isReady || user == null) return null;
    if (!await hasNetworkConnection()) return null;

    final userId = user.id;

    // 1. Push pengingat yang belum tersinkronisasi atau milik Guest (userId == null)
    final allLocalReminders = await _localDb.getAllRemindersIncludingDeleted();
    final remindersToPush = allLocalReminders
        .where((r) => !r.isSynced || r.userId == null)
        .map((r) => r.copyWith(userId: userId, isSynced: true))
        .toList();

    if (remindersToPush.isNotEmpty) {
      await _remote.upsertReminders(remindersToPush, userId);
      await _localDb.upsertRemindersBatch(remindersToPush);
    }

    // 2. Push completion logs yang belum tersinkronisasi
    final allLocalLogs = await _localDb.getAllLogsIncludingDeleted();
    final logsToPush = allLocalLogs
        .where((l) => !l.isSynced || l.userId == null)
        .map((l) => l.copyWith(userId: userId, isSynced: true))
        .toList();

    if (logsToPush.isNotEmpty) {
      await _remote.upsertCompletionLogs(logsToPush, userId);
      await _localDb.upsertLogsBatch(logsToPush);
    }

    // 3. Pull reminders dari cloud dan merge (Last-Write-Wins)
    final localReminderMap = {
      for (final r in await _localDb.getAllRemindersIncludingDeleted()) r.id: r,
    };
    final remoteReminderRows = await _remote.fetchAllReminders(userId);
    final mergedReminders = <Reminder>[];

    for (final row in remoteReminderRows) {
      final remoteId = row['id'] as String;
      final existingLocal = localReminderMap[remoteId];
      final incoming = Reminder.fromSupabaseJson(
        row,
        existingLocalSoundPath: existingLocal?.localSoundPath,
      );

      if (existingLocal == null ||
          incoming.updatedAt.isAfter(existingLocal.updatedAt) ||
          incoming.updatedAt.isAtSameMomentAs(existingLocal.updatedAt)) {
        mergedReminders.add(incoming);
      }
    }

    if (mergedReminders.isNotEmpty) {
      await _localDb.upsertRemindersBatch(mergedReminders);
    }

    // 4. Pull completion logs dari cloud
    final localLogMap = {
      for (final l in await _localDb.getAllLogsIncludingDeleted()) l.id: l,
    };
    final remoteLogRows = await _remote.fetchAllCompletionLogs(userId);
    final mergedLogs = <CompletionLog>[];

    for (final row in remoteLogRows) {
      final incoming = CompletionLog.fromSupabaseJson(row);
      final existingLocal = localLogMap[incoming.id];
      if (existingLocal == null ||
          incoming.updatedAt.isAfter(existingLocal.updatedAt)) {
        mergedLogs.add(incoming);
      }
    }

    if (mergedLogs.isNotEmpty) {
      await _localDb.upsertLogsBatch(mergedLogs);
    }

    final now = DateTime.now();
    await _localDb.setPref('last_sync_at', now.toUtc().toIso8601String());

    return SyncResult(
      pushedReminders: remindersToPush.length,
      pulledReminders: mergedReminders.length,
      pushedLogs: logsToPush.length,
      pulledLogs: mergedLogs.length,
      syncedAt: now,
    );
  }
}
