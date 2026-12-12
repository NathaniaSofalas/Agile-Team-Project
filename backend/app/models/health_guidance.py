"""Table dbo.health_guidance: which approved message to show for which finding, and for which source
and use.

Rules: Belongs to a message set and is locked when the set is published. The same finding can get
different advice for DRINKING and DOMESTIC use.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class HealthGuidance(Base):
    __tablename__ = "health_guidance"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    guidance_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    message_set_version = Column(BIGINT, ForeignKey("dbo.message_set.version"), nullable=False)
    finding_code = Column(VARCHAR(40), nullable=False)
    source_type = Column(VARCHAR(64), nullable=False, server_default="ANY")
    intended_use = Column(VARCHAR(64), nullable=False, server_default="ANY")
    guidance_key = Column(VARCHAR(60), nullable=False)
    source_ref_id = Column(BIGINT, ForeignKey("dbo.source_reference.source_ref_id"), nullable=False)
