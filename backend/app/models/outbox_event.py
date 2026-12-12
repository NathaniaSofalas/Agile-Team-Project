"""Table dbo.outbox_event: one piece of background work to do after a change is saved, e.g. reassess a
test when a lab result is verified, or send a notice.

Rules: event_key is unique, so the same job can't be queued twice (idempotency). Workers claim jobs
with WITH (UPDLOCK, READPAST, ROWLOCK) so two workers never take the same job.
"""
from sqlalchemy import Column, text
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, NVARCHAR, VARCHAR

from app.db.base import Base


class OutboxEvent(Base):
    __tablename__ = "outbox_event"
    __table_args__ = {"schema": "dbo"}

    event_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    event_key = Column(VARCHAR(80), nullable=False)
    type = Column(VARCHAR(40), nullable=False)
    payload = Column(NVARCHAR(None), nullable=False)
    status = Column(VARCHAR(64), nullable=False, server_default="PENDING")
    attempts = Column(BIGINT, nullable=False, server_default="0")
    next_try_at = Column(DATETIME2(precision=0), nullable=False, server_default=text("SYSUTCDATETIME()"))
