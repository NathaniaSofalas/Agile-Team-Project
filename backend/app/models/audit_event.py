"""Table dbo.audit_event: one recorded action: who did what to which record, and when.

Rules: Append-only: no updates, no deletes. No foreign keys, so the history survives even if other
rows change. Never store PINs, codes or keys in details.
"""
from sqlalchemy import Column, text
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, NVARCHAR, VARCHAR

from app.db.base import Base


class AuditEvent(Base):
    __tablename__ = "audit_event"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    event_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    actor_id = Column(BIGINT)
    actor_role = Column(VARCHAR(64), nullable=False)
    action = Column(VARCHAR(60), nullable=False)
    entity = Column(VARCHAR(40), nullable=False)
    entity_id = Column(VARCHAR(40), nullable=False)
    at = Column(DATETIME2(precision=6), nullable=False, server_default=text("SYSUTCDATETIME()"))
    request_id = Column(VARCHAR(40))
    details = Column(NVARCHAR(None))
