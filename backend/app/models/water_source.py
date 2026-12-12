"""Table dbo.water_source: one well or tap that gets tested. NEW in v2.1.

Rules: A test linked to a source must have the same source_type (WELL or TAP). Latitude and
longitude come together or not at all. Only store exact coordinates for public wells, not private
homes. It must belong to a site or a household (V004).
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, BIT, DECIMAL, VARCHAR

from app.db.base import Base


class WaterSource(Base):
    __tablename__ = "water_source"
    __table_args__ = {"schema": "dbo"}

    water_source_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    site_id = Column(BIGINT, ForeignKey("dbo.site.site_id"))
    household_id = Column(BIGINT, ForeignKey("dbo.household.household_id"))
    label = Column(VARCHAR(80), nullable=False)
    source_type = Column(VARCHAR(64), nullable=False)
    latitude = Column(DECIMAL(9, 6))
    longitude = Column(DECIMAL(9, 6))
    active = Column(BIT, nullable=False, server_default="1")
