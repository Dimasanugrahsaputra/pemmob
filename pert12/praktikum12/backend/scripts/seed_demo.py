from datetime import date, timedelta
from sqlalchemy import select
from app.database import SessionLocal
from app.models import User, Kegiatan, Kategori, Tipe
from app.security import hash_password

def main():
    with SessionLocal() as db:
        kategori = db.scalars(select(Kategori).where(Kategori.aktif.is_(True)).order_by(Kategori.id)).all()
        if not kategori:
            raise SystemExit('Aktifkan minimal satu kategori dahulu')
        for i, nama in enumerate(['Budi', 'Ani', 'Citra']):
            email = nama.lower() + '@contoh.id'
            user = db.scalar(select(User).where(User.email == email))
            if user is None:
                user = User(nama=nama, email=email, password_hash=hash_password('rahasia123'))
                db.add(user)
                db.flush()
            for offset in range(30):
                tanggal = date.today() - timedelta(days=offset)
                for tipe, judul, nominal, kat in [(Tipe.pemasukan, 'Demo uang saku', 50000+i*10000, None), (Tipe.pengeluaran, 'Demo pengeluaran', 10000+i*5000+offset*100, kategori[(offset+i)%len(kategori)].id)]:
                    exists = db.scalar(select(Kegiatan.id).where(Kegiatan.user_id == user.id, Kegiatan.tanggal == tanggal, Kegiatan.judul == judul))
                    if exists is None:
                        db.add(Kegiatan(user_id=user.id, judul=judul, tanggal=tanggal, tipe=tipe, nominal=nominal, kategori_id=kat, selesai=offset%2==0))
        db.commit()
        print('Seed demo selesai: 3 akun, kegiatan 30 hari. Akun lama tidak direset.')

if __name__ == '__main__':
    main()
