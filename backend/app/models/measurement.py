"""Table dbo.measurement: one reading from a test, e.g. pH 7.9 or EC 1850 µS/cm, with how it was
obtained.

Rules: Insert-only. A failed reading is stored with valid = 0 and no value, not skipped. A DERIVED
reading must point at a reading of the same test. Since V004 a measured reading must name its probe,
its calibration must be for the same parameter and probe, and its unit must be the canonical unit.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, BIT, DECIMAL, VARCHAR

from app.db.base import Base


class Measurement(Base):
    __tablename__ = "measurement"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    measurement_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    test_id = Column(VARCHAR(40), ForeignKey("dbo.test.test_id"), nullable=False)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), nullable=False)
    value = Column(DECIMAL(10, 3))
    unit = Column(VARCHAR(32), nullable=False)
    valid = Column(BIT, nullable=False)
    temp_c = Column(DECIMAL(5, 2))
    measurement_method = Column(VARCHAR(24), nullable=False, server_default="DIRECT")
    probe_id = Column(BIGINT)
    calibration_id = Column(BIGINT, ForeignKey("dbo.calibration.calibration_id"))
    derived_from_measurement_id = Column(BIGINT)
    derivation_version = Column(VARCHAR(30))
