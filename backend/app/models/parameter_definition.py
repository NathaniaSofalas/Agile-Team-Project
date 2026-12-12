"""Table dbo.parameter_definition: the master list of every water parameter the system knows: PH,
TURBIDITY, EC, TDS, COLOUR, HARDNESS, TEMPERATURE, E_COLI and so on. NEW in v2.1.

Rules: Codes are upper case and never renamed. Set active = 0 to stop new use of a code; old rows
stay valid.
"""
from sqlalchemy import Column
from sqlalchemy.dialects.mssql import BIT, VARCHAR

from app.db.base import Base


class ParameterDefinition(Base):
    __tablename__ = "parameter_definition"
    __table_args__ = {"schema": "dbo"}

    parameter_code = Column(VARCHAR(24), primary_key=True)
    display_name = Column(VARCHAR(80), nullable=False)
    canonical_unit = Column(VARCHAR(32))
    screening_role = Column(VARCHAR(16), nullable=False)
    device_target = Column(BIT, nullable=False, server_default="0")
    active = Column(BIT, nullable=False, server_default="1")
