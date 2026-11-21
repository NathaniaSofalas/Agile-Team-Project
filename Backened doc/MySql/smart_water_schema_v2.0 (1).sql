-- =====================================================================
-- Smart Water Intelligence: MySQL schema v2.0
-- Matches ER diagram v2.0 and data dictionary v2.0 (39 tables).
-- Target: MySQL 8.4 LTS (also runs on 9.7 LTS). InnoDB, utf8mb4, UTC.
--
-- Tables are created in the data dictionary's creation order (1 to 39),
-- so every foreign key points at a table that already exists.
-- Run it as swi_migrate (or root) on an EMPTY smart_water database:
--   mysql -u swi_migrate -p < smart_water_schema_v2.0.sql
-- or open it in MySQL Workbench and run the whole script.
--
-- Parts:  1  Tables (steps 1 to 11)
--         2  Helper procedure for approved content
--         3  Triggers (rules MySQL CHECKs cannot express)
-- Limits, wording and treatment content are NOT in this script; they
-- are seed data, loaded later from the approved registers.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS smart_water
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE smart_water;
SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- Parameter lists used below (keep them identical everywhere):
--   device readings : 'PH','EC','TEMPERATURE','TURBIDITY'
--   lab tests       : 'E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','PH','EC','TURBIDITY'
--   any parameter   : all of the above

-- =====================================================================
-- PART 1 · TABLES
-- =====================================================================

-- ---------------------------------------------------------------------
-- Step 1 · People and places
-- ---------------------------------------------------------------------

-- 01 · A village or place with wells where tests happen
CREATE TABLE site (
  site_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(80)     NOT NULL,
  district    VARCHAR(40)     NOT NULL,
  PRIMARY KEY (site_id)
) ENGINE=InnoDB;

-- 02 · A family that uses the water
CREATE TABLE household (
  household_id  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  label         VARCHAR(80)     NOT NULL,
  contact_phone VARCHAR(20)     NULL,
  PRIMARY KEY (household_id)
) ENGINE=InnoDB;

-- 03 · A person who logs in (family member or staff)
CREATE TABLE user_account (
  user_id       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  username      VARCHAR(60)     NOT NULL,
  role          ENUM('HOUSEHOLD','TECHNICIAN','LAB_REVIEWER','ADMIN') NOT NULL,
  pin_hash      VARCHAR(255)    NOT NULL COMMENT 'Argon2id hash; the PIN itself is never stored',
  failed_count  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  locked_until  DATETIME        NULL,
  household_id  BIGINT UNSIGNED NULL,
  PRIMARY KEY (user_id),
  UNIQUE KEY uk_user_username (username),
  CONSTRAINT fk_user_household FOREIGN KEY (household_id) REFERENCES household (household_id),
  CONSTRAINT ck_user_household_role CHECK (
    (role = 'HOUSEHOLD' AND household_id IS NOT NULL) OR
    (role <> 'HOUSEHOLD' AND household_id IS NULL))
) ENGINE=InnoDB;

-- 04 · One technician assigned to one site
CREATE TABLE technician_site (
  user_id  BIGINT UNSIGNED NOT NULL,
  site_id  BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (user_id, site_id),
  CONSTRAINT fk_techsite_user FOREIGN KEY (user_id) REFERENCES user_account (user_id),
  CONSTRAINT fk_techsite_site FOREIGN KEY (site_id) REFERENCES site (site_id)
) ENGINE=InnoDB;

-- 05 · One invitation code to join a family
CREATE TABLE invitation (
  invitation_id  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  household_id   BIGINT UNSIGNED NOT NULL,
  code_verifier  CHAR(64)        NOT NULL COMMENT 'SHA-256 hex of the code; the code itself is not stored',
  expires_at     DATETIME        NOT NULL,
  used_at        DATETIME        NULL,
  issued_by      BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (invitation_id),
  UNIQUE KEY uk_invitation_code (code_verifier),
  CONSTRAINT fk_invitation_household FOREIGN KEY (household_id) REFERENCES household (household_id),
  CONSTRAINT fk_invitation_issuer    FOREIGN KEY (issued_by)    REFERENCES user_account (user_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 2 · Devices
-- ---------------------------------------------------------------------

-- 06 · One Device 1 testing robot
CREATE TABLE device (
  device_id        VARCHAR(20)     NOT NULL COMMENT 'Printed on the robot, e.g. SWI-D1-0007',
  site_id          BIGINT UNSIGNED NOT NULL,
  key_ref          VARCHAR(60)     NOT NULL COMMENT 'Name of the signing key in the key store; never the key itself',
  status           ENUM('ACTIVE','MAINTENANCE','RETIRED') NOT NULL DEFAULT 'ACTIVE',
  firmware_version VARCHAR(20)     NOT NULL,
  PRIMARY KEY (device_id),
  CONSTRAINT fk_device_site FOREIGN KEY (site_id) REFERENCES site (site_id)
) ENGINE=InnoDB;

-- 07 · One nonce a robot used once (replay protection)
CREATE TABLE device_nonce (
  device_id  VARCHAR(20) NOT NULL,
  nonce      CHAR(32)    NOT NULL,
  seen_at    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (device_id, nonce),
  KEY ix_nonce_seen (seen_at),
  CONSTRAINT fk_nonce_device FOREIGN KEY (device_id) REFERENCES device (device_id)
) ENGINE=InnoDB;

-- 08 · One calibration of one probe
CREATE TABLE calibration (
  calibration_id  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  device_id       VARCHAR(20)     NOT NULL,
  technician_id   BIGINT UNSIGNED NOT NULL,
  parameter       ENUM('PH','EC','TEMPERATURE','TURBIDITY') NOT NULL,
  points          JSON            NOT NULL COMMENT 'Array of {ref, read}',
  done_at         DATETIME        NOT NULL,
  due_at          DATETIME        NOT NULL,
  PRIMARY KEY (calibration_id),
  KEY ix_calibration_device (device_id, parameter, done_at),
  CONSTRAINT fk_calibration_device     FOREIGN KEY (device_id)     REFERENCES device (device_id),
  CONSTRAINT fk_calibration_technician FOREIGN KEY (technician_id) REFERENCES user_account (user_id),
  CONSTRAINT ck_calibration_due CHECK (due_at > done_at)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 3 · Sources and rules
-- ---------------------------------------------------------------------

-- 09 · One document the content is based on
CREATE TABLE source_reference (
  source_ref_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  citation      VARCHAR(300)    NOT NULL,
  url           VARCHAR(300)    NULL,
  accessed_on   DATE            NOT NULL,
  PRIMARY KEY (source_ref_id)
) ENGINE=InnoDB;

-- 10 · One published bundle of rules
CREATE TABLE rule_set (
  version          INT UNSIGNED      NOT NULL,
  status           ENUM('DRAFT','PUBLISHED','RETIRED') NOT NULL DEFAULT 'DRAFT',
  approval_ref     VARCHAR(60)       NULL,
  effective_from   DATE              NULL,
  lab_max_age_days SMALLINT UNSIGNED NOT NULL COMMENT 'A lab sample older than this is not used',
  PRIMARY KEY (version),
  CONSTRAINT ck_ruleset_approved CHECK (status = 'DRAFT' OR approval_ref IS NOT NULL)
) ENGINE=InnoDB;

-- 11 · One rule, e.g. pH must be 6.5 to 8.5
CREATE TABLE rule_limit (
  rule_limit_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  rule_set_version INT UNSIGNED    NOT NULL,
  parameter        ENUM('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS') NOT NULL,
  source_type      ENUM('WELL','TAP','ANY')          NOT NULL DEFAULT 'ANY',
  intended_use     ENUM('DRINKING','DOMESTIC','ANY') NOT NULL DEFAULT 'ANY',
  rule_type        ENUM('COMPLIANCE','SCREENING','SUPPORT_ONLY') NOT NULL,
  operator         ENUM('RANGE','MAX','MIN','ABSENT') NOT NULL,
  min_value        DECIMAL(12,4)   NULL,
  max_value        DECIMAL(12,4)   NULL,
  unit             VARCHAR(20)     NOT NULL,
  finding_code     VARCHAR(40)     NOT NULL COMMENT 'Code when too high or detected, e.g. PH_HIGH',
  finding_code_low VARCHAR(40)     NULL     COMMENT 'Code when too low (RANGE and MIN only), e.g. PH_LOW',
  citation         VARCHAR(300)    NOT NULL,
  PRIMARY KEY (rule_limit_id),
  KEY ix_rule_limit_lookup (rule_set_version, parameter),
  CONSTRAINT fk_rulelimit_set FOREIGN KEY (rule_set_version) REFERENCES rule_set (version),
  CONSTRAINT ck_rulelimit_operator CHECK (
    (operator = 'RANGE'  AND min_value IS NOT NULL AND max_value IS NOT NULL AND min_value < max_value) OR
    (operator = 'MAX'    AND min_value IS NULL     AND max_value IS NOT NULL) OR
    (operator = 'MIN'    AND min_value IS NOT NULL AND max_value IS NULL) OR
    (operator = 'ABSENT' AND min_value IS NULL     AND max_value IS NULL)),
  CONSTRAINT ck_rulelimit_low_code CHECK (finding_code_low IS NULL OR operator IN ('RANGE','MIN'))
) ENGINE=InnoDB;

-- 12 · One test that must exist for a source and use
CREATE TABLE required_test (
  required_test_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  rule_set_version INT UNSIGNED    NOT NULL,
  source_type      ENUM('WELL','TAP','ANY')          NOT NULL DEFAULT 'ANY',
  intended_use     ENUM('DRINKING','DOMESTIC','ANY') NOT NULL DEFAULT 'ANY',
  parameter        ENUM('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS') NOT NULL,
  PRIMARY KEY (required_test_id),
  UNIQUE KEY uk_required_test (rule_set_version, source_type, intended_use, parameter),
  CONSTRAINT fk_requiredtest_set FOREIGN KEY (rule_set_version) REFERENCES rule_set (version)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 4 · Messages and guidance
-- ---------------------------------------------------------------------

-- 13 · One reviewed bundle of messages
CREATE TABLE message_set (
  version     INT UNSIGNED NOT NULL,
  status      ENUM('DRAFT','PUBLISHED','RETIRED') NOT NULL DEFAULT 'DRAFT',
  review_ref  VARCHAR(60)  NULL,
  PRIMARY KEY (version),
  CONSTRAINT ck_msgset_reviewed CHECK (status = 'DRAFT' OR review_ref IS NOT NULL)
) ENGINE=InnoDB;

-- 14 · One message in one language
CREATE TABLE message_template (
  message_set_version INT UNSIGNED NOT NULL,
  message_key         VARCHAR(60)  NOT NULL,
  language            ENUM('ta','si','en') NOT NULL,
  text                TEXT         NOT NULL,
  PRIMARY KEY (message_set_version, message_key, language),
  CONSTRAINT fk_msgtemplate_set FOREIGN KEY (message_set_version) REFERENCES message_set (version)
) ENGINE=InnoDB;

-- 15 · Which approved message fits which finding
CREATE TABLE health_guidance (
  guidance_id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  message_set_version INT UNSIGNED    NOT NULL,
  finding_code        VARCHAR(40)     NOT NULL COMMENT 'Lookup: finding.finding_code',
  source_type         ENUM('WELL','TAP','ANY')          NOT NULL DEFAULT 'ANY',
  intended_use        ENUM('DRINKING','DOMESTIC','ANY') NOT NULL DEFAULT 'ANY',
  guidance_key        VARCHAR(60)     NOT NULL COMMENT 'Lookup: message_template.message_key',
  source_ref_id       BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (guidance_id),
  UNIQUE KEY uk_guidance (message_set_version, finding_code, source_type, intended_use, guidance_key),
  CONSTRAINT fk_guidance_set    FOREIGN KEY (message_set_version) REFERENCES message_set (version),
  CONSTRAINT fk_guidance_source FOREIGN KEY (source_ref_id)       REFERENCES source_reference (source_ref_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 5 · Treatment content (Should)
-- ---------------------------------------------------------------------

-- 16 · One reviewed bundle of treatment content
CREATE TABLE treatment_set (
  version        INT UNSIGNED NOT NULL,
  status         ENUM('DRAFT','PUBLISHED','RETIRED') NOT NULL DEFAULT 'DRAFT',
  approval_ref   VARCHAR(60)  NULL COMMENT 'Decision D12',
  review_ref     VARCHAR(60)  NULL,
  effective_from DATE         NULL,
  PRIMARY KEY (version),
  CONSTRAINT ck_trtset_approved CHECK (status = 'DRAFT' OR (approval_ref IS NOT NULL AND review_ref IS NOT NULL))
) ENGINE=InnoDB;

-- 17 · One treatment category in one set (never a brand)
CREATE TABLE treatment_technology (
  technology_id         BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  treatment_set_version INT UNSIGNED     NOT NULL,
  category              ENUM('DISINFECTION','IRON_REMOVAL','SOFTENING','REVERSE_OSMOSIS','FILTRATION') NOT NULL,
  install_order         TINYINT UNSIGNED NOT NULL COMMENT '1 = first; disinfection last',
  needs_power           BOOLEAN          NOT NULL,
  upkeep_level          ENUM('LOW','MEDIUM','HIGH') NOT NULL,
  name_key              VARCHAR(60)      NOT NULL,
  limitation_key        VARCHAR(60)      NOT NULL,
  upkeep_key            VARCHAR(60)      NOT NULL,
  PRIMARY KEY (technology_id),
  UNIQUE KEY uk_technology_set (technology_id, treatment_set_version),
  UNIQUE KEY uk_technology_category (treatment_set_version, category),
  CONSTRAINT fk_technology_set FOREIGN KEY (treatment_set_version) REFERENCES treatment_set (version)
) ENGINE=InnoDB;

-- 18 · What one technology does to one parameter
CREATE TABLE treatment_capability (
  technology_id    BIGINT UNSIGNED NOT NULL,
  parameter        ENUM('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS') NOT NULL,
  effect           ENUM('REMOVES','REDUCES','NO_EFFECT') NOT NULL,
  prerequisite_key VARCHAR(60)     NULL,
  source_ref_id    BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (technology_id, parameter),
  CONSTRAINT fk_capability_technology FOREIGN KEY (technology_id) REFERENCES treatment_technology (technology_id),
  CONSTRAINT fk_capability_source     FOREIGN KEY (source_ref_id) REFERENCES source_reference (source_ref_id)
) ENGINE=InnoDB;

-- 19 · Which category fits which finding, and the evidence needed
CREATE TABLE recommendation_rule (
  rule_id               BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  treatment_set_version INT UNSIGNED     NOT NULL,
  finding_code          VARCHAR(40)      NOT NULL COMMENT 'Lookup: finding.finding_code',
  source_type           ENUM('WELL','TAP','ANY')          NOT NULL DEFAULT 'ANY',
  intended_use          ENUM('DRINKING','DOMESTIC','ANY') NOT NULL DEFAULT 'ANY',
  min_evidence          ENUM('LAB_VERIFIED','DEVICE_VALID') NOT NULL DEFAULT 'LAB_VERIFIED',
  technology_id         BIGINT UNSIGNED  NULL COMMENT 'NULL = confirm-first-only rule',
  `rank`                TINYINT UNSIGNED NOT NULL,
  source_ref_id         BIGINT UNSIGNED  NOT NULL,
  PRIMARY KEY (rule_id),
  KEY ix_rule_lookup (treatment_set_version, finding_code),
  CONSTRAINT fk_rule_set        FOREIGN KEY (treatment_set_version) REFERENCES treatment_set (version),
  -- the technology must belong to the same treatment set as the rule
  CONSTRAINT fk_rule_technology FOREIGN KEY (technology_id, treatment_set_version)
                                REFERENCES treatment_technology (technology_id, treatment_set_version),
  CONSTRAINT fk_rule_source     FOREIGN KEY (source_ref_id) REFERENCES source_reference (source_ref_id)
) ENGINE=InnoDB;

-- 20 · One test a rule needs, with its role
CREATE TABLE recommendation_rule_test (
  rule_id    BIGINT UNSIGNED NOT NULL,
  parameter  ENUM('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS') NOT NULL,
  test_role  ENUM('BLOCKING','CONFIRM_FIRST','PRE_PURCHASE') NOT NULL,
  reason_key VARCHAR(60)     NOT NULL,
  PRIMARY KEY (rule_id, parameter, test_role),
  CONSTRAINT fk_ruletest_rule FOREIGN KEY (rule_id) REFERENCES recommendation_rule (rule_id)
) ENGINE=InnoDB;

-- 21 · One approved planning question
CREATE TABLE treatment_question (
  treatment_set_version INT UNSIGNED NOT NULL,
  question_key          VARCHAR(60)  NOT NULL,
  answer_type           ENUM('YES_NO','CHOICE') NOT NULL,
  options               JSON         NULL,
  use_for               ENUM('FILTER','ORDER') NOT NULL,
  PRIMARY KEY (treatment_set_version, question_key),
  CONSTRAINT fk_question_set FOREIGN KEY (treatment_set_version) REFERENCES treatment_set (version),
  CONSTRAINT ck_question_options CHECK (answer_type = 'YES_NO' OR options IS NOT NULL)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 6 · Packages
-- ---------------------------------------------------------------------

-- 22 · One signed package sent to robots
CREATE TABLE rule_package (
  package_id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Strictly increasing, never reused',
  rule_set_version      INT UNSIGNED    NOT NULL,
  message_set_version   INT UNSIGNED    NOT NULL,
  treatment_set_version INT UNSIGNED    NULL COMMENT 'Recorded only; Device 1 runs no treatment',
  sha256                CHAR(64)        NOT NULL,
  signature             VARBINARY(256)  NOT NULL,
  issued_at             DATETIME        NOT NULL,
  expires_at            DATETIME        NOT NULL,
  revoked               BOOLEAN         NOT NULL DEFAULT 0,
  PRIMARY KEY (package_id),
  CONSTRAINT fk_package_ruleset FOREIGN KEY (rule_set_version)      REFERENCES rule_set (version),
  CONSTRAINT fk_package_msgset  FOREIGN KEY (message_set_version)   REFERENCES message_set (version),
  CONSTRAINT fk_package_trtset  FOREIGN KEY (treatment_set_version) REFERENCES treatment_set (version),
  CONSTRAINT ck_package_expiry CHECK (expires_at > issued_at)
) ENGINE=InnoDB;

-- 23 · One package installed on one robot
CREATE TABLE device_package (
  device_id    VARCHAR(20)     NOT NULL,
  package_id   BIGINT UNSIGNED NOT NULL,
  installed_at DATETIME        NOT NULL,
  PRIMARY KEY (device_id, package_id),
  CONSTRAINT fk_devpkg_device  FOREIGN KEY (device_id)  REFERENCES device (device_id),
  CONSTRAINT fk_devpkg_package FOREIGN KEY (package_id) REFERENCES rule_package (package_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 7 · Tests and lab
-- ---------------------------------------------------------------------

-- 24 · One water test run by the robot
CREATE TABLE test (
  test_id             VARCHAR(40)     NOT NULL COMMENT 'Given by the robot, e.g. WT-1001',
  device_id           VARCHAR(20)     NOT NULL,
  calibration_id      BIGINT UNSIGNED NULL,
  source_type         ENUM('WELL','TAP')          NOT NULL,
  intended_use        ENUM('DRINKING','DOMESTIC') NOT NULL,
  language            ENUM('ta','si','en')        NOT NULL DEFAULT 'ta',
  device_time         DATETIME(6)     NOT NULL,
  received_at         DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  offline             BOOLEAN         NOT NULL DEFAULT 0,
  content_hash        CHAR(64)        NOT NULL COMMENT 'SHA-256 of the upload; blocks duplicates',
  claim_code_verifier CHAR(64)        NOT NULL,
  claim_expires_at    DATETIME        NOT NULL,
  claimed_at          DATETIME        NULL,
  PRIMARY KEY (test_id),
  UNIQUE KEY uk_test_content (content_hash),
  KEY ix_test_device_time (device_id, received_at),
  CONSTRAINT fk_test_device      FOREIGN KEY (device_id)      REFERENCES device (device_id),
  CONSTRAINT fk_test_calibration FOREIGN KEY (calibration_id) REFERENCES calibration (calibration_id)
) ENGINE=InnoDB;

-- 25 · One sensor reading
CREATE TABLE measurement (
  measurement_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  test_id        VARCHAR(40)     NOT NULL,
  parameter      ENUM('PH','EC','TEMPERATURE','TURBIDITY') NOT NULL,
  value          DECIMAL(10,3)   NULL COMMENT 'NULL if the sensor gave nothing',
  unit           VARCHAR(12)     NOT NULL,
  valid          BOOLEAN         NOT NULL,
  temp_c         DECIMAL(5,2)    NULL,
  PRIMARY KEY (measurement_id),
  UNIQUE KEY uk_measurement_param (test_id, parameter),
  CONSTRAINT fk_measurement_test FOREIGN KEY (test_id) REFERENCES test (test_id),
  CONSTRAINT ck_measurement_valid CHECK (valid = 0 OR value IS NOT NULL)
) ENGINE=InnoDB;

-- 26 · One bottle of water sent to the lab
CREATE TABLE lab_sample (
  sample_label VARCHAR(24)     NOT NULL COMMENT 'Written on the bottle, e.g. LS-0001',
  test_id      VARCHAR(40)     NOT NULL,
  collected_by BIGINT UNSIGNED NOT NULL,
  collected_at DATETIME        NOT NULL,
  PRIMARY KEY (sample_label),
  CONSTRAINT fk_sample_test      FOREIGN KEY (test_id)      REFERENCES test (test_id),
  CONSTRAINT fk_sample_collector FOREIGN KEY (collected_by) REFERENCES user_account (user_id)
) ENGINE=InnoDB;

-- 27 · One lab answer for one parameter (one version of it)
CREATE TABLE lab_result (
  lab_result_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sample_label      VARCHAR(24)     NOT NULL,
  supersedes_id     BIGINT UNSIGNED NULL,
  version           INT UNSIGNED    NOT NULL DEFAULT 1,
  is_current        BOOLEAN         NOT NULL DEFAULT 1,
  parameter         ENUM('E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','PH','EC','TURBIDITY') NOT NULL,
  current_key       VARCHAR(70) GENERATED ALWAYS AS
                      (CASE WHEN is_current = 1 THEN CONCAT(sample_label, '|', parameter) END) STORED
                      COMMENT 'Only one current version per sample and parameter',
  value             DECIMAL(12,4)   NULL COMMENT 'NULL for present/absent tests',
  not_detected      BOOLEAN         NULL COMMENT 'Present/absent tests only: 1 = not detected',
  detection_limit   DECIMAL(12,4)   NULL,
  unit              VARCHAR(20)     NOT NULL,
  method            VARCHAR(60)     NOT NULL,
  lab_name          VARCHAR(80)     NOT NULL,
  report_ref        VARCHAR(40)     NOT NULL,
  state             ENUM('SUBMITTED','VALIDATING','PENDING_REVIEW','RETURNED','VERIFIED') NOT NULL DEFAULT 'SUBMITTED',
  submitted_by      BIGINT UNSIGNED NOT NULL,
  verified_by       BIGINT UNSIGNED NULL,
  verified_at       DATETIME        NULL,
  review_note       VARCHAR(300)    NULL,
  correction_reason VARCHAR(300)    NULL,
  PRIMARY KEY (lab_result_id),
  UNIQUE KEY uk_labresult_current (current_key),
  UNIQUE KEY uk_labresult_version (sample_label, parameter, version),
  CONSTRAINT fk_labresult_sample     FOREIGN KEY (sample_label)  REFERENCES lab_sample (sample_label),
  CONSTRAINT fk_labresult_supersedes FOREIGN KEY (supersedes_id) REFERENCES lab_result (lab_result_id),
  CONSTRAINT fk_labresult_submitter  FOREIGN KEY (submitted_by)  REFERENCES user_account (user_id),
  CONSTRAINT fk_labresult_verifier   FOREIGN KEY (verified_by)   REFERENCES user_account (user_id),
  CONSTRAINT ck_labresult_value      CHECK ((value IS NULL) XOR (not_detected IS NULL)),
  CONSTRAINT ck_labresult_two_person CHECK (verified_by IS NULL OR verified_by <> submitted_by),
  CONSTRAINT ck_labresult_verified   CHECK (state <> 'VERIFIED' OR (verified_by IS NOT NULL AND verified_at IS NOT NULL)),
  CONSTRAINT ck_labresult_returned   CHECK (state <> 'RETURNED' OR review_note IS NOT NULL),
  CONSTRAINT ck_labresult_version    CHECK ((version = 1 AND supersedes_id IS NULL) OR
                                            (version > 1 AND supersedes_id IS NOT NULL AND correction_reason IS NOT NULL))
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 8 · Ownership
-- ---------------------------------------------------------------------

-- 28 · One link between a family and one of its tests (never deleted)
CREATE TABLE household_test (
  household_test_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  household_id      BIGINT UNSIGNED NOT NULL,
  test_id           VARCHAR(40)     NOT NULL,
  method            ENUM('CLAIM','IN_PERSON') NOT NULL,
  linked_by         BIGINT UNSIGNED NULL,
  linked_at         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  unlinked_at       DATETIME        NULL,
  unlink_reason     VARCHAR(120)    NULL,
  active_key        VARCHAR(70) GENERATED ALWAYS AS
                      (CASE WHEN unlinked_at IS NULL THEN CONCAT(household_id, '|', test_id) END) STORED
                      COMMENT 'One active link per family and test; old links stay',
  PRIMARY KEY (household_test_id),
  UNIQUE KEY uk_household_test_active (active_key),
  KEY ix_household_test_test (test_id),
  CONSTRAINT fk_hhtest_household FOREIGN KEY (household_id) REFERENCES household (household_id),
  CONSTRAINT fk_hhtest_test      FOREIGN KEY (test_id)      REFERENCES test (test_id),
  CONSTRAINT fk_hhtest_linker    FOREIGN KEY (linked_by)    REFERENCES user_account (user_id),
  CONSTRAINT ck_hhtest_method CHECK ((method = 'IN_PERSON' AND linked_by IS NOT NULL) OR
                                     (method = 'CLAIM'     AND linked_by IS NULL)),
  CONSTRAINT ck_hhtest_unlink CHECK ((unlinked_at IS NULL) = (unlink_reason IS NULL))
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 9 · Assessments (append-only)
-- ---------------------------------------------------------------------

-- 29 · One judgement of one test with a given rule set
CREATE TABLE assessment (
  assessment_id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  test_id               VARCHAR(40)     NOT NULL,
  kind                  ENUM('DEVICE','SERVER','REASSESSMENT') NOT NULL,
  assessed              BOOLEAN         NOT NULL,
  result_state          ENUM('NOT_ASSESSED','MEASUREMENT_FAILED','OUTSIDE_LIMIT',
                             'LIMITED_SCREENING','ALL_EVALUATED_TESTS_WITHIN_LIMITS') NOT NULL,
  rule_set_version      INT UNSIGNED    NULL,
  message_set_version   INT UNSIGNED    NULL,
  treatment_set_version INT UNSIGNED    NULL,
  supersedes_id         BIGINT UNSIGNED NULL,
  created_at            DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (assessment_id),
  KEY ix_assessment_test (test_id, created_at),
  CONSTRAINT fk_assessment_test       FOREIGN KEY (test_id)               REFERENCES test (test_id),
  CONSTRAINT fk_assessment_ruleset    FOREIGN KEY (rule_set_version)      REFERENCES rule_set (version),
  CONSTRAINT fk_assessment_msgset     FOREIGN KEY (message_set_version)   REFERENCES message_set (version),
  CONSTRAINT fk_assessment_trtset     FOREIGN KEY (treatment_set_version) REFERENCES treatment_set (version),
  CONSTRAINT fk_assessment_supersedes FOREIGN KEY (supersedes_id)         REFERENCES assessment (assessment_id),
  CONSTRAINT ck_assessment_not_assessed CHECK (result_state <> 'NOT_ASSESSED' OR assessed = 0),
  CONSTRAINT ck_assessment_rules_used   CHECK (assessed = 0 OR rule_set_version IS NOT NULL),
  CONSTRAINT ck_assessment_reassess     CHECK (kind <> 'REASSESSMENT' OR supersedes_id IS NOT NULL)
) ENGINE=InnoDB;

-- 30 · One piece of evidence an assessment used
CREATE TABLE assessment_input (
  assessment_input_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  assessment_id       BIGINT UNSIGNED NOT NULL,
  evidence_type       ENUM('MEASUREMENT','LAB_RESULT') NOT NULL,
  measurement_id      BIGINT UNSIGNED NULL,
  lab_result_id       BIGINT UNSIGNED NULL,
  PRIMARY KEY (assessment_input_id),
  CONSTRAINT fk_input_assessment  FOREIGN KEY (assessment_id)  REFERENCES assessment (assessment_id),
  CONSTRAINT fk_input_measurement FOREIGN KEY (measurement_id) REFERENCES measurement (measurement_id),
  CONSTRAINT fk_input_labresult   FOREIGN KEY (lab_result_id)  REFERENCES lab_result (lab_result_id),
  -- exactly one evidence column is set, and it matches evidence_type
  -- (keep these FKs ON DELETE RESTRICT: MySQL refuses CHECKs on columns with CASCADE / SET NULL)
  CONSTRAINT ck_input_exactly_one CHECK (
    (evidence_type = 'MEASUREMENT' AND measurement_id IS NOT NULL AND lab_result_id IS NULL) OR
    (evidence_type = 'LAB_RESULT'  AND lab_result_id IS NOT NULL  AND measurement_id IS NULL))
) ENGINE=InnoDB;

-- 31 · One problem found in one assessment, e.g. PH_HIGH
CREATE TABLE finding (
  assessment_id   BIGINT UNSIGNED NOT NULL,
  finding_code    VARCHAR(40)     NOT NULL,
  rule_limit_id   BIGINT UNSIGNED NOT NULL,
  finding_type    ENUM('COMPLIANCE','SCREENING') NOT NULL,
  parameter       ENUM('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS') NOT NULL,
  observed_value  DECIMAL(12,4)   NULL,
  limit_value     DECIMAL(12,4)   NULL,
  evidence_status ENUM('SUPPORTED','INSUFFICIENT_EVIDENCE','NOT_APPLICABLE') NOT NULL,
  evidence_source ENUM('DEVICE','LAB_VERIFIED') NOT NULL,
  PRIMARY KEY (assessment_id, finding_code),
  CONSTRAINT fk_finding_assessment FOREIGN KEY (assessment_id) REFERENCES assessment (assessment_id),
  CONSTRAINT fk_finding_rule       FOREIGN KEY (rule_limit_id) REFERENCES rule_limit (rule_limit_id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 10 · Treatment results (Should, append-only)
-- ---------------------------------------------------------------------

-- 32 · One treatment item shown for one assessment (at most three)
CREATE TABLE treatment_recommendation (
  recommendation_id BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  assessment_id     BIGINT UNSIGNED  NOT NULL,
  `rank`            TINYINT UNSIGNED NOT NULL,
  status            ENUM('RECOMMEND','CONFIRM_FIRST','BLOCKED') NOT NULL,
  technology_id     BIGINT UNSIGNED  NULL COMMENT 'NULL for confirm-first-only items',
  rule_id           BIGINT UNSIGNED  NOT NULL,
  caution_key       VARCHAR(60)      NULL COMMENT 'e.g. CAUTION_BACTERIA_NOT_TESTED',
  PRIMARY KEY (recommendation_id),
  UNIQUE KEY uk_recommendation_rank (assessment_id, `rank`),
  UNIQUE KEY uk_recommendation_assessment (recommendation_id, assessment_id),
  CONSTRAINT fk_rec_assessment FOREIGN KEY (assessment_id) REFERENCES assessment (assessment_id),
  CONSTRAINT fk_rec_technology FOREIGN KEY (technology_id) REFERENCES treatment_technology (technology_id),
  CONSTRAINT fk_rec_rule       FOREIGN KEY (rule_id)       REFERENCES recommendation_rule (rule_id),
  CONSTRAINT ck_rec_rank       CHECK (`rank` BETWEEN 1 AND 3),
  CONSTRAINT ck_rec_technology CHECK (status <> 'RECOMMEND' OR technology_id IS NOT NULL)
) ENGINE=InnoDB;

-- 33 · One finding covered by one item
CREATE TABLE treatment_item_finding (
  recommendation_id BIGINT UNSIGNED NOT NULL,
  assessment_id     BIGINT UNSIGNED NOT NULL COMMENT 'Must equal the item''s assessment (checked by both FKs)',
  finding_code      VARCHAR(40)     NOT NULL,
  PRIMARY KEY (recommendation_id, finding_code),
  CONSTRAINT fk_itemfinding_item    FOREIGN KEY (recommendation_id, assessment_id)
                                    REFERENCES treatment_recommendation (recommendation_id, assessment_id),
  CONSTRAINT fk_itemfinding_finding FOREIGN KEY (assessment_id, finding_code)
                                    REFERENCES finding (assessment_id, finding_code)
) ENGINE=InnoDB;

-- 34 · One test listed with one item
CREATE TABLE treatment_item_test (
  recommendation_id BIGINT UNSIGNED NOT NULL,
  parameter         ENUM('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS') NOT NULL,
  test_role         ENUM('BLOCKING','CONFIRM_FIRST','PRE_PURCHASE') NOT NULL COMMENT 'BLOCKING here = missing and blocked the item',
  PRIMARY KEY (recommendation_id, parameter, test_role),
  CONSTRAINT fk_itemtest_item FOREIGN KEY (recommendation_id) REFERENCES treatment_recommendation (recommendation_id)
) ENGINE=InnoDB;

-- 35 · One planning answer for one family–test link
CREATE TABLE treatment_answer (
  answer_id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  household_test_id     BIGINT UNSIGNED NOT NULL,
  treatment_set_version INT UNSIGNED    NOT NULL,
  question_key          VARCHAR(60)     NOT NULL,
  answer                VARCHAR(120)    NOT NULL,
  answered_at           DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (answer_id),
  UNIQUE KEY uk_answer (household_test_id, treatment_set_version, question_key),
  CONSTRAINT fk_answer_link     FOREIGN KEY (household_test_id) REFERENCES household_test (household_test_id),
  CONSTRAINT fk_answer_question FOREIGN KEY (treatment_set_version, question_key)
                                REFERENCES treatment_question (treatment_set_version, question_key)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Step 11 · Notices and operations
-- ---------------------------------------------------------------------

-- 36 · One message to a family about a test
CREATE TABLE notice (
  notice_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  household_id BIGINT UNSIGNED NOT NULL,
  test_id      VARCHAR(40)     NOT NULL,
  event        ENUM('NEW_RESULT','RESULT_UPDATED','RETEST_NEEDED') NOT NULL,
  created_at   DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  read_at      DATETIME        NULL,
  PRIMARY KEY (notice_id),
  KEY ix_notice_inbox (household_id, read_at, created_at),
  CONSTRAINT fk_notice_household FOREIGN KEY (household_id) REFERENCES household (household_id),
  CONSTRAINT fk_notice_test      FOREIGN KEY (test_id)      REFERENCES test (test_id)
) ENGINE=InnoDB;

-- 37 · One attempt to send a notice (Could)
CREATE TABLE delivery (
  delivery_id BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  notice_id   BIGINT UNSIGNED  NOT NULL,
  channel     ENUM('PUSH','SMS') NOT NULL,
  status      ENUM('QUEUED','SENT','FAILED') NOT NULL DEFAULT 'QUEUED',
  attempts    TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (delivery_id),
  CONSTRAINT fk_delivery_notice FOREIGN KEY (notice_id) REFERENCES notice (notice_id)
) ENGINE=InnoDB;

-- 38 · One piece of background work
CREATE TABLE outbox_event (
  event_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  event_key   VARCHAR(80)     NOT NULL COMMENT 'Idempotency key, e.g. reassess:301',
  type        VARCHAR(40)     NOT NULL COMMENT 'REASSESS_TEST | NOTICE',
  payload     JSON            NOT NULL,
  status      ENUM('PENDING','DONE','FAILED') NOT NULL DEFAULT 'PENDING',
  attempts    INT UNSIGNED    NOT NULL DEFAULT 0,
  next_try_at DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (event_id),
  UNIQUE KEY uk_outbox_key (event_key),
  -- the worker claims rows with: ... WHERE status='PENDING' AND next_try_at <= NOW()
  --                               ORDER BY next_try_at LIMIT 10 FOR UPDATE SKIP LOCKED
  KEY ix_outbox_queue (status, next_try_at)
) ENGINE=InnoDB;

-- 39 · One recorded action (append-only)
CREATE TABLE audit_event (
  event_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  actor_id    BIGINT UNSIGNED NULL COMMENT 'user_account.user_id (not enforced); NULL for DEVICE or SYSTEM',
  actor_role  ENUM('HOUSEHOLD','TECHNICIAN','LAB_REVIEWER','ADMIN','DEVICE','SYSTEM') NOT NULL,
  action      VARCHAR(60)     NOT NULL,
  entity      VARCHAR(40)     NOT NULL,
  entity_id   VARCHAR(40)     NOT NULL,
  `at`        DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  request_id  VARCHAR(40)     NULL,
  details     JSON            NULL,
  PRIMARY KEY (event_id),
  KEY ix_audit_entity (entity, entity_id),
  KEY ix_audit_at (`at`)
) ENGINE=InnoDB;


-- =====================================================================
-- PART 2 · HELPER PROCEDURE
-- Approved content can only be changed while its set is DRAFT.
-- =====================================================================
DELIMITER $$

CREATE PROCEDURE swi_assert_draft(IN p_kind VARCHAR(10), IN p_version INT UNSIGNED)
BEGIN
  DECLARE v_status VARCHAR(10) DEFAULT NULL;
  DECLARE v_msg    VARCHAR(128);
  IF p_kind = 'RULE' THEN
    SELECT status INTO v_status FROM rule_set WHERE version = p_version;
  ELSEIF p_kind = 'MESSAGE' THEN
    SELECT status INTO v_status FROM message_set WHERE version = p_version;
  ELSE
    SELECT status INTO v_status FROM treatment_set WHERE version = p_version;
  END IF;
  IF v_status IS NULL OR v_status <> 'DRAFT' THEN
    SET v_msg = CONCAT(p_kind, ' set ', p_version, ' is ', IFNULL(v_status, 'missing'),
                       '; only DRAFT content can be changed. Publish a new version instead.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
  END IF;
END$$


-- =====================================================================
-- PART 3 · TRIGGERS
-- =====================================================================

-- ---- 3a. Versioned sets: DRAFT -> PUBLISHED -> RETIRED, nothing else ----
CREATE TRIGGER trg_rule_set_bu BEFORE UPDATE ON rule_set FOR EACH ROW
BEGIN
  IF OLD.status <> 'DRAFT' AND NOT (OLD.status = 'PUBLISHED' AND NEW.status = 'RETIRED') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'rule_set: only DRAFT can change; PUBLISHED may only be RETIRED';
  END IF;
  IF OLD.status = 'PUBLISHED' AND NOT (OLD.approval_ref <=> NEW.approval_ref AND OLD.effective_from <=> NEW.effective_from
                                       AND OLD.lab_max_age_days <=> NEW.lab_max_age_days) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'rule_set: a PUBLISHED set cannot be edited';
  END IF;
END$$
CREATE TRIGGER trg_rule_set_bd BEFORE DELETE ON rule_set FOR EACH ROW
BEGIN
  IF OLD.status <> 'DRAFT' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'rule_set: only DRAFT sets can be deleted'; END IF;
END$$

CREATE TRIGGER trg_message_set_bu BEFORE UPDATE ON message_set FOR EACH ROW
BEGIN
  IF OLD.status <> 'DRAFT' AND NOT (OLD.status = 'PUBLISHED' AND NEW.status = 'RETIRED') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'message_set: only DRAFT can change; PUBLISHED may only be RETIRED';
  END IF;
  IF OLD.status = 'PUBLISHED' AND NOT (OLD.review_ref <=> NEW.review_ref) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'message_set: a PUBLISHED set cannot be edited';
  END IF;
END$$
CREATE TRIGGER trg_message_set_bd BEFORE DELETE ON message_set FOR EACH ROW
BEGIN
  IF OLD.status <> 'DRAFT' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'message_set: only DRAFT sets can be deleted'; END IF;
END$$

CREATE TRIGGER trg_treatment_set_bu BEFORE UPDATE ON treatment_set FOR EACH ROW
BEGIN
  IF OLD.status <> 'DRAFT' AND NOT (OLD.status = 'PUBLISHED' AND NEW.status = 'RETIRED') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_set: only DRAFT can change; PUBLISHED may only be RETIRED';
  END IF;
  IF OLD.status = 'PUBLISHED' AND NOT (OLD.approval_ref <=> NEW.approval_ref AND OLD.review_ref <=> NEW.review_ref
                                       AND OLD.effective_from <=> NEW.effective_from) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_set: a PUBLISHED set cannot be edited';
  END IF;
END$$
CREATE TRIGGER trg_treatment_set_bd BEFORE DELETE ON treatment_set FOR EACH ROW
BEGIN
  IF OLD.status <> 'DRAFT' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_set: only DRAFT sets can be deleted'; END IF;
END$$

-- ---- 3b. Content rows: insert, update, delete only while the set is DRAFT ----
CREATE TRIGGER trg_rule_limit_bi BEFORE INSERT ON rule_limit FOR EACH ROW CALL swi_assert_draft('RULE', NEW.rule_set_version)$$
CREATE TRIGGER trg_rule_limit_bu BEFORE UPDATE ON rule_limit FOR EACH ROW
BEGIN CALL swi_assert_draft('RULE', OLD.rule_set_version); CALL swi_assert_draft('RULE', NEW.rule_set_version); END$$
CREATE TRIGGER trg_rule_limit_bd BEFORE DELETE ON rule_limit FOR EACH ROW CALL swi_assert_draft('RULE', OLD.rule_set_version)$$

CREATE TRIGGER trg_required_test_bi BEFORE INSERT ON required_test FOR EACH ROW CALL swi_assert_draft('RULE', NEW.rule_set_version)$$
CREATE TRIGGER trg_required_test_bu BEFORE UPDATE ON required_test FOR EACH ROW
BEGIN CALL swi_assert_draft('RULE', OLD.rule_set_version); CALL swi_assert_draft('RULE', NEW.rule_set_version); END$$
CREATE TRIGGER trg_required_test_bd BEFORE DELETE ON required_test FOR EACH ROW CALL swi_assert_draft('RULE', OLD.rule_set_version)$$

CREATE TRIGGER trg_message_template_bi BEFORE INSERT ON message_template FOR EACH ROW CALL swi_assert_draft('MESSAGE', NEW.message_set_version)$$
CREATE TRIGGER trg_message_template_bu BEFORE UPDATE ON message_template FOR EACH ROW
BEGIN CALL swi_assert_draft('MESSAGE', OLD.message_set_version); CALL swi_assert_draft('MESSAGE', NEW.message_set_version); END$$
CREATE TRIGGER trg_message_template_bd BEFORE DELETE ON message_template FOR EACH ROW CALL swi_assert_draft('MESSAGE', OLD.message_set_version)$$

CREATE TRIGGER trg_health_guidance_bi BEFORE INSERT ON health_guidance FOR EACH ROW CALL swi_assert_draft('MESSAGE', NEW.message_set_version)$$
CREATE TRIGGER trg_health_guidance_bu BEFORE UPDATE ON health_guidance FOR EACH ROW
BEGIN CALL swi_assert_draft('MESSAGE', OLD.message_set_version); CALL swi_assert_draft('MESSAGE', NEW.message_set_version); END$$
CREATE TRIGGER trg_health_guidance_bd BEFORE DELETE ON health_guidance FOR EACH ROW CALL swi_assert_draft('MESSAGE', OLD.message_set_version)$$

CREATE TRIGGER trg_technology_bi BEFORE INSERT ON treatment_technology FOR EACH ROW CALL swi_assert_draft('TREATMENT', NEW.treatment_set_version)$$
CREATE TRIGGER trg_technology_bu BEFORE UPDATE ON treatment_technology FOR EACH ROW
BEGIN CALL swi_assert_draft('TREATMENT', OLD.treatment_set_version); CALL swi_assert_draft('TREATMENT', NEW.treatment_set_version); END$$
CREATE TRIGGER trg_technology_bd BEFORE DELETE ON treatment_technology FOR EACH ROW CALL swi_assert_draft('TREATMENT', OLD.treatment_set_version)$$

CREATE TRIGGER trg_capability_bi BEFORE INSERT ON treatment_capability FOR EACH ROW
BEGIN
  DECLARE v INT UNSIGNED;
  SELECT treatment_set_version INTO v FROM treatment_technology WHERE technology_id = NEW.technology_id;
  CALL swi_assert_draft('TREATMENT', v);
END$$
CREATE TRIGGER trg_capability_bu BEFORE UPDATE ON treatment_capability FOR EACH ROW
BEGIN
  DECLARE v INT UNSIGNED;
  SELECT treatment_set_version INTO v FROM treatment_technology WHERE technology_id = OLD.technology_id;
  CALL swi_assert_draft('TREATMENT', v);
  SELECT treatment_set_version INTO v FROM treatment_technology WHERE technology_id = NEW.technology_id;
  CALL swi_assert_draft('TREATMENT', v);
END$$
CREATE TRIGGER trg_capability_bd BEFORE DELETE ON treatment_capability FOR EACH ROW
BEGIN
  DECLARE v INT UNSIGNED;
  SELECT treatment_set_version INTO v FROM treatment_technology WHERE technology_id = OLD.technology_id;
  CALL swi_assert_draft('TREATMENT', v);
END$$

CREATE TRIGGER trg_rule_bi BEFORE INSERT ON recommendation_rule FOR EACH ROW CALL swi_assert_draft('TREATMENT', NEW.treatment_set_version)$$
CREATE TRIGGER trg_rule_bu BEFORE UPDATE ON recommendation_rule FOR EACH ROW
BEGIN CALL swi_assert_draft('TREATMENT', OLD.treatment_set_version); CALL swi_assert_draft('TREATMENT', NEW.treatment_set_version); END$$
CREATE TRIGGER trg_rule_bd BEFORE DELETE ON recommendation_rule FOR EACH ROW CALL swi_assert_draft('TREATMENT', OLD.treatment_set_version)$$

CREATE TRIGGER trg_ruletest_bi BEFORE INSERT ON recommendation_rule_test FOR EACH ROW
BEGIN
  DECLARE v INT UNSIGNED;
  SELECT treatment_set_version INTO v FROM recommendation_rule WHERE rule_id = NEW.rule_id;
  CALL swi_assert_draft('TREATMENT', v);
END$$
CREATE TRIGGER trg_ruletest_bu BEFORE UPDATE ON recommendation_rule_test FOR EACH ROW
BEGIN
  DECLARE v INT UNSIGNED;
  SELECT treatment_set_version INTO v FROM recommendation_rule WHERE rule_id = OLD.rule_id;
  CALL swi_assert_draft('TREATMENT', v);
  SELECT treatment_set_version INTO v FROM recommendation_rule WHERE rule_id = NEW.rule_id;
  CALL swi_assert_draft('TREATMENT', v);
END$$
CREATE TRIGGER trg_ruletest_bd BEFORE DELETE ON recommendation_rule_test FOR EACH ROW
BEGIN
  DECLARE v INT UNSIGNED;
  SELECT treatment_set_version INTO v FROM recommendation_rule WHERE rule_id = OLD.rule_id;
  CALL swi_assert_draft('TREATMENT', v);
END$$

CREATE TRIGGER trg_question_bi BEFORE INSERT ON treatment_question FOR EACH ROW CALL swi_assert_draft('TREATMENT', NEW.treatment_set_version)$$
CREATE TRIGGER trg_question_bu BEFORE UPDATE ON treatment_question FOR EACH ROW
BEGIN CALL swi_assert_draft('TREATMENT', OLD.treatment_set_version); CALL swi_assert_draft('TREATMENT', NEW.treatment_set_version); END$$
CREATE TRIGGER trg_question_bd BEFORE DELETE ON treatment_question FOR EACH ROW CALL swi_assert_draft('TREATMENT', OLD.treatment_set_version)$$

-- ---- 3c. Accounts ----
CREATE TRIGGER trg_technician_site_bi BEFORE INSERT ON technician_site FOR EACH ROW
BEGIN
  IF (SELECT role FROM user_account WHERE user_id = NEW.user_id) <> 'TECHNICIAN' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'technician_site: user must have role TECHNICIAN';
  END IF;
END$$

-- ---- 3d. Tests: only claimed_at may change after insert ----
CREATE TRIGGER trg_test_bu BEFORE UPDATE ON test FOR EACH ROW
BEGIN
  IF NOT (OLD.test_id <=> NEW.test_id AND OLD.device_id <=> NEW.device_id AND OLD.calibration_id <=> NEW.calibration_id
          AND OLD.source_type <=> NEW.source_type AND OLD.intended_use <=> NEW.intended_use AND OLD.language <=> NEW.language
          AND OLD.device_time <=> NEW.device_time AND OLD.received_at <=> NEW.received_at AND OLD.offline <=> NEW.offline
          AND OLD.content_hash <=> NEW.content_hash AND OLD.claim_code_verifier <=> NEW.claim_code_verifier
          AND OLD.claim_expires_at <=> NEW.claim_expires_at) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'test: uploaded values cannot change; only claimed_at may be set';
  END IF;
END$$
CREATE TRIGGER trg_test_bd BEFORE DELETE ON test FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'test: tests are never deleted'$$

-- ---- 3e. Insert-only evidence ----
CREATE TRIGGER trg_measurement_bu BEFORE UPDATE ON measurement FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'measurement: insert-only'$$
CREATE TRIGGER trg_measurement_bd BEFORE DELETE ON measurement FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'measurement: insert-only'$$
CREATE TRIGGER trg_lab_sample_bu BEFORE UPDATE ON lab_sample FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_sample: insert-only'$$
CREATE TRIGGER trg_lab_sample_bd BEFORE DELETE ON lab_sample FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_sample: insert-only'$$

-- ---- 3f. Lab results: values never change; the workflow moves forward only ----
CREATE TRIGGER trg_lab_result_bi BEFORE INSERT ON lab_result FOR EACH ROW
BEGIN
  IF NEW.state <> 'SUBMITTED' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_result: new rows start as SUBMITTED';
  END IF;
END$$
CREATE TRIGGER trg_lab_result_bu BEFORE UPDATE ON lab_result FOR EACH ROW
BEGIN
  -- submitted values are frozen: a correction is a new row (new version)
  IF NOT (OLD.sample_label <=> NEW.sample_label AND OLD.supersedes_id <=> NEW.supersedes_id AND OLD.version <=> NEW.version
          AND OLD.parameter <=> NEW.parameter AND OLD.value <=> NEW.value AND OLD.not_detected <=> NEW.not_detected
          AND OLD.detection_limit <=> NEW.detection_limit AND OLD.unit <=> NEW.unit AND OLD.method <=> NEW.method
          AND OLD.lab_name <=> NEW.lab_name AND OLD.report_ref <=> NEW.report_ref AND OLD.submitted_by <=> NEW.submitted_by
          AND OLD.correction_reason <=> NEW.correction_reason) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_result: submitted values cannot change; submit a corrected version';
  END IF;
  -- allowed moves: SUBMITTED->VALIDATING->PENDING_REVIEW->(VERIFIED|RETURNED); a failed check may return early
  IF OLD.state <> NEW.state AND NOT (
       (OLD.state = 'SUBMITTED'      AND NEW.state = 'VALIDATING') OR
       (OLD.state = 'VALIDATING'     AND NEW.state IN ('PENDING_REVIEW','RETURNED')) OR
       (OLD.state = 'PENDING_REVIEW' AND NEW.state IN ('VERIFIED','RETURNED'))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_result: state change not allowed by the workflow';
  END IF;
  -- the verifier must be a LAB_REVIEWER (the CHECK already stops self-verification)
  IF NEW.state = 'VERIFIED' AND OLD.state <> 'VERIFIED'
     AND (SELECT role FROM user_account WHERE user_id = NEW.verified_by) <> 'LAB_REVIEWER' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_result: only a LAB_REVIEWER can verify';
  END IF;
  -- verification fields are set once
  IF OLD.state = 'VERIFIED' AND NOT (OLD.verified_by <=> NEW.verified_by AND OLD.verified_at <=> NEW.verified_at) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_result: verification cannot be changed';
  END IF;
END$$
CREATE TRIGGER trg_lab_result_bd BEFORE DELETE ON lab_result FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'lab_result: lab results are never deleted'$$

-- ---- 3g. Household links are never deleted (unlink sets unlinked_at) ----
CREATE TRIGGER trg_household_test_bu BEFORE UPDATE ON household_test FOR EACH ROW
BEGIN
  IF NOT (OLD.household_id <=> NEW.household_id AND OLD.test_id <=> NEW.test_id AND OLD.method <=> NEW.method
          AND OLD.linked_by <=> NEW.linked_by AND OLD.linked_at <=> NEW.linked_at) OR OLD.unlinked_at IS NOT NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'household_test: only an active link can be unlinked; nothing else changes';
  END IF;
END$$
CREATE TRIGGER trg_household_test_bd BEFORE DELETE ON household_test FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'household_test: links are never deleted; set unlinked_at'$$

-- ---- 3h. Assessments and their children are append-only ----
CREATE TRIGGER trg_assessment_bu BEFORE UPDATE ON assessment FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'assessment: append-only; write a REASSESSMENT instead'$$
CREATE TRIGGER trg_assessment_bd BEFORE DELETE ON assessment FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'assessment: append-only'$$

CREATE TRIGGER trg_assessment_input_bi BEFORE INSERT ON assessment_input FOR EACH ROW
BEGIN
  IF NEW.lab_result_id IS NOT NULL
     AND (SELECT state FROM lab_result WHERE lab_result_id = NEW.lab_result_id) <> 'VERIFIED' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'assessment_input: only VERIFIED lab results can be evidence';
  END IF;
END$$
CREATE TRIGGER trg_assessment_input_bu BEFORE UPDATE ON assessment_input FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'assessment_input: append-only'$$
CREATE TRIGGER trg_assessment_input_bd BEFORE DELETE ON assessment_input FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'assessment_input: append-only'$$

CREATE TRIGGER trg_finding_bi BEFORE INSERT ON finding FOR EACH ROW
BEGIN
  DECLARE v_type VARCHAR(20); DECLARE v_set INT UNSIGNED; DECLARE v_used INT UNSIGNED;
  SELECT rule_type, rule_set_version INTO v_type, v_set FROM rule_limit WHERE rule_limit_id = NEW.rule_limit_id;
  SELECT rule_set_version INTO v_used FROM assessment WHERE assessment_id = NEW.assessment_id;
  IF v_type = 'SUPPORT_ONLY' OR v_type <> NEW.finding_type THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'finding: finding_type must match the rule''s rule_type';
  END IF;
  IF NOT (v_set <=> v_used) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'finding: the rule must come from the assessment''s rule set';
  END IF;
END$$
CREATE TRIGGER trg_finding_bu BEFORE UPDATE ON finding FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'finding: append-only'$$
CREATE TRIGGER trg_finding_bd BEFORE DELETE ON finding FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'finding: append-only'$$

-- ---- 3i. Treatment results: same set as the assessment, append-only ----
CREATE TRIGGER trg_recommendation_bi BEFORE INSERT ON treatment_recommendation FOR EACH ROW
BEGIN
  DECLARE v_rule_set INT UNSIGNED; DECLARE v_rule_tech BIGINT UNSIGNED; DECLARE v_used INT UNSIGNED;
  SELECT treatment_set_version, technology_id INTO v_rule_set, v_rule_tech
    FROM recommendation_rule WHERE rule_id = NEW.rule_id;
  SELECT treatment_set_version INTO v_used FROM assessment WHERE assessment_id = NEW.assessment_id;
  IF v_used IS NULL OR v_rule_set <> v_used THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_recommendation: rule must come from the assessment''s treatment set';
  END IF;
  IF NEW.technology_id IS NOT NULL AND NOT (NEW.technology_id <=> v_rule_tech) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_recommendation: technology must be the one named by the rule';
  END IF;
END$$
CREATE TRIGGER trg_recommendation_bu BEFORE UPDATE ON treatment_recommendation FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_recommendation: append-only'$$
CREATE TRIGGER trg_recommendation_bd BEFORE DELETE ON treatment_recommendation FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_recommendation: append-only'$$
CREATE TRIGGER trg_item_finding_bu BEFORE UPDATE ON treatment_item_finding FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_item_finding: append-only'$$
CREATE TRIGGER trg_item_finding_bd BEFORE DELETE ON treatment_item_finding FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_item_finding: append-only'$$
CREATE TRIGGER trg_item_test_bu BEFORE UPDATE ON treatment_item_test FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_item_test: append-only'$$
CREATE TRIGGER trg_item_test_bd BEFORE DELETE ON treatment_item_test FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'treatment_item_test: append-only'$$

-- ---- 3j. Audit trail is append-only ----
CREATE TRIGGER trg_audit_bu BEFORE UPDATE ON audit_event FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'audit_event: append-only'$$
CREATE TRIGGER trg_audit_bd BEFORE DELETE ON audit_event FOR EACH ROW
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'audit_event: append-only'$$

DELIMITER ;

-- =====================================================================
-- Done: 39 tables, 1 procedure, triggers for the rules above.
-- Check:  SELECT COUNT(*) FROM information_schema.tables
--         WHERE table_schema = 'smart_water' AND table_type = 'BASE TABLE';   -- 39
-- =====================================================================
