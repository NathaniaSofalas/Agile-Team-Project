"""One error shape for the whole API, and the mapping from SQL Server errors to API error codes.

Every error the frontend sees looks like:
    {"error": {"code": "LAB_SELF_VERIFY", "message": "...", "field": null}}
The codes are listed in the API contract, section "Error codes".
"""
import logging
import re

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import DBAPIError

log = logging.getLogger("smart_water")


class AppError(Exception):
    """Raise this anywhere (service, repository) to return a clean API error."""

    def __init__(self, code: str, message: str, status: int = 400, field: str | None = None):
        super().__init__(message)
        self.code = code          # e.g. "NOT_FOUND"; the frontend checks this
        self.message = message    # a sentence a person can read
        self.status = status      # the HTTP status code, e.g. 404
        self.field = field        # the request field that is wrong, if there is one


def not_found(what: str = "Not found") -> AppError:
    return AppError("NOT_FOUND", what, 404)


# ---------------------------------------------------------------------------------------------
# SQL Server error -> API error
# Our triggers THROW 51000 with a message that starts with the table name ("lab_result: ...").
# The rules below match the start of that message. Order matters: first match wins.
# (A later V005 can give each rule its own number, 51001, 51002, ... so this does not depend on wording.)
# ---------------------------------------------------------------------------------------------
TRIGGER_RULES: list[tuple[str, str, int]] = [
    (r"only a WATER_TESTER device can upload|device must be a PURIFIER_MONITOR", "DEVICE_TYPE", 403),
    (r"measurement: unit|rule_limit: unit|lab_result: convert to the canonical unit", "UNIT_INVALID", 422),
    (r"calibration belongs to another device|calibration is for another|"
     r"calibration: (name the probe|probe belongs|this probe|the probe was not)", "CALIBRATION_INVALID", 422),
    (r"measurement: (probe|a DIRECT|method does not match|the probe was not)", "PROBE_INVALID", 422),
    (r"only a LAB_REVIEWER can verify", "LAB_NOT_REVIEWER", 403),
    (r"lab_result: state change not allowed|lab_result: new rows start", "LAB_WORKFLOW", 409),
    (r"only VERIFIED lab results can be evidence", "LAB_NOT_VERIFIED", 409),
    (r"Only DRAFT content can be changed|PUBLISHED set cannot be edited|only DRAFT (can change|sets can be deleted)",
     "CONTENT_LOCKED", 409),
    (r"append-only|insert-only|never deleted|uploaded values cannot change|submitted values cannot change|"
     r"verification cannot be changed|only an active", "HISTORY_LOCKED", 409),
    (r"water_source", "WATER_SOURCE_INVALID", 422),
    (r"status can only move forward", "ALERT_WORKFLOW", 409),
]

CHECK_RULES: list[tuple[str, str, int]] = [
    (r"ck_labresult_two_person", "LAB_SELF_VERIFY", 409),
    (r"ux_(rule|message|treatment)_set_one_published", "ALREADY_PUBLISHED", 409),
    (r"fk_\w+_param\b", "UNKNOWN_PARAMETER", 422),
    (r"PK__device_n|device_nonce", "DEVICE_REPLAY", 409),
]


def error_text(exc: Exception) -> str:
    """All the text pyodbc gives for an error, as one string."""
    parts = []
    for arg in exc.args:
        parts.append(str(arg))
    return " ".join(parts)


def sql_error_number(exc: Exception) -> int | None:
    """pyodbc writes the SQL Server error number in brackets, e.g. '... (51000)'. Pull it out."""
    match = re.search(r"\((\d{3,6})\)", error_text(exc))
    if match is None:
        return None
    return int(match.group(1))


def map_db_error(exc: Exception) -> AppError:
    """Turn a SQL Server error into an AppError the frontend understands."""
    text = error_text(exc)
    number = sql_error_number(exc)
    # cannot reach SQL Server: stopped, wrong server name, wrong login, or no ODBC driver
    if re.search(r"08001|08S01|IM002|HYT00|Login failed", text):
        return AppError("DATABASE_UNAVAILABLE",
                        "Cannot connect to SQL Server. Check DB_SERVER, DB_USER and DB_PASSWORD in .env "
                        "and that SQL Server is running.", 503)
    for pattern, code, status in CHECK_RULES:
        if re.search(pattern, text):
            return AppError(code, _clean(text), status)
    if number == 51000 or "51000" in text:
        for pattern, code, status in TRIGGER_RULES:
            if re.search(pattern, text):
                return AppError(code, _clean(text), status)
        return AppError("RULE_BROKEN", _clean(text), 409)
    if number in (2627, 2601):
        return AppError("DUPLICATE", "That record already exists.", 409)
    if number == 547:
        return AppError("CONSTRAINT_FAILED", _clean(text), 422)
    log.exception("Unexpected database error", exc_info=exc)
    return AppError("SERVER_ERROR", "Something went wrong. Try again later.", 500)


def _clean(text: str) -> str:
    """Strip the ODBC driver prefix: '[Microsoft][ODBC Driver 18 for SQL Server][SQL Server]message (51000)'."""
    text = re.sub(r"\[[^\]]*\]", "", text)
    text = re.sub(r"\(\d+\)\s*\(SQLExecDirectW\)", "", text)
    return re.sub(r"\s+", " ", text).strip(" ;'\"")


def _body(code: str, message: str, field: str | None = None) -> dict:
    return {"error": {"code": code, "message": message, "field": field}}


def error_response(error: AppError) -> JSONResponse:
    """Build the error reply without raising. Use it only when the request must still be saved
    (for example the failed-login count), because raising an AppError rolls everything back."""
    return JSONResponse(status_code=error.status, content=_body(error.code, error.message, error.field))


def install_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def _app_error(_: Request, exc: AppError):
        return JSONResponse(status_code=exc.status, content=_body(exc.code, exc.message, exc.field))

    @app.exception_handler(RequestValidationError)
    async def _validation(_: Request, exc: RequestValidationError):
        # show the first problem only, e.g. field "pin": "String should have at least 4 characters"
        first = exc.errors()[0]
        location = first["loc"][1:]          # loc is like ("body", "pin"); drop "body"
        field = None
        if location:
            field = ".".join(str(part) for part in location)
        return JSONResponse(status_code=422, content=_body("VALIDATION_FAILED", first["msg"], field))

    @app.exception_handler(DBAPIError)
    async def _database_error(_: Request, exc: DBAPIError):
        # SQLAlchemy wraps the SQL Server error; exc.orig is the original pyodbc error
        err = map_db_error(exc.orig)
        return JSONResponse(status_code=err.status, content=_body(err.code, err.message))

    @app.exception_handler(Exception)
    async def _unexpected(_: Request, exc: Exception):
        log.exception("Unhandled error", exc_info=exc)
        return JSONResponse(status_code=500, content=_body("SERVER_ERROR", "Something went wrong. Try again later."))
