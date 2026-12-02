"""The audit trail: who did what, and when."""
import json

from app.models import AuditEvent
from app.repositories.base import Repository


class AuditRepository(Repository):
    def log(self, actor_id: int | None, actor_role: str, action: str, entity: str, entity_id,
            details: dict | None = None) -> None:
        """Add one audit row, in the same transaction as the change it describes.
        Never put PINs, codes or keys in details."""
        details_json = None
        if details:
            details_json = json.dumps(details)
        self.session.add(AuditEvent(actor_id=actor_id, actor_role=actor_role, action=action,
                                    entity=entity, entity_id=str(entity_id), details=details_json))
