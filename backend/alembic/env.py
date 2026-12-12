"""How Alembic connects to SQL Server and compares the entity models with the database.

You do not run this file yourself. Alembic runs it for every command (upgrade, revision, check ...).
"""
from alembic import context
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

import app.models  # noqa: F401  (loads all 46 models, so Alembic can see every table)
from app.core.config import get_settings
from app.db.base import Base
from app.db.migration_rules import include_object

# The entity models are what Alembic compares the database with
target_metadata = Base.metadata


def database_url() -> URL:
    """The migration login (swi_migrate) from .env. The app login cannot change tables."""
    settings = get_settings()
    odbc = settings.odbc_connection_string(for_migrations=True)
    return URL.create("mssql+pyodbc", query={"odbc_connect": odbc})


def run_migrations_offline() -> None:
    """alembic upgrade head --sql : write the SQL to the screen instead of running it."""
    context.configure(
        url=database_url(),
        target_metadata=target_metadata,
        include_object=include_object,
        literal_binds=True,
    )
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    """The normal way: connect to SQL Server and run the migrations."""
    engine = create_engine(database_url())
    with engine.connect() as connection:
        context.configure(
            connection=connection,
            target_metadata=target_metadata,
            include_object=include_object,
            compare_type=True,
        )
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
