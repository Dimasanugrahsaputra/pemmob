# LAPORAN PRAKTIKUM FLUTTER LANJUTAN — PERTEMUAN 10

Nama:Dimas Anugrah Saputra
Nim:20240801064

## Autentikasi JWT dan Data per Pengguna

Dokumen ini menjelaskan pengembangan sistem autentikasi TabungKu Cloud dari backend Pertemuan 9. Pengerjaan meliputi registrasi, login, profil, kepemilikan kegiatan, penyimpanan sesi pada Flutter, empat latihan mandiri, dan tugas refresh token. UI kegiatan masih memakai SQLite pada tahap ini; isolasi data yang diuji berlaku pada endpoint server.

## 1. Tujuan Praktikum

Saya mempelajari perbedaan autentikasi dan otorisasi, penggunaan hash Argon2, siklus hidup JSON Web Token, dependency pengguna aktif, dan secure storage. Pada tugas akhir, saya mengembangkan mekanisme auto-refresh agar access token yang berumur pendek dapat diperbarui tanpa memaksa pengguna login ulang ketika jaringan normal.

## 2. Persiapan Praktikum

Pengerjaan menggunakan `pert10/praktikum10` untuk latihan dan `pert10/tugas10` untuk tugas refresh token. Keduanya meneruskan backend dan Flutter Pertemuan 9. Paket backend tambahan mencakup PyJWT, `pwdlib[argon2]`, `python-multipart`, dan `email-validator`. Flutter menambahkan `flutter_secure_storage`.

Konfigurasi lokal dibaca dari `.env`, termasuk `JWT_SECRET` dan durasi token. Kunci JWT dibuat acak dan tidak dimasukkan ke README atau repositori. Stack Docker praktikum dan tugas memiliki nama proyek serta volume terpisah, tetapi memakai port host yang sama; hanya satu stack perlu dijalankan pada satu waktu.

```cmd
cd /d "C:\Semester 5\pemmob\pert10\praktikum10"
if not exist .env copy .env.example .env
docker compose up -d --build
docker compose ps
flutter pub get
```

## 3. Proses Pengerjaan Bagian A–H

### Bagian A — Dependensi dan konfigurasi JWT

`config.py` membaca `jwt_secret`, algoritma HS256, dan durasi access token. Docker Compose meneruskan konfigurasi ke API. Kunci yang diketahui pengguna lain akan memungkinkan token dipalsukan, sehingga kunci rahasia hanya disimpan pada backend.

### Bagian B — Model User dan migrasi 0002

Model `User` menyimpan nama, email unik, password_hash, target_harian, status aktif, dan created_at. Model Kegiatan ditambah user_id sebagai foreign key ke users. Revisi `0002` membuat relasi kepemilikan. Data uji lama yang belum memiliki pemilik perlu ditangani sesuai migrasi modul sebelum user_id dijadikan NOT NULL.

### Bagian C — Hash password dan token

`security.py` memakai `PasswordHash.recommended()` untuk hashing dan verifikasi password. Password tidak disimpan sebagai teks biasa. JWT memuat subject (ID pengguna), waktu penerbitan, dan kedaluwarsa. Pada tugas, token juga memiliki jenis dan ID token unik.

Payload JWT bukan enkripsi. Signature memungkinkan server mendeteksi perubahan payload, sedangkan expiry membatasi masa berlaku token.

### Bagian D — Dependency pengguna aktif

`deps.py` mengambil bearer token dengan OAuth2PasswordBearer, memeriksa token, mencari User berdasarkan subject, dan menolak token tidak valid serta akun nonaktif. Alias `DbSession` dan `UserAktif` menyederhanakan parameter endpoint.

### Bagian E — Register, login, dan profil

`auth.py` menyediakan POST `/auth/register`, POST `/auth/login`, dan GET `/users/me`. Registrasi menyimpan hash password dan menolak email yang sudah terdaftar dengan 409. Login mengirim form `username` berisi email dan `password`; kegagalan kredensial menghasilkan pesan umum dengan 401. `UserOut` tidak mengembalikan password_hash.

### Bagian F — Isolasi kegiatan dan laporan

Query kegiatan dan laporan dibatasi oleh user_id pengguna aktif. Endpoint detail, edit dan hapus memperlakukan kegiatan milik akun lain sebagai tidak ditemukan (404). Data baru selalu diberi user_id berdasarkan token, bukan input pengguna.

Contoh inti pembatasan query:

```python
stmt = select(Kegiatan).where(Kegiatan.user_id == user.id)
```

### Bagian G — Pengujian otorisasi

Akun uji Budi dan Ani digunakan untuk membuktikan pemisahan data. Pengujian memeriksa login, profil, akses tanpa token, token salah, dan akses silang ID. Skrip isolasi pada tugas menunjukkan Ani tidak dapat GET, PUT, PATCH atau DELETE kegiatan milik Budi.

### Bagian H — Login dan sesi Flutter

`Pengguna` memodelkan profil. `TokenStorage` menyediakan abstraksi dengan `SecureTokenStorage` pada aplikasi dan `MemoryTokenStorage` pada pengujian. `sesi.dart` menyimpan token dan profil, memulihkan sesi saat startup, dan menghapus sesi ketika logout. `AuthApi` menangani daftar, login dan profil. `ApiClient` menambahkan header Authorization ke request yang membutuhkan token.

`LoginPage`, `RegisterPage`, dan kartu akun pada Pengaturan menyediakan alur masuk, daftar serta keluar. `main.dart` memilih LoginPage atau ShellPage berdasarkan `pengguna.value`.

## 4. Proses Pengerjaan Latihan Mandiri

### Latihan 1 — Ganti password

Endpoint POST `/auth/ganti-password` menerima password lama dan baru, hanya dapat dipanggil pengguna yang login, memeriksa password lama, dan menyimpan hash password baru jika valid. Pada praktikum, password akun uji Ani berhasil diubah dan login dengan password baru dapat dilakukan.

### Latihan 2 — Token satu menit

Durasi access token sementara diubah menjadi satu menit melalui environment. Setelah container API memakai konfigurasi tersebut, login menghasilkan token berdurasi pendek. Request ke `/users/me` setelah token kedaluwarsa seharusnya ditolak dengan 401. Setelah latihan, konfigurasi praktikum dikembalikan. Catatan respons persis dan durasi token yang didekode belum tersedia lengkap, sehingga hasil detail latihan tidak diklaim terverifikasi ulang.

### Latihan 3 — Validasi password

Validasi di Pydantic dan Flutter mensyaratkan panjang 8–72 karakter, minimal satu huruf dan satu angka. Dengan pemeriksaan di kedua lapisan, pengguna mendapat umpan balik lebih awal, sementara backend tetap menegakkan aturan ketika API dipanggil langsung. Akun uji Latihan 3 dibuat pada praktikum; pemeriksaan seluruh kombinasi validasi dari HP belum terkonfirmasi.

### Latihan 4 — Inisial pengguna

AppBar halaman Hari Ini menampilkan inisial dari nama pengguna yang sedang aktif. Nama satu kata menghasilkan satu huruf, sementara dua kata atau lebih dapat menghasilkan dua huruf. Nilai mengikuti perubahan `pengguna` melalui listener. Implementasi tersedia; pemeriksaan akhir tampilan setelah perubahan application ID belum terkonfirmasi.

## 5. Tugas Akhir — Refresh Token

### 5.1 Backend

Access token dikonfigurasi 15 menit dan refresh token 7 hari. Payload membedakan `jenis: access` dan `jenis: refresh`. Login mengembalikan pasangan token. GET `/users/me` dan endpoint terlindungi hanya menerima access token. POST `/auth/refresh` menerima refresh token yang valid dan menghasilkan pasangan baru, dengan menolak access token, token palsu, serta akun nonaktif.

Konfigurasi yang diperiksa pada container tugas:

```text
ACCESS_TOKEN_MENIT = 15
REFRESH_TOKEN_HARI = 7
```

Nilai konfigurasi telah terverifikasi, tetapi pengukuran selisih iat dan exp pada JWT belum dicatat secara lengkap.

### 5.2 Flutter auto-refresh

`ApiClient` membungkus HTTP client. Jika request terlindungi memperoleh 401, client meminta pasangan token baru, menyimpan token, lalu mengulang request satu kali dengan header terbaru. Request login tidak diintersep untuk refresh. Apabila refresh ditolak, sesi dibersihkan; bila refresh gagal karena koneksi atau server sementara bermasalah, sesi dipertahankan.

### 5.3 Request bersamaan dan keamanan sesi

Future refresh yang sedang berjalan disimpan secara static agar beberapa request yang memperoleh 401 bersamaan menggunakan satu proses refresh. Versi sesi mencegah respons dari sesi lama menimpa akun yang telah logout atau berganti. Request biasa disalin sebelum dikirim supaya method, body, dan header dapat digunakan saat retry.

Refresh token pada rancangan ini tetap stateless; tidak ada klaim bahwa token lama sudah dicabut dari server setelah rotasi. Status aktif pengguna diperiksa ketika akses atau refresh diminta.

### 5.4 Unit test

`refresh_token_test.dart` mencakup refresh sukses, retry 401 tanpa pengulangan terus-menerus, refresh ditolak 401/403, kegagalan koneksi/timeout, respons 500, request bersamaan, respons 401 terlambat, dan login 401 tanpa refresh. Pengujian menggunakan MockClient dan MemoryTokenStorage, sehingga tidak memerlukan plugin native.

## 6. Cara Menjalankan Aplikasi Akhir

```cmd
cd /d "C:\Semester 5\pemmob\pert10\tugas10"
if not exist .env copy .env.example .env
docker compose up -d --build
docker compose ps
docker compose exec api alembic current
curl -i http://127.0.0.1:8000/health
start http://127.0.0.1:8000/docs
```

Pada CMD kedua:

```cmd
cd /d "C:\Semester 5\pemmob\pert10\tugas10"
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
"C:\Android\Sdk\platform-tools\adb.exe" devices
"C:\Android\Sdk\platform-tools\adb.exe" reverse tcp:8000 tcp:8000
flutter run --dart-define=API_URL=http://127.0.0.1:8000
```

Jalankan `uji_isolasi.bat` dari folder tugas untuk pengujian antar akun. Skrip menggunakan data uji dan dapat menambah kegiatan pada database lokal. Jangan menjalankan stack praktikum dan tugas bersamaan pada port yang sama.

## 7. Pengujian dan Hasil Aktual

| Pemeriksaan | Hasil yang tercatat |
| --- | --- |
| Registrasi Budi dan Ani | HTTP 201 |
| Login Budi dan pasangan token | Berhasil |
| GET /users/me dengan access token | HTTP 200 |
| GET /users/me memakai refresh token | HTTP 401 |
| Refresh menggunakan access token | HTTP 401 |
| Refresh menggunakan refresh token valid | HTTP 200 |
| Refresh token palsu | HTTP 401 |
| Budi membuat dan membaca kegiatannya | Berhasil |
| Ani GET/PUT/PATCH/DELETE ID milik Budi | HTTP 404 pada keempat operasi |
| Budi membaca kembali kegiatan | HTTP 200, data tetap |
| Konfigurasi durasi | 15 menit dan 7 hari |
| Alembic | 0002 (head) |
| Praktikum: flutter analyze | No issues found |
| Praktikum: flutter test | 19 lulus |
| Tugas: flutter analyze | No issues found |
| Tugas: flutter test | 29 lulus |
| Build APK debug kedua proyek | Berhasil |

Total eksekusi unit test yang tercatat pada dua proyek adalah 48. Tidak berarti seluruhnya merupakan test unik karena proyek tugas meneruskan test praktikum. Uji langsung penolakan refresh akun nonaktif, pemeriksaan decoded expiry, serta sebagian pengujian HP masih perlu dilengkapi. Unit test Flutter yang lulus tidak menggantikan pengujian backend pada kondisi nyata.

## 8. Bukti Pengumpulan

`uji_isolasi.bat` dan `bukti_isolasi.txt` menyimpan skenario dan hasil isolasi data. Dokumentasi PDF tersedia di `docs-tugas`. Bukti tidak perlu menampilkan access token, refresh token, JWT_SECRET, atau password hash lengkap. APK debug dibangun untuk pengujian lokal, bukan distribusi produksi.

## 9. Pemahaman yang Diperoleh

Pesan login dibuat sama untuk email salah dan password salah agar tidak memudahkan enumerasi akun. JWT aman dari manipulasi selama signature diverifikasi, kunci dijaga, dan expiry diperiksa. JWT stateless tidak otomatis bisa dicabut sebelum kedaluwarsa; pemeriksaan kolom aktif membantu membatasi akses akun yang dinonaktifkan. Respons 404 pada akses silang mengurangi bocornya informasi mengenai keberadaan ID milik pengguna lain. Secure storage digunakan karena token memberi akses akun dan tidak tepat disimpan sebagai preferensi biasa.

## 10. Kesimpulan

Pertemuan 10 menambahkan autentikasi dan otorisasi pada backend TabungKu serta login di Flutter. Mekanisme refresh token mengurangi kebutuhan login ulang dan mencegah refresh berulang ketika beberapa request gagal bersamaan. Pengujian aktual menunjukkan kedua proyek dapat dianalisis, diuji dan dibangun. Integrasi seluruh UI kegiatan ke server menjadi pekerjaan Pertemuan 11.
