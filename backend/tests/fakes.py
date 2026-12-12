"""Fakes used by the tests, so no test needs SQL Server."""
from app.core.security import make_token


class FakeSession:
    """Stands in for the SQLAlchemy session.

    If code reaches the real session, the test fails with a clear message. That means the test
    forgot to replace a repository method, or a service is using the session directly.
    """

    def __getattr__(self, name):
        raise AssertionError(f"The test reached the database (session.{name}). Replace the repository method.")


def auth_header(role="HOUSEHOLD", user_id=6, household_id=1) -> dict:
    """An Authorization header with a real login token for this role."""
    if role != "HOUSEHOLD":
        household_id = None
    token = make_token(user_id, role, household_id)
    return {"Authorization": f"Bearer {token}"}


def do_nothing(*args, **kwargs):
    """Use this to replace a method whose result the test does not care about (e.g. the audit log)."""
    return None
