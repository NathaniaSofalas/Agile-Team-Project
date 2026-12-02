"""Table dbo.device_nonce: every one-time random value (nonce) a device has used in a signed request.

Rules: Check the signature first, then insert the nonce. Also reject requests whose timestamp is
more than about 5 minutes off. Rows older than a day can be deleted.
"""
from sqlalchemy import Column, ForeignKey, text
from sqlalchemy.dialects.mssql import CHAR, DATETIME2, VARCHAR

from app.db.base import Base


class DeviceNonce(Base):
    __tablename__ = "device_nonce"
    __table_args__ = {"schema": "dbo"}

    device_id = Column(VARCHAR(20), ForeignKey("dbo.device.device_id"), primary_key=True)
    nonce = Column(CHAR(32), primary_key=True)
    seen_at = Column(DATETIME2(precision=6), nullable=False, server_default=text("SYSUTCDATETIME()"))
