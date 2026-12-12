"""What Alembic may compare between the entity models and the database.

Used by alembic/env.py (for every alembic command) and by scripts/compare_models.py.
"""

# Tables Alembic must never touch: SSMS makes sysdiagrams when you draw a diagram
IGNORED_TABLES = ["sysdiagrams"]


def include_object(object, name, type_, reflected, compare_to):
    """Return True to let Alembic compare this object, False to leave it alone."""
    if type_ == "table" and name in IGNORED_TABLES:
        return False

    # Foreign keys are not compared. SQL Server reports them slightly differently from how the
    # models describe them, so Alembic would wrongly try to add all of them again.
    # When a migration needs a new foreign key, write it by hand: op.create_foreign_key(...)
    if type_ == "foreign_key_constraint":
        return False

    # Something that exists only in the database (an index, a filtered index, a unique key ...)
    # is never dropped by autogenerate. If you really want to drop something, write it by hand.
    if reflected and compare_to is None:
        return False

    # Computed columns are worked out by SQL Server; leave them alone.
    if type_ == "column" and object.computed is not None:
        return False

    return True
