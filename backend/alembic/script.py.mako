"""${message}

Revision ID: ${up_revision}
Revises: ${down_revision | comma,n}
Created: ${create_date}

Before you apply this file:
  1. Read every line. Autogenerate is a helper, not an expert.
  2. Add by hand what it cannot see: CHECK constraints, triggers, filtered indexes (op.execute).
  3. Make sure downgrade() undoes upgrade().
"""
from alembic import op
import sqlalchemy as sa
${imports if imports else ""}

revision = ${repr(up_revision)}
down_revision = ${repr(down_revision)}
branch_labels = ${repr(branch_labels)}
depends_on = ${repr(depends_on)}


def upgrade():
    ${upgrades if upgrades else "pass"}


def downgrade():
    ${downgrades if downgrades else "pass"}
