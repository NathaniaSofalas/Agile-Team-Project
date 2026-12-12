"""Device API (ESP32 robot and purifier monitor). Every call is signed; see DeviceService.authenticate.

These endpoints read the raw body first (the signature is worked out over the exact bytes sent),
then check it against the schema with read_json().
"""
from fastapi import APIRouter, Depends, Request, Response, status
from pydantic import ValidationError

from app.api.deps import SessionDep, raw_body
from app.core.errors import AppError
from app.schemas.device import AssessmentOut, CalibrationUpload, PurifierEvent, WaterTestUpload
from app.services.device_service import DeviceService

router = APIRouter(prefix="/device", tags=["device"])


def read_json(schema, body: bytes):
    """Check the raw body against a schema and return the filled-in schema object."""
    try:
        return schema.model_validate_json(body)
    except ValidationError as error:
        first = error.errors()[0]
        field = ".".join(str(part) for part in first["loc"])
        raise AppError("VALIDATION_FAILED", first["msg"], 422, field) from None


def body_doc(schema) -> dict:
    """Tell the Swagger page (/docs) which JSON these endpoints expect."""
    return {"requestBody": {"required": True, "content": {"application/json": {"schema": schema.model_json_schema()}}}}


@router.post("/tests", response_model=AssessmentOut, status_code=status.HTTP_201_CREATED,
             openapi_extra=body_doc(WaterTestUpload))
def upload_test(request: Request, response: Response, session: SessionDep, body: bytes = Depends(raw_body)):
    upload = read_json(WaterTestUpload, body)
    service = DeviceService(session)
    caller = service.authenticate(request.method, request.url.path, dict(request.headers), body)
    result, created = service.upload_test(caller, upload, body)
    if not created:
        response.status_code = status.HTTP_200_OK    # same test sent again: nothing new was saved
    return result


@router.post("/calibrations", status_code=status.HTTP_201_CREATED, openapi_extra=body_doc(CalibrationUpload))
def upload_calibration(request: Request, session: SessionDep, body: bytes = Depends(raw_body)):
    calibration = read_json(CalibrationUpload, body)
    service = DeviceService(session)
    caller = service.authenticate(request.method, request.url.path, dict(request.headers), body)
    calibration_id = service.upload_calibration(caller, calibration)
    return {"calibration_id": calibration_id}


@router.get("/package")
def get_package(request: Request, session: SessionDep, have: int | None = None):
    service = DeviceService(session)
    service.authenticate(request.method, request.url.path, dict(request.headers), b"")
    package = service.newest_package(have)
    if package is None:
        return Response(status_code=status.HTTP_304_NOT_MODIFIED)    # the robot already has the newest
    return package


@router.post("/package/{package_id}/installed", status_code=status.HTTP_204_NO_CONTENT)
def package_installed(package_id: int, request: Request, session: SessionDep, body: bytes = Depends(raw_body)):
    service = DeviceService(session)
    caller = service.authenticate(request.method, request.url.path, dict(request.headers), body)
    service.package_installed(caller, package_id)


@router.post("/purifier/events", status_code=status.HTTP_201_CREATED, openapi_extra=body_doc(PurifierEvent))
def purifier_event(request: Request, response: Response, session: SessionDep, body: bytes = Depends(raw_body)):
    event = read_json(PurifierEvent, body)
    service = DeviceService(session)
    caller = service.authenticate(request.method, request.url.path, dict(request.headers), body)
    reading_ids, is_repeat = service.purifier_event(caller, event)
    if is_repeat:
        response.status_code = status.HTTP_200_OK
    return {"reading_ids": reading_ids}
