# SiagaCuaca — Aplikasi Android Kesiapsiagaan Banjir & Cuaca Ekstrem

Aplikasi perangkat bergerak berbasis **Android (Flutter)** yang dirancang untuk membantu warga dan mahasiswa dalam memantau potensi cuaca ekstrem serta kesiapsiagaan banjir secara mandiri, tahan terhadap gangguan jaringan (*offline-first*), dan dilengkapi asisten mitigasi berbasis **Generative AI**.

Proyek ini disusun untuk memenuhi **Ujian Tengah Semester (Project-Based Test)** Mata Kuliah **Pemrograman Bergerak (IF701 / IF704)** — Program Studi Informatika PJJ S1, **Universitas Siber Asia** (Semester Ganjil Tahun Ajaran 2026/2027).

---

## Anggota Kelompok & Pembagian Peran

| No | Nama Mahasiswa | NIM | Peran | Tanggung Jawab Utama |
| :-: | :--- | :--- | :--- | :--- |
| 1 | *(Isi Nama)* | *(Isi NIM)* | Project Manager & API Engineer | Arsitektur aplikasi, integrasi Open-Meteo Weather API, dan penanganan *error* jaringan. |
| 2 | *(Isi Nama)* | *(Isi NIM)* | UI/UX Designer & Local Storage | Desain antarmuka Material 3, *wireframe*, dan implementasi database lokal SQLite (*offline-first*). |
| 3 | *(Isi Nama)* | *(Isi NIM)* | AI & Security Engineer | Perancangan *system prompt* Gemini AI, *guardrail* keamanan, dan kepatuhan UU PDP. |
| 4 | *(Isi Nama)* | *(Isi NIM)* | QA Tester & Dokumentasi | Pengujian fungsional *online/offline*, uji usabilitas 5 responden, penyusunan laporan, dan video demo. |

---

## Fitur Utama

1. **Pantauan Cuaca Real-Time & Indikator Risiko Banjir:**
   - Mengambil parameter suhu udara (`temperature_2m`), curah hujan (`precipitation`), dan kecepatan angin (`wind_speed_10m`) dari **Open-Meteo Weather Forecast API**.
   - Mengklasifikasikan tingkat kewaspadaan otomatis ke dalam tiga status visual: **AMAN**, **WASPADA**, dan **SIAGA TINGGI**.
2. **Arsitektur Offline-First (SQLite):**
   - Menyimpan data cuaca terakhir ke dalam tabel `weather_cache` di database lokal SQLite (`sqflite`).
   - Saat sinyal hilang atau perangkat masuk ke *Mode Pesawat*, aplikasi otomatis menampilkan *banner* **Mode Offline** beserta data terakhir tanpa mengalami *crash*.
3. **Checklist Tas Siaga & Catatan Kondisi Lingkungan (CRUD Lokal):**
   - Daftar periksa perlengkapan darurat interaktif yang tersimpan secara permanen di perangkat.
   - Pencatatan observasi kondisi cuaca/genangan sekitar lengkap dengan stempel waktu (*timestamp*) dan fitur hapus catatan.
4. **Asisten Mitigasi Generative AI (Gemini API + Guardrail):**
   - Memberikan langkah kesiapsiagaan praktis berdasarkan kondisi cuaca wilayah aktif pengguna.
   - Dilengkapi **Pre-Guardrail** (penyaringan pertanyaan medis/berisiko sebelum dikirim ke API) dan **Post-Guardrail** (penyematan peringatan rujukan resmi **BMKG/BNPB** dan nomor darurat **112**).
5. **Kontrol Privasi Sesuai UU No. 27 Tahun 2022 (UU PDP):**
   - Menerapkan *explicit opt-in* sebelum fitur AI dapat digunakan dan prinsip *data minimization* (hanya mengirim nama kota umum dan parameter cuaca numerik tanpa pelacakan GPS presisi maupun identitas pribadi).
   - Tersedia fitur penghapusan seluruh catatan lokal pengguna secara permanen dan daftar nomor darurat nasional (**112**, **115**, **117**) yang dapat diakses *offline*.

---

## Struktur Direktori Proyek

```text
siaga_cuaca/
├── android/
│   └── app/src/main/AndroidManifest.xml   # Konfigurasi izin INTERNET & ACCESS_NETWORK_STATE
├── lib/
│   ├── services/
│   │   ├── database_service.dart          # Manajemen database lokal SQLite (CRUD & Cache)
│   │   ├── weather_service.dart           # Integrasi Open-Meteo API & kalkulasi level risiko
│   │   └── gemini_service.dart            # Integrasi Gemini AI, system prompt, dan guardrail
│   └── main.dart                          # Antarmuka utama Material 3 & navigasi 4 tab
└── pubspec.yaml                           # Daftar dependensi paket Flutter
```

---

## Panduan Menjalankan Proyek (Untuk Anggota Kelompok)

### 1. Prasyarat Lingkungan
- **Flutter SDK** (`>= 3.2.0`)
- **Android Studio / Android SDK** beserta **Android Emulator** (disarankan API 34+)
- **Visual Studio Code** dengan ekstensi Flutter & Dart

### 2. Clone Repository & Instalasi Dependensi
Buka terminal dan jalankan perintah berikut:

```bash
git clone https://github.com/USERNAME_ANDA/siaga-cuaca-uts.git
cd siaga-cuaca-uts
flutter pub get
```

### 3. Menjalankan Aplikasi di Emulator Android
Pastikan emulator Android sudah menyala (`flutter emulators --launch <nama_emulator>`), lalu jalankan salah satu perintah berikut:

- **Mode Simulasi Lab (Tanpa API Key Gemini):**
  ```bash
  flutter run
  ```
- **Mode Produksi dengan API Key Gemini Asli:**
  ```bash
  flutter run --dart-define=GEMINI_API_KEY=MASUKKAN_API_KEY_GEMINI_ANDA
  ```
  *(Catatan: Jangan pernah menuliskan API Key secara langsung ke dalam berkas kode sumber sebelum melakukan `git push`).*

---

## Sumber Data & Referensi API
- **Open-Meteo Weather Forecast API:** `https://api.open-meteo.com/v1/forecast` (`https://open-meteo.com/`)
- **Google Gemini API:** `https://ai.google.dev/gemini-api/docs`
- **Kepatuhan Regulasi:** Undang-Undang Republik Indonesia Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP).