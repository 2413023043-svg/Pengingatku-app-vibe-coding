import 'dart:async';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alarm_task_reminder/core/theme/app_theme.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';
import 'package:alarm_task_reminder/features/navigation/main_shell.dart';
import 'package:alarm_task_reminder/features/ringing/ringing_screen.dart';

class AlarmTaskApp extends ConsumerStatefulWidget {
  const AlarmTaskApp({super.key});

  @override
  ConsumerState<AlarmTaskApp> createState() => _AlarmTaskAppState();
}

class _AlarmTaskAppState extends ConsumerState<AlarmTaskApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AlarmSet>? _ringSub;
  int? _activeRingingAlarmId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _ringSub = Alarm.ringing.listen((alarmSet) {
      if (alarmSet.alarms.isEmpty) {
        _activeRingingAlarmId = null;
        return;
      }
      final first = alarmSet.alarms.first;
      if (_activeRingingAlarmId == first.id) return;
      _activeRingingAlarmId = first.id;
      _openRingingScreen(first);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionReportProvider.notifier).refresh();
    }
  }

  Future<void> _openRingingScreen(AlarmSettings settings) async {
    final reminder =
        await ref.read(reminderRepositoryProvider).findByAlarmId(settings.id);
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => RingingScreen(
          alarmSettings: settings,
          reminder: reminder,
        ),
      ),
    ).then((_) {
      _activeRingingAlarmId = null;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ringSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Alarm Tugas',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const MainShell(),
    );
  }
}
