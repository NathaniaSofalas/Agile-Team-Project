"""Table dbo.household_test: a link saying a family owns, and may see, a test.

Rules: Links are never deleted. A wrong link is closed with unlinked_at and a reason, and a new one
is added. Only one active link per family and test (filtered unique index on household_id, test_id
WHERE unlinked_at IS NULL).
"""
from sqlalchemy import Column, Computed, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class HouseholdTest(Base):
    __tablename__ = "household_test"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    household_test_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    household_id = Column(BIGINT, ForeignKey("dbo.household.household_id"), nullable=False)
    test_id = Column(VARCHAR(40), ForeignKey("dbo.test.test_id"), nullable=False)
    method = Column(VARCHAR(64), nullable=False)
    linked_by = Column(BIGINT, ForeignKey("dbo.user_account.user_id"))
    linked_at = Column(DATETIME2(precision=0), nullable=False, server_default=text("SYSUTCDATETIME()"))
    unlinked_at = Column(DATETIME2(precision=0))
    unlink_reason = Column(VARCHAR(120))
    # computed by SQL Server from other columns: read it, never set it
    active_key = Column(
        VARCHAR(200),
        Computed("(CASE WHEN unlinked_at IS NULL THEN CONCAT(household_id, '|', test_id) END)", persisted=True),
    )
