# LAPORAN PRAKTIKUM FLUTTER LANJUTAN — PERTEMUAN 8

Nama:Dimas Anugrah Saputra
Nim:20240801064

## Docker Compose dan Kerangka Backend TabungKu Cloud

Dokumen ini membahas pengembangan TabungKu dari aplikasi dengan penyimpanan SQLite menuju sistem yang memiliki backend FastAPI dan database MySQL dalam Docker. Pada pertemuan ini UI kegiatan belum dipindahkan ke server. Fokusnya adalah menjalankan infrastruktur dan memeriksa koneksi aplikasi ke API.

## 1. Tujuan Praktikum

Saya mempelajari konsep image, container, volume, dan network; membuat Dockerfile dan Docker Compose; membaca konfigurasi dari environment; serta membangun endpoint FastAPI. Saya juga mempelajari perbedaan alamat server dari emulator dan HP fisik, health check, dan pengujian HTTP menggunakan MockClient.

## 2. Persiapan Praktikum

Proyek disimpan pada `pert8/praktikum8` dan `pert8/tugas8`. Pengerjaan meneruskan aplikasi TabungKu Pertemuan 7. Alat yang dipakai adalah Flutter SDK, Docker Desktop, CMD Windows, browser, dan perangkat Android. MySQL 8.4 dan Python 3.12-slim digunakan sebagai basis layanan pada rancangan modul.

```cmd
cd /d "C:\Semester 5\pemmob\pert8\praktikum8"
docker version
docker compose version
flutter pub get
```

Port pengembangan: API 8000, MySQL 3307 pada laptop menuju 3306 pada container, dan Adminer 8081 untuk tugas. `.env` menyimpan konfigurasi lokal dan tidak dimasukkan ke repositori; `.env.example` adalah templatnya.

## 3. Proses Pengerjaan Bagian A–F

### Bagian A — Menyiapkan struktur proyek

Kode Flutter Pertemuan 7 dipertahankan, lalu ditambahkan folder `backend`, Dockerfile, requirements, dan `docker-compose.yml`. Paket `http` diperlukan agar Flutter dapat mengirim request. Folder `lib/config` dan `lib/services` memisahkan alamat API serta logika komunikasi jaringan dari UI.

### Bagian B — API pertama dengan FastAPI

`backend/app/main.py` mendefinisikan aplikasi FastAPI dengan endpoint beranda dan `/health`. `config.py` membaca pengaturan dari environment menggunakan Pydantic Settings, sementara `database.py` membuat engine SQLAlchemy dengan `pool_pre_ping` agar koneksi lama dapat diperiksa sebelum digunakan.

Contoh inti endpoint dasar:

```python
@app.get('/health')
def health():
    return {'status': 'ok',
            'waktu_server': datetime.now().isoformat(timespec='seconds')}
```

Swagger UI pada `/docs` memperlihatkan endpoint beserta format permintaan dan responsnya.

### Bagian C — Dockerfile

Dockerfile menentukan image Python, direktori kerja, pemasangan requirements, salinan source code, dan perintah menjalankan Uvicorn. Memasang dependensi sebelum menyalin kode memungkinkan Docker memakai kembali layer dependensi ketika hanya source code berubah. Uvicorn mendengarkan `0.0.0.0:8000` di container.

### Bagian D — Docker Compose dan konfigurasi

Compose mengelola MySQL dan API dalam satu network virtual. API menggunakan hostname `mysql` dan port internal 3306. Volume MySQL mempertahankan database ketika container dibuat ulang. `healthcheck` dan `depends_on` dengan kondisi `service_healthy` mengatur agar API dijalankan setelah MySQL siap.

Contoh bagian pemetaan port:

```yaml
ports:
  - "3307:3306"
```

Konfigurasi lokal disiapkan dari `.env.example` bila belum tersedia, lalu nilai rahasia disesuaikan untuk lingkungan pengembangan.

### Bagian E — Menjalankan layanan

```cmd
if not exist .env copy .env.example .env
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -i http://127.0.0.1:8000/health
start http://localhost:8000/docs
```

Target checkpoint adalah MySQL healthy, API Up, dan endpoint health memberikan status 200. Perintah `docker compose down` menghentikan layanan tanpa menghapus named volume. `docker compose down -v` menghapus volume dan tidak digunakan pada data yang ingin dipertahankan.

### Bagian F — Flutter memeriksa status server

`api_config.dart` mengelola alamat API dan batas waktu request. Emulator Android memakai `http://10.0.2.2:8000`, sedangkan HP fisik dapat memakai IP laptop pada jaringan yang sama. Untuk pengujian USB, ADB reverse memungkinkan aplikasi mengakses API laptop melalui `http://127.0.0.1:8000`.

`health_service.dart` melakukan GET `/health`, membaca JSON, mengukur latensi dengan `Stopwatch`, dan menangani respons yang tidak sesuai. `StatusServerPage` menampilkan keadaan server dan tombol Periksa lagi. Izin Internet dan cleartext HTTP digunakan pada konfigurasi Android pengembangan. HTTP biasa bukan konfigurasi produksi yang aman.

## 4. Proses Pengerjaan Latihan Mandiri

### Latihan 1 — Endpoint GET /info

Endpoint `/info` menambahkan informasi aplikasi seperti nama, versi, dan zona waktu. Pemeriksaan dilakukan melalui Swagger atau curl:

```cmd
curl -i http://127.0.0.1:8000/info
```

Endpoint ini menjadi bagian yang dipertahankan pada backend TabungKu di pertemuan berikutnya.

### Latihan 2 — Mengubah port host API

Port kiri Compose dapat diubah dari `8000:8000` menjadi `9000:8000`. Port di dalam container tetap 8000. Alamat API di Flutter serta URL Swagger dan curl harus ikut menggunakan port 9000. Setelah latihan, konfigurasi normal dapat dikembalikan ke 8000 untuk melanjutkan pertemuan berikutnya.

### Latihan 3 — Persistensi volume

Tabel uji yang dibuat di MySQL seharusnya tetap ada setelah `docker compose down` dan `docker compose up -d` selama named volume tidak dihapus. Penghapusan volume dengan `down -v` menghilangkan data. Percobaan destruktif hanya layak dilakukan pada database latihan yang kosong atau telah dicadangkan.

### Latihan 4 — Ukuran image Docker

Perbandingan image Python slim dan image penuh dilakukan dengan `docker images` dan `docker system df`. Image slim biasanya lebih kecil karena memuat lebih sedikit komponen sistem. Ukuran aktual pada laptop Pertemuan 8 tidak tercatat pada bukti yang tersedia, sehingga tidak dituliskan sebagai angka pasti.

## 5. Tugas Akhir — Status API dan Database

### 5.1 Menambahkan Adminer

Adminer menyediakan antarmuka browser untuk mengakses MySQL. Port host 8081 diteruskan ke port layanan 8080. Pada rancangan modul, image yang diminta adalah `adminer:5`; tag aktual perlu mengikuti `docker-compose.yml` dalam snapshot `tugas8`. Server database yang dimasukkan di Adminer adalah `mysql`.

### 5.2 Health check database

Endpoint health dikembangkan agar memeriksa database dengan `SELECT VERSION()`. Respons sukses mencantumkan status API, waktu server, keadaan database, dan versi MySQL. Jika database gagal dihubungi, server mengembalikan HTTP 503 dengan keadaan database error. Ini berbeda dari kegagalan koneksi HTTP karena API masih mampu mengirim respons.

### 5.3 Tampilan status dan alamat API

Halaman Status Server memisahkan indikator API dan database, menampilkan latensi, dan dapat dimuat ulang. Alamat API dapat diubah dari halaman Pengaturan melalui dialog tervalidasi dan disimpan menggunakan SharedPreferences. Dengan demikian, aplikasi dapat beralih dari emulator ke HP tanpa mengganti source code untuk setiap alamat.

### 5.4 Unit test

`health_service_test.dart` menggunakan `MockClient` untuk mensimulasikan server sehat, respons 503, dan kode kesalahan lain. Dependency injection memungkinkan pengujian tanpa menyalakan Docker.

## 6. Cara Menjalankan Aplikasi Akhir

Buka CMD pertama untuk server:

```cmd
cd /d "C:\Semester 5\pemmob\pert8\tugas8"
if not exist .env copy .env.example .env
docker compose up -d --build
docker compose ps
curl -i http://127.0.0.1:8000/health
start http://127.0.0.1:8000/docs
start http://127.0.0.1:8081
```

Buka CMD kedua untuk Flutter:

```cmd
cd /d "C:\Semester 5\pemmob\pert8\tugas8"
flutter pub get
flutter analyze
flutter test
flutter run
```

Untuk HP fisik melalui USB:

```cmd
"C:\Android\Sdk\platform-tools\adb.exe" devices
"C:\Android\Sdk\platform-tools\adb.exe" reverse tcp:8000 tcp:8000
flutter run --dart-define=API_URL=http://127.0.0.1:8000
```

Hentikan stack pertemuan lain yang memakai port sama terlebih dahulu tanpa menghapus volume. Alamat yang tersimpan di Pengaturan perlu diperiksa jika aplikasi sebelumnya sudah pernah dijalankan.

## 7. Pengujian dan Hasil yang Diharapkan

| Skenario | Target |
| --- | --- |
| Compose up | MySQL healthy, API Up |
| GET /health saat sehat | 200, database sehat |
| GET /info | 200, nama/versi/zona waktu |
| Buka Adminer | Dapat mengakses MySQL |
| Stop mysql, panggil health | API merespons 503, database error |
| Start mysql | Health kembali sehat setelah siap |
| Stop api | Flutter menunjukkan galat jaringan |
| Ubah alamat API dan restart | Alamat yang dipilih tersimpan |
| MockClient sehat, 503, kode lain | Perilaku sesuai skenario |

Perintah simulasi database mati:

```cmd
docker compose stop mysql
curl -i http://127.0.0.1:8000/health
docker compose start mysql
```

Tabel tersebut adalah kriteria verifikasi. Riwayat menunjukkan Pertemuan 8 telah menjadi dasar Pertemuan 9, tetapi log pengujian lengkap, hasil pengukuran image, dan screenshot snapshot Pertemuan 8 belum tersedia untuk diperiksa ulang. Status setiap pengujian tidak diisi lulus secara otomatis.

## 8. Bukti Pengumpulan

Laporan PDF disimpan pada `docs-tugas`. Bukti modul mencakup Compose, Swagger, Adminer, serta Status Server sehat dan saat database berhenti. File `.env`, kata sandi aktual, dan token tidak disertakan dalam dokumentasi.

## 9. Pemahaman yang Diperoleh

Volume berbeda dengan container: data bertahan ketika container dihapus selama volume tetap ada. Host `mysql` bekerja di jaringan internal Compose, sedangkan laptop mengakses port yang dipublikasikan. `depends_on` tanpa health check belum menjamin MySQL siap menerima koneksi. Emulator tidak dapat memakai localhost laptop secara langsung karena loopback menunjuk emulator itu sendiri. HTTP 503 memberi tahu klien bahwa layanan sementara tidak mampu memenuhi permintaan karena dependensi gagal, sehingga lebih informatif daripada status 200 yang menyesatkan.

## 10. Kesimpulan

Pertemuan 8 membentuk fondasi TabungKu Cloud menggunakan Docker Compose, FastAPI, dan MySQL. Flutter mampu memeriksa endpoint server dan tugas mengembangkan pemeriksaan database, Adminer, serta konfigurasi alamat. UI kegiatan masih menggunakan SQLite; API CRUD dan migrasi skema menjadi fokus Pertemuan 9.
