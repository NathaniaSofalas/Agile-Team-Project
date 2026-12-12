"""Table dbo.lab_sample: one bottle of water taken from a test's source and sent to a laboratory.

Rules: The label is written on the bottle. Insert-only. A sample older than
rule_set.lab_max_age_days is not used as evidence.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class LabSample(Base):
    __tablename__ = "lab_sample"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    sample_label = Column(VARCHAR(24), primary_key=True)
    test_id = Column(VARCHAR(40), ForeignKey("dbo.test.test_id"), nullable=False)
    collected_by = Column(BIGINT, ForeignKey("dbo.user_account.user_id"), nullable=False)
    collected_at = Column(DATETIME2(precision=0), nullable=False)
