"""Shared test set-up.

These tests need NO database. get_session is replaced by a fake session, and each test replaces
the repository methods it needs with small fake functions (see tests/fakes.py).
What the database itself does (triggers, constraints) is proven by
sqlserver/queries/SQLServer_Proof_Queries.sql.
"""
import pytest
from fastapi.testclient import TestClient

from app.db.session import get_session
from app.main import app
from tests.fakes import FakeSession


def fake_get_session():
    yield FakeSession()


@pytest.fixture
def client():
    app.dependency_overrides[get_session] = fake_get_session
    yield TestClient(app)
    app.dependency_overrides.clear()
