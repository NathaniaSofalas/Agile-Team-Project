"""Show, one line each, every difference Alembic sees between the entity models and the database.

    python -m scripts.compare_models

Use it when "python -m alembic check" says there are differences and the message is hard to read.
Nothing is changed; it only reads.
"""
from alembic.autogenerate import compare_metadata
from alembic.migration import MigrationContext
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

import app.models  # noqa: F401  (loads all 46 models)
from app.core.config import get_settings
from app.db.base import Base
from app.db.migration_rules import include_object


def describe(diff) -> str:
    """Turn one difference into a short sentence."""
    # a change to one column comes as a list of tuples, e.g. [("modify_type", schema, table, column, ...)]
    if isinstance(diff, list):
        first = diff[0]
        return f"{first[0]}: {first[2]}.{first[3]}  database={first[5]}  model={first[6]}"

    kind = diff[0]
    if kind in ("add_table", "remove_table"):
        return f"{kind}: {diff[1].name}"
    if kind in ("add_column", "remove_column"):
        return f"{kind}: {diff[2]}.{diff[3].name}"
    if kind in ("add_index", "remove_index"):
        return f"{kind}: {diff[1].name} on {diff[1].table.name}"
    return f"{kind}: {diff[1]}"


def main() -> None:
    odbc = get_settings().odbc_connection_string(for_migrations=True)
    engine = create_engine(URL.create("mssql+pyodbc", query={"odbc_connect": odbc}))
    with engine.connect() as connection:
        context = MigrationContext.configure(
            connection,
            opts={"include_object": include_object, "compare_type": True, "target_metadata": Base.metadata},
        )
        differences = compare_metadata(context, Base.metadata)

    if not differences:
        print("No differences: the models match the database.")
        return
    print(f"{len(differences)} differences:")
    for diff in differences:
        print(" ", describe(diff))


if __name__ == "__main__":
    main()
