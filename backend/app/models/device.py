"""Table dbo.device: one physical device. Device 1 (WATER_TESTER) is the ESP32 robot that tests water
at a site. Device 2 (PURIFIER_MONITOR) sits on a family's purifier and reports how it is running.

Rules: A water tester must have a site; a purifier monitor may have a site or may leave it NULL.
Only WATER_TESTER may upload tests, and only PURIFIER_MONITOR may be installed on a purifier
(triggers).
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class Device(Base):
    __tablename__ = "device"
    __table_args__ = {"schema": "dbo"}

    device_id = Column(VARCHAR(20), primary_key=True)
    site_id = Column(BIGINT, ForeignKey("dbo.site.site_id"))
    key_ref = Column(VARCHAR(60), nullable=False)
    status = Column(VARCHAR(64), nullable=False, server_default="ACTIVE")
    firmware_version = Column(VARCHAR(20), nullable=False)
    device_type = Column(VARCHAR(64), nullable=False, server_default="WATER_TESTER")
