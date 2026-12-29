from datetime import datetime

from fastapi import FastAPI

app = FastAPI(title="TabungKu API", version="0.1.0")


@app.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"}




@app.get("/info")
def info():
    return {"nama_aplikasi": "TabungKu", "versi": "0.1.0", "zona_waktu": "Asia/Jakarta"}


from .routers import health, kegiatan, laporan

app.include_router(health.router)
app.include_router(kegiatan.router)
app.include_router(laporan.router)
