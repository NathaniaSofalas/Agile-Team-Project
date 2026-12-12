"""Treatment recommendations (Should feature). Sprint 5.

What it will do, for one assessment:
  1. read its findings and their evidence_source (DEVICE or LAB_VERIFIED)
  2. find recommendation_rule rows of the assessment's treatment set for those finding codes
  3. decide a status for each item:
       RECOMMEND      rule.min_evidence is met (LAB_VERIFIED needs a LAB_VERIFIED finding)
       CONFIRM_FIRST  only robot evidence, but the rule needs lab evidence
       BLOCKED        a BLOCKING test is missing
  4. apply the family's answers (treatment_answer): FILTER questions remove options, ORDER questions re-rank
  5. save at most 3 treatment_recommendation rows (rank 1-3), plus treatment_item_finding and treatment_item_test
The database refuses a rule from another treatment set, and a RECOMMEND without a technology.
"""
from sqlalchemy.orm import Session

from app.repositories.treatment_repo import TreatmentRepository


class TreatmentService:
    def __init__(self, session: Session):
        self.treatments = TreatmentRepository(session)

    def recommend(self, assessment_id: int) -> list[int]:
        raise NotImplementedError("Sprint 5: see the steps at the top of this file")
