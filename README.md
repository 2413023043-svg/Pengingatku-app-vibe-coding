# Alarm Tugas — Aplikasi Pengingat Alarm & Tugas Kuliah

Aplikasi pengingat berbasis alarm penuh (*Alarm & Task Reminder*) berbahasa Indonesia yang dibangun dengan **Flutter (stable)**, **SQLite (`sqflite`)** (*offline-first*), dan **Supabase** untuk sinkronisasi cloud.

## Fitur Utama
- **Mode Guest & Sinkronisasi Supabase Opsional:** Langsung pakai tanpa login; login Email/Password atau Google Sign-In kapan saja di menu **Pengaturan** untuk otomatis menggabungkan (*merge*) jadwal lokal ke akun Supabase.
- **Alarm Penuh Lockscreen:** Menggunakan package `alarm` agar tetap berbunyi keras, berulang, bergetar, dan muncul penuh saat HP terkunci, lengkap dengan tombol **Tunda (Snooze)**, **Matikan**, dan **Selesai Tugas**.
- **Lagu & Nada Dering Kustom:** Pilih nada bawaan atau audio pilihan dari penyimpanan HP (disalin ke folder internal aplikasi via SAF).
- **Jadwal Fleksibel & Pengingat Bertahap:** Sekali jalan, Harian, Mingguan (pilih hari piket), serta notifikasi awal H-1 / 1 jam / 15 menit sebelum deadline.
- **Material 3 Dark & Light Mode:** Tampilan gaya aplikasi jam modern dengan tab **Alarm**, **Riwayat**, dan **Pengaturan**.

---

## Panduan Setup

### 1. Setup Database Supabase
1. Buka proyek Supabase Anda -> menu **SQL Editor**.
2. Salin seluruh isi file `supabase/database_schema.sql` lalu jalankan (**Run**).
3. Skema tersebut otomatis membuat tabel `profiles`, `reminders`, `completion_logs`, trigger `updated_at`, trigger pembuatan profil user baru, serta kebijakan **Row Level Security (RLS)**.

### 2. Setup Google Sign-In (Opsional)
1. Buka **Google Cloud Console** -> **APIs & Services -> Credentials**.
2. Buat **Web Client ID** (untuk `GOOGLE_WEB_CLIENT_ID`) dan **Android OAuth Client ID** dengan package name `id.ac.mahasiswa.alarm_reminder` serta **SHA-1** dari keystore debug/release Anda.
3. Aktifkan provider **Google** di **Supabase Dashboard -> Authentication -> Providers**, lalu masukkan Client ID & Secret Web tersebut.

### 3. Build APK Otomatis via GitHub Actions
1. Push repositori ini ke GitHub (branch `main`).
2. Buka **Settings -> Secrets and variables -> Actions** pada repo GitHub Anda, lalu tambahkan *Repository secrets*:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
   - `GOOGLE_WEB_CLIENT_ID` (opsional jika ingin mengaktifkan tombol Login Google)
3. Workflow `.github/workflows/build_apk.yml` akan otomatis menjalankan `flutter analyze`, `flutter test`, dan menghasilkan file **`app-release.apk`** di bagian **Artifacts**.

### 4. Menjalankan Secara Lokal
Salin `.env.example.json` menjadi `.env.json` lalu isi kredensial Anda:
```bash
flutter pub get
flutter run --dart-define-from-file=.env.json
```
*(Jika dijalankan tanpa `--dart-define`, aplikasi tetap berjalan normal dalam mode Guest offline.)*
