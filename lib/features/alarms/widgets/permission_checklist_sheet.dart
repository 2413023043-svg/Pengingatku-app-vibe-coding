import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';
import 'package:alarm_task_reminder/services/android_permission_service.dart';

class PermissionChecklistSheet extends ConsumerStatefulWidget {
  const PermissionChecklistSheet({super.key});

  static Future<void> showIfNeeded(BuildContext context) async {
    final report = await AndroidPermissionService.instance.checkPermissions();
    if (report.isFullyOptimal) return;
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const PermissionChecklistSheet(),
    );
  }

  @override
  ConsumerState<PermissionChecklistSheet> createState() =>
      _PermissionChecklistSheetState();
}

class _PermissionChecklistSheetState
    extends ConsumerState<PermissionChecklistSheet> {
  Future<void> _refresh() async {
    await ref.read(permissionReportProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(permissionReportProvider);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_rounded,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Cek Kesiapan Alarm Android',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Agar alarm tetap berbunyi keras dan tepat waktu saat HP terkunci, pastikan izin berikut aktif:',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          reportAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Text('Gagal memeriksa izin: $err'),
            data: (report) => Column(
              children: [
                _PermissionTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Izin Notifikasi',
                  subtitle: 'Menampilkan peringatan H-1 dan layar alarm penuh.',
                  granted: report.notificationsGranted,
                  onTap: () async {
                    await AndroidPermissionService.instance
                        .requestNotifications();
                    await _refresh();
                  },
                ),
                const SizedBox(height: 10),
                _PermissionTile(
                  icon: Icons.alarm_on_rounded,
                  title: 'Alarm Tepat Waktu (Exact Alarm)',
                  subtitle: 'Menjamin alarm berbunyi tepat pada detik jadwal.',
                  granted: report.exactAlarmGranted,
                  onTap: () async {
                    await AndroidPermissionService.instance
                        .requestExactAlarm();
                    await _refresh();
                  },
                ),
                const SizedBox(height: 10),
                _PermissionTile(
                  icon: Icons.battery_saver_rounded,
                  title: 'Abaikan Optimasi Baterai',
                  subtitle:
                      'Mencegah sistem Android mematikan alarm di latar belakang.',
                  granted: report.batteryOptimizationIgnored,
                  onTap: () async {
                    await AndroidPermissionService.instance
                        .requestIgnoreBatteryOptimizations();
                    await _refresh();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Selesai'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: granted ? Colors.green : theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            const Chip(
              label: Text('Aktif'),
              avatar: Icon(Icons.check_circle, color: Colors.green, size: 18),
              visualDensity: VisualDensity.compact,
            )
          else
            FilledButton.tonal(
              onPressed: onTap,
              child: const Text('Izinkan'),
            ),
        ],
      ),
    );
  }
}
