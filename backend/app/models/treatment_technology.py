"""Table dbo.treatment_technology: one kind of treatment, by category, never a brand: filtration, iron
removal, softening, reverse osmosis (RO) or disinfection.

Rules: The name, limitations and upkeep text are message keys, so they are translated and reviewed
like all other text.
"""
from sqlalchemy import Column, ForeignKey
from sqlalchemy.dialects.mssql import BIGINT, BIT, TINYINT, VARCHAR

from app.db.base import Base


class TreatmentTechnology(Base):
    __tablename__ = "treatment_technology"
    # This table has triggers, so SQL Server does not allow OUTPUT INSERTED.
    # implicit_returning=False makes SQLAlchemy use SCOPE_IDENTITY() instead.
    __table_args__ = {"schema": "dbo", "implicit_returning": False}

    technology_id = Column(BIGINT, primary_key=True)  # IDENTITY: SQL Server gives the number
    treatment_set_version = Column(BIGINT, ForeignKey("dbo.treatment_set.version"), nullable=False)
    category = Column(VARCHAR(64), nullable=False)
    install_order = Column(TINYINT, nullable=False)
    needs_power = Column(BIT, nullable=False)
    upkeep_level = Column(VARCHAR(64), nullable=False)
    name_key = Column(VARCHAR(60), nullable=False)
    limitation_key = Column(VARCHAR(60), nullable=False)
    upkeep_key = Column(VARCHAR(60), nullable=False)
