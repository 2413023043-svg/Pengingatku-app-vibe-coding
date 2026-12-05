import 'package:alarm_task_reminder/core/constants/app_constants.dart';

enum CompletionStatus {
  completed('completed', 'Selesai'),
  dismissed('dismissed', 'Dimatikan');

  const CompletionStatus(this.value, this.label);

  final String value;
  final String label;

  static CompletionStatus fromValue(String value) {
    return value == 'dismissed'
        ? CompletionStatus.dismissed
        : CompletionStatus.completed;
  }
}

class CompletionLog {
  const CompletionLog({
    required this.id,
    this.userId,
    this.reminderId,
    required this.reminderTitleSnapshot,
    required this.categorySnapshot,
    this.scheduledAt,
    required this.completedAt,
    this.status = CompletionStatus.completed,
    this.isDeleted = false,
    this.isSynced = false,
    required this.updatedAt,
  });

  final String id;
  final String? userId;
  final String? reminderId;
  final String reminderTitleSnapshot;
  final ReminderCategory categorySnapshot;
  final DateTime? scheduledAt;
  final DateTime completedAt;
  final CompletionStatus status;
  final bool isDeleted;
  final bool isSynced;
  final DateTime updatedAt;

  CompletionLog copyWith({
    String? userId,
    bool? isSynced,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return CompletionLog(
      id: id,
      userId: userId ?? this.userId,
      reminderId: reminderId,
      reminderTitleSnapshot: reminderTitleSnapshot,
      categorySnapshot: categorySnapshot,
      scheduledAt: scheduledAt,
      completedAt: completedAt,
      status: status,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'user_id': userId,
      'reminder_id': reminderId,
      'reminder_title_snapshot': reminderTitleSnapshot,
      'category_snapshot': categorySnapshot.value,
      'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
      'completed_at': completedAt.toUtc().toIso8601String(),
      'status': status.value,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory CompletionLog.fromSqliteMap(Map<String, dynamic> map) {
    return CompletionLog(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      reminderId: map['reminder_id'] as String?,
      reminderTitleSnapshot: map['reminder_title_snapshot'] as String,
      categorySnapshot:
          ReminderCategory.fromValue(map['category_snapshot'] as String),
      scheduledAt: map['scheduled_at'] != null
          ? DateTime.parse(map['scheduled_at'] as String).toLocal()
          : null,
      completedAt: DateTime.parse(map['completed_at'] as String).toLocal(),
      status: CompletionStatus.fromValue((map['status'] as String?) ?? 'completed'),
      isDeleted: (map['is_deleted'] as int) == 1,
      isSynced: (map['is_synced'] as int) == 1,
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toSupabaseJson(String resolvedUserId) {
    return {
      'id': id,
      'user_id': resolvedUserId,
      'reminder_id': reminderId,
      'reminder_title_snapshot': reminderTitleSnapshot,
      'category_snapshot': categorySnapshot.value,
      'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
      'completed_at': completedAt.toUtc().toIso8601String(),
      'status': status.value,
      'is_deleted': isDeleted,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory CompletionLog.fromSupabaseJson(Map<String, dynamic> json) {
    return CompletionLog(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      reminderId: json['reminder_id'] as String?,
      reminderTitleSnapshot: json['reminder_title_snapshot'] as String,
      categorySnapshot:
          ReminderCategory.fromValue(json['category_snapshot'] as String),
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.parse(json['scheduled_at'] as String).toLocal()
          : null,
      completedAt: DateTime.parse(json['completed_at'] as String).toLocal(),
      status: CompletionStatus.fromValue((json['status'] as String?) ?? 'completed'),
      isDeleted: (json['is_deleted'] as bool?) ?? false,
      isSynced: true,
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
    );
  }
}
