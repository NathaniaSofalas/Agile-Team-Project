"""Table dbo.treatment_capability: what one technology does to one parameter: REMOVES, REDUCES or
NO_EFFECT, with the evidence source.

Rules: One row per technology and parameter. A claim without a source_ref_id is refused.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, VARCHAR

from app.db.base import Base


class TreatmentCapability(Base):
    __tablename__ = "treatment_capability"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    technology_id = Column(BIGINT, ForeignKey("dbo.treatment_technology.technology_id"), primary_key=True)
    parameter = Column(VARCHAR(24), ForeignKey("dbo.parameter_definition.parameter_code"), primary_key=True)
    effect = Column(VARCHAR(64), nullable=False)
    prerequisite_key = Column(VARCHAR(60))
    source_ref_id = Column(BIGINT, ForeignKey("dbo.source_reference.source_ref_id"), nullable=False)
