"""Table dbo.treatment_item_finding: which findings one treatment item covers.

Rules: The finding must belong to the same assessment as the item, enforced by composite foreign
keys. Append-only.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class TreatmentItemFinding(Base):
    __tablename__ = "treatment_item_finding"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    recommendation_id = Column(BIGINT, primary_key=True)
    assessment_id = Column(BIGINT, nullable=False)
    finding_code = Column(VARCHAR(40), primary_key=True)
