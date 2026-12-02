"""Table dbo.purifier_alert: one alert about one purifier installation, such as UV_FAULT,
FILTER_SERVICE_DUE or SENSOR_INVALID_READING. NEW in v2.1.

Rules: Status only moves forward: OPEN → ACKNOWLEDGED → RESOLVED, and RESOLVED needs resolved_at.
The trigger reading must be from the same installation. Never deleted.
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class PurifierAlert(Base):
    __tablename__ = "purifier_alert"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    alert_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    installation_id = Column(BIGINT, ForeignKey("dbo.purifier_installation.installation_id"), nullable=False)
    trigger_reading_id = Column(BIGINT)
    alert_type = Column(VARCHAR(40), nullable=False)
    status = Column(VARCHAR(24), nullable=False, server_default="OPEN")
    dedupe_key = Column(VARCHAR(80), nullable=False)
    created_at = Column(DATETIME2(precision=6), nullable=False, server_default=text("SYSUTCDATETIME()"))
    resolved_at = Column(DATETIME2(precision=6))
