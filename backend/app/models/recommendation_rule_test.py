"""Table dbo.recommendation_rule_test: tests a recommendation rule depends on, and their role:
BLOCKING, CONFIRM_FIRST or PRE_PURCHASE.

Rules: The reason text is a message key (e.g. WHY_IRON_MN_SOFTENER), so families are told why the
test matters.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class RecommendationRuleTest(Base):
    __tablename__ = "recommendation_rule_test"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    rule_id = Column(BIGINT, ForeignKey("dbo.recommendation_rule.rule_id"), primary_key=True)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), primary_key=True)
    test_role = Column(VARCHAR(64), primary_key=True)
    reason_key = Column(VARCHAR(60), nullable=False)
