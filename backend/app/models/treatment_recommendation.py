"""Table dbo.treatment_recommendation: one treatment item shown to the family for one assessment, at
most three, ranked.

Rules: Rank 1 to 3, unique per assessment. RECOMMEND needs a technology. Comes from the same
treatment set as the assessment. Append-only.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, TINYINT, VARCHAR

from app.db.base import Base


class TreatmentRecommendation(Base):
    __tablename__ = "treatment_recommendation"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    recommendation_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    assessment_id = Column(BIGINT, ForeignKey("dbo.assessment.assessment_id"), nullable=False)
    rank = Column(TINYINT, nullable=False)
    status = Column(VARCHAR(64), nullable=False)
    technology_id = Column(BIGINT, ForeignKey("dbo.treatment_technology.technology_id"))
    rule_id = Column(BIGINT, ForeignKey("dbo.recommendation_rule.rule_id"), nullable=False)
    caution_key = Column(VARCHAR(60))
