"""Table dbo.rule_limit: one limit for one parameter inside a rule set, for example 'pH 6.5 to 8.5' or
'turbidity at most 2 NTU'.

Rules: Operators: MAX, MIN, RANGE, ABSENT. 'Max 2' means 2.00 passes and 2.01 fails. Check the unit
before comparing. Every limit carries a citation saying exactly where it comes from.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DECIMAL, VARCHAR

from app.db.base import Base


class RuleLimit(Base):
    __tablename__ = "rule_limit"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    rule_limit_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    rule_set_version = Column(BIGINT, ForeignKey("dbo.rule_set.version"), nullable=False)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), nullable=False)
    source_type = Column(VARCHAR(64), nullable=False, server_default="ANY")
    intended_use = Column(VARCHAR(64), nullable=False, server_default="ANY")
    rule_type = Column(VARCHAR(64), nullable=False)
    operator = Column(VARCHAR(64), nullable=False)
    min_value = Column(DECIMAL(12, 4))
    max_value = Column(DECIMAL(12, 4))
    unit = Column(VARCHAR(32), nullable=False)
    finding_code = Column(VARCHAR(40), nullable=False)
    finding_code_low = Column(VARCHAR(40))
    citation = Column(VARCHAR(300), nullable=False)
