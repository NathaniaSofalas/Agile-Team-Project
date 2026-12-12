"""Admin endpoints (sprint 6). Content is built as a DRAFT and locked once published."""
from fastapi import APIRouter, Depends

from app.api.deps import not_built, require_role
from app.schemas.auth import CurrentUser

router = APIRouter(prefix="/admin", tags=["admin"])
admin = require_role("ADMIN")


@router.get("/users")
def users(user: CurrentUser = Depends(admin)):
    raise not_built("GET /admin/users")


@router.post("/users")
def add_user(user: CurrentUser = Depends(admin)):
    raise not_built("POST /admin/users")


@router.get("/rule-sets")
def rule_sets(user: CurrentUser = Depends(admin)):
    raise not_built("GET /admin/rule-sets")


@router.post("/rule-sets/{version}/publish")
def publish_rule_set(version: int, user: CurrentUser = Depends(admin)):
    raise not_built("POST /admin/rule-sets/{v}/publish")


@router.post("/packages")
def build_package(user: CurrentUser = Depends(admin)):
    raise not_built("POST /admin/packages")


@router.get("/audit")
def audit(entity: str | None = None, entity_id: str | None = None, user: CurrentUser = Depends(admin)):
    raise not_built("GET /admin/audit")


@router.get("/dashboard")
def dashboard(user: CurrentUser = Depends(admin)):
    raise not_built("GET /admin/dashboard")
