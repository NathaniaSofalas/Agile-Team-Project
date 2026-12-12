"""The engine against cases from the sample data (SLS 614 rule set 3)."""
from app.services.assessment_engine import Evidence, Limit, assess, check_limit, pick_evidence

LIMITS = [
    Limit(5, "PH", "COMPLIANCE", "RANGE", 6.5, 8.5, "pH", "PH_HIGH", "PH_LOW"),
    Limit(6, "TURBIDITY", "COMPLIANCE", "MAX", None, 2, "NTU", "TURBIDITY_HIGH"),
    Limit(7, "COLOUR", "COMPLIANCE", "MAX", None, 15, "Hazen", "COLOUR_HIGH"),
    Limit(8, "TDS", "COMPLIANCE", "MAX", None, 500, "mg/L", "TDS_HIGH"),
    Limit(9, "HARDNESS", "COMPLIANCE", "MAX", None, 250, "mg/L as CaCO3", "HARDNESS_HIGH"),
    Limit(10, "EC", "SCREENING", "MAX", None, 750, "µS/cm", "EC_HIGH"),
    Limit(11, "TEMPERATURE", "SUPPORT_ONLY", "RANGE", 0, 45, "°C", "TEMP_OUT_OF_RANGE"),
]
REQUIRED_WELL_DRINKING = ["PH", "TURBIDITY", "COLOUR", "TDS", "HARDNESS"]


def robot(ph, turb, ec, temp, ph_valid=True):
    return [Evidence("PH", ph, "pH", "DEVICE", 1, valid=ph_valid), Evidence("TURBIDITY", turb, "NTU", "DEVICE", 2),
            Evidence("EC", ec, "µS/cm", "DEVICE", 3), Evidence("TDS", round(ec * 0.65), "mg/L", "DEVICE", 4),
            Evidence("TEMPERATURE", temp, "°C", "DEVICE", 5)]


def run(readings, lab=()):
    return assess(pick_evidence(readings, list(lab)), LIMITS, REQUIRED_WELL_DRINKING)


def test_wt1002_salty_well_is_outside_limit():
    out = run(robot(7.9, 1.2, 1850, 29.1))
    codes = {f.finding_code: f for f in out.findings}
    assert out.result_state == "OUTSIDE_LIMIT"
    assert codes["TDS_HIGH"].finding_type == "COMPLIANCE" and codes["TDS_HIGH"].observed_value == 1202
    assert codes["EC_HIGH"].finding_type == "SCREENING"


def test_wt1001_robot_only_is_limited_screening():
    out = run(robot(7.2, 0.8, 620, 28.6))
    assert out.result_state == "LIMITED_SCREENING"
    assert sorted(out.missing_required) == ["COLOUR", "HARDNESS"]


def test_wt1001_with_lab_results_is_all_evaluated():
    lab = [Evidence("HARDNESS", 180, "mg/L as CaCO3", "LAB_VERIFIED", lab_result_id=1),
           Evidence("COLOUR", 5, "Hazen", "LAB_VERIFIED", lab_result_id=9)]
    out = run(robot(7.2, 0.8, 620, 28.6), lab)
    assert out.result_state == "ALL_EVALUATED_TESTS_WITHIN_LIMITS"
    assert {e.lab_result_id for e in out.used if e.lab_result_id} == {1, 9}


def test_failed_required_reading_is_measurement_failed():
    out = run(robot(None, 1.0, 700, 29.4, ph_valid=False))
    assert out.result_state == "MEASUREMENT_FAILED" and out.failed_required == ["PH"]


def test_low_ph_uses_low_finding_code():
    out = run(robot(6.1, 1.1, 480, 28.2))
    assert [f.finding_code for f in out.findings] == ["PH_LOW"]


def test_limit_boundary_is_inclusive():
    lim = LIMITS[1]
    assert check_limit(Evidence("TURBIDITY", 2.0, "NTU", "DEVICE"), lim) is None
    assert check_limit(Evidence("TURBIDITY", 2.01, "NTU", "DEVICE"), lim).finding_code == "TURBIDITY_HIGH"


def test_support_only_never_makes_a_finding():
    assert check_limit(Evidence("TEMPERATURE", 60, "°C", "DEVICE"), LIMITS[6]) is None


def test_lab_result_beats_robot_reading():
    best = pick_evidence([Evidence("TDS", 1202, "mg/L", "DEVICE", 4)], [Evidence("TDS", 1560, "mg/L", "LAB_VERIFIED", lab_result_id=3)])
    assert best["TDS"].source == "LAB_VERIFIED" and best["TDS"].value == 1560


def test_unit_mismatch_is_not_compared():
    out = run(robot(7.2, 0.8, 620, 28.6), [Evidence("HARDNESS", 4.1, "mmol/L", "LAB_VERIFIED", lab_result_id=4)])
    assert all(f.parameter != "HARDNESS" for f in out.findings)


def test_no_published_rules_is_not_assessed():
    out = assess({}, [], [], rules_available=False)
    assert out.result_state == "NOT_ASSESSED" and out.assessed is False


def test_absent_rule_for_e_coli():
    lim = Limit(20, "E_COLI", "COMPLIANCE", "ABSENT", None, None, "per 100 mL", "E_COLI_DETECTED")
    assert check_limit(Evidence("E_COLI", None, "per 100 mL", "LAB_VERIFIED", not_detected=True), lim) is None
    assert check_limit(Evidence("E_COLI", 3, "per 100 mL", "LAB_VERIFIED", not_detected=False), lim).finding_code == "E_COLI_DETECTED"
