"""Smart Water Intelligence API. Start it with:  uvicorn app.main:app --reload"""
import logging

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1 import api_router
from app.core.config import get_settings
from app.core.errors import install_error_handlers

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s %(message)s")


def create_app() -> FastAPI:
    s = get_settings()
    if s.app_env != "dev" and s.jwt_secret.startswith("dev-only"):
        raise RuntimeError("Set JWT_SECRET in .env before running outside dev")
    app = FastAPI(
        title="Smart Water Intelligence API",
        version="0.1.0",
        description="FLOH2O backend. Contract: docs/Smart_Water_API_Contract_v1_draft.pdf",
        docs_url="/docs",
    )
    app.add_middleware(CORSMiddleware, allow_origins=s.cors_origin_list(), allow_credentials=False,
                       allow_methods=["*"], allow_headers=["*"])
    install_error_handlers(app)
    app.include_router(api_router, prefix="/api/v1")
    return app


app = create_app()
