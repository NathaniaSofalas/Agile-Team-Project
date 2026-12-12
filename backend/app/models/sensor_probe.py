"""Table dbo.sensor_probe: one physical probe or sensor fitted to a water tester: the pH electrode, the
conductivity (EC) cell, the turbidity module, the temperature probe or the planned colour module.
NEW in v2.1.

Rules: Labels are unique per robot, so a replacement gets a new label (PH-02). Model and serial
number stay NULL until the hardware is confirmed: never invent them. The API should accept readings
only from INSTALLED probes.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class SensorProbe(Base):
    __tablename__ = "sensor_probe"
    __table_args__ = {"schema": "dbo"}

    probe_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    device_id = Column(VARCHAR(20), ForeignKey("dbo.device.device_id"), nullable=False)
    probe_label = Column(VARCHAR(40), nullable=False)
    probe_kind = Column(VARCHAR(40))
    model = Column(VARCHAR(100))
    serial_number = Column(VARCHAR(80))
    status = Column(VARCHAR(20), nullable=False, server_default="PLANNED")
    installed_at = Column(DATETIME2(precision=6))
    removed_at = Column(DATETIME2(precision=6))
