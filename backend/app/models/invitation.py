"""Table dbo.invitation: a one-time code a technician gives to a family so a family member can create
an account.

Rules: Only the SHA-256 of the code is stored. A code works once (used_at) and only until
expires_at. The API must set used_at in a single UPDATE ... WHERE used_at IS NULL.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, CHAR, DATETIME2

from app.db.base import Base


class Invitation(Base):
    __tablename__ = "invitation"
    __table_args__ = {"schema": "dbo"}

    invitation_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    household_id = Column(BIGINT, ForeignKey("dbo.household.household_id"), nullable=False)
    code_verifier = Column(CHAR(64), nullable=False)
    expires_at = Column(DATETIME2(precision=0), nullable=False)
    used_at = Column(DATETIME2(precision=0))
    issued_by = Column(BIGINT, ForeignKey("dbo.user_account.user_id"), nullable=False)
