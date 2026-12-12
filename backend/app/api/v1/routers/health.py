"""Is the API running, and can it reach SQL Server?"""
from fastapi import APIRouter
from sqlalchemy import select, text

from app.api.deps import SessionDep
from app.models import RuleSet

router = APIRouter(tags=["health"])


@router.get("/health")
def health():
    """Is the API running? (does not touch the database)"""
    return {"status": "ok"}


@router.get("/health/db")
def health_db(session: SessionDep):
    """Can the API reach SQL Server, how many tables are there, and which rule set is published?"""
    version = session.scalar(select(RuleSet.version).where(RuleSet.status == "PUBLISHED"))
    tables = session.scalar(text("SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0"))
    return {"status": "ok", "tables": tables, "published_rule_set": version}
