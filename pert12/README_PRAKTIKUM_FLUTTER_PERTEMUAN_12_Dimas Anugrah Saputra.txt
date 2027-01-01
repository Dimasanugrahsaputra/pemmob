# LAPORAN PRAKTIKUM FLUTTER LANJUTAN — PERTEMUAN 12

Nama:Dimas Anugrah Saputra
Nim:20240801064

## Dashboard Admin dengan Laravel dan Filament

Dokumen ini menjelaskan proses pengerjaan Latihan Mandiri dan Tugas Pertemuan 12 berdasarkan aplikasi TabungKu Cloud yang dikembangkan dari Tugas 11. Latihan Mandiri ditempatkan di praktikum12 dan Tugas di tugas12. Kedua aplikasi mempunyai identitas Flutter, application ID Android, project Docker Compose dan volume database terpisah.

## 1. Tujuan Praktikum

Saya mempelajari normalisasi tabel kategori, migrasi Alembic, integrasi kategori dinamis melalui REST API, penggunaan Laravel dan Filament sebagai dashboard administrator, pemisahan autentikasi admin dengan pengguna aplikasi, dan pengolahan statistik serta grafik keuangan. Saya juga menguji integrasi antara aplikasi Flutter pada perangkat Android dan dashboard dengan MySQL sebagai penyimpanan bersama.

## 2. Persiapan Praktikum

Lingkungan yang digunakan: Windows CMD, Flutter 3.47.5, Dart 3.13.4, PHP 8.4.29, Composer 2.11.4, Laravel 13.50.0, Filament 5.12.7, Livewire 4.4.14, MySQL 8.4, FastAPI, Alembic, Docker Compose dan Adminer.

Folder praktikum12 dibangun dengan menyalin fondasi tugas11, yang sudah memiliki JWT, refresh token, Repository Pattern, pengaturan target server dan cache offline. Package diubah menjadi praktikum12 dan applicationId com.example.praktikum12. Project tugas12 dibuat dari fondasi praktikum12 dengan package tugas12 dan applicationId com.example.tugas12. Namespace Android lama tetap dipertahankan.

## 3. Implementasi Fondasi (Bagian A–H)

### Normalisasi kategori dan API
Migrasi backend/alembic/versions/0003_tabel_kategori.py membuat tabel kategori dengan id, nama unik, urutan, aktif, created_at dan updated_at. Lima kategori awal adalah Makan, Transport, Belajar, Hiburan dan Lainnya. Data kategori teks lama dipindahkan ke kategori_id. Foreign key ON DELETE RESTRICT melindungi kategori yang dirujuk oleh kegiatan. Downgrade mengembalikan kolom kategori teks.

Endpoint GET /kategori menggunakan UserAktif dan menyeleksi kategori aktif dengan urutan berdasarkan urutan dan nama. Validasi kegiatan mengatur kategori sesuai jenis transaksi. Repository Flutter, model Kategori, KategoriApi dan form kegiatan diperbarui sehingga chip pengeluaran mengikuti kategori server. Dukungan cache dari Pertemuan 11 tetap tersedia. Kategori lama yang tidak aktif dirancang tetap terpilih pada form edit kegiatan lama.

### Docker dan Laravel
Layanan mysql, api, adminer dan admin masing-masing diakses pada port 3307, 8000, 8081 dan 8080. Laravel dijalankan menggunakan image FrankenPHP PHP 8.4 dengan ekstensi pdo_mysql, intl, zip dan opcache. Composer dipakai untuk memasang Laravel dan Filament. Model Admin menggunakan tabel admins yang terpisah dari users FastAPI. Migrasi Laravel mengelola tabel admin, session, cache dan jobs; migrasi Alembic mengelola tabel domain.

KategoriResource menyediakan pencarian, pengurutan, ToggleColumn, aksi edit, perlindungan penghapusan serta BulkAction. PenggunaResource menampilkan nama, email, target, jumlah kegiatan, total pengeluaran, status aktif dan tanggal daftar. KegiatanResource menampilkan tanggal, judul, pengguna, tipe, nominal, kategori, status selesai dan aksi melihat data.

## 4. Latihan Mandiri

### Latihan 1 — Filter email dan total pengeluaran
PenggunaResource menambahkan TextInput pada filter email dan menggunakan query LIKE. Total pengeluaran menggunakan agregasi relasi kegiatan dengan kondisi tipe pengeluaran. Data awal yang tampil adalah Budi Rp343.500, Ani Rp493.500 dan Citra Rp643.500; masing-masing memiliki 60 kegiatan. Filter email tersedia dalam kode, tetapi bukti percobaan filter khusus belum lengkap.

### Latihan 2 — BulkAction
BulkAction nonaktifkan memungkinkan beberapa kategori dipilih dan dinonaktifkan sekaligus setelah konfirmasi. Operasi mengubah kolom aktif tanpa menghapus kategori atau transaksi. Aksi massal sudah diimplementasikan; bukti uji manual belum lengkap.

### Latihan 3 — Validasi bahasa Indonesia
APP_LOCALE=id digunakan untuk bahasa panel. Perintah php artisan lang:publish berhasil dijalankan. File admin/lang/id/validation.php berisi terjemahan required dan unique. Bukti uji nama kosong dan nama duplikat belum diterima.

### Latihan 4 — ToggleColumn pengguna
ToggleColumn digunakan untuk menonaktifkan akun tanpa menghapus histori kegiatan. FastAPI memeriksa status aktif melalui get_current_user dan menolak akun nonaktif dengan HTTP 403. Penghapusan akun berpotensi menghapus kegiatan melalui ON DELETE CASCADE. Jawaban disimpan dalam praktikum12/latihan4.txt.

## 5. Tugas — Dashboard Statistik

### StatistikHarian.php
StatsOverviewWidget menghitung pengguna aktif, pendaftar hari ini, jumlah kegiatan, jumlah kegiatan selesai, pemasukan dan pengeluaran. Sparkline menampilkan jumlah kegiatan tujuh hari, termasuk nilai nol pada hari tanpa transaksi. Nominal diformat Rupiah dengan number_format.

### PengeluaranKategori.php
ChartWidget bertipe doughnut mengelompokkan transaksi pengeluaran berdasarkan kategori dan menjumlahkan nominal. Pilihan getFilters() adalah 7 hari, 30 hari dan 1 tahun. Grafik membaca hasil query MySQL.

### ArusKas.php
ChartWidget bertipe line menampilkan pemasukan dan pengeluaran selama 14 hari. Tanggal dibentuk lengkap dan nilai pada hari tanpa transaksi adalah nol.

### Filter tabel kegiatan
KegiatanResource menggunakan SelectFilter relationship untuk kategori dan pengguna (searchable), serta dua DatePicker untuk rentang tanggal. Indicator menampilkan batas tanggal yang aktif. Filter tipe dan pencarian judul juga tersedia.

### Feature test
DashboardTest.php menggunakan database MySQL yang sudah dimigrasikan oleh Alembic dan transaksi rollback, bukan migrate:fresh. Pengujian mencakup statistik dan sparkline, tiga periode donat, arus kas 14 hari dan nilai nol, filter kategori, filter pengguna dan filter tanggal beserta indikator. File phpunit.tugas12.xml digunakan sebagai konfigurasi pengujian.

Label Dasbor pada tugas12 diubah menjadi Dashboard melalui admin/lang/vendor/filament-panels/id/pages/dashboard.php, tanpa mengubah locale bahasa Indonesia.

## 6. Cara Menjalankan Project (CMD Windows)

Pilih salah satu project saja karena port sama. Contoh untuk Tugas 12:

cd /d "C:\Semester 5\pemmob\pert12\tugas12"
python siapkan_env12.py
docker compose up -d --build
docker compose ps
curl -i http://127.0.0.1:8000/health
curl -i http://127.0.0.1:8080/up
docker compose exec api alembic current
docker compose exec api python -m scripts.seed_demo
start http://127.0.0.1:8080/admin

Akun admin dibaca dari konfigurasi .env lokal. Jangan mengunggah password, APP_KEY, JWT_SECRET atau file .env ke GitHub. Data contoh berisi Budi, Ani, Citra dan kegiatan selama 30 hari.

Untuk menjalankan Flutter pada HP dengan USB debugging:

flutter pub get
"C:\Android\Sdk\platform-tools\adb.exe" devices
"C:\Android\Sdk\platform-tools\adb.exe" -s 144131555R009909 reverse tcp:8000 tcp:8000
flutter run -d 144131555R009909 --dart-define=API_URL=http://127.0.0.1:8000 --dart-define=MODE_DATA=api

Untuk beralih project, jalankan docker compose down dari project aktif, kemudian masuk ke project lainnya. Jangan memakai down -v agar data MySQL tetap tersimpan.

## 7. Pengujian dan Perbaikan

flutter analyze --no-pub
flutter test --no-pub
python uji_kategori12.py
docker compose exec admin php artisan test --configuration=phpunit.tugas12.xml
flutter build apk --debug --no-pub --dart-define=API_URL=http://127.0.0.1:8000 --dart-define=MODE_DATA=api

Perintah Feature Test khusus dijalankan dari tugas12. Hasil praktikum12: no issues found, 41 test lulus, smoke test kategori lulus, build APK berhasil. Hasil tugas12: no issues found, 41 test lulus, smoke test kategori lulus, 6 feature test lulus (60 assertions), durasi terakhir 3,34 detik, build APK berhasil. Peringatan akses native Java tidak menghentikan build. APK berada pada build\app\outputs\flutter-apk\app-debug.apk.

Dua widget test kategori sempat gagal dengan Bad state: Too many elements karena scrollUntilVisible menemukan lebih dari satu Scrollable. Test diperbaiki dengan menentukan Scrollable secara eksplisit. Lint curly_braces_in_flow_control_structures diperbaiki menggunakan dart fix. Feature test sempat gagal karena Schema::hasTables tidak tersedia. Perbaikan menggunakan Schema::hasTable untuk users, kategori, kegiatan dan admins. Setelah perbaikan seluruh test lulus.

Smoke test: POST /auth/login 200, GET /kategori 200, dua POST /kegiatan invalid 422, POST /kegiatan valid 201, PATCH dan GET detail 200, GET laporan harian 200, DELETE 204.

## 8. Hasil Pengujian Integrasi HP dan Dashboard (1 Januari 2027)

1. Kategori Kos dibuat melalui panel admin dan chip Kos muncul di HP. Transaksi bayar kos sebesar Rp500.000 berhasil disimpan.
2. Kategori Belajar dipindah ke posisi pertama. Urutan Belajar, Transport, Makan, Hiburan, Lainnya, Kos terlihat pada form HP.
3. Toggle Hiburan dinonaktifkan dan chip Hiburan hilang pada form kegiatan baru. Bukti penyimpanan ulang kegiatan lama berkategori Hiburan belum diterima.
4. Kategori Makan digunakan oleh 18 kegiatan dan aksi Hapus tidak terlihat pada tabel kategori. Tidak dilakukan penghapusan aktual.
5. Akun Budi dinonaktifkan. Aplikasi menampilkan pesan Akun dinonaktifkan oleh admin. GET /kegiatan, GET /laporan/harian dan POST /auth/login mengembalikan 403 Forbidden. Smoke test terbaru kembali menunjukkan POST /auth/login 200 setelah akun dipulihkan.
6. Transaksi bayar kos dari HP tampil pada tabel Kegiatan dashboard dengan pengguna Budi dan kategori Kos. Jumlah kegiatan keseluruhan menjadi 181. Statistik harian berubah dari 6 menjadi 7 kegiatan, pemasukan tetap Rp180.000 dan pengeluaran berubah dari Rp45.000 menjadi Rp545.000. Grafik donat memuat Kos dan grafik garis menunjukkan peningkatan pengeluaran.

Dokumentasi screenshot aktual dimasukkan dalam PDF di docs-tugas, tanpa folder screenshot terpisah. Video atau GIF skenario 1 dan 5 sebagaimana diminta modul belum diterima. Pengujian manual filter email, BulkAction, validasi nama kategori dan edit kegiatan lama perlu dilengkapi; tidak dinyatakan lulus tanpa bukti.

## 9. Pemahaman dan Refleksi

Migrasi Laravel dan Alembic harus memiliki batas tanggung jawab agar skema domain tidak bentrok. Kategori nonaktif menjaga integritas histori dan ON DELETE RESTRICT mencegah penghapusan kategori terpakai. Relasi dengan eager loading mengurangi N+1 query. Access token yang masih berlaku tetap ditolak apabila status akun tidak aktif, karena status akun diperiksa dari database. Filament mempercepat pembuatan CRUD admin dengan resource deklaratif, sedangkan Flutter mengharuskan implementasi widget, state, navigasi, repository, layanan HTTP dan penanganan galat.

## 10. Kesimpulan

Fondasi Praktikum 12 dan Tugas 12 berhasil dikembangkan dalam folder terpisah. Hasil pengujian otomatis lulus: 82 test Flutter dari dua project dan 6 feature test Livewire dengan 60 assertions. Kedua APK debug berhasil dibuat. Integrasi kategori dinamis, perubahan urutan, penonaktifan kategori untuk form baru, sinkronisasi transaksi, pembaruan statistik, dan penolakan akun nonaktif telah dibuktikan melalui perangkat Android dan dashboard. Bukti manual yang belum tersedia dicatat terpisah agar laporan sesuai hasil aktual.
