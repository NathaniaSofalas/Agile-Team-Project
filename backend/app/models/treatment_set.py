"""Table dbo.treatment_set: one reviewed version of the treatment content: the technologies, what they
remove, when to suggest them and the planning questions. This is the Should feature.

Rules: Same DRAFT → PUBLISHED → RETIRED life cycle. Its content is only shown with the robot and lab
results, never instead of them.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, DATE, VARCHAR

from app.db.base import Base


class TreatmentSet(Base):
    __tablename__ = "treatment_set"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    version = Column(BIGINT, primary_key=True, autoincrement=False)  # not IDENTITY: we give the number
    status = Column(VARCHAR(64), nullable=False, server_default="DRAFT")
    approval_ref = Column(VARCHAR(60))
    review_ref = Column(VARCHAR(60))
    effective_from = Column(DATE)
