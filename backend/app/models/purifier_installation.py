"""Table dbo.purifier_installation: one Device 2 monitor fitted to one family's purifier for a period
of time. NEW in v2.1.

Rules: A monitor can only have one ACTIVE installation (filtered unique index on device_id WHERE
uninstalled_at IS NULL). Close an installation with uninstalled_at, never delete it. Only
PURIFIER_MONITOR devices can be installed.
"""
from sqlalchemy import Column, Computed, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, DATETIME2, VARCHAR

from app.db.base import Base


class PurifierInstallation(Base):
    __tablename__ = "purifier_installation"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    installation_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    device_id = Column(VARCHAR(20), ForeignKey("dbo.device.device_id"), nullable=False)
    household_id = Column(BIGINT, ForeignKey("dbo.household.household_id"), nullable=False)
    purifier_label = Column(VARCHAR(80), nullable=False)
    purifier_model = Column(VARCHAR(100))
    installed_at = Column(DATETIME2(precision=6), nullable=False)
    uninstalled_at = Column(DATETIME2(precision=6))
    status = Column(VARCHAR(20), nullable=False, server_default="ACTIVE")
    # computed by SQL Server from other columns: read it, never set it
    active_key = Column(
        VARCHAR(200),
        Computed("(CASE WHEN uninstalled_at IS NULL THEN device_id END)", persisted=True),
    )
