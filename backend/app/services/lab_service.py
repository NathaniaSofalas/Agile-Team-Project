"""Lab results with two-person review. Verifying a result queues a reassessment of the test."""
from sqlalchemy.orm import Session

from app.core.clock import utc_now
from app.core.errors import AppError, not_found
from app.models import LabResult
from app.repositories.audit_repo import AuditRepository
from app.repositories.lab_repo import LabRepository
from app.repositories.outbox_repo import OutboxRepository
from app.schemas.auth import CurrentUser
from app.schemas.lab import LabResultIn


class LabService:
    def __init__(self, session: Session):
        self.labs = LabRepository(session)
        self.outbox = OutboxRepository(session)
        self.audit = AuditRepository(session)

    def submit(self, user: CurrentUser, data: LabResultIn) -> int:
        if self.labs.test_of_sample(data.sample_label) is None:
            raise not_found("Lab sample not found.")

        result = LabResult(
            sample_label=data.sample_label,
            parameter=data.parameter,
            value=data.value,
            not_detected=data.not_detected,
            detection_limit=data.detection_limit,
            unit=data.unit,
            method=data.method,
            lab_name=data.lab_name,
            report_ref=data.report_ref,
            submitted_by=user.user_id,
        )
        self.labs.add(result)

        # automatic checks, then ready for a reviewer
        # TODO (sprint 4): plausibility checks (range, canonical unit); if one fails, move to RETURNED with a note
        self.labs.set_state(result, "VALIDATING")
        self.labs.set_state(result, "PENDING_REVIEW")
        self.audit.log(user.user_id, user.role, "SUBMIT_LAB_RESULT", "lab_result", result.lab_result_id)
        return result.lab_result_id

    def verify(self, reviewer: CurrentUser, lab_result_id: int) -> None:
        result = self.labs.get(lab_result_id)
        if result is None:
            raise not_found("Lab result not found.")
        # two-person rule: the database checks it too
        if result.submitted_by == reviewer.user_id:
            raise AppError("LAB_SELF_VERIFY", "You cannot verify a result you entered.", 409)

        result.verified_by = reviewer.user_id
        result.verified_at = utc_now()
        self.labs.set_state(result, "VERIFIED")    # the database also checks role, workflow and unit

        # queue a reassessment; the worker does it in the background
        test_id = self.labs.test_of_sample(result.sample_label)
        self.outbox.add(f"reassess:{lab_result_id}", "REASSESS_TEST", {"test_id": test_id, "lab_result_id": lab_result_id})
        self.audit.log(reviewer.user_id, reviewer.role, "VERIFY_LAB_RESULT", "lab_result", lab_result_id)

    def return_to_lab(self, reviewer: CurrentUser, lab_result_id: int, note: str) -> None:
        result = self.labs.get(lab_result_id)
        if result is None:
            raise not_found("Lab result not found.")
        result.review_note = note
        self.labs.set_state(result, "RETURNED")
        self.audit.log(reviewer.user_id, reviewer.role, "RETURN_LAB_RESULT", "lab_result", lab_result_id)
