import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(completionLogsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Riwayat Selesai',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: logsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat riwayat: $err')),
        data: (logs) {
          if (logs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      size: 64,
                      color: theme.colorScheme.primary.withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada riwayat tugas selesai',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tugas atau piket yang kamu tandai selesai akan tercatat rapi di sini.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(completionLogsProvider.notifier).load(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _HistoryLogCard(log: logs[index]),
            ),
          );
        },
      ),
    );
  }
}

class _HistoryLogCard extends StatelessWidget {
  const _HistoryLogCard({required this.log});

  final CompletionLog log;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completedStr =
        DateFormat('EEE, d MMM yyyy • HH:mm', 'id_ID').format(log.completedAt);

    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: log.categorySnapshot.color.withValues(alpha: 0.16),
          child: Icon(
            log.categorySnapshot.icon,
            color: log.categorySnapshot.color,
          ),
        ),
        title: Text(
          log.reminderTitleSnapshot,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${log.categorySnapshot.label} • $completedStr',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        trailing: const Chip(
          label: Text('Selesai'),
          avatar: Icon(Icons.check_circle, color: Colors.green, size: 16),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}
