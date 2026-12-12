"""Table dbo.message_set: one reviewed version of all the wording families read, in Tamil, Sinhala and
English.

Rules: Same life cycle as rule_set, locked once published. Before real use, every message must exist
in all three languages, checked by native speakers.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class MessageSet(Base):
    __tablename__ = "message_set"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    version = Column(BIGINT, primary_key=True, autoincrement=False)  # not IDENTITY: we give the number
    status = Column(VARCHAR(64), nullable=False, server_default="DRAFT")
    review_ref = Column(VARCHAR(60))
