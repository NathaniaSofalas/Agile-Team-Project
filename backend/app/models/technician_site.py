"""Table dbo.technician_site: a link saying which technician works at which site.

Rules: Many-to-many: one technician can cover several sites and one site can have several
technicians.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT

from app.db.base import Base


class TechnicianSite(Base):
    __tablename__ = "technician_site"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    user_id = Column(BIGINT, ForeignKey("dbo.user_account.user_id"), primary_key=True)
    site_id = Column(BIGINT, ForeignKey("dbo.site.site_id"), primary_key=True)
