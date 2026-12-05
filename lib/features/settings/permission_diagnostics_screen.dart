import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';
import 'package:alarm_task_reminder/services/android_permission_service.dart';

class PermissionDiagnosticsScreen extends ConsumerWidget {
  const PermissionDiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(permissionReportProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Izin Android'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.read(permissionReportProvider.notifier).refresh(),
          ),
        ],
      ),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (report) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _DiagCard(
              title: 'Izin Notifikasi (Android 13+)',
              description:
                  'Diperlukan untuk menampilkan notifikasi pengingat H-1 dan notifikasi alarm aktif.',
              granted: report.notificationsGranted,
              onRequest: () async {
                await AndroidPermissionService.instance.requestNotifications();
                await ref.read(permissionReportProvider.notifier).refresh();
              },
            ),
            const SizedBox(height: 12),
            _DiagCard(
              title: 'Alarm Tepat Waktu (Exact Alarm)',
              description:
                  'Memastikan alarm berbunyi tepat pada menit yang dijadwalkan tanpa ditunda oleh sistem.',
              granted: report.exactAlarmGranted,
              onRequest: () async {
                await AndroidPermissionService.instance.requestExactAlarm();
                await ref.read(permissionReportProvider.notifier).refresh();
              },
            ),
            const SizedBox(height: 12),
            _DiagCard(
              title: 'Abaikan Optimasi Baterai',
              description:
                  'Sangat disarankan agar HP (Xiaomi/Oppo/Vivo/Samsung) tidak menghentikan layanan alarm di malam hari.',
              granted: report.batteryOptimizationIgnored,
              onRequest: () async {
                await AndroidPermissionService.instance
                    .requestIgnoreBatteryOptimizations();
                await ref.read(permissionReportProvider.notifier).refresh();
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.fullscreen_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: const Text('Layar Penuh Saat Terkunci (Full-Screen Intent)'),
                subtitle: const Text(
                  'Pada Android 14+, jika alarm tidak muncul penuh saat layar terkunci, aktifkan "Notifikasi Layar Penuh" di Pengaturan Aplikasi.',
                ),
                trailing: TextButton(
                  onPressed: () => AndroidPermissionService.instance
                      .openSystemAppSettings(),
                  child: const Text('Buka'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiagCard extends StatelessWidget {
  const _DiagCard({
    required this.title,
    required this.description,
    required this.granted,
    required this.onRequest,
  });

  final String title;
  final String description;
  final bool granted;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: granted ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  granted ? 'Aktif' : 'Belum Aktif',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: granted ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(description),
            if (!granted) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: onRequest,
                  child: const Text('Aktifkan Izin'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
