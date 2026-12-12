"""Table dbo.probe_capability: what each probe can report, and whether it measures it (DIRECT) or it is
calculated from the probe's reading (DERIVED). NEW in v2.1.

Rules: A reading is refused if its probe has no capability row for that parameter. The API should
also check that the reading's method matches output_mode.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class ProbeCapability(Base):
    __tablename__ = "probe_capability"
    __table_args__ = {"schema": "dbo"}

    probe_id = Column(BIGINT, ForeignKey("dbo.sensor_probe.probe_id"), primary_key=True)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), primary_key=True)
    output_mode = Column(VARCHAR(24), nullable=False)
