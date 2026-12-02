"""Table dbo.assessment: one judgement of one test using a specific rule set, message set and treatment
set.

Rules: Append-only. Results: NOT_ASSESSED, MEASUREMENT_FAILED, OUTSIDE_LIMIT, LIMITED_SCREENING,
ALL_EVALUATED_TESTS_WITHIN_LIMITS. Never 'safe'. A REASSESSMENT must name the assessment it
supersedes.
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, BIT, DATETIME2, VARCHAR

from app.db.base import Base


class Assessment(Base):
    __tablename__ = "assessment"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    assessment_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    test_id = Column(VARCHAR(40), ForeignKey("dbo.test.test_id"), nullable=False)
    kind = Column(VARCHAR(64), nullable=False)
    assessed = Column(BIT, nullable=False)
    result_state = Column(VARCHAR(64), nullable=False)
    rule_set_version = Column(BIGINT, ForeignKey("dbo.rule_set.version"))
    message_set_version = Column(BIGINT, ForeignKey("dbo.message_set.version"))
    treatment_set_version = Column(BIGINT, ForeignKey("dbo.treatment_set.version"))
    supersedes_id = Column(BIGINT, ForeignKey("dbo.assessment.assessment_id"))
    created_at = Column(DATETIME2(precision=6), nullable=False, server_default=text("SYSUTCDATETIME()"))
