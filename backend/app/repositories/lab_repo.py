"""Lab samples and lab results (two-person review)."""
from datetime import timedelta

from sqlalchemy import select

from app.core.clock import utc_now
from app.models import LabResult, LabSample
from app.repositories.base import Repository


class LabRepository(Repository):
    def get(self, lab_result_id: int) -> LabResult | None:
        return self.session.get(LabResult, lab_result_id)

    def add(self, result: LabResult) -> LabResult:
        self.session.add(result)
        self.session.flush()    # sends the INSERT now, so result.lab_result_id is filled in
        return result

    def set_state(self, result: LabResult, state: str) -> None:
        """Move a result to its next state.
        flush() sends each change on its own, so the trigger can check every step of the workflow."""
        result.state = state
        self.session.flush()

    def test_of_sample(self, sample_label: str) -> str | None:
        """The test a lab sample was taken for."""
        sample = self.session.get(LabSample, sample_label)
        if sample is None:
            return None
        return sample.test_id

    def verified_results_for_test(self, test_id: str, max_age_days: int) -> list[LabResult]:
        """Current, VERIFIED lab results for a test, from samples that are still fresh enough to use."""
        oldest_allowed = utc_now() - timedelta(days=max_age_days)
        query = (
            select(LabResult)
            .join(LabSample, LabSample.sample_label == LabResult.sample_label)
            .where(LabSample.test_id == test_id)
            .where(LabResult.state == "VERIFIED")
            .where(LabResult.is_current == True)  # noqa: E712  (SQLAlchemy needs == here, not "is")
            .where(LabSample.collected_at >= oldest_allowed)
        )
        return list(self.session.scalars(query))
