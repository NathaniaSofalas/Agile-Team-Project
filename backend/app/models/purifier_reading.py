"""Table dbo.purifier_reading: one value from a purifier monitor event: flow rate, total runtime hours
or UV lamp electrical state. NEW in v2.1.

Rules: Append-only. The same event and metric can't be stored twice (protects against repeated
uploads). A valid reading must have a value.
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, BIT, DATETIME2, DECIMAL, VARCHAR

from app.db.base import Base


class PurifierReading(Base):
    __tablename__ = "purifier_reading"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    reading_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    installation_id = Column(BIGINT, ForeignKey("dbo.purifier_installation.installation_id"), nullable=False)
    device_event_id = Column(VARCHAR(64), nullable=False)
    metric_code = Column(VARCHAR(40), nullable=False)
    numeric_value = Column(DECIMAL(14, 4))
    state_value = Column(VARCHAR(40))
    unit = Column(VARCHAR(32))
    valid = Column(BIT, nullable=False)
    device_time = Column(DATETIME2(precision=6), nullable=False)
    received_at = Column(DATETIME2(precision=6), nullable=False, server_default=text("SYSUTCDATETIME()"))
