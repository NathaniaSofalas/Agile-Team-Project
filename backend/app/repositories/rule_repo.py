"""The rule book: the published rule set, its limits and its required tests."""
from sqlalchemy import select

from app.models import RequiredTest, RuleLimit, RuleSet
from app.repositories.base import Repository


class RuleRepository(Repository):
    def published_rule_set(self) -> RuleSet | None:
        """The rule set in use now. V004 allows only one PUBLISHED set at a time."""
        query = select(RuleSet).where(RuleSet.status == "PUBLISHED")
        return self.session.scalars(query).first()

    def limits_for(self, rule_set_version: int, source_type: str, intended_use: str) -> list[RuleLimit]:
        """The limits that apply to this kind of water. 'ANY' rows apply to every source or use."""
        query = select(RuleLimit).where(
            RuleLimit.rule_set_version == rule_set_version,
            RuleLimit.source_type.in_([source_type, "ANY"]),
            RuleLimit.intended_use.in_([intended_use, "ANY"]),
        )
        return list(self.session.scalars(query))

    def required_for(self, rule_set_version: int, source_type: str, intended_use: str) -> list[str]:
        """The parameters that must be tested for this kind of water, e.g. ["PH", "TDS", "E_COLI"]."""
        query = select(RequiredTest.parameter).distinct().where(
            RequiredTest.rule_set_version == rule_set_version,
            RequiredTest.source_type.in_([source_type, "ANY"]),
            RequiredTest.intended_use.in_([intended_use, "ANY"]),
        )
        return list(self.session.scalars(query))
