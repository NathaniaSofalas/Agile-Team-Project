"""Table dbo.rule_package: a signed bundle of one rule set, one message set and one treatment set,
prepared for the robots.

Rules: package_id only goes up and is never reused. A robot must refuse a package that is expired,
revoked or has a bad signature.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, BIT, CHAR, DATETIME2, VARBINARY

from app.db.base import Base


class RulePackage(Base):
    __tablename__ = "rule_package"
    __table_args__ = {"schema": "dbo"}

    package_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    rule_set_version = Column(BIGINT, ForeignKey("dbo.rule_set.version"), nullable=False)
    message_set_version = Column(BIGINT, ForeignKey("dbo.message_set.version"), nullable=False)
    treatment_set_version = Column(BIGINT, ForeignKey("dbo.treatment_set.version"))
    sha256 = Column(CHAR(64), nullable=False)
    signature = Column(VARBINARY(256), nullable=False)
    issued_at = Column(DATETIME2(precision=0), nullable=False)
    expires_at = Column(DATETIME2(precision=0), nullable=False)
    revoked = Column(BIT, nullable=False, server_default="0")
