"""Technician endpoints. Built: sites, households, invitations. The rest show the sprint that builds them."""
from fastapi import APIRouter, Depends, status

from app.api.deps import SessionDep, not_built, require_role
from app.schemas.auth import CurrentUser, SiteOut
from app.schemas.household import HouseholdIn, HouseholdOut, InvitationRequest
from app.services.tech_service import TechService

router = APIRouter(prefix="/tech", tags=["technician"])
tech = require_role("TECHNICIAN", "ADMIN")


@router.get("/sites", response_model=list[SiteOut])
def my_sites(session: SessionDep, user: CurrentUser = Depends(tech)):
    return TechService(session).my_sites(user)


@router.post("/households", response_model=HouseholdOut, status_code=status.HTTP_201_CREATED)
def add_household(body: HouseholdIn, session: SessionDep, user: CurrentUser = Depends(tech)):
    return TechService(session).add_household(user, body)


@router.post("/invitations", status_code=status.HTTP_201_CREATED)
def create_invitation(body: InvitationRequest, session: SessionDep, user: CurrentUser = Depends(tech)):
    """Make a sign-up code for a family. The code is shown ONCE here; only its SHA-256 is stored."""
    return TechService(session).create_invitation(user, body.household_id)


# ---- sprints 2-5: build these next (API contract, Technician endpoints) -----------------------
@router.get("/sites/{site_id}/tests")
def site_tests(site_id: int, user: CurrentUser = Depends(tech)):
    raise not_built("GET /tech/sites/{site_id}/tests (sprint 2)")


@router.get("/tests/{test_id}")
def test_for_staff(test_id: str, user: CurrentUser = Depends(tech)):
    raise not_built("GET /tech/tests/{test_id} (sprint 2)")


@router.post("/tests/{test_id}/link")
def link_in_person(test_id: str, user: CurrentUser = Depends(tech)):
    raise not_built("POST /tech/tests/{test_id}/link (sprint 3)")


@router.post("/links/{household_test_id}/unlink")
def unlink(household_test_id: int, user: CurrentUser = Depends(tech)):
    raise not_built("POST /tech/links/{id}/unlink (sprint 3)")


@router.put("/tests/{test_id}/water-source")
def set_water_source(test_id: str, user: CurrentUser = Depends(tech)):
    raise not_built("PUT /tech/tests/{test_id}/water-source (sprint 3)")


@router.get("/devices")
def devices(user: CurrentUser = Depends(tech)):
    raise not_built("GET /tech/devices (sprint 2)")


@router.get("/calibrations/due")
def calibrations_due(days: int = 7, user: CurrentUser = Depends(tech)):
    raise not_built("GET /tech/calibrations/due (sprint 2)")


@router.post("/lab-samples")
def add_lab_sample(user: CurrentUser = Depends(tech)):
    raise not_built("POST /tech/lab-samples (sprint 4)")


@router.get("/purifier-alerts")
def purifier_alerts(status_filter: str = "OPEN", user: CurrentUser = Depends(tech)):
    raise not_built("GET /tech/purifier-alerts (sprint 5)")
