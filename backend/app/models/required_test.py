"""Table dbo.required_test: the parameters that must have a result before the system may say a source
is within limits.

Rules: Only valid robot readings or VERIFIED, recent lab results count. The well/tap difference in
the sample data is a team assumption, not from SLS 614 (which treats all drinking water the same).
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class RequiredTest(Base):
    __tablename__ = "required_test"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    required_test_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    rule_set_version = Column(BIGINT, ForeignKey("dbo.rule_set.version"), nullable=False)
    source_type = Column(VARCHAR(64), nullable=False, server_default="ANY")
    intended_use = Column(VARCHAR(64), nullable=False, server_default="ANY")
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), nullable=False)
