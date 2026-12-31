# LAPORAN PRAKTIKUM FLUTTER LANJUTAN — PERTEMUAN 11

Nama:Dimas Anugrah Saputra
Nim:20240801064

## Integrasi Flutter dengan API (Repository Pattern)

Dokumen ini menjelaskan pengerjaan Pertemuan 11 TabungKu Cloud. Fokus pengerjaan adalah empat Latihan Mandiri pada `pert11/praktikum11` dan dua Tugas pada `pert11/tugas11`. Repository Pattern disiapkan sebagai fondasi karena kode Beranda sebelumnya masih memanggil SQLite langsung. Tugas melanjutkan hasil praktikum untuk menyimpan target tabungan pada akun dan menampilkan data dari cache ketika API tidak dapat dijangkau.

## 1. Tujuan Praktikum

Saya mempelajari pemisahan UI dari sumber data menggunakan repository, penanganan loading dan galat, optimistic update, request paralel, pencarian melalui API, serta penyimpanan cache dengan strategi network first. Target tabungan yang sebelumnya merupakan preferensi lokal dipindahkan menjadi data profil pengguna pada server.

## 2. Persiapan Praktikum

Pengerjaan meneruskan hasil Pertemuan 10 yang telah memiliki JWT, refresh token, KegiatanApi dan LaporanApi. Saya menggunakan CMD Windows, Flutter SDK, Docker Desktop, FastAPI, MySQL, SQLite, dan HP Android.

Pada awal pengerjaan Docker sempat gagal mengalokasikan port API dengan pesan `context deadline exceeded`. Docker Desktop direstart tanpa menghapus volume database. Setelah layanan kembali berjalan, `docker compose ps` menunjukkan MySQL healthy dan API Up, sedangkan GET `/health` mengembalikan HTTP 200.

Folder `praktikum11` dan `tugas11` dibuat terpisah, menggunakan nama package masing-masing. Application ID Android tugas adalah `com.example.tugas11`, sehingga dapat dipisahkan dari APK pertemuan sebelumnya. Port backend tugas adalah 8000, MySQL 3307, dan Adminer 8081.

## 3. Proses Pengerjaan Fondasi Repository Pattern

### Bagian A — Kontrak repository

`lib/data/kegiatan_repository.dart` menyediakan kontrak abstrak `KegiatanRepository` untuk membaca kegiatan, ringkasan, laporan harian/rentang, serta operasi tulis. `versiData` digunakan untuk memberi tahu halaman setelah data berubah. `MODE_DATA=api` menjadi bawaan; `MODE_DATA=lokal` memilih SQLite.

```dart
const modeData = String.fromEnvironment(
  'MODE_DATA', defaultValue: 'api',
);
```

### Bagian B — Implementasi API dan SQLite

`ApiKegiatanRepository` menggunakan KegiatanApi dan LaporanApi. `SqliteKegiatanRepository` menggunakan DbHelper. Kedua implementasi menyediakan kontrak yang sama, sehingga UI tidak perlu mengetahui URL, JSON, ataupun query SQLite. Operasi tulis yang sukses memicu pemuatan ulang melalui notifier.

### Bagian C — Penanganan galat

`lib/widgets/galat_view.dart` menyediakan pesan galat serta tombol Coba lagi. ApiException menampilkan pesan server; kegagalan jaringan menampilkan informasi koneksi. SnackBar digunakan untuk kegagalan operasi tulis.

### Bagian D — Halaman Hari Ini

Beranda menggunakan repo untuk daftar kegiatan dan ringkasan. Keduanya diambil menggunakan Future.wait. Halaman menggunakan state langsung berupa `_DataHari? _data` dan `_sedangMemuat`, bukan FutureBuilder. Hal ini diketahui setelah pemeriksaan file asli karena percobaan awal mengganti FutureBuilder tidak menemukan kecocokan. Perbaikan dilakukan sesuai struktur state yang sebenarnya, tanpa mengganti desain seluruh halaman.

### Bagian E — Laporan dan Form Kegiatan

Laporan mengambil laporan harian serta rentang tujuh hari dari repository. Form Kegiatan menggunakan repo.tambah atau repo.ubah, mencegah penekanan Simpan berulang selama request berlangsung, dan mempertahankan isian jika request gagal.

### Bagian F — Verifikasi integrasi

Pemeriksaan `findstr` menunjukkan `ApiKegiatanRepository` dan `SqliteKegiatanRepository` tersedia. Pemeriksaan pemanggilan DbHelper pada folder `lib/pages` tidak menghasilkan output. Artinya halaman tidak lagi mengakses DbHelper secara langsung. Pengujian repository palsu sebagaimana bagian F modul bukan tambahan test yang terverifikasi pada pengerjaan ini; fokus pengerjaan adalah Latihan Mandiri dan Tugas.

## 4. Proses Pengerjaan Latihan Mandiri

### Latihan 1 — LinearProgressIndicator

Pada Beranda sebelumnya, indikator linear muncul setiap kali memuat. Kondisinya diperbaiki agar hanya tampil ketika proses reload berlangsung dan data sebelumnya tersedia.

```dart
if (_sedangMemuat && data != null)
  const LinearProgressIndicator(minHeight: 3),
```

Ketika pertama kali halaman dibuka dan data belum ada, indikator circular digunakan. Saat reload, daftar sebelumnya tetap tampil. Implementasi sesuai state Beranda asli dan lolos analisis serta unit test yang tersedia.

### Latihan 2 — Optimistic Update

Ketika status selesai diubah, daftar dan ringkasan di UI diperbarui terlebih dahulu. Repository kemudian mengirim PATCH ke `/kegiatan/{id}` melalui KegiatanApi. Jika terjadi kegagalan, tampilan dikembalikan ke keadaan sebelumnya dan SnackBar ditampilkan.

```dart
await repo.setSelesai(kegiatan, selesai);
```

Payload PATCH hanya berisi status selesai. Perubahan optimistis tidak berarti data telah tersimpan sampai server mengonfirmasi. Pengujian rollback langsung di HP belum tercatat secara lengkap.

### Latihan 3 — Stopwatch dan Future.wait

Laporan menyediakan mode sequential dan paralel menggunakan `LAPORAN_PARALEL` dari dart-define. Pada mode sequential, request harian diselesaikan sebelum request rentang. Pada mode paralel, keduanya dijalankan bersama menggunakan Future.wait. Stopwatch mengukur durasi pengambilan data dan hasil ditulis ke konsol.

```dart
final hasil = await Future.wait<Object>([
  repo.laporanHarian(tanggal),
  repo.rentang(awal, basis),
]);
```

Perintah untuk pengukuran:

```cmd
flutter run --dart-define=API_URL=http://127.0.0.1:8000 --dart-define=MODE_DATA=api --dart-define=LAPORAN_PARALEL=false
```

Hentikan sesi dengan `q`, kemudian:

```cmd
flutter run --dart-define=API_URL=http://127.0.0.1:8000 --dart-define=MODE_DATA=api --dart-define=LAPORAN_PARALEL=true
```

Hasil yang tercatat dalam riwayat pengujian: satu pengukuran paralel sebesar 926 ms. Nilai sequential belum tercatat, sehingga rata-rata, selisih, dan persentase peningkatan belum dapat disimpulkan. Perbandingan perlu menggunakan tanggal, data, perangkat, dan kondisi koneksi yang sama serta beberapa kali pengukuran.

### Latihan 4 — Pencarian judul

Beranda meneruskan teks pencarian ke repository melalui `q`, bersama tanggal dan filter jenis. KegiatanApi membentuk query URL agar filter diproses di server. OpenAPI menunjukkan parameter `tanggal`, `tipe`, `q`, `selesai`, `urut`, `limit`, dan `offset`. Ini membuktikan parameter pencarian tersedia pada backend, tetapi belum merupakan bukti setiap skenario pencarian UI lulus.

## 5. Tugas Akhir — Target Tabungan Server dan Cache Offline

### 5.1 Tugas A: PATCH /users/me

`UserUpdate` pada backend menyediakan perubahan profil dengan target_harian pada rentang 0–10.000.000. Endpoint PATCH `/users/me` hanya dapat digunakan pengguna yang sudah login. Profil hasil perubahan dikembalikan kepada Flutter dan target disimpan pada MySQL berdasarkan akun.

`AuthApi.ubahTarget()` mengirim target ke endpoint, kemudian memperbarui profil yang tersimpan. `Pengaturan` membaca target dari `pengguna.value?.targetHarian`, dengan nilai bawaan Rp20.000 ketika profil tidak tersedia. Selama slider digeser, UI menampilkan nilai sementara. Request baru dikirim saat slider dilepaskan dengan interval Rp5.000. Jika request gagal, nilai sementara dibuang sehingga target kembali ke profil tersimpan; SnackBar memberi tahu pengguna. Tema dan pilihan warna tetap merupakan preferensi lokal.

Pengujian otomatis dilakukan dengan `uji_target11.py` terhadap akun uji Budi dan Ani. Target Budi diubah menjadi 0, 10.000.000, dan 75.000, sementara nilai di luar batas ditolak. Pengujian juga memastikan target Ani tidak berubah, PATCH tanpa token ditolak, dan target Budi tetap setelah login ulang.

### 5.2 Tugas B: CacheStore

`lib/data/cache_store.dart` mendefinisikan kontrak CacheStore, SqliteCacheStore, dan MemoryCacheStore. Aplikasi memilih SQLite pada startup, sedangkan unit test memakai versi memori tanpa plugin native. Database `tabungku_cache.db` memiliki tabel:

```sql
CREATE TABLE cache (
  kunci TEXT PRIMARY KEY,
  isi TEXT NOT NULL,
  waktu TEXT NOT NULL
);
```

Kunci cache menggabungkan ID pengguna dan URL lengkap, sehingga tanggal atau pencarian berbeda mempunyai entri berbeda. Isi respons disimpan sebagai Base64 agar byte respons dapat dipulihkan, bukan sebagai bentuk enkripsi. Waktu disimpan dalam UTC dan ditampilkan sesuai waktu lokal.

### 5.3 Tugas B: CacheClient dan strategi network first

`CacheClient` membungkus `ApiClient` dan mencoba request jaringan terlebih dahulu. Respons GET 200 disimpan ke cache. Ketika terjadi ClientException, SocketException atau TimeoutException, client memeriksa cache yang cocok. Bila tersedia, data dikembalikan sebagai respons 200 dengan waktu cache; bila tidak tersedia, galat diteruskan. Status HTTP 401 dan galat server bukan alasan otomatis untuk memakai cache.

```dart
static String kunci(int id, Uri url) => '$id|$url';
```

POST, PUT, PATCH, dan DELETE tidak di-cache. Tidak ada antrean sinkronisasi operasi tulis offline; pengguna perlu mencoba lagi ketika server tersedia.

### 5.4 Isolasi cache dan banner

Saat logout, cache dihapus dan statusOffline dikosongkan. Versi sesi serta antrean operasi cache mencegah respons dari akun lama mengisi cache kembali setelah logout. `ValueNotifier<DateTime?> statusOffline` mengontrol banner di atas ShellPage. Saat cache digunakan, banner menampilkan pesan "Offline: menampilkan data tersimpan (terakhir diperbarui pukul HH:mm)". GET online yang sukses menghapus status offline.

### 5.5 Unit test cache

Sembilan test ditambahkan pada `test/cache_client_test.dart`: enam skenario wajib (online simpan cache, offline pakai cache, tanpa cache melempar galat, POST tidak di-cache, isolasi akun, dan logout hapus cache), ditambah pemeriksaan 401, timeout, serta respons lama setelah logout.

## 6. Cara Menjalankan Aplikasi Akhir

Sebelum menyalakan backend tugas11, hentikan stack Pertemuan 10 jika masih menggunakan port 8000, 3307 dan 8081. Gunakan `docker compose down` tanpa `-v` pada folder stack lama.

CMD pertama untuk backend:

```cmd
cd /d "C:\Semester 5\pemmob\pert11\tugas11"
if not exist .env copy .env.example .env
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -i http://127.0.0.1:8000/health
python uji_target11.py
```

CMD kedua untuk Flutter:

```cmd
cd /d "C:\Semester 5\pemmob\pert11\tugas11"
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
"C:\Android\Sdk\platform-tools\adb.exe" devices
"C:\Android\Sdk\platform-tools\adb.exe" reverse tcp:8000 tcp:8000
flutter run --dart-define=API_URL=http://127.0.0.1:8000 --dart-define=MODE_DATA=api
```

Login menggunakan akun uji yang dibuat melalui server. Buka Hari Ini dan Laporan saat online sebelum mematikan API. Gunakan tanggal dan filter yang sama ketika memuat ulang agar kunci cache sesuai.

Pada CMD backend:

```cmd
docker compose stop api
curl --max-time 5 http://127.0.0.1:8000/health
```

Setelah menguji mode offline, jalankan kembali:

```cmd
docker compose start api
curl -i http://127.0.0.1:8000/health
```

APK debug dibuat pada kedua folder proyek dengan perintah:

```cmd
flutter build apk --debug --no-pub --dart-define=API_URL=http://127.0.0.1:8000 --dart-define=MODE_DATA=api
```

APK yang memakai alamat loopback tersebut membutuhkan ADB reverse ketika digunakan pada HP.

## 7. Pengujian dan Hasil Aktual

| Pemeriksaan | Hasil |
| --- | --- |
| Repository API dan SQLite | Kedua class ditemukan |
| Halaman tanpa akses DbHelper langsung | Tidak ada hasil findstr |
| Parameter q pada OpenAPI | Tersedia |
| Health backend | HTTP 200 |
| Target batas bawah, atas, dan 75000 | Lulus skrip |
| Target negatif dan melebihi batas | HTTP 422 |
| Target antar akun | Lulus skrip isolasi target |
| PATCH tanpa token | HTTP 401 |
| Target bertahan setelah login ulang | Lulus skrip |
| Praktikum Flutter Analyze | No issues found |
| Praktikum Flutter Test | 29/29 lulus |
| Tugas Flutter Analyze | No issues found |
| Tugas Flutter Test | 38/38 lulus |
| CacheClient Test | 9/9 lulus (bagian dari 38) |
| Build APK Praktikum dan Tugas | Keduanya berhasil |
| HP: login akun Budi | Terlihat pada screenshot |
| HP: target Rp75.000 | Terlihat pada screenshot |
| HP: banner offline | Terlihat pukul 19:29, waktu cache 19:27 |
| Health setelah API dinyalakan kembali | HTTP 200 |

Pada 31 Desember 2026, eksekusi akhir Flutter menunjukkan 29 dan 38 test lulus (67 eksekusi test pada dua proyek). Build debug berhasil, meskipun Java menampilkan peringatan restricted native access. Peringatan tersebut tidak menghentikan build.

Bukti layar Pengaturan offline mengonfirmasi banner dan target tetap tampil. Belum ada konfirmasi lengkap mengenai daftar kegiatan serta laporan yang dimuat ulang dari cache pada HP, rollback optimistic update dan slider di HP, hilangnya banner setelah refresh online, serta pengukuran sequential. Pengujian ini tidak ditandai lulus hanya berdasarkan unit test.

## 8. Bukti Pengumpulan

`bukti_target11.txt`, `bukti_unit_test11.txt`, dan `uji_target11.py` tersedia pada folder tugas11 sesuai riwayat CMD. Dokumentasi PDF terdapat dalam `docs-tugas`, dengan bukti screenshot mode offline yang telah dikirim. Tidak perlu membuat folder screenshot terpisah untuk README ini. Jangan menyertakan token, kunci rahasia atau file `.env`.

## 9. Pemahaman yang Diperoleh

Jika backend diganti, misalnya menjadi Firebase, perubahan utama dilakukan pada implementasi repository dan service, bukan seluruh UI. Notifier dinaikkan setelah operasi berhasil agar tampilan tidak menganggap operasi gagal sebagai perubahan permanen. Tombol Simpan yang dapat ditekan berkali-kali berisiko membuat data ganda saat jaringan lambat.

Network first mengutamakan data terbaru, tetapi data cache dapat usang ketika server tidak dapat dijangkau. Banner menjelaskan bahwa pengguna melihat data tersimpan serta kapan data tersebut diperbarui. Cache perlu dibersihkan ketika logout untuk mengurangi risiko data akun lama terbaca pada perangkat yang sama. Isolasi kunci cache dengan ID akun merupakan pertahanan tambahan, bukan pengganti penghapusan cache.

## 10. Kesimpulan

Pertemuan 11 menghubungkan UI TabungKu ke backend melalui Repository Pattern dan mempertahankan SQLite sebagai pilihan sumber data. Latihan Mandiri mengembangkan indikator reload, optimistic update, pengukuran request, dan pencarian server. Tugas menambahkan target tabungan pada profil akun serta cache network first dengan banner offline. Hasil analisis, 67 eksekusi test kedua proyek, pengujian backend target, build APK, dan bukti banner offline telah tercatat. Skenario perangkat yang belum terbukti dan perbandingan Stopwatch masih perlu dilengkapi sesuai kebutuhan pengumpulan.
