"""Table dbo.finding: one problem found in one assessment, e.g. PH_HIGH or TDS_HIGH, with the value,
the limit and how strong the evidence is.

Rules: The rule must come from the assessment's own rule set, and the finding type must match the
rule type. SUPPORT_ONLY rules never create findings. Append-only.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DECIMAL, VARCHAR

from app.db.base import Base


class Finding(Base):
    __tablename__ = "finding"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    assessment_id = Column(BIGINT, ForeignKey("dbo.assessment.assessment_id"), primary_key=True)
    finding_code = Column(VARCHAR(40), primary_key=True)
    rule_limit_id = Column(BIGINT, ForeignKey("dbo.rule_limit.rule_limit_id"), nullable=False)
    finding_type = Column(VARCHAR(64), nullable=False)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), nullable=False)
    observed_value = Column(DECIMAL(12, 4))
    limit_value = Column(DECIMAL(12, 4))
    evidence_status = Column(VARCHAR(64), nullable=False)
    evidence_source = Column(VARCHAR(64), nullable=False)
