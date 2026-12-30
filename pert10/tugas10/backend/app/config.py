from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    database_url: str = (
        "mysql+pymysql://tabungku:local_only@localhost:3307/tabungku"
    )

    # Konfigurasi JWT
    jwt_secret: str = "kunci-pengembangan-jangan-dipakai-di-produksi"
    jwt_algoritma: str = "HS256"

    # Tugas Pertemuan 10
    access_token_menit: int = 15
    refresh_token_hari: int = 7


settings = Settings()