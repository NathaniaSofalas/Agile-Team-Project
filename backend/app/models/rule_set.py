"""Table dbo.rule_set: one version of the rule book: the complete set of limits and required tests used
to judge water.

Rules: DRAFT → PUBLISHED → RETIRED only. Once published, neither the set nor its rules can change
(triggers). Publishing needs an approval_ref. Publish the new set and retire the old one in one
transaction. V004 allows only one PUBLISHED set at a time: retire the old set first, then publish
the new one.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, DATE, INTEGER, VARCHAR

from app.db.base import Base


class RuleSet(Base):
    __tablename__ = "rule_set"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    version = Column(BIGINT, primary_key=True, autoincrement=False)  # not IDENTITY: we give the number
    status = Column(VARCHAR(64), nullable=False, server_default="DRAFT")
    approval_ref = Column(VARCHAR(60))
    effective_from = Column(DATE)
    lab_max_age_days = Column(INTEGER, nullable=False)
