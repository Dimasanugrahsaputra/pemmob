@echo off
setlocal
cd /d "%~dp0"
title Pengujian Isolasi Data - Tugas 10

set "BASE=http://localhost:8000"
set "TOKEN_BUDI="
set "TOKEN_ANI="
set "ID_KEGIATAN="

echo ==========================================
echo PENGUJIAN ISOLASI DATA - TABUNGKU
echo TUGAS PERTEMUAN 10
echo ==========================================
echo.

echo [1] Login akun Budi

for /f "delims=" %%i in ('curl -fsS -X POST %BASE%/auth/login -d "username=budi@contoh.id&password=rahasia123" ^| python -c "import sys,json; print(json.load(sys.stdin)['access_token'])"') do set "TOKEN_BUDI=%%i"

if not defined TOKEN_BUDI (
    echo GAGAL: Login Budi tidak berhasil.
    exit /b 1
)

echo Login Budi berhasil.
echo.

echo [2] Login akun Ani

for /f "delims=" %%i in ('curl -fsS -X POST %BASE%/auth/login -d "username=ani@contoh.id&password=rahasia456" ^| python -c "import sys,json; print(json.load(sys.stdin)['access_token'])"') do set "TOKEN_ANI=%%i"

if not defined TOKEN_ANI (
    echo GAGAL: Login Ani tidak berhasil.
    exit /b 1
)

echo Login Ani berhasil.
echo.

echo [3] Budi membuat kegiatan

for /f "delims=" %%i in ('curl -fsS -X POST %BASE%/kegiatan -H "Authorization: Bearer %TOKEN_BUDI%" -H "Content-Type: application/json" -d "{\"judul\":\"Makan siang Budi\",\"tanggal\":\"2026-12-30\",\"selesai\":false,\"tipe\":\"pengeluaran\",\"nominal\":15000,\"kategori\":\"Makan\"}" ^| python -c "import sys,json; print(json.load(sys.stdin)['id'])"') do set "ID_KEGIATAN=%%i"

if not defined ID_KEGIATAN (
    echo GAGAL: Kegiatan tidak berhasil dibuat.
    exit /b 1
)

echo Kegiatan Budi berhasil dibuat.
echo ID Kegiatan: %ID_KEGIATAN%
echo.

echo ==========================================
echo [4] BUDI MEMBACA KEGIATAN MILIKNYA
echo TARGET: HTTP 200
echo ==========================================

curl -sS -i "%BASE%/kegiatan/%ID_KEGIATAN%" -H "Authorization: Bearer %TOKEN_BUDI%"

echo.
echo.

echo ==========================================
echo [5] ANI MENCOBA MEMBACA KEGIATAN BUDI
echo TARGET: HTTP 404
echo ==========================================

curl -sS -i "%BASE%/kegiatan/%ID_KEGIATAN%" -H "Authorization: Bearer %TOKEN_ANI%"

echo.
echo.

echo ==========================================
echo [6] ANI MENCOBA MENGUBAH KEGIATAN BUDI
echo TARGET: HTTP 404
echo ==========================================

curl -sS -i -X PUT "%BASE%/kegiatan/%ID_KEGIATAN%" -H "Authorization: Bearer %TOKEN_ANI%" -H "Content-Type: application/json" -d "{\"judul\":\"Diubah oleh Ani\",\"tanggal\":\"2026-12-30\",\"selesai\":false,\"tipe\":\"pengeluaran\",\"nominal\":50000,\"kategori\":\"Makan\"}"

echo.
echo.

echo ==========================================
echo [7] ANI MENCOBA PATCH KEGIATAN BUDI
echo TARGET: HTTP 404
echo ==========================================

curl -sS -i -X PATCH "%BASE%/kegiatan/%ID_KEGIATAN%" -H "Authorization: Bearer %TOKEN_ANI%" -H "Content-Type: application/json" -d "{\"selesai\":true}"

echo.
echo.

echo ==========================================
echo [8] ANI MENCOBA MENGHAPUS KEGIATAN BUDI
echo TARGET: HTTP 404
echo ==========================================

curl -sS -i -X DELETE "%BASE%/kegiatan/%ID_KEGIATAN%" -H "Authorization: Bearer %TOKEN_ANI%"

echo.
echo.

echo ==========================================
echo [9] BUDI MEMERIKSA KEMBALI KEGIATANNYA
echo TARGET: HTTP 200 DAN DATA TETAP UTUH
echo ==========================================

curl -sS -i "%BASE%/kegiatan/%ID_KEGIATAN%" -H "Authorization: Bearer %TOKEN_BUDI%"

echo.
echo.

echo ==========================================
echo PENGUJIAN SELESAI
echo Periksa seluruh HTTP Status di atas.
echo ==========================================

endlocal