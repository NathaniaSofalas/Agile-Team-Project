"""Shapes shared by many endpoints."""
from typing import Literal

from pydantic import BaseModel

Role = Literal["HOUSEHOLD", "TECHNICIAN", "LAB_REVIEWER", "ADMIN"]
Language = Literal["ta", "si", "en"]
SourceType = Literal["WELL", "TAP"]
IntendedUse = Literal["DRINKING", "DOMESTIC"]
ResultState = Literal["NOT_ASSESSED", "MEASUREMENT_FAILED", "OUTSIDE_LIMIT", "LIMITED_SCREENING",
                      "ALL_EVALUATED_TESTS_WITHIN_LIMITS"]


class ErrorDetail(BaseModel):
    code: str
    message: str
    field: str | None = None


class ErrorResponse(BaseModel):
    error: ErrorDetail

