from datetime import datetime, timedelta, timezone

import jwt
from pwdlib import PasswordHash

from .config import settings


# Hash password menggunakan Argon2.
_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def cek_password(password: str, hash_tersimpan: str) -> bool:
    return _hasher.verify(password, hash_tersimpan)


def buat_access_token(user_id: int) -> str:
    sekarang = datetime.now(timezone.utc)

    payload = {
        "sub": str(user_id),
        "iat": sekarang,
        "exp": sekarang + timedelta(
            minutes=settings.access_token_menit
        ),
    }

    return jwt.encode(
        payload,
        settings.jwt_secret,
        algorithm=settings.jwt_algoritma,
    )


def baca_token(token: str) -> dict:
    """Melempar InvalidTokenError jika token tidak valid."""
    return jwt.decode(
        token,
        settings.jwt_secret,
        algorithms=[settings.jwt_algoritma],
    )