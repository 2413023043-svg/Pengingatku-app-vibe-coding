import 'package:flutter/material.dart';

enum ReminderCategory {
  tugas('tugas', 'Tugas', Icons.assignment_rounded, Color(0xFF3B82F6)),
  piket('piket', 'Jadwal Piket', Icons.cleaning_services_rounded, Color(0xFF10B981)),
  deadline('deadline', 'Deadline', Icons.warning_amber_rounded, Color(0xFFEF4444)),
  lainnya('lainnya', 'Lainnya', Icons.notifications_active_rounded, Color(0xFF8B5CF6));

  const ReminderCategory(this.value, this.label, this.icon, this.color);

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  static ReminderCategory fromValue(String value) {
    return ReminderCategory.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReminderCategory.lainnya,
    );
  }
}

enum ScheduleType {
  once('once', 'Sekali'),
  daily('daily', 'Harian'),
  weekly('weekly', 'Hari Tertentu');

  const ScheduleType(this.value, this.label);

  final String value;
  final String label;

  static ScheduleType fromValue(String value) {
    return ScheduleType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ScheduleType.once,
    );
  }
}

enum SoundType {
  defaultTone('default'),
  custom('custom');

  const SoundType(this.value);

  final String value;

  static SoundType fromValue(String value) {
    return value == 'custom' ? SoundType.custom : SoundType.defaultTone;
  }
}

class DefaultSoundOption {
  const DefaultSoundOption({
    required this.fileName,
    required this.label,
    required this.assetPath,
  });

  final String fileName;
  final String label;
  final String assetPath;
}

class AppConstants {
  const AppConstants._();

  static const String defaultSoundFile = 'alarm_default.wav';

  static const List<DefaultSoundOption> defaultSounds = [
    DefaultSoundOption(
      fileName: 'alarm_default.wav',
      label: 'Nada Alarm Utama',
      assetPath: 'assets/audio/alarm_default.wav',
    ),
    DefaultSoundOption(
      fileName: 'alarm_gentle.wav',
      label: 'Nada Lembut Pagi',
      assetPath: 'assets/audio/alarm_gentle.wav',
    ),
    DefaultSoundOption(
      fileName: 'alarm_classic.wav',
      label: 'Nada Klasik Tegas',
      assetPath: 'assets/audio/alarm_classic.wav',
    ),
  ];

  static String assetPathForDefaultSound(String fileName) {
    final match = defaultSounds.where((s) => s.fileName == fileName);
    if (match.isNotEmpty) return match.first.assetPath;
    return defaultSounds.first.assetPath;
  }

  static String labelForDefaultSound(String fileName) {
    final match = defaultSounds.where((s) => s.fileName == fileName);
    if (match.isNotEmpty) return match.first.label;
    return defaultSounds.first.label;
  }

  /// Preset pengingat bertahap sebelum waktu utama (dalam menit).
  static const Map<int, String> preReminderOptions = {
    15: '15 menit sebelum',
    60: '1 jam sebelum',
    180: '3 jam sebelum',
    1440: 'H-1 (24 jam sebelum)',
  };

  /// Nama hari singkat (1 = Senin .. 7 = Minggu, sesuai DateTime.weekday).
  static const Map<int, String> weekdayShortLabels = {
    1: 'Sen',
    2: 'Sel',
    3: 'Rab',
    4: 'Kam',
    5: 'Jum',
    6: 'Sab',
    7: 'Min',
  };

  static const List<int> snoozeDurationOptions = [5, 10, 15, 20, 30];
}
