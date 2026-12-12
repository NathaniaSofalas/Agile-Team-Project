"""Background jobs (outbox_event): queued in the same transaction as the change, run later by the worker."""
import json
from datetime import timedelta

from sqlalchemy import select, text

from app.core.clock import utc_now
from app.models import OutboxEvent
from app.repositories.base import Repository


class OutboxRepository(Repository):
    def add(self, event_key: str, event_type: str, payload: dict) -> None:
        """Queue a job. event_key is unique, so the same job is never queued twice."""
        query = select(OutboxEvent.event_id).where(OutboxEvent.event_key == event_key)
        if self.session.scalar(query) is not None:
            return
        self.session.add(OutboxEvent(event_key=event_key, type=event_type, payload=json.dumps(payload)))

    def claim_next(self) -> OutboxEvent | None:
        """Take the next PENDING job.

        WITH (UPDLOCK, READPAST, ROWLOCK) locks the row we take and skips rows another worker
        has locked, so two workers never run the same job. The ORM cannot write these
        SQL Server hints, so we find the id with SQL and then load the entity.
        """
        sql = text(
            "SELECT TOP (1) event_id FROM dbo.outbox_event WITH (UPDLOCK, READPAST, ROWLOCK) "
            "WHERE status = 'PENDING' AND next_try_at <= SYSUTCDATETIME() "
            "ORDER BY event_id"
        )
        event_id = self.session.execute(sql).scalar()
        if event_id is None:
            return None
        return self.session.get(OutboxEvent, event_id)

    def done(self, job: OutboxEvent) -> None:
        job.status = "DONE"
        job.attempts = job.attempts + 1

    def retry_later(self, event_id: int, minutes: int, give_up_after: int = 5) -> None:
        """Count a failed attempt. Try again later, or give up after too many tries."""
        job = self.session.get(OutboxEvent, event_id)
        job.attempts = job.attempts + 1
        if job.attempts >= give_up_after:
            job.status = "FAILED"
        else:
            job.status = "PENDING"
            job.next_try_at = utc_now() + timedelta(minutes=minutes)
