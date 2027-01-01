from datetime import date, timedelta

from fastapi import APIRouter, HTTPException
from sqlalchemy import case, func, select

from ..deps import DbSession, UserAktif
from ..models import Kegiatan, Kategori, Tipe


router = APIRouter(
    prefix="/laporan",
    tags=["laporan"],
)


def _agregat():

    return (
        func.count(
            Kegiatan.id
        ).label("jumlah_kegiatan"),

        func.coalesce(
            func.sum(
                case(
                    (Kegiatan.selesai.is_(True), 1),
                    else_=0,
                )
            ),
            0,
        ).label("selesai"),

        func.coalesce(
            func.sum(
                case(
                    (
                        Kegiatan.tipe == Tipe.pemasukan,
                        Kegiatan.nominal,
                    ),
                    else_=0,
                )
            ),
            0,
        ).label("pemasukan"),

        func.coalesce(
            func.sum(
                case(
                    (
                        Kegiatan.tipe == Tipe.pengeluaran,
                        Kegiatan.nominal,
                    ),
                    else_=0,
                )
            ),
            0,
        ).label("pengeluaran"),
    )


def _ringkasan(tanggal, row=None):

    jumlah, selesai, masuk, keluar = (
        map(int, row)
        if row is not None
        else (0, 0, 0, 0)
    )

    return dict(
        tanggal=tanggal,
        jumlah_kegiatan=jumlah,
        selesai=selesai,
        pemasukan=masuk,
        pengeluaran=keluar,
        tabungan=masuk - keluar,
    )


@router.get("/harian")
def harian(
    tanggal: date,
    db: DbSession,
    user: UserAktif,
):

    row = db.execute(
        select(*_agregat()).where(
            Kegiatan.tanggal == tanggal,
            Kegiatan.user_id == user.id,
        )
    ).one()

    total = func.sum(
        Kegiatan.nominal
    ).label("total")

    kategori = db.execute(
        select(
            Kategori.nama,
            total,
        )
        .join(Kegiatan.kategori)
        .where(
            Kegiatan.tanggal == tanggal,
            Kegiatan.tipe == Tipe.pengeluaran,
            Kegiatan.user_id == user.id,
        )
        .group_by(Kategori.nama)
        .order_by(
            total.desc(),
            Kategori.nama,
        )
    ).all()

    return {
        **_ringkasan(tanggal, row),

        "per_kategori": [
            dict(
                kategori=k,
                total=int(t),
            )
            for k, t in kategori
        ],
    }


@router.get("/rentang")
def rentang(
    mulai: date,
    sampai: date,
    db: DbSession,
    user: UserAktif,
):

    hari = (sampai - mulai).days + 1

    if not 1 <= hari <= 31:
        raise HTTPException(
            400,
            "Rentang harus 1 sampai 31 hari",
        )

    rows = db.execute(
        select(
            Kegiatan.tanggal,
            *_agregat(),
        )
        .where(
            Kegiatan.tanggal.between(mulai, sampai),
            Kegiatan.user_id == user.id,
        )
        .group_by(Kegiatan.tanggal)
    ).all()

    per_hari = {
        row[0]: row[1:]
        for row in rows
    }

    return [
        _ringkasan(
            mulai + timedelta(days=i),
            per_hari.get(
                mulai + timedelta(days=i)
            ),
        )
        for i in range(hari)
    ]
