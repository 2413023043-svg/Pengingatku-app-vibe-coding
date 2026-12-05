import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';
import 'package:alarm_task_reminder/features/auth/auth_screen.dart';
import 'package:alarm_task_reminder/features/settings/permission_diagnostics_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final defaultSnooze = ref.watch(defaultSnoozeProvider);
    final authUserAsync = ref.watch(authUserProvider);
    final syncState = ref.watch(syncStateProvider);
    final permissionAsync = ref.watch(permissionReportProvider);
    final theme = Theme.of(context);

    final user = authUserAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pengaturan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Kartu Akun & Cloud Sync (Supabase)
          Text(
            'Akun & Sinkronisasi Cloud (Supabase)',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: user == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.cloud_off_rounded),
                            SizedBox(width: 10),
                            Text(
                              'Mode Guest (Lokal)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Data saat ini hanya tersimpan di HP ini. Login untuk mencadangkan jadwal & riwayat ke Supabase agar aman saat ganti HP.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const AuthScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.login_rounded),
                            label: const Text('Login / Daftar Supabase'),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              child: Text(
                                (user.email ?? 'U').substring(0, 1).toUpperCase(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.email ?? 'Pengguna Terhubung',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    syncState.lastSyncAt != null
                                        ? 'Sinkronisasi terakhir: ${DateFormat('d MMM HH:mm', 'id_ID').format(syncState.lastSyncAt!)}'
                                        : 'Belum pernah disinkronkan',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (syncState.lastError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Gagal sync: ${syncState.lastError}',
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: syncState.isSyncing
                                    ? null
                                    : () => ref
                                        .read(syncStateProvider.notifier)
                                        .syncNow(),
                                icon: syncState.isSyncing
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.sync_rounded),
                                label: const Text('Sinkronkan'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: syncState.isSyncing
                                  ? null
                                  : () => _confirmLogout(context, ref),
                              icon: const Icon(Icons.logout_rounded),
                              label: const Text('Logout'),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),

          // Tampilan & Alarm Default
          Text(
            'Tampilan & Alarm',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_rounded),
                  title: const Text('Tema Aplikasi'),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeMode,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text('Ikuti Sistem'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text('Gelap (Dark)'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text('Terang (Light)'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(themeModeProvider.notifier).setThemeMode(val);
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.snooze_rounded),
                  title: const Text('Durasi Tunda Default'),
                  trailing: DropdownButton<int>(
                    value: defaultSnooze,
                    underline: const SizedBox.shrink(),
                    items: AppConstants.snoozeDurationOptions
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text('$m menit'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        ref
                            .read(defaultSnoozeProvider.notifier)
                            .setMinutes(val);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Diagnostik Izin Android
          Text(
            'Sistem & Perangkat Android',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.security_rounded),
              title: const Text('Diagnostik Izin Alarm'),
              subtitle: permissionAsync.when(
                data: (report) => Text(
                  report.isFullyOptimal
                      ? 'Semua izin alarm & baterai optimal'
                      : 'Ada izin yang perlu diaktifkan',
                ),
                loading: () => const Text('Memeriksa izin...'),
                error: (_, __) => const Text('Ketuk untuk memeriksa izin'),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PermissionDiagnosticsScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout dari Akun?'),
        content: const Text(
          'Pastikan data sudah disinkronkan. Saat logout, semua jadwal lokal di perangkat ini akan dibersihkan dan alarm aktif dibatalkan agar tidak tercampur dengan akun lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Logout'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(syncStateProvider.notifier).logoutAndClear();
    }
  }
}
