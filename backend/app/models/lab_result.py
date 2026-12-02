"""Table dbo.lab_result: one lab answer for one parameter of one sample, as a version that goes through
review.

Rules: SUBMITTED → VALIDATING → PENDING_REVIEW → VERIFIED (or RETURNED with a note). verified_by
must differ from submitted_by. Only one current version per sample and parameter. Only VERIFIED
results count as evidence. Since V004 a result can only be VERIFIED in the canonical unit.
"""
from sqlalchemy import Column, Computed, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, BIT, DATETIME2, DECIMAL, VARCHAR

from app.db.base import Base


class LabResult(Base):
    __tablename__ = "lab_result"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    lab_result_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    sample_label = Column(VARCHAR(24), ForeignKey("dbo.lab_sample.sample_label"), nullable=False)
    supersedes_id = Column(BIGINT, ForeignKey("dbo.lab_result.lab_result_id"))
    version = Column(BIGINT, nullable=False, server_default="1")
    is_current = Column(BIT, nullable=False, server_default="1")
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), nullable=False)
    # computed by SQL Server from other columns: read it, never set it
    current_key = Column(
        VARCHAR(200),
        Computed("(CASE WHEN is_current = 1 THEN CONCAT(sample_label, '|', parameter) END)", persisted=True),
    )
    value = Column(DECIMAL(12, 4))
    not_detected = Column(BIT)
    detection_limit = Column(DECIMAL(12, 4))
    unit = Column(VARCHAR(32), nullable=False)
    method = Column(VARCHAR(60), nullable=False)
    lab_name = Column(VARCHAR(80), nullable=False)
    report_ref = Column(VARCHAR(40), nullable=False)
    state = Column(VARCHAR(64), nullable=False, server_default="SUBMITTED")
    submitted_by = Column(BIGINT, ForeignKey("dbo.user_account.user_id"), nullable=False)
    verified_by = Column(BIGINT, ForeignKey("dbo.user_account.user_id"))
    verified_at = Column(DATETIME2(precision=0))
    review_note = Column(VARCHAR(300))
    correction_reason = Column(VARCHAR(300))
