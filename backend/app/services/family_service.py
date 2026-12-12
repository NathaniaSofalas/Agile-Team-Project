"""What a family can see and do. A family only ever sees its own tests (active household_test links)."""
from sqlalchemy.orm import Session

from app.core import security
from app.core.clock import utc_now
from app.core.errors import AppError, not_found
from app.models import Measurement, RuleLimit
from app.repositories.assessment_repo import AssessmentRepository
from app.repositories.audit_repo import AuditRepository
from app.repositories.household_repo import HouseholdRepository
from app.repositories.message_repo import MessageRepository
from app.repositories.notice_repo import NoticeRepository
from app.repositories.purifier_repo import PurifierRepository
from app.repositories.rule_repo import RuleRepository
from app.repositories.test_repo import WaterTestRepository

CLAIM_INVALID = AppError("CLAIM_INVALID", "This test number and code do not match.", 400, "claim_code")


class FamilyService:
    def __init__(self, session: Session):
        self.households = HouseholdRepository(session)
        self.tests = WaterTestRepository(session)
        self.assessments = AssessmentRepository(session)
        self.rules = RuleRepository(session)
        self.messages = MessageRepository(session)
        self.notice_repo = NoticeRepository(session)
        self.purifier_repo = PurifierRepository(session)
        self.audit = AuditRepository(session)

    def my_tests(self, household_id: int, page: int, size: int) -> dict:
        offset = (page - 1) * size
        items = self.households.my_tests(household_id, offset, size)
        total = self.households.count_my_tests(household_id)
        return {"items": items, "page": page, "size": size, "total": total}

    def test_detail(self, household_id: int, test_id: str, lang: str) -> dict:
        # 404, not 403: never reveal that another family's test exists
        if not self.households.owns(household_id, test_id):
            raise not_found("Test not found.")

        test = self.tests.get(test_id)
        latest = self.assessments.latest(test_id)

        # the limits of the rule set that judged the test, by parameter
        limits = {}
        if latest is not None and latest.rule_set_version is not None:
            for limit in self.rules.limits_for(latest.rule_set_version, test.source_type, test.intended_use):
                if limit.rule_type != "SUPPORT_ONLY":
                    limits[limit.parameter] = limit

        readings = []
        for reading in self.tests.readings(test_id):
            limit = limits.get(reading.parameter)
            readings.append({
                "parameter": reading.parameter,
                "value": to_float(reading.value),
                "unit": reading.unit,
                "how": reading.measurement_method,
                "limit": limit_text(limit),
                "verdict": verdict(reading, limit),
            })

        findings = []
        limitation = None
        if latest is not None and latest.message_set_version is not None:
            message_set = latest.message_set_version
            for finding in self.assessments.findings(latest.assessment_id):
                findings.append(self.explain_finding(finding, message_set, test, lang))
            limitation = self.messages.text_of(message_set, "LIMITATION_GENERAL", lang)

        result_state = None
        judged_by = None
        if latest is not None:
            result_state = latest.result_state
            judged_by = latest.kind

        return {
            "test_id": test_id,
            "tested_at": test.device_time,
            "source_type": test.source_type,
            "result_state": result_state,
            "judged_by": judged_by,
            "readings": readings,
            "findings": findings,
            "limitation": limitation,
        }

    def explain_finding(self, finding, message_set: int, test, lang: str) -> dict:
        """A finding with the message that explains it (in the family's language) and its source."""
        guidance = self.messages.guidance(message_set, finding.finding_code, test.source_type, test.intended_use)
        message = None
        source = None
        if guidance is not None:
            message = self.messages.text_of(message_set, guidance["guidance_key"], lang)
            source = guidance["citation"]
        return {"code": finding.finding_code, "evidence": finding.evidence_source, "message": message, "source": source}

    def claim(self, household_id: int, user_id: int, test_id: str, code: str) -> None:
        """A family adds a test using the test number and claim code from the robot's slip."""
        test = self.tests.get(test_id)
        # the same answer for every reason, so nobody can guess which part was wrong
        if test is None:
            raise CLAIM_INVALID
        if test.claim_code_verifier not in security.code_hashes(code):
            raise CLAIM_INVALID
        if test.claim_expires_at < utc_now():
            raise CLAIM_INVALID
        if test.claimed_at is not None:
            raise CLAIM_INVALID

        self.households.link(household_id, test_id, "CLAIM", None)
        test.claimed_at = utc_now()
        self.audit.log(user_id, "HOUSEHOLD", "CLAIM_TEST", "test", test_id, details={"household_id": household_id})

    def notices(self, household_id: int, page: int, size: int) -> dict:
        offset = (page - 1) * size
        items = self.notice_repo.mine(household_id, offset, size)
        total = self.notice_repo.count_mine(household_id)
        return {"items": items, "page": page, "size": size, "total": total}

    def mark_read(self, household_id: int, notice_id: int) -> None:
        self.notice_repo.mark_read(household_id, notice_id)

    def purifiers(self, household_id: int) -> list[dict]:
        return self.purifier_repo.household_purifiers(household_id)


def to_float(value):
    """SQL Server DECIMAL comes back as Decimal; the API sends plain numbers."""
    if value is None:
        return None
    return float(value)


def limit_text(limit: RuleLimit | None) -> str | None:
    """The limit as the family reads it, e.g. "max 500" or "6.5 to 8.5"."""
    if limit is None:
        return None
    low = to_float(limit.min_value)
    high = to_float(limit.max_value)
    if limit.operator == "RANGE" and low is not None and high is not None:
        return f"{low:g} to {high:g}"
    if limit.operator == "MAX" and high is not None:
        return f"max {high:g}"
    if limit.operator == "MIN" and low is not None:
        return f"min {low:g}"
    if limit.operator == "ABSENT":
        return "not detected"
    return None


def verdict(reading: Measurement, limit: RuleLimit | None) -> str:
    """How one reading compares with its limit."""
    if not reading.valid:
        return "READING_FAILED"
    if limit is None:
        return "NO_LIMIT"
    value = to_float(reading.value)
    low = to_float(limit.min_value)
    high = to_float(limit.max_value)
    if high is not None and value > high:
        return "ABOVE_LIMIT"
    if low is not None and value < low:
        return "BELOW_LIMIT"
    return "WITHIN_LIMIT"
