"""Families, and which family owns which test (household_test)."""
from sqlalchemy import func, select, text

from app.models import Household, HouseholdTest
from app.repositories.base import Repository


class HouseholdRepository(Repository):
    def get(self, household_id: int) -> Household | None:
        return self.session.get(Household, household_id)

    def add(self, label: str, contact_phone: str | None) -> Household:
        household = Household(label=label, contact_phone=contact_phone)
        self.session.add(household)
        self.session.flush()    # sends the INSERT now, so household.household_id is filled in
        return household

    def owns(self, household_id: int, test_id: str) -> bool:
        """True if this family has an active link to this test."""
        query = select(HouseholdTest.household_test_id).where(
            HouseholdTest.household_id == household_id,
            HouseholdTest.test_id == test_id,
            HouseholdTest.unlinked_at.is_(None),
        )
        return self.session.scalar(query) is not None

    def has_active_link(self, test_id: str) -> bool:
        """True if any family is linked to this test."""
        query = select(HouseholdTest.household_test_id).where(
            HouseholdTest.test_id == test_id,
            HouseholdTest.unlinked_at.is_(None),
        )
        return self.session.scalar(query) is not None

    def link(self, household_id: int, test_id: str, method: str, linked_by: int | None) -> HouseholdTest:
        link = HouseholdTest(household_id=household_id, test_id=test_id, method=method, linked_by=linked_by)
        self.session.add(link)
        self.session.flush()
        return link

    def households_of_test(self, test_id: str) -> list[int]:
        """The ids of the families linked to a test."""
        query = select(HouseholdTest.household_id).where(
            HouseholdTest.test_id == test_id,
            HouseholdTest.unlinked_at.is_(None),
        )
        return list(self.session.scalars(query))

    def count_my_tests(self, household_id: int) -> int:
        query = select(func.count()).select_from(HouseholdTest).where(
            HouseholdTest.household_id == household_id,
            HouseholdTest.unlinked_at.is_(None),
        )
        return self.session.scalar(query)

    def my_tests(self, household_id: int, offset: int, size: int) -> list[dict]:
        """One page of the family's tests, newest first, with the latest result of each.

        This is a report that joins six tables and picks the latest assessment per test,
        so it is clearer written as SQL. text() with :named parameters keeps it safe.
        """
        sql = text("""
            WITH latest AS (
                SELECT a.test_id, a.result_state,
                       ROW_NUMBER() OVER (PARTITION BY a.test_id
                                          ORDER BY a.created_at DESC, a.assessment_id DESC) AS row_no
                FROM dbo.assessment a
            )
            SELECT t.test_id, t.device_time AS tested_at, s.name AS site, t.source_type,
                   ws.label AS source_label, l.result_state, ht.method AS linked_by
            FROM dbo.household_test ht
            JOIN dbo.test t               ON t.test_id = ht.test_id
            JOIN dbo.device d             ON d.device_id = t.device_id
            LEFT JOIN dbo.site s          ON s.site_id = d.site_id
            LEFT JOIN dbo.water_source ws ON ws.water_source_id = t.water_source_id
            LEFT JOIN latest l            ON l.test_id = t.test_id AND l.row_no = 1
            WHERE ht.household_id = :household_id AND ht.unlinked_at IS NULL
            ORDER BY t.device_time DESC
            OFFSET :offset ROWS FETCH NEXT :size ROWS ONLY
        """)
        result = self.session.execute(sql, {"household_id": household_id, "offset": offset, "size": size})
        rows = []
        for row in result.mappings():
            rows.append(dict(row))
        return rows
