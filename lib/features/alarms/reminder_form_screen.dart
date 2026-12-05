import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/data/local/local_database.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/features/alarms/providers/alarm_providers.dart';
import 'package:alarm_task_reminder/features/alarms/widgets/permission_checklist_sheet.dart';
import 'package:alarm_task_reminder/services/audio_storage_service.dart';

class ReminderFormScreen extends ConsumerStatefulWidget {
  const ReminderFormScreen({super.key, this.existingReminder});

  final Reminder? existingReminder;

  @override
  ConsumerState<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends ConsumerState<ReminderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  final _previewPlayer = AudioPlayer();

  late ReminderCategory _category;
  late ScheduleType _scheduleType;
  late TimeOfDay _selectedTime;
  late DateTime _selectedDate;
  late Set<int> _repeatDays;
  late Set<int> _preReminderMinutes;
  late SoundType _soundType;
  late String _soundName;
  String? _localSoundPath;
  late bool _vibrate;
  late int _snoozeMinutes;

  bool _isPlayingPreview = false;
  bool _saving = false;

  bool get _isEditing => widget.existingReminder != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReminder;
    if (existing != null) {
      _titleController.text = existing.title;
      _noteController.text = existing.note;
      _category = existing.category;
      _scheduleType = existing.scheduleType;
      _selectedTime = TimeOfDay(
        hour: existing.alarmHour,
        minute: existing.alarmMinute,
      );
      _selectedDate = existing.targetDatetime ?? DateTime.now();
      _repeatDays = existing.repeatDays.toSet();
      _preReminderMinutes = existing.preReminderMinutes.toSet();
      _soundType = existing.soundType;
      _soundName = existing.soundName;
      _localSoundPath = existing.localSoundPath;
      _vibrate = existing.vibrate;
      _snoozeMinutes = existing.snoozeMinutes;
    } else {
      final defaultTime = DateTime.now().add(const Duration(minutes: 10));
      _category = ReminderCategory.tugas;
      _scheduleType = ScheduleType.once;
      _selectedTime = TimeOfDay.fromDateTime(defaultTime);
      _selectedDate = defaultTime;
      _repeatDays = {DateTime.now().weekday};
      _preReminderMinutes = {60};
      _soundType = SoundType.defaultTone;
      _soundName = AppConstants.defaultSoundFile;
      _localSoundPath = null;
      _vibrate = true;
      _snoozeMinutes = ref.read(defaultSnoozeProvider);
    }

    _previewPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlayingPreview = false);
    });
  }

  @override
  void dispose() {
    _previewPlayer.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _toggleAudioPreview() async {
    if (_isPlayingPreview) {
      await _previewPlayer.stop();
      setState(() => _isPlayingPreview = false);
      return;
    }

    if (_soundType == SoundType.custom && _localSoundPath != null) {
      await _previewPlayer.play(DeviceFileSource(_localSoundPath!));
    } else {
      final asset = AppConstants.assetPathForDefaultSound(_soundName)
          .replaceFirst('assets/', '');
      await _previewPlayer.play(AssetSource(asset));
    }
    setState(() => _isPlayingPreview = true);
  }

  Future<void> _pickCustomAudio() async {
    await _previewPlayer.stop();
    if (mounted) setState(() => _isPlayingPreview = false);

    final picked =
        await AudioStorageService.instance.pickAndCopyCustomAudio();
    if (picked == null) return;

    setState(() {
      _soundType = SoundType.custom;
      _soundName = picked.displayName;
      _localSoundPath = picked.localPath;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now) ? now : _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_scheduleType == ScheduleType.weekly && _repeatDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu hari untuk jadwal mingguan.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    await _previewPlayer.stop();

    final now = DateTime.now();
    DateTime? targetDatetime;
    if (_scheduleType == ScheduleType.once) {
      targetDatetime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );
      if (!targetDatetime.isAfter(now)) {
        targetDatetime = targetDatetime.add(const Duration(days: 1));
      }
    }

    final existing = widget.existingReminder;
    final reminder = Reminder(
      id: existing?.id ?? const Uuid().v4(),
      userId: existing?.userId,
      title: _titleController.text.trim(),
      note: _noteController.text.trim(),
      category: _category,
      isEnabled: true,
      scheduleType: _scheduleType,
      targetDatetime: targetDatetime,
      alarmHour: _selectedTime.hour,
      alarmMinute: _selectedTime.minute,
      repeatDays:
          _scheduleType == ScheduleType.weekly ? _repeatDays.toList() : const [],
      preReminderMinutes: _preReminderMinutes.toList()..sort(),
      soundType: _soundType,
      soundName: _soundName,
      localSoundPath: _localSoundPath,
      vibrate: _vibrate,
      snoozeMinutes: _snoozeMinutes,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(remindersProvider.notifier).saveReminder(reminder);

    final prompted =
        await LocalDatabase.instance.getPref('has_prompted_permissions');
    if (prompted != '1') {
      await LocalDatabase.instance.setPref('has_prompted_permissions', '1');
      if (mounted) {
        await PermissionChecklistSheet.showIfNeeded(context);
      }
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final existing = widget.existingReminder;
    if (existing == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengingat?'),
        content: Text('Pengingat "${existing.title}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref.read(remindersProvider.notifier).deleteReminder(existing);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hh = _selectedTime.hour.toString().padLeft(2, '0');
    final mm = _selectedTime.minute.toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Alarm' : 'Tambah Alarm Baru'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Hapus pengingat',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            // Pemilih Jam Besar ala Aplikasi Jam Modern
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _pickTime,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Text(
                        'KETUK UNTUK ATUR JAM',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.2,
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$hh:$mm',
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Judul & Catatan
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Judul Pengingat',
                hintText: 'Contoh: Kumpul Makalah Basis Data / Piket Lab',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Judul pengingat wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                hintText: 'Misal: Upload PDF ke portal e-learning',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 20),

            // Kategori
            Text(
              'Kategori',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ReminderCategory.values.map((cat) {
                return ChoiceChip(
                  avatar: Icon(cat.icon, size: 18, color: cat.color),
                  label: Text(cat.label),
                  selected: _category == cat,
                  onSelected: (_) => setState(() => _category = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Pengulangan
            Text(
              'Jadwal & Pengulangan',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<ScheduleType>(
              segments: ScheduleType.values
                  .map(
                    (type) => ButtonSegment(
                      value: type,
                      label: Text(type.label),
                    ),
                  )
                  .toList(),
              selected: {_scheduleType},
              onSelectionChanged: (set) {
                setState(() => _scheduleType = set.first);
              },
            ),
            const SizedBox(height: 12),
            if (_scheduleType == ScheduleType.once)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.4),
                leading: const Icon(Icons.calendar_today_rounded),
                title: const Text('Tanggal Alarm'),
                subtitle: Text(
                  DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                      .format(_selectedDate),
                ),
                trailing: const Icon(Icons.edit_calendar_rounded),
                onTap: _pickDate,
              ),
            if (_scheduleType == ScheduleType.weekly)
              Wrap(
                spacing: 6,
                children: AppConstants.weekdayShortLabels.entries.map((entry) {
                  final selected = _repeatDays.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: selected,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _repeatDays.add(entry.key);
                        } else {
                          _repeatDays.remove(entry.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            const SizedBox(height: 20),

            // Pengingat Bertahap Sebelum Deadline
            Text(
              'Pengingat Bertahap (Notifikasi Awal)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: AppConstants.preReminderOptions.entries.map((entry) {
                final active = _preReminderMinutes.contains(entry.key);
                return FilterChip(
                  label: Text(entry.value),
                  selected: active,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _preReminderMinutes.add(entry.key);
                      } else {
                        _preReminderMinutes.remove(entry.key);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Nada Alarm & Lagu Kustom
            Text(
              'Nada Dering & Lagu Alarm',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      key: ValueKey('${_soundType.value}_$_soundName'),
                      initialValue: _soundType == SoundType.defaultTone
                          ? _soundName
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Nada Bawaan',
                        prefixIcon: Icon(Icons.music_note_rounded),
                      ),
                      items: AppConstants.defaultSounds
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.fileName,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          _soundType = SoundType.defaultTone;
                          _soundName = val;
                          _localSoundPath = null;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickCustomAudio,
                            icon: const Icon(Icons.folder_open_rounded),
                            label: Text(
                              _soundType == SoundType.custom
                                  ? 'Lagu: $_soundName'
                                  : 'Pilih Lagu dari HP',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: _isPlayingPreview ? 'Hentikan' : 'Tes Nada',
                          onPressed: _toggleAudioPreview,
                          icon: Icon(
                            _isPlayingPreview
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Getar saat alarm berbunyi'),
                      value: _vibrate,
                      onChanged: (val) => setState(() => _vibrate = val),
                    ),
                    Row(
                      children: [
                        const Expanded(child: Text('Durasi Tunda (Snooze)')),
                        DropdownButton<int>(
                          value: _snoozeMinutes,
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
                              setState(() => _snoozeMinutes = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Alarm'),
            ),
          ),
        ),
      ),
    );
  }
}
