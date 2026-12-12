"""Baseline: the database as built by SQLServer_V001.sql to SQLServer_V004.sql

Revision ID: 0004_baseline
Revises: (none, this is the first revision)

Our database was designed first, as four SQL Server scripts in sqlserver/migrations/.
They create the database itself, use their own transactions, and hold 80 triggers,
so they are run in SSMS (or sqlcmd), not by Alembic.

This revision does not change anything. It only marks the starting point, so that Alembic knows
V001 to V004 are already in the database. Every change after this is a new Alembic migration.

How to use it (once per database):
  1. Run V001, V002, V003 and V004 in SSMS, in that order.
  2. In the backend folder:  python -m alembic stamp 0004_baseline
  3. Check:                  python -m alembic current      ->  0004_baseline (head)
"""
import sqlalchemy as sa
from alembic import context, op

revision = "0004_baseline"
down_revision = None
branch_labels = None
depends_on = None


def upgrade():
    if context.is_offline_mode():
        return    # "python -m alembic upgrade head --sql" only prints SQL; there is nothing to check
    # Stop with a clear message if the tables are not there yet.
    inspector = sa.inspect(op.get_bind())
    if not inspector.has_table("test", schema="dbo"):
        raise RuntimeError(
            "The tables are missing. Run sqlserver/migrations/SQLServer_V001.sql to V004.sql in SSMS first, "
            "then run:  python -m alembic stamp 0004_baseline"
        )


def downgrade():
    raise RuntimeError("The baseline cannot be undone. To start again, drop the database and run V001 to V004.")
