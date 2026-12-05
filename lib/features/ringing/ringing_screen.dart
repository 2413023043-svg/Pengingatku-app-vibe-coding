import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';

class RingingScreen extends ConsumerStatefulWidget {
  const RingingScreen({
    super.key,
    required this.alarmSettings,
    this.reminder,
  });

  final AlarmSettings alarmSettings;
  final Reminder? reminder;

  @override
  ConsumerState<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends ConsumerState<RingingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleSnooze() async {
    if (_processing) return;
    setState(() => _processing = true);

    final reminder = widget.reminder;
    if (reminder != null) {
      await ref.read(remindersProvider.notifier).snoozeAlarm(reminder);
    } else {
      await Alarm.stop(widget.alarmSettings.id);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleDismiss() async {
    if (_processing) return;
    setState(() => _processing = true);

    final reminder = widget.reminder;
    if (reminder != null) {
      await ref.read(remindersProvider.notifier).dismissAlarm(reminder);
    } else {
      await Alarm.stop(widget.alarmSettings.id);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleCompleteTask() async {
    if (_processing) return;
    setState(() => _processing = true);

    final reminder = widget.reminder;
    if (reminder != null) {
      await ref.read(remindersProvider.notifier).completeTask(
            reminder,
            scheduledAt: widget.alarmSettings.dateTime,
          );
      await ref.read(completionLogsProvider.notifier).load();
    } else {
      await Alarm.stop(widget.alarmSettings.id);
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final reminder = widget.reminder;
    final category = reminder?.category ?? ReminderCategory.lainnya;
    final nowText = DateFormat('HH:mm').format(DateTime.now());
    final dateText = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());
    final snoozeMinutes = reminder?.snoozeMinutes ?? 10;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF090D16),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: category.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: category.color.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(category.icon, color: category.color, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        category.label.toUpperCase(),
                        style: TextStyle(
                          color: category.color,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.08)
                      .animate(_pulseController),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: category.color.withValues(alpha: 0.16),
                      border: Border.all(
                        color: category.color.withValues(alpha: 0.55),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.alarm_rounded,
                      size: 64,
                      color: category.color,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  nowText,
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  dateText,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  reminder?.title ?? widget.alarmSettings.notificationSettings.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (reminder != null && reminder.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    reminder.note,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ],
                const Spacer(),
                if (_processing)
                  const CircularProgressIndicator(color: Colors.white)
                else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: _handleCompleteTask,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.task_alt_rounded),
                      label: const Text(
                        'Selesai Tugas & Catat Riwayat',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: OutlinedButton.icon(
                            onPressed: _handleSnooze,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            icon: const Icon(Icons.snooze_rounded),
                            label: Text('Tunda ($snoozeMinutes mnt)'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: FilledButton.tonalIcon(
                            onPressed: _handleDismiss,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            icon: const Icon(Icons.alarm_off_rounded),
                            label: const Text('Matikan'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
