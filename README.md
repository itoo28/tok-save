# TokSave — TikTok Video & MP3 Downloader

**TokSave** adalah aplikasi Flutter (fokus Android dengan dukungan fallback Web) untuk mengunduh video TikTok **tanpa watermark** (kualitas standar & HD) serta mengekstrak **audio MP3**, dibalut dengan antarmuka **Dark Glassmorphism** yang bersih dan responsif.

[![Support on Saweria](https://img.shields.io/badge/Donasi-Saweria-f6c453?style=for-the-badge&logo=buymeacoffee&logoColor=121316)](https://saweria.co/itoo28)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-^3.11.4-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Web-3DDC84?style=for-the-badge&logo=android&logoColor=white)

---

## Fitur Utama

- **Unduh Video Tanpa Watermark (MP4 & HD)**  
  Mengunduh video TikTok bersih tanpa watermark dan menyimpannya langsung ke album `Galeri / TokSave` menggunakan `gal`.
- **Ekstrak & Unduh Audio MP3**  
  Menyimpan audio/musik dari video TikTok dalam format `.mp3` ke direktori `Music/TokSave` melalui *native* Android `MediaStore` (`MethodChannel`) agar langsung terbaca oleh pemutar musik.
- **Ekstraksi & Validasi Tautan Pintar**  
  Cukup tempel seluruh teks hasil *Share* dari aplikasi TikTok—TokSave otomatis mengekstrak URL yang valid dari domain `tiktok.com`, `vt.tiktok.com`, `vm.tiktok.com`, `m.tiktok.com`, hingga `douyin.com`.
- **Paste Cepat dari Clipboard**  
  Tombol **Paste** sekali ketuk untuk langsung menempel tautan dari clipboard perangkat.
- **Pratinjau Media & Informasi Detail**  
  Menampilkan thumbnail cover, judul video, username kreator, durasi, serta perkiraan ukuran file untuk versi standar maupun HD sebelum mengunduh.
- **Progres Unduhan Real-Time & Pembatalan**  
  Menampilkan persentase progres, ukuran terunduh, dan tombol batal (`CancelToken`) kapan saja selama proses berlangsung.
- **Riwayat Unduhan Lokal**  
  Setiap unduhan tersimpan otomatis secara lokal via `SharedPreferences`. Pengguna dapat memuat ulang tautan dari riwayat, menghapus satu per satu, atau membersihkan seluruh riwayat tanpa menghapus file yang sudah tersimpan di perangkat.
- **Desain Dark Glassmorphism**  
  Menggunakan `BackdropFilter`, efek *ambient glow*, tipografi *Plus Jakarta Sans*, serta animasi transisi halus antar tab dan state.
- **Tombol Donasi Terintegrasi**  
  Tombol **Donasi** di header aplikasi yang langsung mengarahkan ke halaman [Saweria](https://saweria.co/itoo28).

---

## Struktur Proyek

```text
tiktok-downloader/
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml                  # Izin internet, media/storage, dan queries HTTPS
│       └── kotlin/com/toksave/tiktok_downloader/
│           └── MainActivity.kt                  # MethodChannel MediaStore untuk simpan MP3 & cache dir
├── assets/
│   └── images/
│       └── logo.jpg                             # Logo aplikasi & sumber adaptive launcher icon
├── lib/
│   ├── main.dart                                # Entry point aplikasi & konfigurasi SystemUiOverlayStyle
│   ├── models/
│   │   ├── tiktok_video.dart                    # Model metadata video, format durasi & ukuran file
│   │   └── download_history_item.dart           # Model item riwayat & enum DownloadMediaType
│   ├── services/
│   │   ├── tiktok_service.dart                  # Validasi URL & pengambilan metadata via TikWM API
│   │   ├── download_service.dart                # Unduhan Dio, manajemen izin Android, Gal & MediaStore
│   │   ├── history_service.dart                 # Persistensi riwayat unduhan dengan SharedPreferences
│   │   ├── web_downloader_stub.dart             # Stub unduhan untuk platform non-web
│   │   └── web_downloader_web.dart              # Implementasi unduhan langsung di browser (Web)
│   ├── screens/
│   │   └── home_screen.dart                     # Halaman utama (header, donasi, tab Unduh & Riwayat)
│   └── widgets/
│       ├── glass_theme.dart                     # Palet warna GlassColors & ThemeData Plus Jakarta Sans
│       ├── ambient_background.dart              # Latar belakang gradasi gelap dengan efek ambient glow
│       ├── glass_container.dart                 # Komponen GlassContainer & GlassButton reusable
│       ├── media_preview_card.dart              # Kartu pratinjau video, opsi unduh & progress bar
│       └── history_list_item.dart               # Komponen item daftar riwayat unduhan
├── test/
│   └── widget_test.dart                         # Unit test validasi/parsing & widget test alur UI
├── pubspec.yaml                                 # Konfigurasi proyek, dependensi, dan launcher icons
└── README.md
```

---

## Arsitektur & Alur Kerja

1. **Input & Validasi URL (`TikTokService.extractAndValidateUrl`)**  
   Teks yang ditempel pengguna dibersihkan dan dicocokkan terhadap daftar host TikTok/Douyin yang diizinkan.
2. **Pengambilan Metadata (`TikTokService.fetchVideoInfo`)**  
   Mengirim permintaan `POST` ke API publik TikWM (`https://www.tikwm.com/api/`) dengan parameter `hd=1`, lalu memetakan respons JSON ke model `TikTokVideo`. Seluruh pemanggilan API dipusatkan di `TikTokService` sehingga mudah diganti jika suatu saat berpindah penyedia API.
3. **Pratinjau & Pemilihan Format (`MediaPreviewCard`)**  
   Menampilkan pratinjau video beserta tombol unduh untuk **Video No Watermark**, **Video HD** (jika tersedia), dan **Audio MP3** (jika tersedia).
4. **Proses Unduhan & Penyimpanan (`DownloadService`)**
   - Memeriksa dan meminta izin penyimpanan sesuai versi Android (Scoped Storage / Android 10–14+ dan legacy storage untuk API ≤ 29).
   - Mengunduh file ke direktori sementara dengan laporan progres real-time.
   - **Video**: disimpan ke Galeri dalam album `TokSave` via package `gal`.
   - **Audio MP3**: disimpan ke folder `Music/TokSave` melalui `MethodChannel` native Android `MediaStore` (dengan *fallback* ke penyimpanan eksternal/direktori aplikasi jika gagal).
   - **Web**: memicu unduhan langsung di browser melalui `web_downloader_web.dart`.
   - File sementara otomatis dihapus di blok `finally` setelah selesai atau dibatalkan.
5. **Pencatatan Riwayat (`HistoryService`)**  
   Unduhan yang berhasil langsung dicatat ke `SharedPreferences` dan tampil pada tab **Riwayat** serta bagian **Unduhan Terbaru**.

---

## Teknologi & Dependensi

| Paket | Kegunaan |
| :--- | :--- |
| `dio` | HTTP client untuk request API, download stream, progress callback, dan pembatalan (`CancelToken`) |
| `gal` | Menyimpan file video ke Galeri perangkat dalam album khusus (`TokSave`) dan membuka Galeri |
| `permission_handler` | Manajemen izin runtime penyimpanan & membuka halaman pengaturan aplikasi |
| `device_info_plus` | Mendeteksi versi Android SDK (`sdkInt`) untuk penyesuaian izin Scoped Storage |
| `path_provider` | Menentukan direktori sementara dan direktori penyimpanan aplikasi |
| `shared_preferences` | Penyimpanan lokal untuk daftar riwayat unduhan |
| `google_fonts` | Tipografi modern menggunakan font **Plus Jakarta Sans** |
| `url_launcher` | Membuka tautan eksternal (halaman donasi Saweria) di browser/tab baru |
| `web` | Interop DOM untuk memicu unduhan pada target Flutter Web |
| `flutter_launcher_icons` | Generator ikon aplikasi dan *adaptive icon* Android dari `assets/images/logo.jpg` |

---

## Prasyarat & Cara Menjalankan

### Prasyarat
- **Flutter SDK** (kompatibel dengan Dart SDK `^3.11.4`)
- **Android Studio / Android SDK** (Java 17) untuk menjalankan atau membangun APK Android
- Perangkat Android fisik atau emulator (atau browser Chrome untuk pengujian mode Web)

### Langkah Instalasi

1. **Clone repositori**
   ```bash
   git clone https://github.com/itoo28/tok-save.git
   cd tok-save
   ```

2. **Install dependensi**
   ```bash
   flutter pub get
   ```

3. **Jalankan aplikasi**
   ```bash
   # Di perangkat/emulator Android
   flutter run

   # Atau di browser Chrome (mode Web)
   flutter run -d chrome
   ```

4. **Build APK Release (Android)**
   ```bash
   flutter build apk --release
   ```
   Hasil APK akan tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Pengujian & Kualitas Kode

Jalankan static analysis dan seluruh unit/widget test dengan perintah berikut:

```bash
# Analisis kode Dart/Flutter
flutter analyze

# Menjalankan unit & widget test
flutter test
```

Cakupan test di `test/widget_test.dart`:
- Validasi & ekstraksi URL TikTok dari teks share, input kosong, serta URL non-TikTok.
- Parsing JSON TikWM (normalisasi URL relatif, deteksi HD & audio, format durasi & ukuran file).
- Alur UI `HomeScreen` (validasi submit kosong, perpindahan tab Unduh/Riwayat, serta aksi tombol Donasi Saweria).

---

## Izin Android

Konfigurasi di `android/app/src/main/AndroidManifest.xml`:
- `INTERNET` — Mengambil metadata video dan mengunduh media.
- `READ_MEDIA_VIDEO` & `READ_MEDIA_AUDIO` — Akses media pada Android 13+.
- `READ_EXTERNAL_STORAGE` & `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion="32"`) — Kompatibilitas penyimpanan pada Android 12 ke bawah.
- `<queries>` untuk intent `VIEW` skema `https` — Mendukung pembukaan tautan eksternal (`url_launcher`) pada Android 11+.

---

## Dukung Pengembangan

Jika aplikasi **TokSave** bermanfaat untuk kamu, kamu bisa mendukung pengembangannya melalui Saweria:

👉 **[Donasi via Saweria (saweria.co/itoo28)](https://saweria.co/itoo28)**

---

## Disclaimer

Aplikasi ini dibuat untuk keperluan edukasi dan penggunaan pribadi. Harap selalu menghormati hak cipta serta ketentuan layanan TikTok dan pemilik konten asli sebelum mengunduh atau membagikan ulang media apa pun.
