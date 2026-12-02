"""HTTP tests: status codes, the error shape, and role checks."""
from app.core.security import hash_pin
from app.models import Household, UserAccount
from app.repositories.audit_repo import AuditRepository
from app.repositories.device_repo import DeviceRepository
from app.repositories.household_repo import HouseholdRepository
from app.repositories.user_repo import UserRepository
from tests.fakes import auth_header, do_nothing


def make_user() -> UserAccount:
    """A family user whose PIN is 246810."""
    return UserAccount(user_id=6, username="family.nallur12", role="HOUSEHOLD", pin_hash=hash_pin("246810"),
                       failed_count=0, locked_until=None, household_id=1)


def test_health(client):
    response = client.get("/api/v1/health")
    assert response.json() == {"status": "ok"}


def test_openapi_lists_every_group(client):
    paths = client.get("/openapi.json").json()["paths"]
    for path in ["/api/v1/auth/login", "/api/v1/me/tests", "/api/v1/device/tests", "/api/v1/lab/results",
                 "/api/v1/tech/invitations", "/api/v1/tech/households", "/api/v1/admin/rule-sets"]:
        assert path in paths


def test_login_ok(client, monkeypatch):
    user = make_user()

    def fake_by_username(self, username):
        return user

    monkeypatch.setattr(UserRepository, "by_username", fake_by_username)
    monkeypatch.setattr(AuditRepository, "log", do_nothing)

    response = client.post("/api/v1/auth/login", json={"username": "family.nallur12", "pin": "246810"})

    assert response.status_code == 200
    assert response.json()["user"]["household_id"] == 1
    assert response.json()["access_token"]


def test_wrong_pin_is_counted_and_uses_the_error_shape(client, monkeypatch):
    user = make_user()

    def fake_by_username(self, username):
        return user

    monkeypatch.setattr(UserRepository, "by_username", fake_by_username)

    response = client.post("/api/v1/auth/login", json={"username": "family.nallur12", "pin": "000000"})

    assert response.status_code == 401
    assert response.json() == {"error": {"code": "LOGIN_FAILED", "message": "Wrong username or PIN.", "field": None}}
    assert user.failed_count == 1


def test_validation_error_shape(client):
    response = client.post("/api/v1/auth/login", json={"username": "x"})
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "VALIDATION_FAILED"


def test_family_endpoint_needs_login(client):
    response = client.get("/api/v1/me/tests")
    assert response.json()["error"]["code"] == "UNAUTHENTICATED"


def test_technician_cannot_use_family_endpoints(client):
    response = client.get("/api/v1/me/tests", headers=auth_header(role="TECHNICIAN", user_id=1))
    assert response.status_code == 403
    assert response.json()["error"]["code"] == "FORBIDDEN"


def test_family_gets_404_for_a_test_that_is_not_theirs(client, monkeypatch):
    def fake_owns(self, household_id, test_id):
        return False

    monkeypatch.setattr(HouseholdRepository, "owns", fake_owns)

    response = client.get("/api/v1/me/tests/WT-1002", headers=auth_header())

    assert response.status_code == 404
    assert response.json()["error"]["code"] == "NOT_FOUND"


def test_family_cannot_verify_lab_results(client):
    response = client.post("/api/v1/lab/results/6/verify", headers=auth_header())
    assert response.status_code == 403


def test_family_cannot_add_households(client):
    response = client.post("/api/v1/tech/households", json={"label": "Nallur house 14"}, headers=auth_header())
    assert response.status_code == 403


def test_technician_adds_household(client, monkeypatch):
    def fake_add(self, label, contact_phone):
        return Household(household_id=6, label=label, contact_phone=contact_phone)

    monkeypatch.setattr(HouseholdRepository, "add", fake_add)
    monkeypatch.setattr(AuditRepository, "log", do_nothing)

    response = client.post("/api/v1/tech/households", json={"label": "Nallur house 14"},
                           headers=auth_header(role="TECHNICIAN", user_id=1))

    assert response.status_code == 201
    assert response.json() == {"household_id": 6, "label": "Nallur house 14"}


def test_unbuilt_endpoint_says_so(client):
    response = client.get("/api/v1/admin/users", headers=auth_header(role="ADMIN", user_id=5))
    assert response.status_code == 501
    assert response.json()["error"]["code"] == "NOT_IMPLEMENTED"


def test_device_upload_without_signature_is_refused(client, monkeypatch):
    def fake_get(self, device_id):
        return None

    monkeypatch.setattr(DeviceRepository, "get", fake_get)
    body = {"test_id": "WT-9001", "device_time": "2026-11-30T05:00:00Z", "source_type": "WELL",
            "intended_use": "DRINKING", "claim_code_verifier": "0" * 64, "claim_expires_at": "2026-12-07T05:00:00Z",
            "measurements": [{"parameter": "PH", "value": 7.1, "unit": "pH", "probe_label": "PH-01"}]}

    response = client.post("/api/v1/device/tests", json=body)

    assert response.status_code == 401
    assert response.json()["error"]["code"] == "DEVICE_SIGNATURE"
