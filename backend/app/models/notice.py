"""Table dbo.notice: one message to a family that something needs their attention: a new result, an
updated result, a retest, or a purifier alert.

Rules: A notice is about exactly one test or one purifier alert, never both. PURIFIER_ALERT notices
must point at an alert (CHECK constraints).
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class Notice(Base):
    __tablename__ = "notice"
    __table_args__ = {"schema": "dbo"}

    notice_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    household_id = Column(BIGINT, ForeignKey("dbo.household.household_id"), nullable=False)
    test_id = Column(VARCHAR(40), ForeignKey("dbo.test.test_id"))
    event = Column(VARCHAR(64), nullable=False)
    created_at = Column(DATETIME2(precision=0), nullable=False, server_default=text("SYSUTCDATETIME()"))
    read_at = Column(DATETIME2(precision=0))
    purifier_alert_id = Column(BIGINT, ForeignKey("dbo.purifier_alert.alert_id"))
