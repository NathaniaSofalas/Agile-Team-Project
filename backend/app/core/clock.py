"""The current time.

SQL Server DATETIME2 columns have no time zone, so we always store UTC without time zone information.
"""
from datetime import UTC, datetime


def utc_now() -> datetime:
    """The current time in UTC, ready to store in a DATETIME2 column."""
    now = datetime.now(UTC)
    return now.replace(tzinfo=None)


def to_utc(value: datetime) -> datetime:
    """Turn a time sent by the robot (which may say +05:30 or Z) into UTC without time zone information."""
    if value.tzinfo is None:
        return value
    value = value.astimezone(UTC)
    return value.replace(tzinfo=None)
