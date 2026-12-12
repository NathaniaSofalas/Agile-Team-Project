"""Device API shapes (API contract: Device API)."""
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field, model_validator

from app.schemas.common import IntendedUse, Language, ResultState, SourceType

Method = Literal["DIRECT", "DERIVED", "COLORIMETRIC", "OTHER"]


class DeviceCaller(BaseModel):
    """The device that signed the request (filled in by the signature check)."""
    device_id: str
    device_type: Literal["WATER_TESTER", "PURIFIER_MONITOR"]
    site_id: int | None = None


class MeasurementIn(BaseModel):
    parameter: str = Field(pattern=r"^[A-Z][A-Z0-9_]*$", max_length=24)
    value: float | None = None
    unit: str = Field(max_length=32)
    valid: bool = True
    method: Method = "DIRECT"
    probe_label: str | None = Field(default=None, max_length=40)
    calibration_id: int | None = None
    derived_from: str | None = Field(default=None, description="Parameter of the reading in the same test it was calculated from")
    derivation_version: str | None = Field(default=None, max_length=30)

    @model_validator(mode="after")
    def check_rules(self):
        """Checks that need more than one field. Pydantic runs this after the single-field checks."""
        if self.valid and self.value is None:
            raise ValueError("a valid reading needs a value")

        has_derivation = self.derived_from is not None and self.derivation_version is not None
        if self.method == "DERIVED" and not has_derivation:
            raise ValueError("a DERIVED reading needs derived_from and derivation_version")
        if self.method != "DERIVED" and has_derivation:
            raise ValueError("only a DERIVED reading has derived_from and derivation_version")
        return self


class DeviceAssessmentIn(BaseModel):
    result_state: ResultState
    findings: list[str] = []


class WaterTestUpload(BaseModel):
    test_id: str = Field(pattern=r"^WT-[0-9A-Z-]+$", max_length=40)
    device_time: datetime
    source_type: SourceType
    intended_use: IntendedUse
    language: Language = "ta"
    water_source_id: int | None = None
    offline: bool = False
    package_id: int | None = None
    claim_code_verifier: str = Field(pattern=r"^[0-9a-f]{64}$")
    claim_expires_at: datetime
    measurements: list[MeasurementIn] = Field(min_length=1)
    device_assessment: DeviceAssessmentIn | None = None


class FindingOut(BaseModel):
    finding_code: str
    parameter: str
    finding_type: str
    observed_value: float | None = None
    limit_value: float | None = None
    evidence_source: str


class AssessmentOut(BaseModel):
    test_id: str
    assessment_id: int | None
    kind: str
    result_state: ResultState
    rule_set_version: int | None
    findings: list[FindingOut] = []


class CalibrationUpload(BaseModel):
    probe_label: str
    parameter: str
    points: list[dict] = Field(min_length=1, description='[{"ref": 7.00, "read": 7.02}, ...]')
    done_at: datetime
    due_at: datetime
    technician_id: int


class PurifierMetric(BaseModel):
    metric_code: str = Field(pattern=r"^[A-Z][A-Z0-9_]*$", max_length=40)
    numeric_value: float | None = None
    state_value: str | None = Field(default=None, max_length=40)
    unit: str | None = Field(default=None, max_length=32)
    valid: bool = True


class PurifierEvent(BaseModel):
    device_event_id: str = Field(max_length=64)
    device_time: datetime
    metrics: list[PurifierMetric] = Field(min_length=1)
