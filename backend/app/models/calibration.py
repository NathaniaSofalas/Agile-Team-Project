"""Table dbo.calibration: one calibration of one probe: the technician checks it against standard
solutions of known value and the robot stores a correction.

Rules: The true values come from certified buffer bottles, not from guesswork. Each new calibration
must name its probe (V004). Calibrations are append-only: never edited or deleted, a new one is
recorded instead (V004). The backend should still flag readings taken after due_at.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, NVARCHAR, VARCHAR

from app.db.base import Base


class Calibration(Base):
    __tablename__ = "calibration"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    calibration_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    device_id = Column(VARCHAR(20), ForeignKey("dbo.device.device_id"), nullable=False)
    technician_id = Column(BIGINT, ForeignKey("dbo.user_account.user_id"), nullable=False)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), nullable=False)
    points = Column(NVARCHAR(None), nullable=False)
    done_at = Column(DATETIME2(precision=0), nullable=False)
    due_at = Column(DATETIME2(precision=0), nullable=False)
    probe_id = Column(BIGINT, ForeignKey("dbo.sensor_probe.probe_id"), nullable=False)
