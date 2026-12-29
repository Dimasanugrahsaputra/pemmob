from datetime import datetime
from fastapi import FastAPI
from fastapi import APIRouter

router = APIRouter(tags=["health"])



@router.get("/health")
def health():
    return {
        "status": "ok",
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }

