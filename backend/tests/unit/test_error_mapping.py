"""SQL Server errors (as pyodbc reports them) become clean API errors."""
import pytest

from app.core.errors import map_db_error


class FakePyodbcError(Exception):
    pass


def err(msg: str, number: int):
    return FakePyodbcError("42000", f"[42000] [Microsoft][ODBC Driver 18 for SQL Server][SQL Server]{msg} ({number}) (SQLExecDirectW)")


@pytest.mark.parametrize("msg,number,code,status", [
    ("lab_result: only a LAB_REVIEWER can verify", 51000, "LAB_NOT_REVIEWER", 403),
    ("The UPDATE statement conflicted with the CHECK constraint \"ck_labresult_two_person\".", 547, "LAB_SELF_VERIFY", 409),
    ("measurement: unit must be the canonical unit in parameter_definition", 51000, "UNIT_INVALID", 422),
    ("measurement: a DIRECT or COLORIMETRIC reading must name its probe", 51000, "PROBE_INVALID", 422),
    ("measurement: calibration is for another parameter or another probe", 51000, "CALIBRATION_INVALID", 422),
    ("Only DRAFT content can be changed", 51000, "CONTENT_LOCKED", 409),
    ("assessment: append-only; write a REASSESSMENT instead", 51000, "HISTORY_LOCKED", 409),
    ("test: only a WATER_TESTER device can upload water tests", 51000, "DEVICE_TYPE", 403),
    ("Cannot insert duplicate key row in object 'dbo.rule_set' with unique index 'ux_rule_set_one_published'.", 2601,
     "ALREADY_PUBLISHED", 409),
    ("Violation of PRIMARY KEY constraint 'PK__device_n__1A2B'. Cannot insert duplicate key in object 'dbo.device_nonce'.",
     2627, "DEVICE_REPLAY", 409),
    ("The INSERT statement conflicted with the FOREIGN KEY constraint \"fk_measurement_param\".", 547, "UNKNOWN_PARAMETER", 422),
    ("Violation of UNIQUE KEY constraint 'uk_user_username'.", 2627, "DUPLICATE", 409),
])
def test_mapping(msg, number, code, status):
    e = map_db_error(err(msg, number))
    assert (e.code, e.status) == (code, status)
    assert "[Microsoft]" not in e.message
