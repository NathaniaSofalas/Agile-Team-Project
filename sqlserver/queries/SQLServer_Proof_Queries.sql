-- =====================================================================
-- Smart Water Intelligence (FLOH2O) · PROOF QUERIES · SQL Server 2019+
--
-- Purpose: show, with the sample data, that the database does what the
-- project promises:
--   robot reads the water  →  the result is judged against SLS 614
--   →  lab evidence confirms it  →  safe, honest treatment advice
--   →  the family is told  →  purifiers are monitored  →  everything is traceable.
--
-- Run after: SQLServer_V001, V002, V003, V004 and SQLServer_Seed_Sample_Data_v2.1.sql.
-- (Without V004, checks 15-21 in part 9 will show ACCEPTED: that is the gap V004 closes.)
-- Run one query at a time in SSMS (select it, press F5) and look at the grid.
-- Nothing here changes data: part 9 runs inside transactions that are rolled back.
--
-- Change the test or household at the top of a query to look at another one.
-- =====================================================================
USE [smart_water];
GO

/* =====================================================================
   PART 1 · ROBOT OUTPUT
   Objective: the robot's readings are stored with where they came from
   (probe, calibration, measured or calculated) and compared with SLS 614.
   ===================================================================== */

-- Q1. One test, every robot reading, with its probe, calibration and the limit.
--     Look for: TDS is DERIVED from the EC reading; each reading says if its
--     calibration was in force when the test was taken.
DECLARE @test_id VARCHAR(40) = 'WT-1002';

SELECT  m.measurement_id                         AS reading,
        m.parameter,
        m.value,
        m.unit,
        m.measurement_method                     AS how_measured,
        sp.probe_label                           AS probe,
        CASE WHEN m.derived_from_measurement_id IS NOT NULL
             THEN CONCAT('from reading ', m.derived_from_measurement_id, ' (', src.parameter, ' ', src.value, ') using ', m.derivation_version)
        END                                      AS calculated_from,
        m.calibration_id,
        CASE WHEN m.calibration_id IS NULL                 THEN 'no calibration recorded'
             WHEN t.device_time <  c.done_at               THEN 'calibrated AFTER the test'
             WHEN t.device_time >= c.due_at                THEN 'calibration OVERDUE'
             ELSE 'in force' END                 AS calibration_status,
        rl.rule_type,
        CASE rl.operator WHEN 'RANGE' THEN CONCAT(CAST(rl.min_value AS DECIMAL(12,1)), ' to ', CAST(rl.max_value AS DECIMAL(12,1)))
                         WHEN 'MAX'   THEN CONCAT('max ', CAST(rl.max_value AS DECIMAL(12,1)))
                         WHEN 'MIN'   THEN CONCAT('min ', CAST(rl.min_value AS DECIMAL(12,1))) END AS sls_limit,
        CASE WHEN m.valid = 0                                         THEN 'READING FAILED'
             WHEN rl.rule_limit_id IS NULL                            THEN 'no limit'
             WHEN rl.rule_type = 'SUPPORT_ONLY'                       THEN 'support only'
             WHEN rl.max_value IS NOT NULL AND m.value > rl.max_value THEN 'ABOVE LIMIT'
             WHEN rl.min_value IS NOT NULL AND m.value < rl.min_value THEN 'BELOW LIMIT'
             ELSE 'within limit' END             AS verdict
FROM dbo.measurement m
JOIN dbo.test t                 ON t.test_id = m.test_id
LEFT JOIN dbo.sensor_probe sp   ON sp.probe_id = m.probe_id
LEFT JOIN dbo.calibration c     ON c.calibration_id = m.calibration_id
LEFT JOIN dbo.measurement src   ON src.measurement_id = m.derived_from_measurement_id
LEFT JOIN dbo.rule_set rs       ON rs.status = 'PUBLISHED'
LEFT JOIN dbo.rule_limit rl     ON rl.rule_set_version = rs.version
                               AND rl.parameter = m.parameter
                               AND rl.source_type IN (t.source_type, 'ANY')
                               AND rl.intended_use IN (t.intended_use, 'ANY')
WHERE m.test_id = @test_id
ORDER BY m.measurement_id;
GO

-- Q2. All robot tests on one screen (one row per test).
--     Look for: the robot measured pH, turbidity, EC and temperature, and calculated TDS.
--     WT-1005 shows a failed pH reading instead of a made-up number.
SELECT  t.test_id,
        s.name                                                       AS site,
        t.device_id                                                  AS robot,
        t.source_type,
        t.intended_use,
        CAST(t.device_time AS DATE)                                  AS tested_on,
        MAX(CASE WHEN m.parameter = 'PH'          THEN COALESCE(CAST(m.value AS VARCHAR(20)), 'FAILED') END) AS ph,
        MAX(CASE WHEN m.parameter = 'TURBIDITY'   THEN m.value END) AS turbidity_ntu,
        MAX(CASE WHEN m.parameter = 'EC'          THEN m.value END) AS ec_us_cm,
        MAX(CASE WHEN m.parameter = 'TDS'         THEN m.value END) AS tds_mg_l_derived,
        MAX(CASE WHEN m.parameter = 'TEMPERATURE' THEN m.value END) AS temp_c,
        SUM(CASE WHEN m.valid = 0 THEN 1 ELSE 0 END)                AS failed_readings
FROM dbo.test t
JOIN dbo.device d       ON d.device_id = t.device_id
JOIN dbo.site s         ON s.site_id = d.site_id
JOIN dbo.measurement m  ON m.test_id = t.test_id
GROUP BY t.test_id, s.name, t.device_id, t.source_type, t.intended_use, t.device_time
ORDER BY t.test_id;
GO

/* =====================================================================
   PART 2 · RESULT
   Objective: every test gets an honest result state (never "safe"),
   with the findings that caused it.
   ===================================================================== */

-- Q3. The current result of every test (latest assessment) and why.
WITH latest AS (
    SELECT a.*, ROW_NUMBER() OVER (PARTITION BY a.test_id ORDER BY a.created_at DESC, a.assessment_id DESC) AS rn
    FROM dbo.assessment a
)
SELECT  l.test_id,
        l.assessment_id,
        l.kind                                   AS judged_by,
        l.result_state,
        l.rule_set_version                       AS rule_set,
        COALESCE(STRING_AGG(CASE WHEN f.finding_code IS NOT NULL THEN
                                 CONCAT(f.finding_code, ' (', CAST(f.observed_value AS DECIMAL(12,2)), ' vs ', CAST(f.limit_value AS DECIMAL(12,2)), ', ',
                                        f.finding_type, ', ', f.evidence_source, ')') END, '; ')
                 WITHIN GROUP (ORDER BY f.finding_code), '—') AS findings
FROM latest l
LEFT JOIN dbo.finding f ON f.assessment_id = l.assessment_id
WHERE l.rn = 1
GROUP BY l.test_id, l.assessment_id, l.kind, l.result_state, l.rule_set_version
ORDER BY l.test_id;
GO

-- Q4. Why is a result only LIMITED_SCREENING?  Required tests that have no evidence yet.
--     Look for: robot-only tests of drinking wells are missing COLOUR and HARDNESS,
--     which only the lab can give. That is why the system never says "all within limits" for them.
WITH latest AS (
    SELECT a.*, ROW_NUMBER() OVER (PARTITION BY a.test_id ORDER BY a.created_at DESC, a.assessment_id DESC) AS rn
    FROM dbo.assessment a
),
evidence AS (      -- parameters this assessment actually had a usable value for
    SELECT ai.assessment_id, m.parameter
    FROM dbo.assessment_input ai JOIN dbo.measurement m ON m.measurement_id = ai.measurement_id
    WHERE m.valid = 1
    UNION
    SELECT ai.assessment_id, lr.parameter
    FROM dbo.assessment_input ai JOIN dbo.lab_result lr ON lr.lab_result_id = ai.lab_result_id
)
SELECT  l.test_id,
        l.result_state,
        t.source_type, t.intended_use,
        STRING_AGG(rt.parameter, ', ') WITHIN GROUP (ORDER BY rt.parameter)                                    AS required_tests,
        COALESCE(STRING_AGG(CASE WHEN e.parameter IS NULL THEN rt.parameter END, ', ')
                 WITHIN GROUP (ORDER BY rt.parameter), 'none: all required tests have evidence')               AS still_missing
FROM latest l
JOIN dbo.test t               ON t.test_id = l.test_id
JOIN dbo.required_test rt     ON rt.rule_set_version = l.rule_set_version
                             AND rt.source_type  IN (t.source_type, 'ANY')
                             AND rt.intended_use IN (t.intended_use, 'ANY')
LEFT JOIN evidence e          ON e.assessment_id = l.assessment_id AND e.parameter = rt.parameter
WHERE l.rn = 1
GROUP BY l.test_id, l.result_state, t.source_type, t.intended_use
ORDER BY l.test_id;
GO

-- Q5. How a result changed over time: DEVICE → SERVER → REASSESSMENT with lab evidence.
--     Look for: WT-1001 goes from LIMITED_SCREENING to ALL_EVALUATED_TESTS_WITHIN_LIMITS once
--     the lab hardness and colour results are verified; the old assessments are kept, not overwritten.
SELECT  a.test_id,
        a.assessment_id,
        a.kind,
        a.result_state,
        a.supersedes_id                           AS replaces_assessment,
        a.created_at,
        COALESCE((SELECT STRING_AGG(CONCAT(lr.parameter, ' ', CAST(lr.value AS DECIMAL(12,2)), ' ', lr.unit, ' (lab #', lr.lab_result_id, ')'), '; ')
                  FROM dbo.assessment_input ai JOIN dbo.lab_result lr ON lr.lab_result_id = ai.lab_result_id
                  WHERE ai.assessment_id = a.assessment_id), '— robot readings only') AS lab_evidence_used,
        (SELECT COUNT(*) FROM dbo.finding f WHERE f.assessment_id = a.assessment_id) AS findings
FROM dbo.assessment a
WHERE a.test_id IN (SELECT test_id FROM dbo.assessment GROUP BY test_id HAVING COUNT(*) > 1)
ORDER BY a.test_id, a.created_at, a.assessment_id;
GO

/* =====================================================================
   PART 3 · LAB CONFIRMATION (two-person rule)
   Objective: lab numbers only count after a second person, with the
   LAB_REVIEWER role, has verified them.
   ===================================================================== */

-- Q6. Every lab result, who entered it and who verified it.
SELECT  lr.lab_result_id,
        ls.test_id,
        lr.sample_label,
        lr.parameter,
        CAST(lr.value AS DECIMAL(12,2))          AS value,
        lr.unit,
        lr.method,
        lr.version,
        lr.is_current,
        lr.state,
        sub.username                             AS entered_by,
        ver.username                             AS verified_by,
        ver.role                                 AS verifier_role,
        CASE WHEN lr.state = 'VERIFIED' AND lr.verified_by <> lr.submitted_by THEN 'yes: two different people'
             WHEN lr.state = 'VERIFIED'                                       THEN 'NO (should never happen)'
             ELSE 'not yet: cannot be used as evidence' END AS usable_as_evidence,
        COALESCE(lr.correction_reason, lr.review_note) AS note
FROM dbo.lab_result lr
JOIN dbo.lab_sample ls        ON ls.sample_label = lr.sample_label
JOIN dbo.user_account sub     ON sub.user_id = lr.submitted_by
LEFT JOIN dbo.user_account ver ON ver.user_id = lr.verified_by
ORDER BY lr.sample_label, lr.parameter, lr.version;
GO

/* =====================================================================
   PART 4 · RECOMMENDATION (the Should feature)
   Objective: treatment advice is ranked, explains which problem it fixes,
   and is careful: robot-only evidence gives CONFIRM_FIRST, not RECOMMEND.
   ===================================================================== */

-- Q7. Every treatment item, with the findings it covers and the tests still needed.
SELECT  a.test_id,
        tr.assessment_id,
        a.kind                                    AS assessment_kind,
        tr.[rank],
        tr.status,
        COALESCE(tt.category, '— (no technology yet)') AS technology,
        rr.min_evidence                           AS rule_needs,
        (SELECT STRING_AGG(CONCAT(f.finding_code, ' [', f.evidence_source, ']'), ', ')
           FROM dbo.treatment_item_finding tif
           JOIN dbo.finding f ON f.assessment_id = tif.assessment_id AND f.finding_code = tif.finding_code
          WHERE tif.recommendation_id = tr.recommendation_id) AS fixes_findings,
        COALESCE((SELECT STRING_AGG(CONCAT(tit.parameter, ' (', tit.test_role, ')'), ', ')
                    FROM dbo.treatment_item_test tit
                   WHERE tit.recommendation_id = tr.recommendation_id), '—') AS tests_to_do_first,
        tr.caution_key,
        CASE tr.status
             WHEN 'RECOMMEND'     THEN 'Evidence is strong enough to suggest this option'
             WHEN 'CONFIRM_FIRST' THEN 'Robot evidence only: confirm with a lab test before spending money'
             WHEN 'BLOCKED'       THEN 'Missing information: cannot advise yet' END AS what_it_means
FROM dbo.treatment_recommendation tr
JOIN dbo.assessment a                ON a.assessment_id = tr.assessment_id
JOIN dbo.recommendation_rule rr      ON rr.rule_id = tr.rule_id
LEFT JOIN dbo.treatment_technology tt ON tt.technology_id = tr.technology_id
ORDER BY a.test_id, tr.assessment_id, tr.[rank];
GO

-- Q8. Safety check on the advice: no RECOMMEND for a rule that needs lab evidence
--     unless the finding it fixes really is LAB_VERIFIED. Expect: 0 rows.
SELECT  tr.recommendation_id, a.test_id, tt.category, rr.min_evidence, f.finding_code, f.evidence_source
FROM dbo.treatment_recommendation tr
JOIN dbo.assessment a            ON a.assessment_id = tr.assessment_id
JOIN dbo.recommendation_rule rr  ON rr.rule_id = tr.rule_id
JOIN dbo.treatment_item_finding tif ON tif.recommendation_id = tr.recommendation_id
JOIN dbo.finding f               ON f.assessment_id = tif.assessment_id AND f.finding_code = tif.finding_code
LEFT JOIN dbo.treatment_technology tt ON tt.technology_id = tr.technology_id
WHERE tr.status = 'RECOMMEND'
  AND rr.min_evidence = 'LAB_VERIFIED'
  AND rr.finding_code = f.finding_code
  AND f.evidence_source <> 'LAB_VERIFIED';
GO

-- Q9. The family's planning answers that shape the advice (Should feature).
SELECT  h.label                                   AS household,
        ht.test_id,
        ta.question_key,
        ta.answer,
        tq.use_for                                AS how_it_is_used
FROM dbo.treatment_answer ta
JOIN dbo.household_test ht      ON ht.household_test_id = ta.household_test_id
JOIN dbo.household h            ON h.household_id = ht.household_id
JOIN dbo.treatment_question tq  ON tq.treatment_set_version = ta.treatment_set_version AND tq.question_key = ta.question_key
ORDER BY h.label, ht.test_id, ta.question_key;
GO

/* =====================================================================
   PART 5 · WHAT THE FAMILY SEES
   Objective: a family sees only its own tests, in its own language, with
   reviewed wording and a clear limitation, and is told when something changes.
   ===================================================================== */

-- Q10. The family app screen for one household.
DECLARE @household_id BIGINT = 2;      -- Chunnakam house 4

WITH latest AS (
    SELECT a.*, ROW_NUMBER() OVER (PARTITION BY a.test_id ORDER BY a.created_at DESC, a.assessment_id DESC) AS rn
    FROM dbo.assessment a
)
SELECT  h.label                                   AS household,
        ht.test_id,
        ht.method                                 AS linked_by,
        l.result_state,
        f.finding_code,
        hg.guidance_key,
        t.language                                AS family_language,
        COALESCE(mt_lang.text, mt_en.text)        AS message_shown,
        sr.citation                               AS advice_source
FROM dbo.household_test ht
JOIN dbo.household h          ON h.household_id = ht.household_id
JOIN dbo.test t               ON t.test_id = ht.test_id
JOIN latest l                 ON l.test_id = ht.test_id AND l.rn = 1
LEFT JOIN dbo.finding f       ON f.assessment_id = l.assessment_id
LEFT JOIN dbo.health_guidance hg ON hg.message_set_version = l.message_set_version
                               AND hg.finding_code = f.finding_code
                               AND hg.source_type  IN (t.source_type, 'ANY')
                               AND hg.intended_use IN (t.intended_use, 'ANY')
LEFT JOIN dbo.message_template mt_lang ON mt_lang.message_set_version = l.message_set_version AND mt_lang.message_key = hg.guidance_key AND mt_lang.language = t.language
LEFT JOIN dbo.message_template mt_en   ON mt_en.message_set_version   = l.message_set_version AND mt_en.message_key   = hg.guidance_key AND mt_en.language   = 'en'
LEFT JOIN dbo.source_reference sr      ON sr.source_ref_id = hg.source_ref_id
WHERE ht.household_id = @household_id
  AND ht.unlinked_at IS NULL                         -- only tests this family currently owns
ORDER BY ht.test_id, f.finding_code;
GO

-- Q11. The general limitation every family sees, in all three languages.
SELECT  mt.message_set_version, mt.language, mt.text
FROM dbo.message_template mt
JOIN dbo.message_set ms ON ms.version = mt.message_set_version AND ms.status = 'PUBLISHED'
WHERE mt.message_key = 'LIMITATION_GENERAL'
ORDER BY CASE mt.language WHEN 'ta' THEN 1 WHEN 'si' THEN 2 ELSE 3 END;
GO

-- Q12. Notices and whether they reached the family.
SELECT  n.notice_id,
        h.label                                   AS household,
        n.event,
        COALESCE(n.test_id, CONCAT('purifier alert #', n.purifier_alert_id)) AS about,
        n.created_at,
        CASE WHEN n.read_at IS NULL THEN 'UNREAD' ELSE CONCAT('read ', CONVERT(VARCHAR(16), n.read_at, 120)) END AS read_status,
        COALESCE((SELECT STRING_AGG(CONCAT(d.channel, ':', d.status), ', ') FROM dbo.delivery d WHERE d.notice_id = n.notice_id), '— in-app only') AS deliveries
FROM dbo.notice n
JOIN dbo.household h ON h.household_id = n.household_id
ORDER BY n.notice_id;
GO

/* =====================================================================
   PART 6 · PURIFIER MONITORING (Device 2)
   Objective: know whether each family's purifier is installed, used and
   working, and act on alerts.
   ===================================================================== */

-- Q13. Purifier dashboard: every installation, its latest reading and open alerts.
WITH last_reading AS (
    SELECT pr.*, ROW_NUMBER() OVER (PARTITION BY pr.installation_id ORDER BY pr.device_time DESC, pr.reading_id DESC) AS rn
    FROM dbo.purifier_reading pr
)
SELECT  pi.installation_id,
        pi.device_id                              AS monitor,
        h.label                                   AS household,
        pi.purifier_label,
        pi.status,
        CAST(pi.installed_at AS DATE)             AS installed,
        CAST(pi.uninstalled_at AS DATE)           AS removed,
        CASE WHEN lr.reading_id IS NULL THEN '— no readings'
             ELSE CONCAT(lr.metric_code, ' = ',
                         CASE WHEN lr.state_value IS NOT NULL   THEN lr.state_value
                              WHEN lr.numeric_value IS NOT NULL THEN CONCAT(CAST(lr.numeric_value AS DECIMAL(12,2)), ' ', lr.unit)
                              ELSE 'no value' END,
                         CASE WHEN lr.valid = 0 THEN ' (INVALID)' ELSE '' END) END AS latest_reading,
        COALESCE((SELECT STRING_AGG(CONCAT(pa.alert_type, ' [', pa.status, ']'), ', ')
                    FROM dbo.purifier_alert pa
                   WHERE pa.installation_id = pi.installation_id AND pa.status <> 'RESOLVED'), '—') AS open_alerts
FROM dbo.purifier_installation pi
JOIN dbo.household h       ON h.household_id = pi.household_id
LEFT JOIN last_reading lr  ON lr.installation_id = pi.installation_id AND lr.rn = 1
ORDER BY pi.installation_id;
GO

-- Q14. Alert life cycle: from the reading that raised it to the family notice.
SELECT  pa.alert_id,
        pa.alert_type,
        pa.status,
        h.label                                   AS household,
        CASE WHEN pr.reading_id IS NULL THEN '— scheduled reminder (no reading)'
             ELSE CONCAT(pr.metric_code, ' = ', COALESCE(pr.state_value, CAST(CAST(pr.numeric_value AS DECIMAL(12,2)) AS VARCHAR(20)), 'no value'),
                         CASE WHEN pr.valid = 0 THEN ' (INVALID)' ELSE '' END) END AS raised_by_reading,
        pa.created_at,
        pa.resolved_at,
        DATEDIFF(HOUR, pa.created_at, pa.resolved_at) AS hours_to_resolve,
        (SELECT COUNT(*) FROM dbo.notice n WHERE n.purifier_alert_id = pa.alert_id) AS family_notices
FROM dbo.purifier_alert pa
JOIN dbo.purifier_installation pi ON pi.installation_id = pa.installation_id
JOIN dbo.household h              ON h.household_id = pi.household_id
LEFT JOIN dbo.purifier_reading pr ON pr.reading_id = pa.trigger_reading_id
ORDER BY pa.alert_id;
GO

/* =====================================================================
   PART 7 · TRACEABILITY AND GOVERNANCE
   Objective: every judgement can be explained later: which approved rules,
   wording and treatment content were used, and who did what.
   ===================================================================== */

-- Q15. Which approved versions judged each assessment.
SELECT  a.assessment_id, a.test_id, a.kind, a.result_state,
        a.rule_set_version,      rs.status AS rule_set_status,      rs.approval_ref AS rules_approved_by,
        a.message_set_version,   ms.review_ref   AS wording_reviewed_by,
        a.treatment_set_version, ts.approval_ref AS treatment_approved_by
FROM dbo.assessment a
LEFT JOIN dbo.rule_set rs      ON rs.version = a.rule_set_version
LEFT JOIN dbo.message_set ms   ON ms.version = a.message_set_version
LEFT JOIN dbo.treatment_set ts ON ts.version = a.treatment_set_version
ORDER BY a.assessment_id;
GO

-- Q16. The current rule book (published set) with the source of every limit.
SELECT  rl.parameter, rl.rule_type, rl.operator, rl.min_value, rl.max_value, rl.unit, rl.finding_code, rl.citation
FROM dbo.rule_limit rl
JOIN dbo.rule_set rs ON rs.version = rl.rule_set_version AND rs.status = 'PUBLISHED'
ORDER BY CASE rl.rule_type WHEN 'COMPLIANCE' THEN 1 WHEN 'SCREENING' THEN 2 ELSE 3 END, rl.parameter;
GO

-- Q17. Audit trail: who did what, when.
SELECT  ae.event_id, ae.[at], COALESCE(u.username, '(device/system)') AS actor, ae.actor_role, ae.action, ae.entity, ae.entity_id
FROM dbo.audit_event ae
LEFT JOIN dbo.user_account u ON u.user_id = ae.actor_id
ORDER BY ae.[at];
GO

/* =====================================================================
   PART 8 · PROJECT SUMMARY (one screen for the presentation)
   ===================================================================== */

-- Q18. Headline numbers.
WITH latest AS (
    SELECT a.*, ROW_NUMBER() OVER (PARTITION BY a.test_id ORDER BY a.created_at DESC, a.assessment_id DESC) AS rn
    FROM dbo.assessment a
)
SELECT 'Water tests uploaded by robots'                  AS measure, CAST(COUNT(*) AS VARCHAR(20)) AS value FROM dbo.test
UNION ALL SELECT 'Robot readings stored',                 CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.measurement
UNION ALL SELECT '  of which calculated (TDS from EC)',   CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.measurement WHERE measurement_method = 'DERIVED'
UNION ALL SELECT '  of which failed (stored, not hidden)',CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.measurement WHERE valid = 0
UNION ALL SELECT 'Lab results verified by a second person', CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.lab_result WHERE state = 'VERIFIED'
UNION ALL SELECT CONCAT('Tests now: ', result_state),     CAST(COUNT(*) AS VARCHAR(20)) FROM latest WHERE rn = 1 GROUP BY result_state
UNION ALL SELECT CONCAT('Treatment items: ', status),     CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.treatment_recommendation GROUP BY status
UNION ALL SELECT 'Purifiers monitored now',               CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.purifier_installation WHERE status = 'ACTIVE'
UNION ALL SELECT 'Purifier alerts still open',            CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.purifier_alert WHERE status <> 'RESOLVED'
UNION ALL SELECT 'Unread family notices',                 CAST(COUNT(*) AS VARCHAR(20)) FROM dbo.notice WHERE read_at IS NULL;
GO

/* =====================================================================
   PART 9 · THE DATABASE PROTECTS THE RULES (nothing is saved)
   Objective: show that bad or dishonest data is refused by the database itself,
   not only by the app. Each attempt runs in a transaction that is rolled back;
   the results are collected in a table variable and shown at the end.
   Expected: every row says REFUSED (checks 15-21 need V004).
   ===================================================================== */
SET NOCOUNT ON;
DECLARE @proof TABLE (attempt NVARCHAR(200), outcome NVARCHAR(20), database_says NVARCHAR(400));

-- 1. Change a robot reading after upload
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.measurement SET value = 7.0 WHERE measurement_id = 1;
    ROLLBACK; INSERT @proof VALUES (N'Change a robot reading after upload', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Change a robot reading after upload', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 2. Lab result verified by the same person who entered it (result 7 is SUBMITTED by user 2)
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.lab_result SET state = 'VALIDATING'     WHERE lab_result_id = 7;
    UPDATE dbo.lab_result SET state = 'PENDING_REVIEW' WHERE lab_result_id = 7;
    UPDATE dbo.lab_result SET state = 'VERIFIED', verified_by = 2, verified_at = SYSUTCDATETIME() WHERE lab_result_id = 7;
    ROLLBACK; INSERT @proof VALUES (N'Same person enters and verifies a lab result', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Same person enters and verifies a lab result', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 3. Lab result verified by a technician instead of a LAB_REVIEWER
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.lab_result SET state = 'VALIDATING'     WHERE lab_result_id = 7;
    UPDATE dbo.lab_result SET state = 'PENDING_REVIEW' WHERE lab_result_id = 7;
    UPDATE dbo.lab_result SET state = 'VERIFIED', verified_by = 1, verified_at = SYSUTCDATETIME() WHERE lab_result_id = 7;
    ROLLBACK; INSERT @proof VALUES (N'A technician verifies a lab result', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'A technician verifies a lab result', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 4. Use an unverified lab result as evidence (result 6 is only PENDING_REVIEW)
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.assessment_input (assessment_id, evidence_type, lab_result_id) VALUES (8, 'LAB_RESULT', 6);
    ROLLBACK; INSERT @proof VALUES (N'Use an unverified lab result as evidence', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Use an unverified lab result as evidence', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 5. Edit a limit in the published rule book
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.rule_limit SET max_value = 5 WHERE rule_set_version = (SELECT TOP (1) version FROM dbo.rule_set WHERE status = 'PUBLISHED') AND parameter = 'TURBIDITY';
    ROLLBACK; INSERT @proof VALUES (N'Quietly raise the published turbidity limit', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Quietly raise the published turbidity limit', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 6. Rewrite an old assessment instead of reassessing
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.assessment SET result_state = 'ALL_EVALUATED_TESTS_WITHIN_LIMITS' WHERE assessment_id = 4;
    ROLLBACK; INSERT @proof VALUES (N'Rewrite an old result', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Rewrite an old result', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 7. Delete a water test
BEGIN TRY BEGIN TRAN;
    DELETE FROM dbo.test WHERE test_id = 'WT-1008';
    ROLLBACK; INSERT @proof VALUES (N'Delete a water test', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Delete a water test', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 8. A purifier monitor uploads a water test
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.test (test_id, device_id, source_type, intended_use, device_time, content_hash, claim_code_verifier, claim_expires_at)
    VALUES ('WT-9001', 'SWI-D2-0001', 'WELL', 'DRINKING', SYSUTCDATETIME(), REPLICATE('a', 64), REPLICATE('b', 64), DATEADD(DAY, 7, SYSUTCDATETIME()));
    ROLLBACK; INSERT @proof VALUES (N'A purifier monitor uploads a water test', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'A purifier monitor uploads a water test', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 9. A colour reading that claims to come from the conductivity probe (EC-01 cannot measure colour)
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.measurement (test_id, parameter, value, unit, valid, measurement_method, probe_id)
    VALUES ('WT-1001', 'COLOUR', 5, 'Hazen', 1, 'DIRECT', (SELECT probe_id FROM dbo.sensor_probe WHERE device_id = 'SWI-D1-0001' AND probe_label = 'EC-01'));
    ROLLBACK; INSERT @proof VALUES (N'A reading from a probe that cannot measure it', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'A reading from a probe that cannot measure it', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 10. A calculated (DERIVED) reading that does not say what it was calculated from
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.measurement (test_id, parameter, value, unit, valid, measurement_method)
    VALUES ('WT-1001', 'COLOUR', 5, 'Hazen', 1, 'DERIVED');
    ROLLBACK; INSERT @proof VALUES (N'A calculated reading with no source', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'A calculated reading with no source', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 11. One purifier monitor installed on two purifiers at once
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.purifier_installation (device_id, household_id, purifier_label, installed_at) VALUES ('SWI-D2-0001', 3, 'Second purifier', SYSUTCDATETIME());
    ROLLBACK; INSERT @proof VALUES (N'One monitor on two purifiers at once', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'One monitor on two purifiers at once', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 12. Reopen a resolved purifier alert
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.purifier_alert SET status = 'OPEN', resolved_at = NULL WHERE alert_id = 1;
    ROLLBACK; INSERT @proof VALUES (N'Reopen a resolved purifier alert', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Reopen a resolved purifier alert', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 13. A notice about both a test and a purifier alert
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.notice (household_id, test_id, purifier_alert_id, event) VALUES (2, 'WT-1002', 1, 'PURIFIER_ALERT');
    ROLLBACK; INSERT @proof VALUES (N'A notice about a test AND an alert', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'A notice about a test AND an alert', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 14. Recommend RO with a rule from another treatment set (rule 1 belongs to the pilot set)
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.treatment_recommendation (assessment_id, [rank], status, technology_id, rule_id) VALUES (8, 3, 'CONFIRM_FIRST', NULL, 1);
    ROLLBACK; INSERT @proof VALUES (N'Advice from a rule outside the assessment''s treatment set', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'Advice from a rule outside the assessment''s treatment set', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- ---- checks 15-21 need SQLServer_V004 ----------------------------------------------------
-- 15. A measured reading that does not say which probe measured it
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.test (test_id, device_id, water_source_id, source_type, intended_use, device_time, content_hash, claim_code_verifier, claim_expires_at)
    VALUES ('WT-9002', 'SWI-D1-0001', 1, 'WELL', 'DRINKING', SYSUTCDATETIME(), REPLICATE('c', 64), REPLICATE('d', 64), DATEADD(DAY, 7, SYSUTCDATETIME()));
    INSERT INTO dbo.measurement (test_id, parameter, value, unit, valid, measurement_method, probe_id)
    VALUES ('WT-9002', 'PH', 7.1, 'pH', 1, 'DIRECT', NULL);
    ROLLBACK; INSERT @proof VALUES (N'V004 · A measured reading with no probe', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · A measured reading with no probe', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 16. A pH reading that cites the EC calibration of the same robot
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.test (test_id, device_id, water_source_id, source_type, intended_use, device_time, content_hash, claim_code_verifier, claim_expires_at)
    VALUES ('WT-9002', 'SWI-D1-0001', 1, 'WELL', 'DRINKING', SYSUTCDATETIME(), REPLICATE('c', 64), REPLICATE('d', 64), DATEADD(DAY, 7, SYSUTCDATETIME()));
    INSERT INTO dbo.measurement (test_id, parameter, value, unit, valid, measurement_method, probe_id, calibration_id)
    VALUES ('WT-9002', 'PH', 7.1, 'pH', 1, 'DIRECT',
            (SELECT probe_id FROM dbo.sensor_probe WHERE device_id = 'SWI-D1-0001' AND probe_label = 'PH-01'),
            (SELECT TOP (1) calibration_id FROM dbo.calibration WHERE device_id = 'SWI-D1-0001' AND parameter = 'EC' ORDER BY done_at DESC));
    ROLLBACK; INSERT @proof VALUES (N'V004 · A pH reading using the EC calibration', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · A pH reading using the EC calibration', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 17. An EC reading in the wrong unit (mS/cm instead of µS/cm)
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.test (test_id, device_id, water_source_id, source_type, intended_use, device_time, content_hash, claim_code_verifier, claim_expires_at)
    VALUES ('WT-9002', 'SWI-D1-0001', 1, 'WELL', 'DRINKING', SYSUTCDATETIME(), REPLICATE('c', 64), REPLICATE('d', 64), DATEADD(DAY, 7, SYSUTCDATETIME()));
    INSERT INTO dbo.measurement (test_id, parameter, value, unit, valid, measurement_method, probe_id)
    VALUES ('WT-9002', 'EC', 0.62, 'mS/cm', 1, 'DIRECT', (SELECT probe_id FROM dbo.sensor_probe WHERE device_id = 'SWI-D1-0001' AND probe_label = 'EC-01'));
    ROLLBACK; INSERT @proof VALUES (N'V004 · A reading in the wrong unit', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · A reading in the wrong unit', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 18. Verify a lab result that is still in the wrong unit
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.lab_result (sample_label, parameter, value, unit, method, lab_name, report_ref, submitted_by)
    VALUES ('LS-0005', 'COLOUR', 12, 'TCU', 'APHA 2120 B', 'Jaffna regional lab', 'JL-TEST-1', 2);
    DECLARE @new_lab BIGINT = SCOPE_IDENTITY();
    UPDATE dbo.lab_result SET state = 'VALIDATING'     WHERE lab_result_id = @new_lab;
    UPDATE dbo.lab_result SET state = 'PENDING_REVIEW' WHERE lab_result_id = @new_lab;
    UPDATE dbo.lab_result SET state = 'VERIFIED', verified_by = 3, verified_at = SYSUTCDATETIME() WHERE lab_result_id = @new_lab;
    ROLLBACK; INSERT @proof VALUES (N'V004 · Verify a lab result in the wrong unit', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · Verify a lab result in the wrong unit', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 19. Two rule books published at the same time
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.rule_set SET status = 'PUBLISHED', approval_ref = 'TEST' WHERE version = 4;
    ROLLBACK; INSERT @proof VALUES (N'V004 · Publish a second rule set without retiring the first', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · Publish a second rule set without retiring the first', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 20. A calibration that does not say which probe was calibrated
BEGIN TRY BEGIN TRAN;
    INSERT INTO dbo.calibration (device_id, technician_id, parameter, points, done_at, due_at)
    VALUES ('SWI-D1-0001', 1, 'PH', N'[{"ref":7.00,"read":7.01}]', SYSUTCDATETIME(), DATEADD(DAY, 30, SYSUTCDATETIME()));
    ROLLBACK; INSERT @proof VALUES (N'V004 · A calibration with no probe', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · A calibration with no probe', N'REFUSED', ERROR_MESSAGE()); END CATCH;

-- 21. Change a calibration after readings rely on it
BEGIN TRY BEGIN TRAN;
    UPDATE dbo.calibration SET due_at = DATEADD(YEAR, 1, due_at) WHERE calibration_id = 1;
    ROLLBACK; INSERT @proof VALUES (N'V004 · Stretch a calibration''s due date', N'ACCEPTED', N'');
END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT @proof VALUES (N'V004 · Stretch a calibration''s due date', N'REFUSED', ERROR_MESSAGE()); END CATCH;

SELECT attempt, outcome, database_says FROM @proof;
GO
