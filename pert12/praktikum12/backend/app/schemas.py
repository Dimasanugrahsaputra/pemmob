import re

from datetime import date, datetime

from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    field_validator,
    model_validator,
)

from .models import Tipe




# Latihan Mandiri 3 - Validasi password.

def validasi_password(password: str) -> str:

    if not re.search(r"[a-zA-Z]", password):
        raise ValueError(
            "Password harus mengandung minimal satu huruf"
        )

    if not re.search(r"[0-9]", password):
        raise ValueError(
            "Password harus mengandung minimal satu angka"
        )

    return password


class KegiatanBase(BaseModel):
    judul: str = Field(
        min_length=1,
        max_length=100,
        examples=["Makan siang"],
    )

    tanggal: date = Field(
        examples=["2026-10-06"],
    )

    selesai: bool = False
    tipe: Tipe = Tipe.tanpa

    nominal: int = Field(
        default=0,
        ge=0,
        examples=[15000],
    )

    kategori_id: int | None = Field(default=None, ge=1)


class KegiatanInput(KegiatanBase):

    @field_validator("judul")
    @classmethod
    def judul_tidak_kosong(cls, v: str) -> str:

        v = v.strip()

        if not v:
            raise ValueError("judul wajib diisi")

        return v

    @model_validator(mode="after")
    def cek_aturan_bisnis(self):

        if self.tipe == Tipe.tanpa:
            self.nominal = 0
            self.kategori_id = None
            return self

        if self.nominal <= 0:
            raise ValueError(
                "nominal wajib lebih dari 0 untuk pemasukan/pengeluaran"
            )

        if self.tipe == Tipe.pemasukan:
            self.kategori_id = None

        elif self.kategori_id is None:
            raise ValueError("kategori wajib dipilih untuk pengeluaran")

        return self


class KegiatanPatch(BaseModel):
    judul: str | None = None
    tanggal: date | None = None
    selesai: bool | None = None
    tipe: Tipe | None = None
    nominal: int | None = None
    kategori_id: int | None = Field(default=None, ge=1)


class KegiatanOut(KegiatanBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
    kategori: str = Field(default="-", validation_alias="nama_kategori")
    created_at: datetime
    updated_at: datetime


# Skema pengguna Pertemuan 10.

class UserCreate(BaseModel):

    nama: str = Field(
        min_length=1,
        max_length=100,
        examples=["Budi"],
    )

    email: EmailStr = Field(
        examples=["budi@contoh.id"],
    )

    password: str = Field(
        min_length=8,
        max_length=72,
        examples=["rahasia123"],
    )

    @field_validator("password")
    @classmethod
    def cek_password(cls, v: str) -> str:
        return validasi_password(v)


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str
    email: str
    target_harian: int


# Tugas Pertemuan 10 - Pasangan token.

class Token(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


# Request refresh token.

class RefreshInput(BaseModel):
    refresh_token: str = Field(min_length=1)


# Latihan Mandiri 1 - Ganti Password.

class GantiPassword(BaseModel):

    password_lama: str = Field(
        min_length=1,
        max_length=72,
        examples=["rahasia456"],
    )

    password_baru: str = Field(
        min_length=8,
        max_length=72,
        examples=["anibaru123"],
    )

    @field_validator("password_baru")
    @classmethod
    def cek_password_baru(cls, v: str) -> str:
        return validasi_password(v)


# Pertemuan 11: pembaruan profil akun.
class UserUpdate(BaseModel):
    nama: str | None = Field(default=None, min_length=1, max_length=100)
    target_harian: int | None = Field(default=None, ge=0, le=10_000_000)

    @field_validator("nama")
    @classmethod
    def nama_valid(cls, v: str | None) -> str | None:
        if v is None:
            return None
        v = v.strip()
        if not v:
            raise ValueError("Nama wajib diisi")
        return v


class KategoriOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    nama: str
