"""Lab endpoints: enter, verify (a second person, LAB_REVIEWER) and return results."""
from fastapi import APIRouter, Depends, status

from app.api.deps import SessionDep, not_built, require_role
from app.schemas.auth import CurrentUser
from app.schemas.lab import LabResultIn, ReturnRequest
from app.services.lab_service import LabService

router = APIRouter(prefix="/lab", tags=["lab"])
enter = require_role("TECHNICIAN", "LAB_REVIEWER")
reviewer = require_role("LAB_REVIEWER")


@router.post("/results", status_code=status.HTTP_201_CREATED)
def submit(body: LabResultIn, session: SessionDep, user: CurrentUser = Depends(enter)):
    lab_result_id = LabService(session).submit(user, body)
    return {"lab_result_id": lab_result_id, "state": "PENDING_REVIEW"}


@router.post("/results/{lab_result_id}/verify", status_code=status.HTTP_204_NO_CONTENT)
def verify(lab_result_id: int, session: SessionDep, user: CurrentUser = Depends(reviewer)):
    LabService(session).verify(user, lab_result_id)


@router.post("/results/{lab_result_id}/return", status_code=status.HTTP_204_NO_CONTENT)
def return_result(lab_result_id: int, body: ReturnRequest, session: SessionDep, user: CurrentUser = Depends(reviewer)):
    LabService(session).return_to_lab(user, lab_result_id, body.review_note)


@router.get("/review-queue")
def review_queue(user: CurrentUser = Depends(reviewer)):
    raise not_built("GET /lab/review-queue (sprint 4)")


@router.get("/samples")
def samples(awaiting: bool = True, user: CurrentUser = Depends(enter)):
    raise not_built("GET /lab/samples (sprint 4)")


@router.post("/results/{lab_result_id}/correct")
def correct(lab_result_id: int, user: CurrentUser = Depends(enter)):
    raise not_built("POST /lab/results/{id}/correct (sprint 4)")
