from fastapi import FastAPI

from .routers import auth, health, kegiatan, laporan, kategori


app = FastAPI(
    title="TabungKu API",
    version="0.1.0"
)


@app.get("/")
def beranda():
    return {
        "pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"
    }


@app.get("/info")
def info():
    return {
        "nama_aplikasi": "TabungKu",
        "versi": "0.1.0",
        "zona_waktu": "Asia/Jakarta"
    }


# Router API
app.include_router(health.router)
app.include_router(kegiatan.router)
app.include_router(laporan.router)
app.include_router(auth.router)
app.include_router(kategori.router)
