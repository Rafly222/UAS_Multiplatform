# FinTrack - Personal Finance & Expense Tracker

> **Tugas Ujian Akhir Semester (UAS)**  
> **Mata Kuliah:** Pemrograman Multiplatform (Kelas A)  
> **Program Studi:** Teknik Informatika  

---

## 📌 Deskripsi Aplikasi
**FinTrack** adalah aplikasi mobile berbasis **Flutter & Dart** yang dirancang untuk membantu pengguna (khususnya mahasiswa dan individu produktif) mengelola dan mencatat arus keuangan pribadi (pemasukan dan pengeluaran) secara efisien dan mandiri tanpa ketergantungan koneksi internet (*offline-first*).

Aplikasi ini mengintegrasikan konsep **Asynchronous Programming** secara menyeluruh serta menerapkan **dua teknik Data Persistence** utama:
1. **SQLite (`sqflite`)**: Sebagai basis data relasional lokal untuk manajemen data terstruktur riwayat transaksi, ringkasan saldo, filter kategori, dan pencarian.
2. **Shared Preferences (`shared_preferences`)**: Sebagai penyimpanan *key-value* lokal untuk konfigurasi preferensi pengguna, pengaturan tema (*Dark/Light Mode*), nama profil, anggaran bulanan, dan privasi saldo.

---

## 🚀 Fitur Utama
- **Dashboard Ringkasan Finansial**:
  - Menampilkan Saldo Bersih, Total Pemasukan, dan Total Pengeluaran secara *real-time*.
  - Indikator persentase pemakaian anggaran bulanan.
  - Fitur privasi: Tombol *hide/unhide* nominal saldo (tersimpan di *Shared Preferences*).
- **Pencatatan Transaksi Lengkap (CRUD)**:
  - **Create**: Menambah transaksi pemasukan/pengeluaran dengan validasi form (nominal, judul, kategori, tanggal, catatan).
  - **Read**: Menampilkan daftar riwayat transaksi terurut tanggal terbaru.
  - **Update**: Memperbarui data transaksi yang sudah ada.
  - **Delete**: Menghapus transaksi dengan dialog konfirmasi keamanan.
- **Filter & Pencarian Interaktif**:
  - Pencarian transaksi berdasarkan judul/keterangan secara dinamis.
  - Filter tipe transaksi (*Semua*, *Pemasukan*, *Pengeluaran*).
  - Filter kategori (*Makanan*, *Transportasi*, *Pendidikan*, *Belanja*, *Tagihan*, *Gaji*, dll.).
- **Statistik & Analisis Keuangan**:
  - Visualisasi perbandingan rasio arus kas masuk vs keluar.
  - Pengelompokan dan persentase pengeluaran per kategori.
  - *Financial Insight*: Rekomendasi kondisi kesehatan finansial berbasis rasio belanja.
- **Pengaturan & Personalisasi**:
  - Pengalihan Tema: *Dark Mode* dan *Light Mode* responsif yang langsung tersimpan.
  - Ubah nama profil dan target anggaran bulanan.
  - Manajemen database: Tombol reset data SQLite dengan proteksi dialog konfirmasi.
- **Lampirkan Bukti Transaksi & Galeri Struk (Fitur Baru UAS - Device Capabilities)**:
  - **Akses Kamera & Galeri:** Mengambil foto struk belanja langsung melalui kamera perangkat atau memilih gambar dari galeri (`image_picker`).
  - **Penanganan Izin Akses (*Runtime Permission*):** Meminta izin kamera/galeri secara asinkron dengan penanganan kondisi izin ditolak atau ditolak permanen (`permission_handler`).
  - **Halaman Detail Transaksi (`TransactionDetailScreen`):** Menampilkan rincian transaksi beserta foto bukti ukuran penuh yang mendukung gestur *zoom* (`InteractiveViewer`).
  - **Halaman Galeri Bukti Transaksi (`ReceiptGalleryScreen`):** Mengumpulkan seluruh foto bukti transaksi dalam tampilan *grid* yang dapat diakses dari halaman Pengaturan.

---

## 🛠️ Teknologi & Packages yang Digunakan
| Package | Versi | Fungsi & Alasan Penggunaan |
|---|---|---|
| **Flutter SDK** | 3.35.x | Framework UI multiplatform modern berbasis Dart. |
| **sqflite** | ^2.4.2 | Basis data relasional lokal (SQLite) untuk menyimpan entitas data terstruktur transaksi (*offline persistence*). |
| **shared_preferences** | ^2.5.5 | Penyimpanan berbasis *key-value* untuk menyimpan preferensi pengguna (tema, nama, anggaran, privasi). |
| **provider** | ^6.1.5 | State management reaktif yang memisahkan logika bisnis (*business logic*) dengan antarmuka UI. |
| **intl** | ^0.20.3 | Utilitas lokalisasi dan format mata uang Rupiah (`Rp`) serta tanggal Indonesia (`id_ID`). |
| **path** & **path_provider** | ^1.9.1 / ^2.1.5 | Menentukan lokasi penyimpanan berkas database SQLite di direktori internal perangkat. |
| **image_picker** | ^1.2.2 | Mengakses kamera dan galeri foto perangkat untuk melampirkan bukti transaksi (Fitur UAS). |
| **permission_handler** | ^11.3.1 | Mengelola permintaan izin akses perangkat (*runtime permission*) kamera dan galeri secara aman (Fitur UAS). |

---

## ⚡ Implementasi Asynchronous Programming
Aplikasi menerapkan konsep pemrograman asinkron pada setiap operasi yang membutuhkan waktu tunggu I/O dan pemrosesan basis data, antara lain:
1. **Future, `async`, dan `await` pada SQLite**:
   Semua operasi database (`insert`, `query`, `update`, `delete`, dan agregasi `rawQuery`) berjalan secara asinkron agar tidak memblokir antarmuka pengguna (*UI thread*).
2. **Inisialisasi & Pembacaan SharedPreferences**:
   Pengambilan nilai tema, profil pengguna, dan target anggaran dimuat saat aplikasi pertama kali berjalan tanpa menghambat render UI.
3. **Penanganan State & Feedback**:
   - Menampilkan visual `CircularProgressIndicator` saat proses penyimpanan dan pemuatan data berlangsung.
   - Penanganan error menggunakan blok `try-catch-finally` disertai umpan balik *SnackBar* hijau (sukses) atau merah (gagal).
   - Penggunaan `RefreshIndicator` untuk memuat ulang data dengan gesture *pull-to-refresh*.

---

## 💾 Penerapan Dua Teknik Data Persistence
### 1. SQLite (`sqflite`)
- **Tabel:** `transactions`
- **Skema Kolom:**
  - `id` (INTEGER PRIMARY KEY AUTOINCREMENT)
  - `title` (TEXT NOT NULL)
  - `amount` (REAL NOT NULL)
  - `type` (TEXT NOT NULL: 'income' atau 'expense')
  - `category` (TEXT NOT NULL)
  - `date` (TEXT NOT NULL - ISO 8601)
  - `notes` (TEXT)
  - `receipt_path` (TEXT - jalur berkas lokal foto bukti transaksi, ditambahkan pada skema v2 untuk UAS)
- **Karakteristik:** Memungkinkan transaksi CRUD dengan agregasi query seperti `SUM(amount)` dan pengelompokan `GROUP BY category`.

### 2. Shared Preferences (`shared_preferences`)
- **Kunci yang Digunakan:**
  - `key_is_dark_mode` (*bool*): Status mode gelap / terang.
  - `key_user_name` (*String*): Nama pengguna yang ditampilkan pada kartu beranda.
  - `key_monthly_budget` (*double*): Target batas anggaran pengeluaran bulanan.
  - `key_hide_balance` (*bool*): Preferensi menyamarkan nominal saldo.
  - `key_first_run` (*bool*): Penanda seeding data contoh pada peluncuran pertama.

---

## 📂 Struktur Folder Proyek
```
fintrack/
├── lib/
│   ├── main.dart                          # Titik masuk aplikasi, konfigurasi Theme & Provider
│   ├── database/
│   │   └── database_helper.dart           # Inisialisasi SQLite & fungsi CRUD query
│   ├── models/
│   │   └── transaction_model.dart         # Model data transaksi & konversi Map
│   ├── providers/
│   │   ├── theme_provider.dart            # Pengelola state tema (Dark/Light mode)
│   │   └── transaction_provider.dart      # Pengelola state transaksi & preferensi
│   ├── screens/
│   │   ├── main_navigation_screen.dart    # Shell navigasi bawah (NavigationBar)
│   │   ├── home_screen.dart               # Tampilan beranda & kartu saldo
│   │   ├── transaction_list_screen.dart   # Riwayat transaksi, pencarian, & filter
│   │   ├── add_edit_transaction_screen.dart # Form tambah dan edit transaksi
│   │   ├── analytics_screen.dart          # Visualisasi arus kas & statistik kategori
│   │   ├── settings_screen.dart           # Halaman pengaturan & preferensi
│   │   ├── transaction_detail_screen.dart # Detail transaksi & pratinjau zoom foto bukti (UAS)
│   │   └── receipt_gallery_screen.dart    # Galeri grid seluruh foto bukti transaksi (UAS)
│   ├── services/
│   │   ├── preference_service.dart        # Service abstraksi SharedPreferences
│   │   └── receipt_service.dart           # Service akses kamera, galeri, & permission (UAS)
│   ├── utils/
│   │   └── currency_formatter.dart        # Utilitas format mata uang & tanggal id_ID
│   └── widgets/
│       ├── balance_card.dart              # Komponen kartu informasi saldo
│       └── transaction_item_card.dart     # Komponen item kartu transaksi
├── test/
│   └── widget_test.dart                   # Unit test verifikasi model & formater
└── pubspec.yaml                           # Konfigurasi dependensi proyek
```

---

## 💻 Langkah Menjalankan Aplikasi

### Prasyarat
1. Telah menginstal **Flutter SDK** (versi 3.24+ direkomendasikan).
2. Perangkat Android fisik dengan *USB Debugging* aktif, atau Emulator Android, atau Google Chrome.

### Langkah Menjalankan
1. Clone repositori ini:
   ```bash
   git clone <URL_REPOSITORI_ANDA>
   cd fintrack
   ```
2. Pasang dependensi package:
   ```bash
   flutter pub get
   ```
3. Periksa ketersediaan perangkat:
   ```bash
   flutter devices
   ```
4. Jalankan aplikasi sesuai target platform:
   - **Google Chrome / Web (Rekomendasi Port Tetap agar Persistensi Tersimpan Permanen):**
     ```bash
     flutter run -d chrome --web-port=5000
     ```
   - **Windows Desktop Native (Penyimpanan Berkas SQLite fintrack.db Langsung di Komputer):**
     ```bash
     flutter run -d windows
     ```
   - **Android / Emulator:**
     ```bash
     flutter run
     ```
5. Untuk menjalankan unit test:
   ```bash
   flutter test
   ```

---

## 👨‍💻 Identitas Mahasiswa
- **Nama Pengembang:** Rafly 
- **Program Studi:** S1 Teknik Informatika
- **Mata Kuliah:** Pemrograman Multiplatform (Kelas A)
- **Tahun:** 2026
