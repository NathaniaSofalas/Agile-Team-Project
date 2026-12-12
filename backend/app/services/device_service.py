"""Device API: checks the signature, then handles robot uploads, calibrations, packages and purifier events."""
import hashlib
import json
from datetime import UTC, datetime
from pathlib import Path

from sqlalchemy.orm import Session

from app.core import security
from app.core.clock import to_utc, utc_now
from app.core.config import get_settings
from app.core.errors import AppError
from app.models import Calibration, Measurement, WaterTest
from app.repositories.assessment_repo import AssessmentRepository
from app.repositories.audit_repo import AuditRepository
from app.repositories.device_repo import DeviceRepository
from app.repositories.purifier_repo import PurifierRepository
from app.repositories.test_repo import WaterTestRepository
from app.schemas.device import CalibrationUpload, DeviceCaller, PurifierEvent, WaterTestUpload
from app.services.assessment_service import AssessmentService

BAD_SIGNATURE = AppError("DEVICE_SIGNATURE", "Device signature is not valid.", 401)


def load_device_keys() -> dict:
    """key_ref -> secret key (hex). In development this is a JSON file kept out of Git."""
    path = Path(get_settings().device_keys_file)
    if not path.exists():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


class DeviceService:
    def __init__(self, session: Session):
        self.session = session
        self.devices = DeviceRepository(session)
        self.tests = WaterTestRepository(session)
        self.assessments = AssessmentRepository(session)
        self.purifiers = PurifierRepository(session)
        self.audit = AuditRepository(session)

    # ---- signature check (every device request) -------------------------------------------
    def authenticate(self, method: str, path: str, headers: dict, body: bytes) -> DeviceCaller:
        device_id = headers.get("x-device-id")
        timestamp = headers.get("x-timestamp")
        nonce = headers.get("x-nonce")
        signature = headers.get("x-signature")
        if not device_id or not timestamp or not nonce or not signature:
            raise BAD_SIGNATURE
        if len(nonce) != 32:
            raise BAD_SIGNATURE

        device = self.devices.get(device_id)
        if device is None or device.status == "RETIRED":
            raise BAD_SIGNATURE

        secret = load_device_keys().get(device.key_ref)
        if not secret:
            raise BAD_SIGNATURE

        # 1. is the signature right? (proves the device has the secret key and the body was not changed)
        expected = security.device_signature(secret, method, path, timestamp, nonce, body)
        if not security.signatures_match(expected, signature):
            raise BAD_SIGNATURE

        # 2. is the request fresh? (an old captured request is refused)
        try:
            sent_at = datetime.fromisoformat(timestamp.replace("Z", "+00:00"))
        except ValueError:
            raise BAD_SIGNATURE from None
        seconds_off = abs((datetime.now(UTC) - sent_at).total_seconds())
        if seconds_off > get_settings().device_clock_skew_seconds:
            raise AppError("DEVICE_SIGNATURE", "Device clock is wrong; sync the time (NTP) and try again.", 401)

        # 3. has this exact request been seen before? (a repeat breaks the primary key -> DEVICE_REPLAY)
        self.devices.use_nonce(device_id, nonce)
        return DeviceCaller(device_id=device_id, device_type=device.device_type, site_id=device.site_id)

    # ---- POST /device/tests -------------------------------------------------------------------
    def upload_test(self, caller: DeviceCaller, upload: WaterTestUpload, raw_body: bytes) -> tuple[dict, bool]:
        """Save a test and its readings, then judge it.
        Returns (the judgement, created). Sending the same test again returns the first judgement, created=False."""
        if caller.device_type != "WATER_TESTER":
            raise AppError("DEVICE_TYPE", "Only a water tester can upload tests.", 403)

        existing = self.tests.get(upload.test_id)
        if existing is not None:
            if existing.device_id != caller.device_id:
                raise AppError("DUPLICATE", "This test id belongs to another device.", 409)
            return self.previous_result(upload.test_id), False

        test = WaterTest(
            test_id=upload.test_id,
            device_id=caller.device_id,
            water_source_id=upload.water_source_id,
            source_type=upload.source_type,
            intended_use=upload.intended_use,
            language=upload.language,
            device_time=to_utc(upload.device_time),
            offline=upload.offline,
            content_hash=hashlib.sha256(raw_body).hexdigest(),   # worked out here, never trusted from the device
            claim_code_verifier=upload.claim_code_verifier,
            claim_expires_at=to_utc(upload.claim_expires_at),
        )
        self.tests.add(test)
        self.save_readings(caller.device_id, upload)

        # TODO (sprint 2): also store the robot's own judgement (upload.device_assessment) as a DEVICE assessment
        result = AssessmentService(self.session).judge(upload.test_id, kind="SERVER")
        self.audit.log(None, "DEVICE", "UPLOAD_TEST", "test", upload.test_id, details={"device_id": caller.device_id})
        return result, True

    def save_readings(self, device_id: str, upload: WaterTestUpload) -> None:
        """Save the readings. Measured ones first, so a DERIVED reading (e.g. TDS from EC)
        can point at the reading it was calculated from."""
        probes = self.devices.probes_by_label(device_id)

        measured = []
        derived = []
        for item in upload.measurements:
            if item.method == "DERIVED":
                derived.append(item)
            else:
                measured.append(item)

        saved_ids = {}    # parameter -> new measurement_id, e.g. {"EC": 41}
        for item in measured + derived:
            if item.probe_label and item.probe_label not in probes:
                raise AppError("PROBE_INVALID", f"Unknown probe {item.probe_label} on {device_id}.", 422)
            if item.derived_from and item.derived_from not in saved_ids:
                raise AppError("PROBE_INVALID", f"{item.parameter} is derived from {item.derived_from}, "
                                                "which is not in this test.", 422)

            probe_id = None
            if item.probe_label:
                probe_id = probes[item.probe_label]
            derived_from_id = None
            if item.derived_from:
                derived_from_id = saved_ids[item.derived_from]

            measurement = Measurement(
                test_id=upload.test_id,
                parameter=item.parameter,
                value=item.value,
                unit=item.unit,
                valid=item.valid,
                measurement_method=item.method,
                probe_id=probe_id,
                calibration_id=item.calibration_id,
                derived_from_measurement_id=derived_from_id,
                derivation_version=item.derivation_version,
            )
            self.tests.add_measurement(measurement)
            saved_ids[item.parameter] = measurement.measurement_id

    def previous_result(self, test_id: str) -> dict:
        """The judgement already saved for a test (when the robot sends the same test twice)."""
        latest = self.assessments.latest(test_id)
        if latest is None:
            return {"test_id": test_id, "assessment_id": None, "kind": "NONE", "result_state": "NOT_ASSESSED",
                    "rule_set_version": None, "findings": []}

        findings = []
        for finding in self.assessments.findings(latest.assessment_id):
            findings.append({
                "finding_code": finding.finding_code,
                "parameter": finding.parameter,
                "finding_type": finding.finding_type,
                "observed_value": finding.observed_value,
                "limit_value": finding.limit_value,
                "evidence_source": finding.evidence_source,
            })
        return {"test_id": test_id, "assessment_id": latest.assessment_id, "kind": latest.kind,
                "result_state": latest.result_state, "rule_set_version": latest.rule_set_version,
                "findings": findings}

    # ---- POST /device/calibrations ------------------------------------------------------------
    def upload_calibration(self, caller: DeviceCaller, data: CalibrationUpload) -> int:
        probes = self.devices.probes_by_label(caller.device_id)
        if data.probe_label not in probes:
            raise AppError("PROBE_INVALID", f"Unknown probe {data.probe_label}.", 422)

        calibration = Calibration(
            device_id=caller.device_id,
            probe_id=probes[data.probe_label],
            technician_id=data.technician_id,
            parameter=data.parameter,
            points=json.dumps(data.points),
            done_at=to_utc(data.done_at),
            due_at=to_utc(data.due_at),
        )
        self.devices.add_calibration(calibration)
        self.audit.log(data.technician_id, "TECHNICIAN", "CALIBRATE", "calibration", calibration.calibration_id,
                       details={"device_id": caller.device_id})
        return calibration.calibration_id

    # ---- GET /device/package ------------------------------------------------------------------
    def newest_package(self, have_package_id: int | None) -> dict | None:
        """The newest rule package, or None if the device already has it."""
        package = self.devices.newest_package()
        if package is None:
            return None
        if have_package_id is not None and package.package_id <= have_package_id:
            return None
        # TODO (sprint 6): include the rule limits, messages and treatment content the robot needs
        return {
            "package_id": package.package_id,
            "rule_set_version": package.rule_set_version,
            "message_set_version": package.message_set_version,
            "treatment_set_version": package.treatment_set_version,
            "sha256": package.sha256,
            "signature": package.signature.hex(),
            "expires_at": package.expires_at.isoformat() + "Z",
        }

    # ---- POST /device/package/{id}/installed --------------------------------------------------
    def package_installed(self, caller: DeviceCaller, package_id: int) -> None:
        self.devices.mark_package_installed(caller.device_id, package_id, utc_now())

    # ---- POST /device/purifier/events ---------------------------------------------------------
    def purifier_event(self, caller: DeviceCaller, event: PurifierEvent) -> tuple[list[int], bool]:
        """Save purifier readings. Returns (new reading ids, is_repeat)."""
        if caller.device_type != "PURIFIER_MONITOR":
            raise AppError("DEVICE_TYPE", "Only a purifier monitor sends purifier events.", 403)

        installation = self.purifiers.active_installation(caller.device_id)
        if installation is None:
            raise AppError("NOT_FOUND", "This monitor is not installed on any purifier.", 404)

        new_ids = []
        seen_before = False
        for metric in event.metrics:
            if self.purifiers.reading_exists(installation.installation_id, event.device_event_id, metric.metric_code):
                seen_before = True
                continue
            reading = self.purifiers.add_reading(installation.installation_id, event.device_event_id, metric,
                                                 to_utc(event.device_time))
            new_ids.append(reading.reading_id)

        # TODO (sprint 5): check the new readings (UV off, filter hours, invalid value) and raise purifier alerts
        is_repeat = seen_before and len(new_ids) == 0
        return new_ids, is_repeat
