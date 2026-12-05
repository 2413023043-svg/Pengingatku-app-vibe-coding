import 'package:uuid/uuid.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/core/utils/alarm_id_mapper.dart';
import 'package:alarm_task_reminder/core/utils/schedule_calculator.dart';
import 'package:alarm_task_reminder/data/local/local_database.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/data/remote/supabase_service.dart';
import 'package:alarm_task_reminder/data/repositories/sync_service.dart';
import 'package:alarm_task_reminder/services/alarm_scheduler_service.dart';

class ReminderRepository {
  ReminderRepository({
    LocalDatabase? localDb,
    AlarmSchedulerService? scheduler,
    SyncService? syncService,
    SupabaseService? remote,
  })  : _localDb = localDb ?? LocalDatabase.instance,
        _scheduler = scheduler ?? AlarmSchedulerService.instance,
        _syncService = syncService ?? SyncService(),
        _remote = remote ?? SupabaseService.instance;

  final LocalDatabase _localDb;
  final AlarmSchedulerService _scheduler;
  final SyncService _syncService;
  final SupabaseService _remote;

  static const _uuid = Uuid();

  Future<List<Reminder>> loadActiveReminders() {
    return _localDb.getActiveReminders();
  }

  Future<List<CompletionLog>> loadCompletionLogs() {
    return _localDb.getActiveLogs();
  }

  Future<Reminder?> findByAlarmId(int alarmId) {
    return _localDb.getReminderByAlarmId(alarmId);
  }

  Future<void> saveReminder(Reminder reminder) async {
    final now = DateTime.now();
    final updated = reminder.copyWith(
      userId: _remote.currentUser?.id ?? reminder.userId,
      isSynced: false,
      updatedAt: now,
    );

    await _localDb.upsertReminder(updated);
    await _scheduler.scheduleReminder(updated);
    await _tryBackgroundSync();
  }

  Future<void> toggleReminder(Reminder reminder, bool enabled) async {
    var updated = reminder.copyWith(
      isEnabled: enabled,
      isSynced: false,
      updatedAt: DateTime.now(),
    );

    // Jika jadwal sekali jalan diaktifkan lagi tapi tanggal sudah lewat,
    // geser otomatis ke hari ini / besok agar tetap bisa dijadwalkan.
    if (enabled && updated.scheduleType == ScheduleType.once) {
      final now = DateTime.now();
      var candidate = DateTime(
        now.year,
        now.month,
        now.day,
        updated.alarmHour,
        updated.alarmMinute,
      );
      if (!candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      if (ScheduleCalculator.nextTriggerTime(updated, now: now) == null) {
        updated = updated.copyWith(targetDatetime: candidate);
      }
    }

    await _localDb.upsertReminder(updated);
    await _scheduler.scheduleReminder(updated);
    await _tryBackgroundSync();
  }

  Future<void> deleteReminder(Reminder reminder) async {
    final deleted = reminder.copyWith(
      isEnabled: false,
      isDeleted: true,
      isSynced: false,
      updatedAt: DateTime.now(),
    );
    await _scheduler.cancelReminder(deleted);
    await _localDb.upsertReminder(deleted);
    await _tryBackgroundSync();
  }

  /// Aksi tombol "Tunda (Snooze)" dari layar alarm berbunyi.
  Future<void> snoozeAlarm(Reminder reminder) async {
    await _scheduler.snoozeReminder(reminder);
  }

  /// Aksi tombol "Matikan (Dismiss)" dari layar alarm berbunyi.
  /// - Untuk jadwal `once`: switch otomatis dimatikan.
  /// - Untuk jadwal `daily` / `weekly`: alarm otomatis dijadwalkan untuk hari berikutnya.
  Future<void> dismissAlarm(Reminder reminder) async {
    final alarmId = AlarmIdMapper.mainAlarmId(reminder.id);
    await _scheduler.stopRingingAlarm(alarmId);

    if (reminder.scheduleType == ScheduleType.once) {
      final updated = reminder.copyWith(
        isEnabled: false,
        isSynced: false,
        updatedAt: DateTime.now(),
      );
      await _localDb.upsertReminder(updated);
      await _scheduler.cancelReminder(updated);
    } else {
      await _scheduler.scheduleReminder(reminder);
    }
    await _tryBackgroundSync();
  }

  /// Aksi tombol "Selesai Tugas" dari layar alarm berbunyi atau daftar tugas.
  /// Selalu mencatat ke `completion_logs`. Untuk jadwal berulang (misal Piket),
  /// switch tetap aktif dan jadwal berikutnya tetap berjalan.
  Future<void> completeTask(Reminder reminder, {DateTime? scheduledAt}) async {
    final alarmId = AlarmIdMapper.mainAlarmId(reminder.id);
    await _scheduler.stopRingingAlarm(alarmId);

    final now = DateTime.now();
    final log = CompletionLog(
      id: _uuid.v4(),
      userId: _remote.currentUser?.id,
      reminderId: reminder.id,
      reminderTitleSnapshot: reminder.title,
      categorySnapshot: reminder.category,
      scheduledAt: scheduledAt ?? reminder.targetDatetime,
      completedAt: now,
      status: CompletionStatus.completed,
      isSynced: false,
      updatedAt: now,
    );
    await _localDb.upsertLog(log);

    if (reminder.scheduleType == ScheduleType.once) {
      final updated = reminder.copyWith(
        isEnabled: false,
        isSynced: false,
        updatedAt: now,
      );
      await _localDb.upsertReminder(updated);
      await _scheduler.cancelReminder(updated);
    } else {
      await _scheduler.scheduleReminder(reminder);
    }

    await _tryBackgroundSync();
  }

  Future<SyncResult?> syncWithCloud() async {
    final result = await _syncService.syncNow();
    if (result != null) {
      final activeReminders = await _localDb.getActiveReminders();
      await _scheduler.rescheduleAll(activeReminders);
    }
    return result;
  }

  Future<void> logoutAndClearLocal() async {
    await _scheduler.cancelAll();
    await _localDb.clearUserDataOnLogout();
    await _remote.signOut();
  }

  Future<void> rescheduleAllFromLocal() async {
    final activeReminders = await _localDb.getActiveReminders();
    await _scheduler.rescheduleAll(activeReminders);
  }

  Future<void> _tryBackgroundSync() async {
    try {
      await _syncService.syncNow();
    } catch (_) {
      // Tetap aman saat offline; data ditandai isSynced=false dan akan disinkronkan nanti.
    }
  }
}
