"""Table dbo.delivery: one attempt to deliver a notice by push notification or SMS (Could feature).

Rules: Several attempts per notice are possible. Never put test values or health details in an SMS:
just tell the family to check the app or contact the technician.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, TINYINT, VARCHAR

from app.db.base import Base


class Delivery(Base):
    __tablename__ = "delivery"
    __table_args__ = {"schema": "dbo"}

    delivery_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    notice_id = Column(BIGINT, ForeignKey("dbo.notice.notice_id"), nullable=False)
    channel = Column(VARCHAR(64), nullable=False)
    status = Column(VARCHAR(64), nullable=False, server_default="QUEUED")
    attempts = Column(TINYINT, nullable=False, server_default="0")
