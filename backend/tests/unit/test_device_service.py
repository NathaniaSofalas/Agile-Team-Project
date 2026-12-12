"""Device signature checks and the order readings are saved in. The database is replaced by fakes."""
from datetime import UTC, datetime, timedelta

import pytest

from app.core import security
from app.core.errors import AppError
from app.models import Device
from app.schemas.device import DeviceCaller, WaterTestUpload
from app.services import device_service
from app.services.device_service import DeviceService

SECRET = "cd" * 32
PATH = "/api/v1/device/tests"


class FakeDevices:
    """Stands in for DeviceRepository."""

    def __init__(self):
        self.nonces = []

    def get(self, device_id):
        return Device(device_id=device_id, device_type="WATER_TESTER", site_id=1,
                      key_ref="kv://devices/SWI-D1-0001", status="ACTIVE")

    def use_nonce(self, device_id, nonce):
        if (device_id, nonce) in self.nonces:
            raise AppError("DEVICE_REPLAY", "replay", 409)
        self.nonces.append((device_id, nonce))

    def probes_by_label(self, device_id):
        return {"PH-01": 1, "EC-01": 2, "TURB-01": 3, "TEMP-01": 4}


class FakeTests:
    """Stands in for WaterTestRepository. Remembers what was saved, in order."""

    def __init__(self):
        self.saved = []

    def get(self, test_id):
        return None

    def add(self, test):
        self.saved.append(("test", test.test_id))

    def add_measurement(self, measurement):
        measurement.measurement_id = len(self.saved) + 1      # pretend SQL Server gave it this id
        self.saved.append((measurement.parameter, measurement.derived_from_measurement_id))


class FakeAudit:
    def log(self, *args, **kwargs):
        pass


class FakeAssessmentService:
    def __init__(self, session):
        pass

    def judge(self, test_id, kind):
        return {"test_id": test_id, "result_state": "OUTSIDE_LIMIT"}


def fake_load_device_keys():
    return {"kv://devices/SWI-D1-0001": SECRET}


@pytest.fixture
def service(monkeypatch):
    monkeypatch.setattr(device_service, "load_device_keys", fake_load_device_keys)
    monkeypatch.setattr(device_service, "AssessmentService", FakeAssessmentService)
    svc = DeviceService(session=None)
    svc.devices = FakeDevices()
    svc.tests = FakeTests()
    svc.audit = FakeAudit()
    return svc


def signed_headers(body: bytes, sent_at=None, nonce="a" * 32, secret=SECRET) -> dict:
    """The headers a robot sends, signed the way the robot signs them."""
    if sent_at is None:
        sent_at = datetime.now(UTC)
    timestamp = sent_at.isoformat().replace("+00:00", "Z")
    signature = security.device_signature(secret, "POST", PATH, timestamp, nonce, body)
    return {"x-device-id": "SWI-D1-0001", "x-timestamp": timestamp, "x-nonce": nonce, "x-signature": signature}


def test_good_signature(service):
    body = b'{"a":1}'
    caller = service.authenticate("POST", PATH, signed_headers(body), body)
    assert caller.device_id == "SWI-D1-0001"
    assert caller.device_type == "WATER_TESTER"


def test_changed_body_is_refused(service):
    with pytest.raises(AppError) as error:
        service.authenticate("POST", PATH, signed_headers(b'{"a":1}'), b'{"a":2}')
    assert error.value.code == "DEVICE_SIGNATURE"


def test_wrong_key_is_refused(service):
    with pytest.raises(AppError):
        service.authenticate("POST", PATH, signed_headers(b"{}", secret="ee" * 32), b"{}")


def test_old_timestamp_is_refused(service):
    ten_minutes_ago = datetime.now(UTC) - timedelta(minutes=10)
    with pytest.raises(AppError) as error:
        service.authenticate("POST", PATH, signed_headers(b"{}", sent_at=ten_minutes_ago), b"{}")
    assert "clock" in error.value.message


def test_same_request_twice_is_refused(service):
    headers = signed_headers(b"{}")
    service.authenticate("POST", PATH, headers, b"{}")
    with pytest.raises(AppError) as error:
        service.authenticate("POST", PATH, headers, b"{}")
    assert error.value.code == "DEVICE_REPLAY"


def test_measured_readings_are_saved_before_derived_ones(service):
    now = datetime.now(UTC)
    upload = WaterTestUpload.model_validate({
        "test_id": "WT-9100", "device_time": now, "source_type": "WELL", "intended_use": "DRINKING",
        "claim_code_verifier": "0" * 64, "claim_expires_at": now + timedelta(days=7),
        "measurements": [
            {"parameter": "TDS", "value": 1202, "unit": "mg/L", "method": "DERIVED", "probe_label": "EC-01",
             "derived_from": "EC", "derivation_version": "EC_TDS_K0.65_DRAFT"},
            {"parameter": "EC", "value": 1850, "unit": "µS/cm", "probe_label": "EC-01"},
        ],
    })
    caller = DeviceCaller(device_id="SWI-D1-0001", device_type="WATER_TESTER")

    result, created = service.upload_test(caller, upload, b"{}")

    assert created
    assert result["result_state"] == "OUTSIDE_LIMIT"
    # saved in this order: the test, then EC (id 2), then TDS pointing at EC's id
    assert service.tests.saved == [("test", "WT-9100"), ("EC", None), ("TDS", 2)]


def test_purifier_monitor_cannot_upload_tests(service):
    caller = DeviceCaller(device_id="SWI-D2-0001", device_type="PURIFIER_MONITOR")
    with pytest.raises(AppError) as error:
        service.upload_test(caller, WaterTestUpload.model_construct(test_id="WT-1"), b"")
    assert error.value.code == "DEVICE_TYPE"
