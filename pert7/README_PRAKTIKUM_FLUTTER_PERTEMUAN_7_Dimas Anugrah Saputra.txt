# LAPORAN PRAKTIKUM FLUTTER FUNDAMENTAL — PERTEMUAN 7

Nama:Dimas Anugrah Saputra
Nim:20240801064

## Mini Proyek Terpadu — TabungKu (To-Do List + Manajemen Keuangan)

Dokumen ini menjelaskan pengembangan TabungKu sebagai mini proyek terpadu yang menggabungkan pencatatan kegiatan dan pengelolaan keuangan harian. Pengerjaan pada pertemuan ini menjadi fondasi pengembangan TabungKu Cloud pada pertemuan berikutnya. Fokusnya adalah penyimpanan lokal, bukan REST API atau autentikasi server.

## 1. Tujuan Praktikum

Saya mempelajari cara menggabungkan widget, form, state, SQLite, SharedPreferences, tema, navigasi dan animasi dalam satu aplikasi. Data kegiatan tidak hanya berisi judul dan status selesai, tetapi juga dapat mencatat pemasukan atau pengeluaran. Laporan harian dibentuk dari data tersebut untuk membantu pengguna mengetahui perkembangan tabungan.

Materi inti:
- Model `Kegiatan`, `Tipe`, dan `Ringkasan`.
- Operasi CRUD menggunakan `sqflite` dan validasi input.
- Query agregasi `COUNT`, `SUM`, `CASE WHEN`, `COALESCE`, dan `GROUP BY`.
- Sinkronisasi tampilan menggunakan `ValueNotifier`.
- Pengaturan tema dan target menggunakan `shared_preferences`.
- Navigasi tiga tab dan indikator target beranimasi.

## 2. Persiapan Praktikum

Proyek disimpan pada `pert7/praktikum7` dan `pert7/tugas7`. Flutter SDK, Dart, perangkat Android atau emulator, serta editor digunakan untuk mengembangkan dan menjalankan aplikasi. Dependensi utama adalah `sqflite`, `path`, dan `shared_preferences`.

Perintah CMD untuk membuka proyek yang sudah tersedia:

```cmd
cd /d "C:\Semester 5\pemmob\pert7\praktikum7"
flutter pub get
flutter run
```

Tidak diperlukan Docker atau akun server pada pertemuan ini.

## 3. Proses Pengerjaan Mini Proyek

### Tahap 1 — Analisis kebutuhan dan rancangan

TabungKu menyediakan tiga halaman utama, yaitu Hari Ini, Laporan, dan Pengaturan. Form Kegiatan dibuka untuk menambahkan atau mengubah data. Setiap kegiatan memiliki judul, tanggal, status selesai, jenis keuangan, nominal, dan kategori. Jenis dibedakan menjadi `tanpa`, `pemasukan`, dan `pengeluaran`.

Aturan bisnis: nominal harus lebih besar dari nol untuk pemasukan atau pengeluaran; kegiatan tanpa uang memiliki nominal nol. Kategori pengeluaran terdiri atas Makan, Transport, Belajar, Hiburan, dan Lainnya. Tabungan dihitung dari seluruh kegiatan pada tanggal terpilih, termasuk kegiatan yang belum selesai. Target bawaan adalah Rp20.000.

### Tahap 2 — Model, format, dan database

`lib/models/kegiatan.dart` mengelompokkan properti data dan menyediakan konversi antara objek Dart dan Map yang dapat disimpan SQLite. Boolean selesai disimpan sebagai 0/1, tanggal sebagai teks `yyyy-MM-dd`, dan nominal sebagai bilangan bulat rupiah.

`lib/data/db_helper.dart` menangani pembuatan tabel kegiatan dan operasi tambah, baca, ubah, hapus. `lib/utils/format.dart` menangani penyajian tanggal dan rupiah agar format layar tidak tercampur dengan format penyimpanan.

Ilustrasi konversi nilai ke SQLite:

```dart
'selesai': selesai ? 1 : 0,
'tipe': tipe.name,
'nominal': nominal,
```

### Tahap 3 — Halaman Hari Ini

`BerandaPage` menampilkan ringkasan keuangan dan daftar kegiatan pada tanggal hari ini. Pengguna dapat mencentang kegiatan, membuka form edit, atau menghapus kegiatan setelah konfirmasi. Status selesai tidak mengubah nilai pemasukan/pengeluaran karena perhitungan tabungan pada rancangan ini mencakup semua kegiatan.

### Tahap 4 — Form Kegiatan

`FormKegiatanPage` menyediakan input judul, pemilih tanggal, jenis keuangan, nominal, dan kategori. Field nominal dan kategori disesuaikan dengan jenis kegiatan. Form tidak boleh menyimpan judul kosong atau nominal yang tidak memenuhi aturan bisnis. Pengubahan data memakai identitas kegiatan lama, bukan membuat baris baru.

### Tahap 5 — Ringkasan dan Laporan

`DbHelper.ringkasan()` menghitung jumlah kegiatan, jumlah selesai, total pemasukan dan pengeluaran berdasarkan tanggal. `COALESCE` mengubah hasil agregasi NULL menjadi nol ketika belum ada data. Per kategori dihitung dengan pengelompokan pengeluaran, sedangkan laporan tujuh hari menyajikan perubahan tabungan dari hari ke hari.

Contoh inti query agregasi:

```sql
SELECT COUNT(*) AS jumlah,
       COALESCE(SUM(selesai), 0) AS selesai,
       COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal END), 0) AS masuk,
       COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal END), 0) AS keluar
FROM kegiatan WHERE tanggal = ?;
```

Tabungan = pemasukan - pengeluaran. Contoh perhitungan: pemasukan Rp50.000 dikurangi pengeluaran Rp15.000 untuk Makan dan Rp10.000 untuk Transport menghasilkan Rp25.000. Dengan target Rp20.000, target tercapai. Angka ini merupakan contoh skenario modul, bukan bukti hasil uji perangkat.

### Tahap 6 — Pengaturan dan navigasi

`ShellPage` menggabungkan tiga tab dengan `NavigationBar`. `Pengaturan` mengelola tema terang/gelap, warna, dan target menabung. Preferensi disimpan lokal sehingga dapat dimuat kembali. `RingkasanCard` menampilkan kemajuan target serta informasi bila tabungan negatif atau target tercapai.

Agar laporan tidak menampilkan data lama, perubahan database menaikkan `versiData`. Halaman yang memakai data memasang listener untuk reload dan melepaskannya pada `dispose()`.

### Tahap 7 — Perapihan dan pengujian

Struktur file dipisahkan menurut tanggung jawab, sehingga model, database, halaman, dan widget tidak bercampur dalam satu file. Pengujian diarahkan pada ketepatan perhitungan, validasi form, persistensi data, dan sinkronisasi antartab.

## 4. Pengembangan Lanjutan

Pertemuan 7 tidak memiliki Latihan Mandiri bernomor seperti pertemuan 6. Sebagai gantinya, modul meminta minimal dua pengembangan lanjutan. Pencarian/filter, laporan bulanan, rencana dan realisasi, serta ekspor teks merupakan pilihan pengembangan yang diberikan.

Pencarian dan filter kegiatan merupakan arah pengembangan TabungKu yang kemudian terlihat pada kode lanjutan sebelum Pertemuan 11. Pencarian lokal menggunakan kondisi judul pada query SQLite dan filter berdasarkan jenis. Namun, snapshot final Pertemuan 7 belum tersedia untuk diperiksa ulang; dua pilihan pengembangan yang benar-benar berada dalam `tugas7` perlu dicocokkan dengan file proyek. Saya tidak menyatakan fitur bulanan, ekspor, atau fitur tambahan lain selesai tanpa bukti kode.

## 5. Tugas Akhir — Mini Proyek TabungKu

Tugas mini proyek menggabungkan delapan fitur utama: daftar dan pengelolaan kegiatan, form tervalidasi, SQLite, ringkasan harian, laporan, target tabungan, pengaturan tema, dan navigasi. Pembagian folder praktikum dan tugas mempertahankan struktur pengerjaan agar dapat dikembangkan pada pertemuan berikutnya.

Struktur kode utama:

```text
lib/
  main.dart
  models/kegiatan.dart
  data/db_helper.dart
  state/pengaturan.dart
  utils/format.dart
  widgets/ringkasan_card.dart
  widgets/kegiatan_tile.dart
  pages/beranda_page.dart
  pages/form_kegiatan_page.dart
  pages/laporan_page.dart
  pages/pengaturan_page.dart
  pages/shell_page.dart
```

## 6. Cara Menjalankan Aplikasi Akhir

```cmd
cd /d "C:\Semester 5\pemmob\pert7\tugas7"
flutter pub get
flutter analyze
flutter test
flutter run
```

Untuk membangun APK debug:

```cmd
flutter build apk --debug
```

APK berada pada `build\app\outputs\flutter-apk\app-debug.apk` jika build berhasil.

## 7. Pengujian dan Hasil yang Diharapkan

| Skenario | Hasil yang diharapkan | Status bukti |
| --- | --- | --- |
| Tambah kegiatan tanpa uang | Jumlah bertambah, nominal tidak berubah | Belum diverifikasi ulang |
| Pemasukan Rp50.000 | Pemasukan dan tabungan bertambah | Belum diverifikasi ulang |
| Pengeluaran Rp15.000 | Pengeluaran bertambah dan kategori muncul | Belum diverifikasi ulang |
| Judul kosong atau nominal nol | Form menolak data tidak valid | Belum diverifikasi ulang |
| Centang kegiatan | Status dan jumlah selesai berubah | Belum diverifikasi ulang |
| Edit nominal | Ringkasan dan laporan diperbarui | Belum diverifikasi ulang |
| Batal/hapus | Batal tidak menghapus; konfirmasi menghapus | Belum diverifikasi ulang |
| Tanggal kemarin | Data muncul pada laporan tanggal tersebut | Belum diverifikasi ulang |
| Restart aplikasi | Data, tema, dan target tetap tersedia | Belum diverifikasi ulang |
| Tabungan negatif | Tampil peringatan | Belum diverifikasi ulang |

Riwayat pengerjaan mencatat pengembangan Pertemuan 7 sebagai dasar proyek berikutnya, tetapi log hasil pengujian tiap skenario dan jumlah unit test final Pertemuan 7 belum tersedia untuk laporan ini.

## 8. Bukti Pengumpulan

Dokumentasi PDF disimpan dalam `docs-tugas`. Modul meminta bukti Hari Ini, Form dengan pesan kesalahan, Laporan, Pengaturan, mode gelap, dan tabungan negatif. Bukti perlu berasal dari aplikasi yang benar-benar dijalankan; README ini tidak menambahkan screenshot atau menyatakan pengujian perangkat yang belum didukung bukti.

## 9. Pemahaman yang Diperoleh

Format tanggal `yyyy-MM-dd` mempermudah pengurutan teks secara kronologis. Query SUM lebih efisien dibanding mengambil semua baris untuk dihitung di Dart, terutama ketika data banyak. Untuk data yang sudah berada di memori, perhitungan sederhana di Dart dapat sesuai kebutuhan.

`versiData` menjaga keselarasan daftar dan laporan. Listener harus dilepas ketika halaman tidak digunakan agar tidak memicu perubahan state setelah dispose. Perhitungan semua kegiatan dapat berfungsi sebagai rencana keuangan, tetapi harus dijelaskan karena nilainya belum tentu mencerminkan realisasi kas. Pemisahan database dari UI juga mempermudah perubahan arsitektur ke API pada pertemuan berikutnya.

## 10. Kesimpulan

Pertemuan 7 menggabungkan konsep Flutter Fundamental melalui aplikasi TabungKu. SQLite menyimpan kegiatan, query agregasi membentuk laporan, dan SharedPreferences mempertahankan preferensi pengguna. Aplikasi menjadi dasar untuk migrasi menuju backend pada Pertemuan 8. Verifikasi akhir fitur tambahan dan skenario perangkat tetap mengikuti bukti dari folder proyek asli.
