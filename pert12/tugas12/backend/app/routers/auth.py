from typing import Annotated

import jwt

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import select

from ..deps import DbSession, UserAktif
from ..models import User

from ..schemas import (
    UserCreate,
    UserOut,
    UserUpdate,
    Token,
    GantiPassword,
    RefreshInput,
)

from ..security import (
    hash_password,
    cek_password,
    buat_access_token,
    buat_refresh_token,
    baca_token,
)


router = APIRouter(tags=["auth"])


# Membuat pasangan access token dan refresh token.

def _pasangan_token(user_id: int) -> Token:

    return Token(
        access_token=buat_access_token(user_id),
        refresh_token=buat_refresh_token(user_id),
    )


# Registrasi pengguna.

@router.post(
    "/auth/register",
    response_model=UserOut,
    status_code=status.HTTP_201_CREATED,
)
def register(data: UserCreate, db: DbSession):

    email = data.email.lower()

    if db.scalar(
        select(User).where(User.email == email)
    ):
        raise HTTPException(
            status.HTTP_409_CONFLICT,
            "Email sudah terdaftar",
        )

    user = User(
        nama=data.nama.strip(),
        email=email,
        password_hash=hash_password(data.password),
    )

    db.add(user)
    db.commit()
    db.refresh(user)

    return user


# Login menghasilkan pasangan token.

@router.post("/auth/login", response_model=Token)
def login(
    form: Annotated[
        OAuth2PasswordRequestForm,
        Depends(),
    ],
    db: DbSession,
):

    user = db.scalar(
        select(User).where(
            User.email == form.username.lower()
        )
    )

    if user is None or not cek_password(
        form.password,
        user.password_hash,
    ):
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED,
            "Email atau password salah",
        )

    if not user.aktif:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN,
            "Akun dinonaktifkan oleh admin",
        )

    return _pasangan_token(user.id)


# Tugas Pertemuan 10 - Refresh Token.

@router.post("/auth/refresh", response_model=Token)
def refresh(data: RefreshInput, db: DbSession):

    gagal = HTTPException(
        status.HTTP_401_UNAUTHORIZED,
        "Refresh token tidak valid atau sudah kedaluwarsa",
        headers={"WWW-Authenticate": "Bearer"},
    )

    try:
        payload = baca_token(data.refresh_token)

        # Access token tidak boleh digunakan
        # sebagai refresh token.
        if payload.get("jenis") != "refresh":
            raise gagal

        user_id = int(payload["sub"])

    except (
        jwt.InvalidTokenError,
        KeyError,
        ValueError,
        TypeError,
    ):
        raise gagal from None

    user = db.get(User, user_id)

    if user is None:
        raise gagal

    if not user.aktif:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN,
            "Akun dinonaktifkan oleh admin",
        )

    # Menghasilkan pasangan token baru.
    return _pasangan_token(user.id)


# Profil pengguna.

@router.get("/users/me", response_model=UserOut)
def profil_saya(user: UserAktif):
    return user


# Latihan Mandiri 1 - Ganti Password.

@router.post("/auth/ganti-password")
def ganti_password(
    data: GantiPassword,
    user: UserAktif,
    db: DbSession,
):

    if not cek_password(
        data.password_lama,
        user.password_hash,
    ):
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "Password lama salah",
        )

    user.password_hash = hash_password(
        data.password_baru
    )

    db.commit()

    return {
        "message": "Password berhasil diubah"
    }


# Tugas A: target dan nama tersimpan pada akun yang sedang login.
@router.patch("/users/me", response_model=UserOut)
def ubah_profil_saya(data: UserUpdate, user: UserAktif, db: DbSession):
    perubahan = data.model_dump(exclude_unset=True, exclude_none=True)
    for kunci, nilai in perubahan.items():
        setattr(user, kunci, nilai)
    db.commit()
    db.refresh(user)
    return user
