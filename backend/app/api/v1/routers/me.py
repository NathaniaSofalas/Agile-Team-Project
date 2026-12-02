"""Everything under /me: the logged-in user, and the family endpoints (HOUSEHOLD only)."""
from typing import Literal

from fastapi import APIRouter, Depends, Query, status

from app.api.deps import SessionDep, current_user, not_built, require_role
from app.schemas.auth import ChangePinRequest, CurrentUser, MeOut
from app.schemas.family import ClaimRequest, MyTestsPage, NoticesPage, PurifierOut, TestDetail
from app.services.auth_service import AuthService
from app.services.family_service import FamilyService

router = APIRouter(prefix="/me", tags=["me (family)"])
household = require_role("HOUSEHOLD")
Lang = Literal["ta", "si", "en"]


@router.get("", response_model=MeOut)
def me(session: SessionDep, user: CurrentUser = Depends(current_user)):
    return AuthService(session).profile(user.user_id)


@router.post("/pin", status_code=status.HTTP_204_NO_CONTENT)
def change_pin(body: ChangePinRequest, session: SessionDep, user: CurrentUser = Depends(current_user)):
    AuthService(session).change_pin(user.user_id, body.current_pin, body.new_pin)


@router.get("/tests", response_model=MyTestsPage)
def my_tests(session: SessionDep, page: int = Query(1, ge=1), size: int = Query(20, ge=1, le=100),
             user: CurrentUser = Depends(household)):
    return FamilyService(session).my_tests(user.household_id, page, size)


@router.post("/tests/claim", status_code=status.HTTP_201_CREATED)
def claim(body: ClaimRequest, session: SessionDep, user: CurrentUser = Depends(household)):
    FamilyService(session).claim(user.household_id, user.user_id, body.test_id, body.claim_code)
    return {"test_id": body.test_id, "linked": True}


@router.get("/tests/{test_id}", response_model=TestDetail)
def test_detail(test_id: str, session: SessionDep, lang: Lang = "ta", user: CurrentUser = Depends(household)):
    return FamilyService(session).test_detail(user.household_id, test_id, lang)


@router.get("/tests/{test_id}/history")
def test_history(test_id: str, user: CurrentUser = Depends(household)):
    raise not_built("GET /me/tests/{test_id}/history")


@router.get("/tests/{test_id}/treatment")
def treatment(test_id: str, lang: Lang = "ta", user: CurrentUser = Depends(household)):
    raise not_built("GET /me/tests/{test_id}/treatment (sprint 5)")


@router.get("/tests/{test_id}/questions")
def questions(test_id: str, lang: Lang = "ta", user: CurrentUser = Depends(household)):
    raise not_built("GET /me/tests/{test_id}/questions (sprint 5)")


@router.put("/tests/{test_id}/answers")
def answers(test_id: str, user: CurrentUser = Depends(household)):
    raise not_built("PUT /me/tests/{test_id}/answers (sprint 5)")


@router.get("/notices", response_model=NoticesPage)
def notices(session: SessionDep, page: int = Query(1, ge=1), size: int = Query(20, ge=1, le=100),
            user: CurrentUser = Depends(household)):
    return FamilyService(session).notices(user.household_id, page, size)


@router.post("/notices/{notice_id}/read", status_code=status.HTTP_204_NO_CONTENT)
def read_notice(notice_id: int, session: SessionDep, user: CurrentUser = Depends(household)):
    FamilyService(session).mark_read(user.household_id, notice_id)


@router.get("/purifiers", response_model=list[PurifierOut])
def my_purifiers(session: SessionDep, user: CurrentUser = Depends(household)):
    return FamilyService(session).purifiers(user.household_id)
