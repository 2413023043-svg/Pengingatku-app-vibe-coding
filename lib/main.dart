import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:alarm_task_reminder/app.dart';
import 'package:alarm_task_reminder/data/local/local_database.dart';
import 'package:alarm_task_reminder/data/remote/supabase_service.dart';
import 'package:alarm_task_reminder/data/repositories/reminder_repository.dart';
import 'package:alarm_task_reminder/services/alarm_scheduler_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  await LocalDatabase.instance.database;
  await AlarmSchedulerService.instance.init();
  await SupabaseService.instance.init();

  // Pastikan seluruh jadwal aktif tersinkron ke AlarmManager saat startup
  final repo = ReminderRepository();
  await repo.rescheduleAllFromLocal();

  runApp(
    const ProviderScope(
      child: AlarmTaskApp(),
    ),
  );
}
