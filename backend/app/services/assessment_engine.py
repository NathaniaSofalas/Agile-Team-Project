"""The assessment engine: decides a test's result from its evidence and the approved rules.

This file is PURE Python: no database, no web. It takes plain data in and gives plain data out,
so it is easy to unit-test (tests/unit/test_assessment_engine.py) and the robot firmware team can
read it as the reference for the on-device judgement.

Result states, checked in this order (data dictionary: assessment):
  1. NOT_ASSESSED                    no published rule set
  2. MEASUREMENT_FAILED              a required parameter only has a failed reading
  3. OUTSIDE_LIMIT                   any COMPLIANCE finding
  4. LIMITED_SCREENING               some required parameter has no usable evidence yet
  5. ALL_EVALUATED_TESTS_WITHIN_LIMITS  everything required was evaluated, no compliance finding
The system never says "safe".
"""
from dataclasses import dataclass, field


@dataclass
class Evidence:
    parameter: str
    value: float | None
    unit: str
    source: str                      # "DEVICE" or "LAB_VERIFIED"
    measurement_id: int | None = None
    lab_result_id: int | None = None
    valid: bool = True
    not_detected: bool | None = None


@dataclass
class Limit:
    rule_limit_id: int
    parameter: str
    rule_type: str                   # COMPLIANCE | SCREENING | SUPPORT_ONLY
    operator: str                    # RANGE | MAX | MIN | ABSENT
    min_value: float | None
    max_value: float | None
    unit: str
    finding_code: str
    finding_code_low: str | None = None


@dataclass
class Finding:
    finding_code: str
    rule_limit_id: int
    finding_type: str
    parameter: str
    observed_value: float | None
    limit_value: float | None
    evidence_source: str


@dataclass
class Outcome:
    result_state: str
    assessed: bool
    findings: list[Finding] = field(default_factory=list)
    used: list[Evidence] = field(default_factory=list)       # evidence that went into the decision
    missing_required: list[str] = field(default_factory=list)
    failed_required: list[str] = field(default_factory=list)


def pick_evidence(readings: list[Evidence], lab: list[Evidence]) -> dict[str, Evidence]:
    """Choose one piece of evidence per parameter.
    A verified lab result beats a robot reading, and a valid robot reading beats a failed one."""
    best = {}
    for reading in readings:
        current = best.get(reading.parameter)
        if current is None:
            best[reading.parameter] = reading
        elif not current.valid and reading.valid:
            best[reading.parameter] = reading

    for result in lab:
        best[result.parameter] = result
    return best


def is_detected(evidence: Evidence) -> bool:
    """For 'must be absent' limits (e.g. E. coli): was it found?"""
    if evidence.not_detected is True:
        return False
    if evidence.not_detected is False:
        return True
    # no not_detected flag: any value above zero counts as found
    return evidence.value is not None and evidence.value > 0


def check_limit(evidence: Evidence, limit: Limit) -> Finding | None:
    """Compare one value with one limit. Returns a Finding if the limit is broken, otherwise None.
    'Max 2' means 2.00 passes and 2.01 fails."""
    if limit.rule_type == "SUPPORT_ONLY":
        return None
    if not evidence.valid:
        return None

    code = None
    limit_value = None

    if limit.operator == "ABSENT":
        if is_detected(evidence):
            code = limit.finding_code

    elif evidence.value is not None:
        checks_max = limit.operator in ("MAX", "RANGE") and limit.max_value is not None
        checks_min = limit.operator in ("MIN", "RANGE") and limit.min_value is not None

        if checks_max and evidence.value > limit.max_value:
            code = limit.finding_code
            limit_value = limit.max_value
        elif checks_min and evidence.value < limit.min_value:
            # some limits have their own code for "too low" (e.g. PH_LOW)
            code = limit.finding_code_low or limit.finding_code
            limit_value = limit.min_value

    if code is None:
        return None
    return Finding(code, limit.rule_limit_id, limit.rule_type, evidence.parameter,
                   evidence.value, limit_value, evidence.source)


def assess(evidence: dict[str, Evidence], limits: list[Limit], required: list[str],
           rules_available: bool = True) -> Outcome:
    """Judge a test. evidence = one item per parameter (from pick_evidence)."""
    if not rules_available:
        return Outcome("NOT_ASSESSED", assessed=False)

    # 1. compare every limit with its evidence
    findings = []
    codes_found = []
    for limit in limits:
        item = evidence.get(limit.parameter)
        if item is None:
            continue
        if limit.unit != item.unit:
            # Units are checked by the database since V004. If they still differ, do not compare.
            continue
        finding = check_limit(item, limit)
        if finding is not None and finding.finding_code not in codes_found:
            findings.append(finding)
            codes_found.append(finding.finding_code)

    # 2. which required parameters failed, and which have no evidence at all
    failed = []
    missing = []
    for parameter in required:
        if parameter not in evidence:
            missing.append(parameter)
        elif not evidence[parameter].valid:
            failed.append(parameter)

    has_compliance_finding = False
    for finding in findings:
        if finding.finding_type == "COMPLIANCE":
            has_compliance_finding = True

    # 3. the result state, in this order
    if failed:
        state = "MEASUREMENT_FAILED"
    elif has_compliance_finding:
        state = "OUTSIDE_LIMIT"
    elif missing:
        state = "LIMITED_SCREENING"
    else:
        state = "ALL_EVALUATED_TESTS_WITHIN_LIMITS"

    used = list(evidence.values())
    return Outcome(state, True, findings, used, missing, failed)
