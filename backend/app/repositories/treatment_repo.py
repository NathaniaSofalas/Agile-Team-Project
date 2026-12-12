"""Treatment content and recommendations (Should feature, sprint 5)."""
from sqlalchemy import select

from app.models import TreatmentSet
from app.repositories.base import Repository


class TreatmentRepository(Repository):
    def published_treatment_set(self) -> int | None:
        """The version of the treatment set in use now."""
        query = select(TreatmentSet.version).where(TreatmentSet.status == "PUBLISHED")
        return self.session.scalar(query)

    # Sprint 5: add the queries TreatmentService needs, for example
    #   rules_for(treatment_set_version, finding_codes) -> list[RecommendationRule]
    #   add_recommendation(recommendation)              -> TreatmentRecommendation
