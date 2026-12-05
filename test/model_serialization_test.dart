import 'package:flutter_test/flutter_test.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';

void main() {
  test('Reminder roundtrip serialisasi SQLite dan Supabase JSON konsisten', () {
    final created = DateTime(2026, 12, 5, 9, 0);
    final original = Reminder(
      id: '55555555-5555-5555-5555-555555555555',
      userId: 'user-123',
      title: 'Piket Himpunan',
      note: 'Bawa kunci ruang sekretariat',
      category: ReminderCategory.piket,
      isEnabled: true,
      scheduleType: ScheduleType.weekly,
      alarmHour: 7,
      alarmMinute: 15,
      repeatDays: const [2, 5],
      preReminderMinutes: const [60, 1440],
      soundType: SoundType.custom,
      soundName: 'lagu_semangat.mp3',
      localSoundPath: '/data/user/0/app/files/custom_sounds/abc.mp3',
      vibrate: true,
      snoozeMinutes: 15,
      createdAt: created,
      updatedAt: created,
    );

    final sqliteRestored = Reminder.fromSqliteMap(original.toSqliteMap());
    expect(sqliteRestored.id, original.id);
    expect(sqliteRestored.category, ReminderCategory.piket);
    expect(sqliteRestored.repeatDays, [2, 5]);
    expect(sqliteRestored.preReminderMinutes, [60, 1440]);
    expect(sqliteRestored.localSoundPath, original.localSoundPath);

    final supabaseJson = original.toSupabaseJson('user-123');
    expect(supabaseJson.containsKey('local_sound_path'), isFalse);

    final cloudRestored = Reminder.fromSupabaseJson(
      supabaseJson,
      existingLocalSoundPath: original.localSoundPath,
    );
    expect(cloudRestored.title, original.title);
    expect(cloudRestored.soundType, SoundType.custom);
    expect(cloudRestored.isSynced, isTrue);
  });

  test('CompletionLog roundtrip SQLite mempertahankan snapshot kategori & judul', () {
    final now = DateTime(2026, 12, 5, 18, 0);
    final log = CompletionLog(
      id: '66666666-6666-6666-6666-666666666666',
      reminderId: '55555555-5555-5555-5555-555555555555',
      reminderTitleSnapshot: 'Piket Himpunan',
      categorySnapshot: ReminderCategory.piket,
      completedAt: now,
      status: CompletionStatus.completed,
      updatedAt: now,
    );

    final restored = CompletionLog.fromSqliteMap(log.toSqliteMap());
    expect(restored.reminderTitleSnapshot, 'Piket Himpunan');
    expect(restored.categorySnapshot, ReminderCategory.piket);
    expect(restored.status, CompletionStatus.completed);
  });
}
