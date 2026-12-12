"""The connection to SQL Server, and the session each request uses.

One request = one session = one transaction:
  * if the request finishes without an error, everything it changed is saved (commit), and
  * if anything fails (an AppError, a trigger, a bug), nothing is saved (rollback).

Repositories never commit. Only get_session() does, once, at the end of the request.
"""
from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from sqlalchemy.orm import sessionmaker

from app.core.config import get_settings

settings = get_settings()

# mssql+pyodbc = SQL Server through the ODBC driver. The connection details come from .env.
database_url = URL.create("mssql+pyodbc", query={"odbc_connect": settings.odbc_connection_string()})

# The engine keeps a few connections open and reuses them.
# pool_pre_ping checks a connection still works before using it (SQL Server may have restarted).
engine = create_engine(database_url, pool_pre_ping=True)

# SessionLocal() makes a new session.
# expire_on_commit=False: objects can still be read after the commit (for example to build the reply).
SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)


def get_session():
    """Give one request its session. Commit at the end if all went well, roll back if anything failed."""
    with SessionLocal.begin() as session:
        yield session
