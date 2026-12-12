"""Table dbo.household: one family whose water is tested, for example 'Nallur house 12'.

Rules: Keep personal data minimal: a label and an optional phone number for SMS. No names, ID
numbers or exact addresses.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class Household(Base):
    __tablename__ = "household"
    __table_args__ = {"schema": "dbo"}

    household_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    label = Column(VARCHAR(80), nullable=False)
    contact_phone = Column(VARCHAR(20))
