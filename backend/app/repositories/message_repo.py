"""Messages a family reads (Tamil, Sinhala, English) and the health guidance behind each finding."""
from sqlalchemy import select

from app.models import HealthGuidance, MessageSet, MessageTemplate, SourceReference
from app.repositories.base import Repository


class MessageRepository(Repository):
    def published_message_set(self) -> int | None:
        """The version of the message set in use now."""
        query = select(MessageSet.version).where(MessageSet.status == "PUBLISHED")
        return self.session.scalar(query)

    def text_of(self, message_set_version: int, message_key: str, language: str) -> str | None:
        """A message in the family's language. If it is missing, use the English one."""
        query = select(MessageTemplate).where(
            MessageTemplate.message_set_version == message_set_version,
            MessageTemplate.message_key == message_key,
            MessageTemplate.language.in_([language, "en"]),
        )
        templates = list(self.session.scalars(query))

        for template in templates:
            if template.language == language:
                return template.text
        for template in templates:
            if template.language == "en":
                return template.text
        return None

    def guidance(self, message_set_version: int, finding_code: str, source_type: str, intended_use: str) -> dict | None:
        """Which message explains a finding, and the standard it comes from.
        A row for this exact use (e.g. DRINKING) wins over an 'ANY' row."""
        query = (
            select(HealthGuidance, SourceReference)
            .join(SourceReference, SourceReference.source_ref_id == HealthGuidance.source_ref_id)
            .where(
                HealthGuidance.message_set_version == message_set_version,
                HealthGuidance.finding_code == finding_code,
                HealthGuidance.source_type.in_([source_type, "ANY"]),
                HealthGuidance.intended_use.in_([intended_use, "ANY"]),
            )
        )
        rows = list(self.session.execute(query))

        best = None
        for guidance, source in rows:
            if guidance.intended_use == intended_use:
                return {"guidance_key": guidance.guidance_key, "citation": source.citation}
            if best is None:
                best = {"guidance_key": guidance.guidance_key, "citation": source.citation}
        return best
