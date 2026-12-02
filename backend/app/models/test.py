"""Table dbo.test: one water test run by the robot: one sample from one source at one moment.

Rules: test_id comes from the robot. Tests are never edited or deleted. content_hash blocks
duplicate uploads. Only a hash of the claim code is stored. water_source_id can be set once.

The class is called WaterTest, not Test, so pytest never mistakes it for a test.
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, BIT, CHAR, DATETIME2, VARCHAR

from app.db.base import Base


class WaterTest(Base):
    __tablename__ = "test"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    test_id = Column(VARCHAR(40), primary_key=True)
    device_id = Column(VARCHAR(20), ForeignKey("dbo.device.device_id"), nullable=False)
    source_type = Column(VARCHAR(64), nullable=False)
    intended_use = Column(VARCHAR(64), nullable=False)
    language = Column(VARCHAR(64), nullable=False, server_default="ta")
    device_time = Column(DATETIME2(precision=6), nullable=False)
    received_at = Column(DATETIME2(precision=6), nullable=False, server_default=text("SYSUTCDATETIME()"))
    offline = Column(BIT, nullable=False, server_default="0")
    content_hash = Column(CHAR(64), nullable=False)
    claim_code_verifier = Column(CHAR(64), nullable=False)
    claim_expires_at = Column(DATETIME2(precision=0), nullable=False)
    claimed_at = Column(DATETIME2(precision=0))
    water_source_id = Column(BIGINT, ForeignKey("dbo.water_source.water_source_id"))
