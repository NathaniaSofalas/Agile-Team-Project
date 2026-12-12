"""Table dbo.device_package: which rule package was installed on which robot, and when.

Rules: Rows are added, never changed. The latest row per device is its current package.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class DevicePackage(Base):
    __tablename__ = "device_package"
    __table_args__ = {"schema": "dbo"}

    device_id = Column(VARCHAR(20), ForeignKey("dbo.device.device_id"), primary_key=True)
    package_id = Column(BIGINT, ForeignKey("dbo.rule_package.package_id"), primary_key=True)
    installed_at = Column(DATETIME2(precision=0), nullable=False)
