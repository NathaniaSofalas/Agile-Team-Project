"""Table dbo.source_reference: the project's bibliography: each document the rules and advice are based
on.

Rules: When a document gets a new edition, add a new row. Don't change an existing row that
published content already uses.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIGINT, DATE, VARCHAR

from app.db.base import Base


class SourceReference(Base):
    __tablename__ = "source_reference"
    __table_args__ = {"schema": "dbo"}

    source_ref_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    citation = Column(VARCHAR(300), nullable=False)
    url = Column(VARCHAR(300))
    accessed_on = Column(DATE, nullable=False)
