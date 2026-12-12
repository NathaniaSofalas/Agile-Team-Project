"""The Base class. Every entity model in app/models/ is written as  class Household(Base): ..."""
from sqlalchemy.orm import DeclarativeBase


class Base(DeclarativeBase):
    pass
