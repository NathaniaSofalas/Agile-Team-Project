"""Background worker: runs queued jobs from outbox_event (e.g. reassess a test after a lab result is verified).

Run it beside the API:   python -m app.workers.outbox_worker
Each job runs in its own transaction: the job's work and its "DONE" mark are saved together.
"""
import json
import logging
import time

from app.db.session import SessionLocal
from app.repositories.assessment_repo import AssessmentRepository
from app.repositories.household_repo import HouseholdRepository
from app.repositories.notice_repo import NoticeRepository
from app.repositories.outbox_repo import OutboxRepository
from app.services.assessment_service import AssessmentService

log = logging.getLogger("outbox")


def handle(session, job) -> None:
    """Do one job."""
    payload = json.loads(job.payload)

    if job.type == "REASSESS_TEST":
        test_id = payload["test_id"]
        previous = AssessmentRepository(session).latest(test_id)
        previous_id = None
        if previous is not None:
            previous_id = previous.assessment_id
        AssessmentService(session).judge(test_id, kind="REASSESSMENT", supersedes_id=previous_id)

        # tell every family linked to the test
        for household_id in HouseholdRepository(session).households_of_test(test_id):
            NoticeRepository(session).add_for_test(household_id, test_id, "RESULT_UPDATED")
    else:
        # TODO: NOTICE jobs (send push/SMS through delivery), and other job types
        log.info("No handler yet for %s", job.type)


def run_once() -> bool:
    """Do one job. Returns False when there was nothing to do."""
    failed_job_id = None
    try:
        with SessionLocal.begin() as session:
            outbox = OutboxRepository(session)
            job = outbox.claim_next()
            if job is None:
                return False
            failed_job_id = job.event_id
            handle(session, job)
            outbox.done(job)
            failed_job_id = None
    except Exception:
        log.exception("Outbox job %s failed", failed_job_id)
        if failed_job_id is not None:
            # the job's own transaction was rolled back, so count the attempt in a new one
            with SessionLocal.begin() as session:
                OutboxRepository(session).retry_later(failed_job_id, minutes=5)
    return True


def main() -> None:
    logging.basicConfig(level=logging.INFO)
    log.info("Outbox worker started")
    while True:
        try:
            did_a_job = run_once()
            if not did_a_job:
                time.sleep(5)
        except Exception:
            log.exception("Worker error (is SQL Server running?); waiting")
            time.sleep(15)


if __name__ == "__main__":
    main()
