"""Table dbo.user_account: one person who can log in: a family member, a technician, a lab reviewer or
an admin.

Rules: A HOUSEHOLD user must have a household_id; staff must not. The PIN is stored only as an
Argon2id hash. After repeated wrong PINs the account is locked until locked_until.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, TINYINT, VARCHAR

from app.db.base import Base


class UserAccount(Base):
    __tablename__ = "user_account"
    __table_args__ = {"schema": "dbo"}

    user_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    username = Column(VARCHAR(60), nullable=False)
    role = Column(VARCHAR(64), nullable=False)
    pin_hash = Column(VARCHAR(255), nullable=False)
    failed_count = Column(TINYINT, nullable=False, server_default="0")
    locked_until = Column(DATETIME2(precision=0))
    household_id = Column(BIGINT, ForeignKey("dbo.household.household_id"))
