"""Table dbo.recommendation_rule: when to suggest a technology: for this finding, source and use,
suggest this category, at this rank, with this minimum evidence.

Rules: The technology must belong to the same treatment set as the rule. technology_id NULL means a
confirm-first-only rule.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, TINYINT, VARCHAR

from app.db.base import Base


class RecommendationRule(Base):
    __tablename__ = "recommendation_rule"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    rule_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    treatment_set_version = Column(BIGINT, ForeignKey("dbo.treatment_set.version"), nullable=False)
    finding_code = Column(VARCHAR(40), nullable=False)
    source_type = Column(VARCHAR(64), nullable=False, server_default="ANY")
    intended_use = Column(VARCHAR(64), nullable=False, server_default="ANY")
    min_evidence = Column(VARCHAR(64), nullable=False, server_default="LAB_VERIFIED")
    technology_id = Column(BIGINT)
    rank = Column(TINYINT, nullable=False)
    source_ref_id = Column(BIGINT, ForeignKey("dbo.source_reference.source_ref_id"), nullable=False)
