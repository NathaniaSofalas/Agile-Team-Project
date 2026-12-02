"""Table dbo.assessment_input: one piece of evidence an assessment used: a robot reading or a lab
result.

Rules: Exactly one of measurement_id or lab_result_id is set. Only VERIFIED lab results may be used
(trigger). Append-only.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class AssessmentInput(Base):
    __tablename__ = "assessment_input"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    assessment_input_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    assessment_id = Column(BIGINT, ForeignKey("dbo.assessment.assessment_id"), nullable=False)
    evidence_type = Column(VARCHAR(64), nullable=False)
    measurement_id = Column(BIGINT, ForeignKey("dbo.measurement.measurement_id"))
    lab_result_id = Column(BIGINT, ForeignKey("dbo.lab_result.lab_result_id"))
