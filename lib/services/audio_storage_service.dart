import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:alarm_task_reminder/core/constants/app_constants.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';

class PickedCustomAudio {
  const PickedCustomAudio({
    required this.displayName,
    required this.localPath,
  });

  final String displayName;
  final String localPath;
}

class AudioStorageService {
  AudioStorageService._();
  static final AudioStorageService instance = AudioStorageService._();

  static const _uuid = Uuid();

  /// Membuka pemilih audio sistem (SAF) lalu menyalin file audio terpilih
  /// ke direktori internal aplikasi agar tetap dapat diakses saat HP terkunci.
  Future<PickedCustomAudio?> pickAndCopyCustomAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
      withData: false,
    );

    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.first;
    final sourcePath = picked.path;
    if (sourcePath == null) return null;

    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final customDir = Directory(p.join(docsDir.path, 'custom_sounds'));
    if (!await customDir.exists()) {
      await customDir.create(recursive: true);
    }

    final ext = p.extension(sourcePath).isNotEmpty
        ? p.extension(sourcePath)
        : '.mp3';
    final targetPath = p.join(customDir.path, '${_uuid.v4()}$ext');
    await sourceFile.copy(targetPath);

    return PickedCustomAudio(
      displayName: picked.name,
      localPath: targetPath,
    );
  }

  /// Menghapus file audio kustom internal lama jika tidak lagi digunakan.
  Future<void> deleteLocalAudioIfExists(String? localPath) async {
    if (localPath == null || localPath.isEmpty) return;
    final file = File(localPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Mengecek apakah pengingat memakai lagu kustom yang filenya tidak ada di perangkat ini
  /// (misalnya setelah ganti HP / login ulang di perangkat baru).
  bool isCustomAudioMissing(Reminder reminder) {
    if (reminder.soundType != SoundType.custom) return false;
    final path = reminder.localSoundPath;
    if (path == null || path.isEmpty) return true;
    return !File(path).existsSync();
  }

  /// Mengembalikan path audio yang valid untuk diputar oleh package `alarm`.
  /// Jika audio kustom tidak ditemukan di perangkat, otomatis fallback ke nada bawaan.
  String resolvePlayableAudioPath(Reminder reminder) {
    if (reminder.soundType == SoundType.custom) {
      final path = reminder.localSoundPath;
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        return path;
      }
      return AppConstants.assetPathForDefaultSound(AppConstants.defaultSoundFile);
    }
    return AppConstants.assetPathForDefaultSound(reminder.soundName);
  }
}
