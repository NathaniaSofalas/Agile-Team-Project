"""Lab shapes (API contract: Lab endpoints)."""
from datetime import datetime

from pydantic import BaseModel, Field, model_validator


class LabResultIn(BaseModel):
    sample_label: str = Field(max_length=24)
    parameter: str = Field(pattern=r"^[A-Z][A-Z0-9_]*$", max_length=24)
    value: float | None = None
    not_detected: bool | None = None
    detection_limit: float | None = None
    unit: str = Field(max_length=32)
    method: str = Field(max_length=60)
    lab_name: str = Field(max_length=80)
    report_ref: str = Field(max_length=40)

    @model_validator(mode="after")
    def check_value_or_not_detected(self):
        """A lab result is either a number (value) or 'not detected'. Exactly one of them must be sent."""
        if self.value is None and self.not_detected is None:
            raise ValueError("send either value or not_detected")
        if self.value is not None and self.not_detected is not None:
            raise ValueError("send either value or not_detected, not both")
        return self


class ReturnRequest(BaseModel):
    review_note: str = Field(min_length=5, max_length=300)


class CorrectionIn(LabResultIn):
    correction_reason: str = Field(min_length=5, max_length=300)


class LabResultOut(BaseModel):
    lab_result_id: int
    sample_label: str
    parameter: str
    value: float | None
    unit: str
    state: str
    version: int
    submitted_by: int
    verified_by: int | None
    verified_at: datetime | None
