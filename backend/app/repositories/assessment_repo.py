"""Judgements of tests. assessment, assessment_input and finding are insert-only (triggers)."""
from sqlalchemy import select

from app.models import Assessment, AssessmentInput, Finding
from app.repositories.base import Repository


class AssessmentRepository(Repository):
    def add(self, assessment: Assessment) -> Assessment:
        self.session.add(assessment)
        self.session.flush()    # sends the INSERT now, so assessment.assessment_id is filled in
        return assessment

    def add_input(self, assessment_id: int, measurement_id: int | None, lab_result_id: int | None) -> None:
        """Record one reading (or lab result) the judgement used."""
        if measurement_id is not None:
            evidence_type = "MEASUREMENT"
        else:
            evidence_type = "LAB_RESULT"
        self.session.add(AssessmentInput(assessment_id=assessment_id, evidence_type=evidence_type,
                                         measurement_id=measurement_id, lab_result_id=lab_result_id))

    def add_finding(self, finding: Finding) -> None:
        self.session.add(finding)

    def latest(self, test_id: str) -> Assessment | None:
        """The newest judgement of a test."""
        query = (
            select(Assessment)
            .where(Assessment.test_id == test_id)
            .order_by(Assessment.created_at.desc(), Assessment.assessment_id.desc())
        )
        return self.session.scalars(query).first()

    def findings(self, assessment_id: int) -> list[Finding]:
        query = select(Finding).where(Finding.assessment_id == assessment_id).order_by(Finding.finding_code)
        return list(self.session.scalars(query))
