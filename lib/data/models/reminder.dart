import 'dart:convert';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';

class Reminder {
  const Reminder({
    required this.id,
    this.userId,
    required this.title,
    this.note = '',
    required this.category,
    this.isEnabled = true,
    required this.scheduleType,
    this.targetDatetime,
    required this.alarmHour,
    required this.alarmMinute,
    this.repeatDays = const [],
    this.preReminderMinutes = const [],
    this.soundType = SoundType.defaultTone,
    this.soundName = AppConstants.defaultSoundFile,
    this.localSoundPath,
    this.vibrate = true,
    this.snoozeMinutes = 10,
    this.isDeleted = false,
    this.isSynced = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? userId;
  final String title;
  final String note;
  final ReminderCategory category;
  final bool isEnabled;
  final ScheduleType scheduleType;
  final DateTime? targetDatetime;
  final int alarmHour;
  final int alarmMinute;
  final List<int> repeatDays;
  final List<int> preReminderMinutes;
  final SoundType soundType;
  final String soundName;
  final String? localSoundPath;
  final bool vibrate;
  final int snoozeMinutes;
  final bool isDeleted;
  final bool isSynced;
  final DateTime createdAt;
  final DateTime updatedAt;

  Reminder copyWith({
    String? id,
    String? userId,
    bool clearUserId = false,
    String? title,
    String? note,
    ReminderCategory? category,
    bool? isEnabled,
    ScheduleType? scheduleType,
    DateTime? targetDatetime,
    bool clearTargetDatetime = false,
    int? alarmHour,
    int? alarmMinute,
    List<int>? repeatDays,
    List<int>? preReminderMinutes,
    SoundType? soundType,
    String? soundName,
    String? localSoundPath,
    bool clearLocalSoundPath = false,
    bool? vibrate,
    int? snoozeMinutes,
    bool? isDeleted,
    bool? isSynced,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      userId: clearUserId ? null : (userId ?? this.userId),
      title: title ?? this.title,
      note: note ?? this.note,
      category: category ?? this.category,
      isEnabled: isEnabled ?? this.isEnabled,
      scheduleType: scheduleType ?? this.scheduleType,
      targetDatetime:
          clearTargetDatetime ? null : (targetDatetime ?? this.targetDatetime),
      alarmHour: alarmHour ?? this.alarmHour,
      alarmMinute: alarmMinute ?? this.alarmMinute,
      repeatDays: repeatDays ?? this.repeatDays,
      preReminderMinutes: preReminderMinutes ?? this.preReminderMinutes,
      soundType: soundType ?? this.soundType,
      soundName: soundName ?? this.soundName,
      localSoundPath:
          clearLocalSoundPath ? null : (localSoundPath ?? this.localSoundPath),
      vibrate: vibrate ?? this.vibrate,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'note': note,
      'category': category.value,
      'is_enabled': isEnabled ? 1 : 0,
      'schedule_type': scheduleType.value,
      'target_datetime': targetDatetime?.toUtc().toIso8601String(),
      'alarm_hour': alarmHour,
      'alarm_minute': alarmMinute,
      'repeat_days': jsonEncode(repeatDays),
      'pre_reminder_minutes': jsonEncode(preReminderMinutes),
      'sound_type': soundType.value,
      'sound_name': soundName,
      'local_sound_path': localSoundPath,
      'vibrate': vibrate ? 1 : 0,
      'snooze_minutes': snoozeMinutes,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory Reminder.fromSqliteMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      title: map['title'] as String,
      note: (map['note'] as String?) ?? '',
      category: ReminderCategory.fromValue(map['category'] as String),
      isEnabled: (map['is_enabled'] as int) == 1,
      scheduleType: ScheduleType.fromValue(map['schedule_type'] as String),
      targetDatetime: map['target_datetime'] != null
          ? DateTime.parse(map['target_datetime'] as String).toLocal()
          : null,
      alarmHour: map['alarm_hour'] as int,
      alarmMinute: map['alarm_minute'] as int,
      repeatDays: _parseIntList(map['repeat_days']),
      preReminderMinutes: _parseIntList(map['pre_reminder_minutes']),
      soundType: SoundType.fromValue((map['sound_type'] as String?) ?? 'default'),
      soundName: (map['sound_name'] as String?) ?? AppConstants.defaultSoundFile,
      localSoundPath: map['local_sound_path'] as String?,
      vibrate: (map['vibrate'] as int) == 1,
      snoozeMinutes: (map['snooze_minutes'] as int?) ?? 10,
      isDeleted: (map['is_deleted'] as int) == 1,
      isSynced: (map['is_synced'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toSupabaseJson(String resolvedUserId) {
    return {
      'id': id,
      'user_id': resolvedUserId,
      'title': title,
      'note': note,
      'category': category.value,
      'is_enabled': isEnabled,
      'schedule_type': scheduleType.value,
      'target_datetime': targetDatetime?.toUtc().toIso8601String(),
      'alarm_hour': alarmHour,
      'alarm_minute': alarmMinute,
      'repeat_days': repeatDays,
      'pre_reminder_minutes': preReminderMinutes,
      'sound_type': soundType.value,
      'sound_name': soundName,
      'vibrate': vibrate,
      'snooze_minutes': snoozeMinutes,
      'is_deleted': isDeleted,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory Reminder.fromSupabaseJson(
    Map<String, dynamic> json, {
    String? existingLocalSoundPath,
  }) {
    return Reminder(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      title: json['title'] as String,
      note: (json['note'] as String?) ?? '',
      category: ReminderCategory.fromValue(json['category'] as String),
      isEnabled: (json['is_enabled'] as bool?) ?? true,
      scheduleType: ScheduleType.fromValue(json['schedule_type'] as String),
      targetDatetime: json['target_datetime'] != null
          ? DateTime.parse(json['target_datetime'] as String).toLocal()
          : null,
      alarmHour: json['alarm_hour'] as int,
      alarmMinute: json['alarm_minute'] as int,
      repeatDays: _parseIntList(json['repeat_days']),
      preReminderMinutes: _parseIntList(json['pre_reminder_minutes']),
      soundType:
          SoundType.fromValue((json['sound_type'] as String?) ?? 'default'),
      soundName:
          (json['sound_name'] as String?) ?? AppConstants.defaultSoundFile,
      localSoundPath: existingLocalSoundPath,
      vibrate: (json['vibrate'] as bool?) ?? true,
      snoozeMinutes: (json['snooze_minutes'] as int?) ?? 10,
      isDeleted: (json['is_deleted'] as bool?) ?? false,
      isSynced: true,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
    );
  }

  static List<int> _parseIntList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is String) {
      if (raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => (e as num).toInt()).toList();
    }
    if (raw is List) {
      return raw.map((e) => (e as num).toInt()).toList();
    }
    return const [];
  }
}
