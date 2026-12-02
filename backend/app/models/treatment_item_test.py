"""Table dbo.treatment_item_test: tests listed with a treatment item: missing tests that blocked it, or
tests to do before buying.

Rules: Copied from recommendation_rule_test at the time of the assessment, so it stays correct even
if the rules change later. Append-only.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class TreatmentItemTest(Base):
    __tablename__ = "treatment_item_test"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    recommendation_id = Column(BIGINT, ForeignKey("dbo.treatment_recommendation.recommendation_id"), primary_key=True)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), primary_key=True)
    test_role = Column(VARCHAR(64), primary_key=True)
