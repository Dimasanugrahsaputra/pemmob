from datetime import datetime, timedelta, timezone
from uuid import uuid4

import jwt
from pwdlib import PasswordHash

from .config import settings


# Hash password menggunakan Argon2.
_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def cek_password(password: str, hash_tersimpan: str) -> bool:
    return _hasher.verify(password, hash_tersimpan)


# Membuat JWT berdasarkan jenis token.
def _buat_token(
    user_id: int,
    jenis: str,
    durasi: timedelta,
) -> str:

    sekarang = datetime.now(timezone.utc)

    payload = {
        "sub": str(user_id),
        "iat": sekarang,
        "exp": sekarang + durasi,
        "jenis": jenis,
        "jti": str(uuid4()),
    }

    return jwt.encode(
        payload,
        settings.jwt_secret,
        algorithm=settings.jwt_algoritma,
    )


# Access token berlaku 15 menit.
def buat_access_token(user_id: int) -> str:

    return _buat_token(
        user_id,
        "access",
        timedelta(
            minutes=settings.access_token_menit
        ),
    )


# Refresh token berlaku 7 hari.
def buat_refresh_token(user_id: int) -> str:

    return _buat_token(
        user_id,
        "refresh",
        timedelta(
            days=settings.refresh_token_hari
        ),
    )


def baca_token(token: str) -> dict:
    """Melempar InvalidTokenError jika token tidak valid."""

    return jwt.decode(
        token,
        settings.jwt_secret,
        algorithms=[settings.jwt_algoritma],
        options={
            "require": ["sub", "iat", "exp", "jenis"]
        },
    )