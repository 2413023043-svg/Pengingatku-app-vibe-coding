import 'dart:io';
import 'package:alarm/alarm.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/core/utils/alarm_id_mapper.dart';
import 'package:alarm_task_reminder/core/utils/schedule_calculator.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/services/audio_storage_service.dart';

class AlarmSchedulerService {
  AlarmSchedulerService._();
  static final AlarmSchedulerService instance = AlarmSchedulerService._();

  static const String _preReminderChannelId = 'pre_deadline_reminders';
  static const String _preReminderChannelName = 'Pengingat Pra-Deadline';
  static const String _preReminderChannelDesc =
      'Notifikasi pengingat bertahap sebelum jadwal utama berbunyi.';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    await Alarm.init();

    tz.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      settings: initSettings,
    );

    if (Platform.isAndroid) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _preReminderChannelId,
          _preReminderChannelName,
          description: _preReminderChannelDesc,
          importance: Importance.high,
        ),
      );
    }

    _initialized = true;
  }

  /// Menjadwalkan Alarm Penuh (H-0) dan notifikasi bertahap (H-1 / 1 jam sebelum)
  /// untuk satu pengingat.
  Future<void> scheduleReminder(Reminder reminder) async {
    await init();
    await cancelReminder(reminder);

    if (!reminder.isEnabled || reminder.isDeleted) return;

    final now = DateTime.now();
    final nextTrigger = ScheduleCalculator.nextTriggerTime(reminder, now: now);
    if (nextTrigger == null) return;

    final mainId = AlarmIdMapper.mainAlarmId(reminder.id);
    final audioPath = AudioStorageService.instance.resolvePlayableAudioPath(reminder);

    final alarmSettings = AlarmSettings(
      id: mainId,
      dateTime: nextTrigger,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: reminder.vibrate,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.9,
        fadeDuration: const Duration(seconds: 4),
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: '${reminder.category.label}: ${reminder.title}',
        body: reminder.note.isNotEmpty
            ? reminder.note
            : 'Alarm pengingat berbunyi pada ${DateFormat('HH:mm').format(nextTrigger)}',
        stopButton: 'Matikan',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);

    // Jadwalkan pengingat bertahap sebelum deadline sebagai notifikasi standar
    final preReminders =
        ScheduleCalculator.nextPreReminders(reminder, now: now);
    for (final pre in preReminders) {
      final notifId =
          AlarmIdMapper.preReminderId(reminder.id, pre.offsetMinutes);
      final label = AppConstants.preReminderOptions[pre.offsetMinutes] ??
          '${pre.offsetMinutes} menit lagi';

      await _notifications.zonedSchedule(
        id: notifId,
        title: 'Pengingat ${reminder.category.label} ($label)',
        body: '${reminder.title} — pukul ${DateFormat('HH:mm').format(nextTrigger)}',
        scheduledDate: tz.TZDateTime.from(pre.scheduledAt, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _preReminderChannelId,
            _preReminderChannelName,
            channelDescription: _preReminderChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: reminder.id,
      );
    }
  }

  /// Menunda alarm yang sedang berbunyi selama [reminder.snoozeMinutes] menit.
  Future<void> snoozeReminder(Reminder reminder) async {
    await init();
    final mainId = AlarmIdMapper.mainAlarmId(reminder.id);
    await Alarm.stop(mainId);

    final snoozeTarget =
        DateTime.now().add(Duration(minutes: reminder.snoozeMinutes));
    final audioPath = AudioStorageService.instance.resolvePlayableAudioPath(reminder);

    final alarmSettings = AlarmSettings(
      id: mainId,
      dateTime: snoozeTarget,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: reminder.vibrate,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.9,
        fadeDuration: const Duration(seconds: 4),
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: 'Tunda (${reminder.snoozeMinutes} mnt): ${reminder.title}',
        body: 'Pengingat ditunda hingga ${DateFormat('HH:mm').format(snoozeTarget)}',
        stopButton: 'Matikan',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);
  }

  Future<void> stopRingingAlarm(int alarmId) async {
    await init();
    await Alarm.stop(alarmId);
  }

  Future<void> cancelReminder(Reminder reminder) async {
    await init();
    final mainId = AlarmIdMapper.mainAlarmId(reminder.id);
    await Alarm.stop(mainId);

    for (final offset in AppConstants.preReminderOptions.keys) {
      await _notifications.cancel(
        id: AlarmIdMapper.preReminderId(reminder.id, offset),
      );
    }
    for (final offset in reminder.preReminderMinutes) {
      await _notifications.cancel(
        id: AlarmIdMapper.preReminderId(reminder.id, offset),
      );
    }
  }

  Future<void> cancelAll() async {
    await init();
    await Alarm.stopAll();
    await _notifications.cancelAll();
  }

  Future<void> rescheduleAll(List<Reminder> reminders) async {
    await cancelAll();
    for (final reminder in reminders) {
      if (reminder.isEnabled && !reminder.isDeleted) {
        await scheduleReminder(reminder);
      }
    }
  }
}
