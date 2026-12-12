"""Table dbo.treatment_answer: a family's answer to one planning question, for one of their tests.

Rules: One answer per question per family-test link and treatment set. A changed answer updates the
row; the answer must be one of the question's options.
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class TreatmentAnswer(Base):
    __tablename__ = "treatment_answer"
    __table_args__ = {"schema": "dbo"}

    answer_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    household_test_id = Column(BIGINT, ForeignKey("dbo.household_test.household_test_id"), nullable=False)
    treatment_set_version = Column(BIGINT, nullable=False)
    question_key = Column(VARCHAR(60), nullable=False)
    answer = Column(VARCHAR(120), nullable=False)
    answered_at = Column(DATETIME2(precision=0), nullable=False, server_default=text("SYSUTCDATETIME()"))
