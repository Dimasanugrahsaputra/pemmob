# LAPORAN PRAKTIKUM FLUTTER LANJUTAN — PERTEMUAN 9

Nama:Dimas Anugrah Saputra
Nim:20240801064

## REST API CRUD dengan FastAPI, SQLAlchemy, dan Alembic

Dokumen ini menjelaskan pengembangan backend TabungKu dari kerangka API Pertemuan 8 menjadi REST API untuk kegiatan dan laporan keuangan. Pengerjaan meliputi ORM SQLAlchemy, migrasi Alembic, validasi Pydantic, endpoint CRUD, serta lapisan layanan Flutter. Tampilan kegiatan pada pertemuan ini masih menggunakan SQLite.

## 1. Tujuan Praktikum

Saya mempelajari perancangan resource REST, pemetaan model database, migrasi skema yang terkontrol, validasi JSON, filter dan pagination, serta pembuatan layanan Flutter yang dapat diuji menggunakan MockClient. Pada tugas akhir, saya mempelajari perhitungan laporan dengan agregasi SQL, bukan dengan mengambil seluruh kegiatan ke Python.

## 2. Persiapan Praktikum

Pengerjaan meneruskan proyek Pertemuan 8 dalam `pert9/praktikum9` dan `pert9/tugas9`. Paket implementasi awal menyediakan file backend, Alembic, service Flutter, dan unit test. Source hasil latihan dan tugas kemudian dipisahkan ke folder masing-masing. Docker Desktop, MySQL, FastAPI, Python, Flutter dan CMD Windows digunakan untuk menjalankan sistem.

```cmd
cd /d "C:\Semester 5\pemmob\pert9\praktikum9"
if not exist .env copy .env.example .env
docker compose config --quiet
docker compose up -d --build
docker compose ps
```

Hentikan stack lain sebelum menyalakan proyek yang menggunakan port sama.

## 3. Proses Pengerjaan Bagian A–G

### Bagian A — Session dan Base

`backend/app/database.py` menyediakan engine, `SessionLocal`, `Base`, dan dependency `get_db()`. Session dibuat untuk setiap request dan ditutup melalui blok finally, termasuk ketika operasi gagal.

### Bagian B — Model Kegiatan

`backend/app/models.py` mendefinisikan `Tipe` dan `Kegiatan`. MySQL menggunakan tipe DATE untuk tanggal, boolean untuk selesai, enum untuk jenis, integer rupiah, serta `created_at` dan `updated_at`. Indeks tanggal membantu query laporan dan daftar berdasarkan hari tertentu.

### Bagian C — Migrasi Alembic

Konfigurasi Alembic memakai URL database dari settings. Revisi `0001_buat_tabel_kegiatan.py` membuat tabel kegiatan dan indeks tanggal; downgrade membalik perubahan tersebut. `backend/start.sh` menjalankan `alembic upgrade head` sebelum Uvicorn dimulai. Dengan demikian, schema dapat diperbarui secara teratur ketika container API dijalankan.

```cmd
docker compose exec api alembic current
docker compose exec api alembic check
```

Target snapshot Pertemuan 9 adalah `0001 (head)` tanpa perubahan skema tambahan.

### Bagian D — Validasi Pydantic

`KegiatanInput` memvalidasi judul yang sudah di-trim, tanggal, jenis, nominal, dan kategori. Untuk kegiatan tanpa uang, nominal diatur menjadi nol dan kategori menjadi `-`. Pemasukan harus bernominal positif dan kategori dinormalisasi menjadi `-`; pengeluaran harus memiliki kategori yang sah. `KegiatanPatch` menyediakan field opsional. `KegiatanOut` menyediakan respons lengkap termasuk ID dan waktu pembuatan/perubahan.

### Bagian E — Router CRUD

`backend/app/routers/kegiatan.py` menyediakan endpoint berikut:

| Method | Endpoint | Respons sukses |
| --- | --- | --- |
| GET | /kegiatan | 200 |
| GET | /kegiatan/{id} | 200 |
| POST | /kegiatan | 201 |
| PUT | /kegiatan/{id} | 200 |
| PATCH | /kegiatan/{id} | 200 |
| DELETE | /kegiatan/{id} | 204 |

GET daftar mendukung tanggal, tipe, pencarian `q`, limit dan offset. Header `X-Total-Count` menyediakan jumlah data sebelum pagination. PATCH menggabungkan field yang dikirim dengan data lama, kemudian memvalidasi ulang seluruh gabungan. Ini mencegah pengeluaran bernominal nol lolos hanya karena request PATCH mengubah satu field.

Contoh inti konsep validasi ulang:

```python
gabungan = KegiatanOut.model_validate(k).model_dump()
gabungan.update(data.model_dump(exclude_unset=True))
valid = KegiatanInput.model_validate(gabungan)
```

### Bagian F — Pengujian Swagger

Swagger UI digunakan untuk memeriksa status HTTP dan format respons. Adminer digunakan untuk membandingkan data pada database. ID dalam skenario uji perlu mengikuti ID aktual hasil POST, bukan mengasumsikan selalu 1 atau 2.

### Bagian G — Lapisan API Flutter

Model Kegiatan menambahkan `toJson()` dan `fromJson()`, berbeda dari Map SQLite karena status selesai memakai boolean JSON. `ApiException` membaca field `detail` FastAPI berupa teks atau daftar pesan validasi. `KegiatanApi` menyediakan daftar, tambah, ubah, centang selesai, dan hapus; client dapat disuntikkan untuk pengujian.

## 4. Proses Pengerjaan Latihan Mandiri

### Latihan 1 — Filter selesai

GET `/kegiatan` menerima boolean `selesai` sehingga server dapat memilih kegiatan yang sudah atau belum selesai.

```cmd
curl "http://127.0.0.1:8000/kegiatan?selesai=true"
curl "http://127.0.0.1:8000/kegiatan?selesai=false"
```

### Latihan 2 — Pengurutan

Parameter `urut=terbaru` atau `urut=terlama` mengatur urutan data sesuai pilihan pengguna. Pemeriksaan dilakukan dengan beberapa kegiatan yang berbeda ID.

```cmd
curl "http://127.0.0.1:8000/kegiatan?urut=terbaru"
curl "http://127.0.0.1:8000/kegiatan?urut=terlama"
```

### Latihan 3 — Migrasi sementara catatan

Latihan meminta penambahan kolom `catatan` bertipe TEXT nullable pada model Kegiatan, lalu pembuatan revisi `0001b` melalui autogenerate. Setelah memastikan revisi hanya menambah kolom tersebut, migrasi dijalankan dan diperiksa di Adminer. Revisi kemudian di-downgrade dan dihapus, serta model dikembalikan tanpa kolom catatan. Paket implementasi sengaja tidak mempertahankan revisi latihan ini secara permanen.

```cmd
docker compose exec api alembic revision --autogenerate --rev-id 0001b -m "tambah catatan"
docker compose exec api alembic upgrade head
docker compose exec api alembic downgrade -1
```

Perintah tersebut dijalankan setelah model sementara diedit dan isi revisi diperiksa. Jangan menjalankannya terhadap snapshot yang sudah selesai tanpa persiapan tersebut. Hasil pengujian langsung migrasi sementara belum terverifikasi ulang.

### Latihan 4 — Format tanggal salah

Tanggal JSON harus `YYYY-MM-DD`. Mengirim `06-10-2026` seharusnya menghasilkan HTTP 422 karena format tersebut tidak sesuai dengan tipe date yang digunakan Pydantic. Field `detail` menunjukkan lokasi kesalahan.

## 5. Tugas Akhir — API Laporan

### 5.1 Endpoint laporan harian

GET `/laporan/harian?tanggal=YYYY-MM-DD` menghasilkan jumlah kegiatan, selesai, pemasukan, pengeluaran, tabungan, tanggal, dan daftar pengeluaran per kategori. Implementasi pada `laporan.py` menggunakan `COUNT`, `SUM`, `CASE`, dan `COALESCE` untuk ringkasan serta `GROUP BY` untuk kategori. Kategori diurutkan dari total terbesar.

### 5.2 Endpoint laporan rentang

GET `/laporan/rentang?mulai=...&sampai=...` mengelompokkan data berdasarkan tanggal dalam satu query. Hari tanpa data diberi ringkasan nol. Jumlah hari dihitung secara inklusif dan harus berada pada rentang 1–31. Rentang terbalik atau lebih dari 31 hari menghasilkan HTTP 400.

Contoh skenario modul yang digunakan sebagai target pengujian:

| Data | Nilai |
| --- | ---: |
| Jumlah kegiatan | 4 |
| Selesai | 2 |
| Pemasukan | 50000 |
| Pengeluaran Makan | 15000 |
| Pengeluaran Transport | 10000 |
| Total pengeluaran | 25000 |
| Tabungan | 25000 |

Contoh tersebut merupakan nilai yang harus dihasilkan untuk dataset terkontrol. Tidak boleh dianggap sebagai hasil aktual tanpa log respons.

### 5.3 Layanan Flutter

`Ringkasan.fromJson`, model `LaporanHarian`, dan `LaporanApi` membaca hasil JSON dari kedua endpoint. Method `harian` mengambil laporan tanggal tertentu, sedangkan `rentang` mengambil laporan sejumlah hari dalam satu request. Unit test `kegiatan_api_test.dart` dan `laporan_api_test.dart` memakai MockClient untuk memeriksa URL, payload JSON, respons, dan galat.

## 6. Cara Menjalankan Aplikasi Akhir

```cmd
cd /d "C:\Semester 5\pemmob\pert9\tugas9"
if not exist .env copy .env.example .env
docker compose up -d --build
docker compose ps
docker compose exec api alembic current
curl -i http://127.0.0.1:8000/health
start http://localhost:8000/docs
start http://localhost:8081
```

Pada CMD lain:

```cmd
cd /d "C:\Semester 5\pemmob\pert9\tugas9"
flutter pub get
flutter analyze
flutter test
flutter run
```

Uji laporan setelah memasukkan data contoh melalui Swagger:

```cmd
curl "http://127.0.0.1:8000/laporan/harian?tanggal=2026-10-06"
curl "http://127.0.0.1:8000/laporan/rentang?mulai=2026-10-06&sampai=2026-10-07"
```

## 7. Pengujian dan Hasil yang Diharapkan

| Skenario | Target |
| --- | --- |
| POST pengeluaran sah | 201, ID dan created_at |
| POST pemasukan dengan kategori Makan | 201, kategori menjadi - |
| POST judul spasi | 422 |
| POST kategori Jajan | 422 |
| PATCH selesai | 200, status berubah |
| PATCH pengeluaran nominal nol | 422, data tetap |
| GET dengan limit 1 | Satu hasil dan X-Total-Count |
| DELETE lalu GET ID yang sama | 204 lalu 404 |
| Filter selesai dan urut | Sesuai parameter |
| Laporan harian dataset contoh | Tabungan 25000 |
| Laporan rentang dengan hari kosong | Ringkasan nol untuk hari tersebut |
| Rentang salah | 400 |

Paket implementasi Pertemuan 9 sebelumnya telah diperiksa dengan pengujian backend menggunakan SQLite sementara. Itu tidak sama dengan verifikasi MySQL pada laptop. Pengerjaan Pertemuan 9 tercatat selesai sebagai dasar Pertemuan 10, tetapi log terperinci tiap request, hasil migrasi 0001b dan jumlah unit test final snapshot ini tidak tersedia untuk diperiksa ulang. Tabel di atas mempertahankan target uji, bukan klaim semua skenario sudah lulus.

## 8. Bukti Pengumpulan

Folder `docs-tugas` memuat dokumentasi PDF. Modul meminta tabel hasil uji Swagger dan screenshot kedua endpoint laporan. Gunakan bukti aktual dari snapshot Pertemuan 9, bukan screenshot endpoint yang sudah dilindungi JWT dari Pertemuan 10 atau 11.

## 9. Pemahaman yang Diperoleh

POST mengembalikan 201 untuk menandai resource baru, sedangkan DELETE 204 menunjukkan sukses tanpa isi respons. Alembic menjaga riwayat perubahan skema agar model dan database konsisten. Validasi PATCH setelah penggabungan mencegah pelanggaran aturan bisnis. Pagination membatasi beban jaringan, sementara X-Total-Count membantu mengetahui jumlah keseluruhan data. Constructor injection pada KegiatanApi mempermudah pengujian HTTP tanpa server aktif.

## 10. Kesimpulan

Pertemuan 9 menambahkan backend CRUD dan laporan pada TabungKu Cloud dengan validasi serta migrasi skema. Flutter memiliki lapisan API yang terpisah dari halaman. Pertemuan ini belum menerapkan kepemilikan data per akun atau memindahkan UI kegiatan ke API. Autentikasi dikerjakan pada Pertemuan 10, sedangkan integrasi UI dilakukan pada Pertemuan 11.
