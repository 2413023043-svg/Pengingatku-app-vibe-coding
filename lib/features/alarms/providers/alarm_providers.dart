import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/data/local/local_database.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/data/remote/supabase_service.dart';
import 'package:alarm_task_reminder/data/repositories/reminder_repository.dart';
import 'package:alarm_task_reminder/services/android_permission_service.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository();
});

final selectedCategoryFilterProvider = StateProvider<ReminderCategory?>((ref) {
  return null;
});

// -----------------------------------------------------------------------------
// Daftar Pengingat / Alarm
// -----------------------------------------------------------------------------

class RemindersNotifier extends StateNotifier<AsyncValue<List<Reminder>>> {
  RemindersNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final ReminderRepository _repo;

  Future<void> load() async {
    try {
      final items = await _repo.loadActiveReminders();
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> saveReminder(Reminder reminder) async {
    await _repo.saveReminder(reminder);
    await load();
  }

  Future<void> toggleReminder(Reminder reminder, bool enabled) async {
    await _repo.toggleReminder(reminder, enabled);
    await load();
  }

  Future<void> deleteReminder(Reminder reminder) async {
    await _repo.deleteReminder(reminder);
    await load();
  }

  Future<void> snoozeAlarm(Reminder reminder) async {
    await _repo.snoozeAlarm(reminder);
    await load();
  }

  Future<void> dismissAlarm(Reminder reminder) async {
    await _repo.dismissAlarm(reminder);
    await load();
  }

  Future<void> completeTask(Reminder reminder, {DateTime? scheduledAt}) async {
    await _repo.completeTask(reminder, scheduledAt: scheduledAt);
    await load();
  }
}

final remindersProvider =
    StateNotifierProvider<RemindersNotifier, AsyncValue<List<Reminder>>>((ref) {
  return RemindersNotifier(ref.watch(reminderRepositoryProvider));
});

// -----------------------------------------------------------------------------
// Riwayat Tugas Selesai
// -----------------------------------------------------------------------------

class CompletionLogsNotifier
    extends StateNotifier<AsyncValue<List<CompletionLog>>> {
  CompletionLogsNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final ReminderRepository _repo;

  Future<void> load() async {
    try {
      final logs = await _repo.loadCompletionLogs();
      state = AsyncValue.data(logs);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final completionLogsProvider = StateNotifierProvider<CompletionLogsNotifier,
    AsyncValue<List<CompletionLog>>>((ref) {
  return CompletionLogsNotifier(ref.watch(reminderRepositoryProvider));
});

// -----------------------------------------------------------------------------
// Izin Android
// -----------------------------------------------------------------------------

class PermissionReportNotifier
    extends StateNotifier<AsyncValue<AndroidPermissionReport>> {
  PermissionReportNotifier() : super(const AsyncValue.loading()) {
    refresh();
  }

  Future<void> refresh() async {
    try {
      final report = await AndroidPermissionService.instance.checkPermissions();
      state = AsyncValue.data(report);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final permissionReportProvider = StateNotifierProvider<PermissionReportNotifier,
    AsyncValue<AndroidPermissionReport>>((ref) {
  return PermissionReportNotifier();
});

// -----------------------------------------------------------------------------
// Preferensi Tema & Default Snooze
// -----------------------------------------------------------------------------

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final saved = await LocalDatabase.instance.getPref('theme_mode');
    if (saved == 'dark') {
      state = ThemeMode.dark;
    } else if (saved == 'light') {
      state = ThemeMode.light;
    } else {
      state = ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final val = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await LocalDatabase.instance.setPref('theme_mode', val);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class DefaultSnoozeNotifier extends StateNotifier<int> {
  DefaultSnoozeNotifier() : super(10) {
    _load();
  }

  Future<void> _load() async {
    final raw = await LocalDatabase.instance.getPref('default_snooze_minutes');
    final parsed = int.tryParse(raw ?? '');
    if (parsed != null && parsed > 0) {
      state = parsed;
    }
  }

  Future<void> setMinutes(int minutes) async {
    state = minutes;
    await LocalDatabase.instance
        .setPref('default_snooze_minutes', minutes.toString());
    final user = SupabaseService.instance.currentUser;
    if (user != null) {
      try {
        await SupabaseService.instance.updateDefaultSnooze(user.id, minutes);
      } catch (_) {}
    }
  }
}

final defaultSnoozeProvider =
    StateNotifierProvider<DefaultSnoozeNotifier, int>((ref) {
  return DefaultSnoozeNotifier();
});

// -----------------------------------------------------------------------------
// Autentikasi & Sinkronisasi Supabase
// -----------------------------------------------------------------------------

final authUserProvider = StreamProvider<User?>((ref) async* {
  yield SupabaseService.instance.currentUser;
  await for (final event in SupabaseService.instance.authStateChanges) {
    yield event.session?.user;
  }
});

class SyncState {
  const SyncState({
    this.isSyncing = false,
    this.lastSyncAt,
    this.lastError,
  });

  final bool isSyncing;
  final DateTime? lastSyncAt;
  final String? lastError;

  SyncState copyWith({
    bool? isSyncing,
    DateTime? lastSyncAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class SyncNotifier extends StateNotifier<SyncState> {
  SyncNotifier(this._ref) : super(const SyncState()) {
    _loadLastSync();
  }

  final Ref _ref;

  Future<void> _loadLastSync() async {
    final raw = await LocalDatabase.instance.getPref('last_sync_at');
    if (raw != null) {
      state = state.copyWith(lastSyncAt: DateTime.tryParse(raw)?.toLocal());
    }
  }

  Future<void> syncNow() async {
    if (state.isSyncing) return;
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final result = await _ref.read(reminderRepositoryProvider).syncWithCloud();
      await _ref.read(remindersProvider.notifier).load();
      await _ref.read(completionLogsProvider.notifier).load();
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: result?.syncedAt ?? state.lastSyncAt,
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: e.toString(),
      );
    }
  }

  Future<void> logoutAndClear() async {
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      await _ref.read(reminderRepositoryProvider).logoutAndClearLocal();
      await _ref.read(remindersProvider.notifier).load();
      await _ref.read(completionLogsProvider.notifier).load();
      state = const SyncState();
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: e.toString(),
      );
    }
  }
}

final syncStateProvider = StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  return SyncNotifier(ref);
});
