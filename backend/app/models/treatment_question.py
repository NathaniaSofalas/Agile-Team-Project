"""Table dbo.treatment_question: one approved planning question asked to the family, such as 'Do you
have mains power?' or 'What budget?'.

Rules: Questions belong to a treatment set and are locked once it is published. Question text is a
message key.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, NVARCHAR, VARCHAR

from app.db.base import Base


class TreatmentQuestion(Base):
    __tablename__ = "treatment_question"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    treatment_set_version = Column(BIGINT, ForeignKey("dbo.treatment_set.version"), primary_key=True)
    question_key = Column(VARCHAR(60), primary_key=True)
    answer_type = Column(VARCHAR(64), nullable=False)
    options = Column(NVARCHAR(None))
    use_for = Column(VARCHAR(64), nullable=False)
