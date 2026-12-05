import 'package:flutter_test/flutter_test.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/core/utils/schedule_calculator.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';

void main() {
  final baseCreated = DateTime(2026, 12, 1, 8, 0);

  test('nextTriggerTime mengembalikan tanggal masa depan untuk jadwal once', () {
    final now = DateTime(2026, 12, 5, 10, 0);
    final reminder = Reminder(
      id: '11111111-1111-1111-1111-111111111111',
      title: 'Kumpul Makalah',
      category: ReminderCategory.deadline,
      scheduleType: ScheduleType.once,
      targetDatetime: DateTime(2026, 12, 6, 9, 30),
      alarmHour: 9,
      alarmMinute: 30,
      createdAt: baseCreated,
      updatedAt: baseCreated,
    );

    final next = ScheduleCalculator.nextTriggerTime(reminder, now: now);
    expect(next, DateTime(2026, 12, 6, 9, 30));
  });

  test('nextTriggerTime jadwal daily berpindah ke besok jika jam hari ini lewat', () {
    final now = DateTime(2026, 12, 5, 14, 0);
    final reminder = Reminder(
      id: '22222222-2222-2222-2222-222222222222',
      title: 'Review Materi Harian',
      category: ReminderCategory.tugas,
      scheduleType: ScheduleType.daily,
      alarmHour: 7,
      alarmMinute: 0,
      createdAt: baseCreated,
      updatedAt: baseCreated,
    );

    final next = ScheduleCalculator.nextTriggerTime(reminder, now: now);
    expect(next, DateTime(2026, 12, 6, 7, 0));
  });

  test('nextTriggerTime jadwal weekly memilih hari terdekat sesuai repeatDays', () {
    // 5 Desember 2026 adalah hari Sabtu (weekday = 6)
    final now = DateTime(2026, 12, 5, 10, 0);
    final reminder = Reminder(
      id: '33333333-3333-3333-3333-333333333333',
      title: 'Jadwal Piket Lab',
      category: ReminderCategory.piket,
      scheduleType: ScheduleType.weekly,
      alarmHour: 8,
      alarmMinute: 0,
      repeatDays: const [1, 3], // Senin & Rabu
      createdAt: baseCreated,
      updatedAt: baseCreated,
    );

    final next = ScheduleCalculator.nextTriggerTime(reminder, now: now);
    // Senin berikutnya adalah 7 Desember 2026
    expect(next, DateTime(2026, 12, 7, 8, 0));
  });

  test('nextPreReminders hanya mengembalikan pengingat awal yang belum lewat', () {
    final now = DateTime(2026, 12, 5, 10, 0);
    final reminder = Reminder(
      id: '44444444-4444-4444-4444-444444444444',
      title: 'Presentasi Skripsi',
      category: ReminderCategory.deadline,
      scheduleType: ScheduleType.once,
      targetDatetime: DateTime(2026, 12, 5, 13, 0),
      alarmHour: 13,
      alarmMinute: 0,
      preReminderMinutes: const [60, 1440], // 1 jam (12:00) & H-1 (sudah lewat)
      createdAt: baseCreated,
      updatedAt: baseCreated,
    );

    final preList = ScheduleCalculator.nextPreReminders(reminder, now: now);
    expect(preList.length, 1);
    expect(preList.first.offsetMinutes, 60);
    expect(preList.first.scheduledAt, DateTime(2026, 12, 5, 12, 0));
  });
}
