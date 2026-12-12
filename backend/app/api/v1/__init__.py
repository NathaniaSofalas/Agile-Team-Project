"""All version-1 routes. main.py adds them under /api/v1."""
from fastapi import APIRouter

from app.api.v1.routers import admin, auth, device, health, lab, me, tech

api_router = APIRouter()
api_router.include_router(health.router)
api_router.include_router(auth.router)
api_router.include_router(me.router)
api_router.include_router(device.router)
api_router.include_router(tech.router)
api_router.include_router(lab.router)
api_router.include_router(admin.router)
