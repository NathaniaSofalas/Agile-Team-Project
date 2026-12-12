"""Loads a test's evidence and the published rules, runs the engine, and saves the judgement."""
from sqlalchemy.orm import Session

from app.models import Assessment, Finding
from app.repositories.assessment_repo import AssessmentRepository
from app.repositories.lab_repo import LabRepository
from app.repositories.message_repo import MessageRepository
from app.repositories.rule_repo import RuleRepository
from app.repositories.test_repo import WaterTestRepository
from app.repositories.treatment_repo import TreatmentRepository
from app.services import assessment_engine as engine


class AssessmentService:
    def __init__(self, session: Session):
        self.tests = WaterTestRepository(session)
        self.rules = RuleRepository(session)
        self.messages = MessageRepository(session)
        self.treatments = TreatmentRepository(session)
        self.labs = LabRepository(session)
        self.assessments = AssessmentRepository(session)

    def judge(self, test_id: str, kind: str = "SERVER", supersedes_id: int | None = None) -> dict:
        """Write a SERVER assessment (after an upload) or a REASSESSMENT (after a lab result is verified)."""
        test = self.tests.get(test_id)
        rule_set = self.rules.published_rule_set()
        message_set_version = self.messages.published_message_set()
        treatment_set_version = self.treatments.published_treatment_set()

        # 1. run the engine
        if rule_set is None:
            outcome = engine.assess({}, [], [], rules_available=False)
            rule_set_version = None
        else:
            rule_set_version = rule_set.version
            evidence = self.load_evidence(test_id, rule_set.lab_max_age_days)
            limits = self.load_limits(rule_set_version, test.source_type, test.intended_use)
            required = self.rules.required_for(rule_set_version, test.source_type, test.intended_use)
            outcome = engine.assess(evidence, limits, required)

        # 2. save the judgement
        assessment = Assessment(
            test_id=test_id,
            kind=kind,
            assessed=outcome.assessed,
            result_state=outcome.result_state,
            rule_set_version=rule_set_version,
            message_set_version=message_set_version,
            treatment_set_version=treatment_set_version,
            supersedes_id=supersedes_id,
        )
        self.assessments.add(assessment)

        # 3. save what it was based on, and what it found
        for item in outcome.used:
            self.assessments.add_input(assessment.assessment_id, item.measurement_id, item.lab_result_id)

        findings_out = []
        for found in outcome.findings:
            self.assessments.add_finding(Finding(
                assessment_id=assessment.assessment_id,
                finding_code=found.finding_code,
                rule_limit_id=found.rule_limit_id,
                finding_type=found.finding_type,
                parameter=found.parameter,
                observed_value=found.observed_value,
                limit_value=found.limit_value,
                evidence_status="SUPPORTED",
                evidence_source=found.evidence_source,
            ))
            findings_out.append({
                "finding_code": found.finding_code,
                "parameter": found.parameter,
                "finding_type": found.finding_type,
                "observed_value": found.observed_value,
                "limit_value": found.limit_value,
                "evidence_source": found.evidence_source,
            })

        # TODO (sprint 5): TreatmentService(session).recommend(assessment.assessment_id)
        return {
            "test_id": test_id,
            "assessment_id": assessment.assessment_id,
            "kind": kind,
            "result_state": outcome.result_state,
            "rule_set_version": rule_set_version,
            "findings": findings_out,
        }

    def load_evidence(self, test_id: str, lab_max_age_days: int) -> dict:
        """The robot readings and the verified lab results, turned into engine.Evidence, one per parameter."""
        readings = []
        for reading in self.tests.readings(test_id):
            readings.append(engine.Evidence(
                parameter=reading.parameter,
                value=to_float(reading.value),
                unit=reading.unit,
                source="DEVICE",
                measurement_id=reading.measurement_id,
                valid=bool(reading.valid),
            ))

        lab = []
        for result in self.labs.verified_results_for_test(test_id, lab_max_age_days):
            lab.append(engine.Evidence(
                parameter=result.parameter,
                value=to_float(result.value),
                unit=result.unit,
                source="LAB_VERIFIED",
                lab_result_id=result.lab_result_id,
                not_detected=result.not_detected,
            ))

        return engine.pick_evidence(readings, lab)

    def load_limits(self, rule_set_version: int, source_type: str, intended_use: str) -> list:
        """The rule limits, turned into engine.Limit."""
        limits = []
        for row in self.rules.limits_for(rule_set_version, source_type, intended_use):
            limits.append(engine.Limit(
                rule_limit_id=row.rule_limit_id,
                parameter=row.parameter,
                rule_type=row.rule_type,
                operator=row.operator,
                min_value=to_float(row.min_value),
                max_value=to_float(row.max_value),
                unit=row.unit,
                finding_code=row.finding_code,
                finding_code_low=row.finding_code_low,
            ))
        return limits


def to_float(value):
    """SQL Server DECIMAL comes back as Decimal; the engine works with plain numbers."""
    if value is None:
        return None
    return float(value)
