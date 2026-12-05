import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/core/utils/schedule_calculator.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';
import 'package:alarm_task_reminder/features/alarms/reminder_form_screen.dart';
import 'package:alarm_task_reminder/features/alarms/widgets/permission_checklist_sheet.dart';
import 'package:alarm_task_reminder/services/audio_storage_service.dart';

class AlarmListScreen extends ConsumerStatefulWidget {
  const AlarmListScreen({super.key});

  @override
  ConsumerState<AlarmListScreen> createState() => _AlarmListScreenState();
}

class _AlarmListScreenState extends ConsumerState<AlarmListScreen> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  DateTime? _findNearestTrigger(List<Reminder> reminders) {
    DateTime? nearest;
    for (final reminder in reminders) {
      final trigger = ScheduleCalculator.nextTriggerTime(reminder, now: _now);
      if (trigger == null) continue;
      if (nearest == null || trigger.isBefore(nearest)) {
        nearest = trigger;
      }
    }
    return nearest;
  }

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersProvider);
    final selectedCategory = ref.watch(selectedCategoryFilterProvider);
    final permissionAsync = ref.watch(permissionReportProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Alarm & Tugas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui daftar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.read(remindersProvider.notifier).load();
              ref.read(permissionReportProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: remindersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Gagal memuat pengingat: $err'),
          ),
        ),
        data: (reminders) {
          final nearest = _findNearestTrigger(reminders);
          final filtered = selectedCategory == null
              ? reminders
              : reminders.where((r) => r.category == selectedCategory).toList();

          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(remindersProvider.notifier).load();
              await ref.read(permissionReportProvider.notifier).refresh();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                _NextAlarmHeaderCard(now: _now, nearestTrigger: nearest),
                const SizedBox(height: 12),
                permissionAsync.maybeWhen(
                  data: (report) {
                    if (report.allCriticalGranted) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        color: theme.colorScheme.errorContainer,
                        child: ListTile(
                          leading: Icon(
                            Icons.warning_rounded,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                          title: Text(
                            'Izin alarm belum lengkap',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                          subtitle: Text(
                            'Ketuk untuk mengaktifkan izin agar alarm berbunyi tepat waktu.',
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                          trailing: FilledButton(
                            onPressed: () async {
                              await showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                showDragHandle: true,
                                builder: (_) =>
                                    const PermissionChecklistSheet(),
                              );
                            },
                            child: const Text('Perbaiki'),
                          ),
                        ),
                      ),
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
                _CategoryFilterBar(
                  selected: selectedCategory,
                  onChanged: (cat) {
                    ref.read(selectedCategoryFilterProvider.notifier).state =
                        cat;
                  },
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  _EmptyAlarmsView(hasFilter: selectedCategory != null)
                else
                  ...filtered.map(
                    (reminder) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _AlarmCard(
                        reminder: reminder,
                        onTap: () => _openForm(context, reminder: reminder),
                        onToggle: (val) => ref
                            .read(remindersProvider.notifier)
                            .toggleReminder(reminder, val),
                        onComplete: () async {
                          await ref
                              .read(remindersProvider.notifier)
                              .completeTask(reminder);
                          await ref
                              .read(completionLogsProvider.notifier)
                              .load();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '"${reminder.title}" dicatat ke Riwayat Selesai.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('Tambah Alarm'),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {Reminder? reminder}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReminderFormScreen(existingReminder: reminder),
      ),
    );
  }
}

class _NextAlarmHeaderCard extends StatelessWidget {
  const _NextAlarmHeaderCard({
    required this.now,
    required this.nearestTrigger,
  });

  final DateTime now;
  final DateTime? nearestTrigger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStr = DateFormat('HH:mm').format(now);
    final dateStr = DateFormat('EEEE, d MMM yyyy', 'id_ID').format(now);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer,
            theme.colorScheme.secondaryContainer,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timeStr,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                Text(
                  dateStr,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer
                        .withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      nearestTrigger != null
                          ? Icons.alarm_on_rounded
                          : Icons.alarm_off_rounded,
                      size: 18,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        nearestTrigger != null
                            ? 'Alarm berikutnya: ${ScheduleCalculator.formatCountdown(nearestTrigger!, now: now)}'
                            : 'Tidak ada alarm aktif terjadwal',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.schedule_rounded,
            size: 52,
            color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({
    required this.selected,
    required this.onChanged,
  });

  final ReminderCategory? selected;
  final ValueChanged<ReminderCategory?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: const Text('Semua'),
            selected: selected == null,
            onSelected: (_) => onChanged(null),
          ),
          const SizedBox(width: 8),
          ...ReminderCategory.values.map(
            (cat) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Icon(cat.icon, size: 16, color: cat.color),
                label: Text(cat.label),
                selected: selected == cat,
                onSelected: (_) => onChanged(selected == cat ? null : cat),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.reminder,
    required this.onTap,
    required this.onToggle,
    required this.onComplete,
  });

  final Reminder reminder;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onComplete;

  String _scheduleSummary() {
    switch (reminder.scheduleType) {
      case ScheduleType.once:
        if (reminder.targetDatetime != null) {
          return DateFormat('EEE, d MMM yyyy', 'id_ID')
              .format(reminder.targetDatetime!);
        }
        return 'Sekali';
      case ScheduleType.daily:
        return 'Setiap hari';
      case ScheduleType.weekly:
        if (reminder.repeatDays.isEmpty) return 'Mingguan';
        final days = List<int>.from(reminder.repeatDays)..sort();
        return days
            .map((d) => AppConstants.weekdayShortLabels[d] ?? '')
            .join(', ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hh = reminder.alarmHour.toString().padLeft(2, '0');
    final mm = reminder.alarmMinute.toString().padLeft(2, '0');
    final missingCustomAudio =
        AudioStorageService.instance.isCustomAudioMissing(reminder);
    final isMuted = !reminder.isEnabled;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: reminder.category.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          reminder.category.icon,
                          size: 14,
                          color: reminder.category.color,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          reminder.category.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: reminder.category.color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Tandai tugas selesai',
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    onPressed: onComplete,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$hh:$mm',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isMuted
                                ? theme.colorScheme.onSurface
                                    .withValues(alpha: 0.4)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reminder.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isMuted
                                ? theme.colorScheme.onSurface
                                    .withValues(alpha: 0.5)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: reminder.isEnabled,
                    onChanged: onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _MetaChip(
                    icon: Icons.repeat_rounded,
                    label: _scheduleSummary(),
                  ),
                  _MetaChip(
                    icon: Icons.music_note_rounded,
                    label: reminder.soundType == SoundType.custom
                        ? reminder.soundName
                        : AppConstants.labelForDefaultSound(reminder.soundName),
                  ),
                  if (reminder.preReminderMinutes.isNotEmpty)
                    _MetaChip(
                      icon: Icons.notifications_none_rounded,
                      label:
                          '${reminder.preReminderMinutes.length} pengingat awal',
                    ),
                ],
              ),
              if (missingCustomAudio) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: Colors.amber,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Audio kustom tidak ditemukan di perangkat ini — memakai nada bawaan.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: color),
        ),
      ],
    );
  }
}

class _EmptyAlarmsView extends StatelessWidget {
  const _EmptyAlarmsView({required this.hasFilter});

  final bool hasFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Icon(
            Icons.alarm_add_rounded,
            size: 64,
            color: theme.colorScheme.primary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter
                ? 'Belum ada alarm di kategori ini'
                : 'Belum ada alarm & pengingat',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tekan tombol "+ Tambah Alarm" di kanan bawah untuk menjadwalkan tugas, piket, atau deadline kuliah.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
