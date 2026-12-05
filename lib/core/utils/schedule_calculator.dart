import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';

class ScheduleCalculator {
  const ScheduleCalculator._();

  /// Menghitung waktu bunyi Alarm Penuh berikutnya berdasarkan tipe jadwal.
  /// Mengembalikan `null` jika pengingat nonaktif, dihapus, atau jadwal `once`
  /// sudah terlewat.
  static DateTime? nextTriggerTime(Reminder reminder, {DateTime? now}) {
    if (!reminder.isEnabled || reminder.isDeleted) return null;

    final current = now ?? DateTime.now();

    switch (reminder.scheduleType) {
      case ScheduleType.once:
        final baseDate = reminder.targetDatetime ??
            DateTime(
              current.year,
              current.month,
              current.day,
              reminder.alarmHour,
              reminder.alarmMinute,
            );
        final scheduled = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          reminder.alarmHour,
          reminder.alarmMinute,
        );
        return scheduled.isAfter(current) ? scheduled : null;

      case ScheduleType.daily:
        final todayCandidate = DateTime(
          current.year,
          current.month,
          current.day,
          reminder.alarmHour,
          reminder.alarmMinute,
        );
        if (todayCandidate.isAfter(current)) {
          return todayCandidate;
        }
        return todayCandidate.add(const Duration(days: 1));

      case ScheduleType.weekly:
        if (reminder.repeatDays.isEmpty) {
          final todayCandidate = DateTime(
            current.year,
            current.month,
            current.day,
            reminder.alarmHour,
            reminder.alarmMinute,
          );
          return todayCandidate.isAfter(current)
              ? todayCandidate
              : todayCandidate.add(const Duration(days: 1));
        }

        for (var offset = 0; offset <= 7; offset++) {
          final day = current.add(Duration(days: offset));
          if (!reminder.repeatDays.contains(day.weekday)) continue;
          final candidate = DateTime(
            day.year,
            day.month,
            day.day,
            reminder.alarmHour,
            reminder.alarmMinute,
          );
          if (candidate.isAfter(current)) {
            return candidate;
          }
        }
        return null;
    }
  }

  /// Menghitung daftar waktu notifikasi bertahap sebelum [mainTrigger].
  /// Hanya mengembalikan waktu yang masih berada di masa depan terhadap [now].
  static List<({int offsetMinutes, DateTime scheduledAt})> nextPreReminders(
    Reminder reminder, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final mainTrigger = nextTriggerTime(reminder, now: current);
    if (mainTrigger == null) return const [];

    final results = <({int offsetMinutes, DateTime scheduledAt})>[];
    for (final minutes in reminder.preReminderMinutes) {
      if (minutes <= 0) continue;
      final preTime = mainTrigger.subtract(Duration(minutes: minutes));
      if (preTime.isAfter(current)) {
        results.add((offsetMinutes: minutes, scheduledAt: preTime));
      }
    }
    results.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return results;
  }

  /// Format ringkas sisa waktu menuju alarm berikutnya dalam bahasa Indonesia.
  static String formatCountdown(DateTime target, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = target.difference(current);
    if (diff.isNegative) return 'Sebentar lagi';

    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return '$days hari $hours jam lagi';
    }
    if (hours > 0) {
      return '$hours jam $minutes menit lagi';
    }
    if (minutes > 0) {
      return '$minutes menit lagi';
    }
    return 'Kurang dari 1 menit';
  }
}
