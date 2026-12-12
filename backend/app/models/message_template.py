"""Table dbo.message_template: one sentence in one language, identified by a message key, for example
GUIDE_PH_HIGH in Tamil.

Rules: Each key should have ta, si and en rows. Fall back to English with a logged warning if a
language is missing, and never show a blank.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, NVARCHAR, VARCHAR

from app.db.base import Base


class MessageTemplate(Base):
    __tablename__ = "message_template"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    message_set_version = Column(BIGINT, ForeignKey("dbo.message_set.version"), primary_key=True)
    message_key = Column(VARCHAR(60), primary_key=True)
    language = Column(VARCHAR(64), primary_key=True)
    text = Column(NVARCHAR(None), nullable=False)
