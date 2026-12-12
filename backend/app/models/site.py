"""Table dbo.site: a village or area where the team goes to test water, for example Nallur East or
Chunnakam.

Rules: A site is a place, not a person or a family. Deleting a site that has robots or tests is
blocked by foreign keys.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class Site(Base):
    __tablename__ = "site"
    __table_args__ = {"schema": "dbo"}

    site_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    name = Column(VARCHAR(80), nullable=False)
    district = Column(VARCHAR(40), nullable=False)
