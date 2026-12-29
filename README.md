<p align="center">
  <img src="assets/icon/app_icon.png" alt="CatatSaku Icon" width="110" />
</p>

<h1 align="center">CatatSaku</h1>

<p align="center">
  Aplikasi pencatat pengeluaran &amp; pemasukan pribadi yang <strong>100% offline</strong>, privat, dilengkapi <strong>scan struk otomatis tanpa internet</strong>, <strong>kalkulator struk massal</strong>, dan <strong>penyimpanan referensi galeri tanpa duplikasi foto</strong>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Versi-v1.1.1%2B3-0F766E?style=flat-square" alt="Version" />
  <img src="https://img.shields.io/badge/Diperbarui-29%20Desember%202026-115E59?style=flat-square" alt="Updated" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-0284C7?style=flat-square" alt="Platforms" />
  <img src="https://img.shields.io/badge/Mode-100%25%20Offline-16A34A?style=flat-square" alt="Offline" />
</p>

---

## Info Rilis Terbaru

| Informasi | Detail |
| :--- | :--- |
| **Nama Aplikasi** | CatatSaku |
| **Versi Terbaru** | `v1.1.1+3` (`versionName: 1.1.1`, `versionCode: 3`) |
| **Tanggal Pembaruan** | 29 Desember 2026 |
| **Platform** | Android & iOS (dibangun dengan Flutter) |
| **Kebutuhan Internet** | Tidak perlu (100% offline, tanpa akun & tanpa server) |

### Ringkasan Riwayat Pembaruan
- **`v1.1.1+3` (29 Des 2026):** Penyempurnaan tata letak card transaksi Kalkulator Struk (pratinjau struk vertikal di kiri, kolom isian tersusun rapi di kanan), baris tombol *Seragamkan Kategori/Tipe* horizontal scrollable, tombol `Batal ×` di AppBar, serta dialog konfirmasi Simpan yang otomatis kembali ke Beranda.
- **`v1.1.0+2` (29 Des 2026):** Penambahan fitur **Kalkulator Struk Massal** (hingga 100 foto sekaligus, tombol Batal saat proses maupun saat edit), pemindahan ikon Kalkulator ke AppBar Beranda (BottomNavBar 4 tab lebih bersih), fitur **tekan lama (*long-press*)** untuk melihat foto struk penuh di pemilih galeri, dukungan **2 bahasa (Bahasa Indonesia & English)**, dan penyederhanaan teks antarmuka.
- **`v1.0.0+1` (28 Nov 2026):** Rilis awal — pencatatan offline, scan struk otomatis tanpa internet, referensi galeri lintas album tanpa duplikasi file, statistik grafik bulanan, kategori custom, pencarian global, filter rentang tanggal, mode tema (Sistem/Terang/Gelap), export CSV, backup/restore JSON, dan fitur hapus seluruh data dengan pengaman berlapis.

---

## Mengapa CatatSaku?

- **100% Offline & Privat:** Seluruh catatan transaksi, kategori, dan preferensi tersimpan langsung di perangkat Anda — tidak ada server, tidak perlu login, dan tidak ada data keuangan yang dikirim ke luar perangkat.
- **Scan Struk Otomatis Tanpa Internet:** Membaca nominal total, nama toko/merchant, tanggal, saran kategori, hingga membedakan pengeluaran vs pemasukan (seperti bukti transfer masuk) langsung di perangkat.
- **Hemat Ruang Penyimpanan (Tanpa Duplikasi Foto):** Foto struk tidak disalin ke dalam penyimpanan internal aplikasi. Aplikasi cukup menyimpan tautan langsung ke galeri HP Anda (foto hasil kamera juga otomatis disimpan ke album galeri `Pictures/CatatSaku`), dan tetap aman meskipun suatu saat foto dihapus dari galeri.

---

## Fitur Utama & Tampilan Aplikasi

### 1. Beranda, Pencarian Global & Filter Rentang Tanggal
- Ringkasan saldo, total pemasukan, dan total pengeluaran secara instan.
- **Filter Rentang Tanggal bebas** (misalnya 19 Des 2025 – 3 Jan 2026) atau navigasi bulanan.
- **Pencarian Global** melintasi seluruh tanggal, bulan, dan tahun (mencocokkan judul, catatan, dan kategori).
- Akses cepat **Foto Struk**, **Struk Galeri**, **Catat**, serta ikon **Kalkulator Struk** di pojok kanan atas.

### 2. Statistik & Grafik Kategori
- Visualisasi donut chart interaktif untuk pengeluaran dan pemasukan.
- Peringkat kategori lengkap dengan jumlah transaksi, nominal, dan persentase.
- Mengikuti bulan aktif maupun rentang tanggal custom yang dipilih.

### 3. Catat Manual & Scan Struk Otomatis
- Ambil foto langsung lewat **Kamera** atau pilih dari **Galeri lintas album** (seperti *Camera*, *Screenshots*, *WhatsApp Images*, *Download*, dll.).
- **Tekan lama (*long-press*)** pada foto mana saja di pemilih galeri untuk melihat pratinjau penuh (*pinch-to-zoom*) sebelum memilih.
- Form otomatis terisi dari hasil pembacaan struk untuk dicek dan disimpan dalam hitungan detik.

### 4. Kalkulator Struk Massal (Hingga 100 Foto)
- Pilih banyak foto struk sekaligus (hingga **100 foto** lintas album) atau tambah item manual untuk dijumlahkan otomatis.
- Edit **Nama/Toko, Nominal, Tipe (Keluar/Masuk), Kategori, Tanggal, dan Catatan** seluruh item dalam satu halaman, sambil mengetuk pratinjau foto struk di sisi kiri untuk memperbesar.
- Tombol cepat **Seragamkan Kategori** dan **Seragamkan Tipe** untuk mengubah semua item sekaligus.
- **Salin** atau **Bagikan** hasil hitungan dalam format teks rincian lengkap (siap kirim ke WhatsApp/chat), atau **Simpan** seluruhnya langsung ke pencatatan CatatSaku.

### 5. Kelola Kategori Custom
- Tersedia 12 kategori bawaan untuk pengeluaran & pemasukan, serta bebas menambah, mengubah, atau menghapus kategori custom dengan pilihan ikon dan warna.

### 6. Pengaturan Tema, Bahasa, Backup & Keamanan Data
- **Mode Warna:** Ikuti Sistem, Terang, atau Gelap.
- **Bahasa Aplikasi:** Bahasa Indonesia & English.
- **Export & Backup Lokal:** Export ke **CSV** (siap dibuka di Excel/Google Sheets), **Backup Lengkap (.json)**, dan **Restore** (gabung atau ganti seluruh data).
- **Hapus Seluruh Data (Pengaman Berlapis):** Dilengkapi pilihan *Backup Data Dulu* dan wajib mengetik kalimat konfirmasi secara persis (*case-sensitive*) sebelum data dihapus.

---

## Galeri Tampilan

| Beranda (Light Mode) | Statistik Bulanan | Kalkulator Struk Massal |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_dashboard.png" alt="Beranda CatatSaku" width="240" /> | <img src="docs/screenshots/02_statistics.png" alt="Statistik CatatSaku" width="240" /> | <img src="docs/screenshots/06_calculator.png" alt="Kalkulator Struk" width="240" /> |

| Catat & Scan Struk | Kelola Kategori | Pengaturan & Backup (Dark Mode) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/05_add_transaction.png" alt="Catat Transaksi" width="240" /> | <img src="docs/screenshots/03_categories.png" alt="Kelola Kategori" width="240" /> | <img src="docs/screenshots/04_settings_dark.png" alt="Pengaturan Dark Mode" width="240" /> |

---

## Struktur Proyek

```text
lib/
├── main.dart                         # Entry point aplikasi
├── app.dart                          # MaterialApp, tema terang/gelap, dan lokalisasi
├── l10n/
│   └── app_strings.dart              # Terjemahan Bahasa Indonesia & English
├── models/                           # Model transaksi, kategori, struk, dan item kalkulator
├── data/                             # Database lokal, kategori bawaan, dan layanan backup/export
├── services/                         # Mesin pembaca struk offline & layanan akses galeri
├── providers/                        # State management (MoneyProvider)
├── utils/                            # Formatter Rupiah, ikon kategori, dan teks rincian
├── widgets/                          # Pemilih galeri lintas album, pratinjau struk, grafik, kartu saldo
└── screens/                          # Halaman Beranda, Statistik, Kalkulator, Form, Detail, Kategori, Pengaturan
```

---

## Cara Menjalankan & Build Lokal

### Prasyarat
- Flutter SDK (stabil terbaru)
- Android SDK (untuk build Android) dan/atau Xcode + CocoaPods (untuk build iOS)

### Perintah Pengembangan
```bash
# 1. Unduh dependensi
flutter pub get

# 2. Jalankan analisis statis & pengujian
flutter analyze
flutter test

# 3. Jalankan di perangkat / emulator
flutter run

# 4. Build APK release ringan per arsitektur
flutter build apk --release --split-per-abi
```

File APK hasil build akan tersedia di `build/app/outputs/flutter-apk/` (`app-arm64-v8a-release.apk` untuk HP Android modern 64-bit).
