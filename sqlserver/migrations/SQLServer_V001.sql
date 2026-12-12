
IF DB_ID(N'smart_water') IS NULL
    EXEC(N'CREATE DATABASE [smart_water] COLLATE Latin1_General_100_CI_AI_SC_UTF8');
GO
-- FLOH2O | SQL Server 2019+ | Run using SSMS or sqlcmd (GO batches).
-- Use a new database for V001. Back up before V002/V003.
-- Recommended: sqlcmd -b (stop on first error). In SSMS, use SQLCMD Mode with :ON ERROR EXIT.
-- Do not continue executing later batches after an error.
-- VARCHAR uses UTF-8 collation; JSON uses NVARCHAR(MAX) with ISJSON checks.
-- Signed BIGINT replaces unsigned BIGINT (nonnegative checks; reduced maximum).
USE [smart_water];
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
GO
IF EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped = 0) THROW 51000, 'V001 requires an empty smart_water database', 1;
GO
BEGIN TRANSACTION;
GO
CREATE TABLE dbo.site (
    [site_id] BIGINT IDENTITY(1,1) NOT NULL,
    [name] VARCHAR(80)     NOT NULL,
    [district] VARCHAR(40)     NOT NULL,
    CONSTRAINT ck_unsigned_site_site_id CHECK ([site_id] >= 0),
    PRIMARY KEY (site_id)
);

GO

CREATE TABLE dbo.household (
    [household_id] BIGINT IDENTITY(1,1) NOT NULL,
    [label] VARCHAR(80)     NOT NULL,
    [contact_phone] VARCHAR(20)     NULL,
    CONSTRAINT ck_unsigned_household_household_id CHECK ([household_id] >= 0),
    PRIMARY KEY (household_id)
);

GO

CREATE TABLE dbo.user_account (
    [user_id] BIGINT IDENTITY(1,1) NOT NULL,
    [username] VARCHAR(60)     NOT NULL,
    [role] VARCHAR(64) NOT NULL,
    [pin_hash] VARCHAR(255)    NOT NULL,
    [failed_count] TINYINT NOT NULL DEFAULT 0,
    [locked_until] DATETIME2(0)        NULL,
    [household_id] BIGINT NULL,
    CONSTRAINT ck_unsigned_user_account_user_id CHECK ([user_id] >= 0),
    CONSTRAINT ck_enum_user_account_role CHECK ([role] IN ('HOUSEHOLD','TECHNICIAN','LAB_REVIEWER','ADMIN')),
    CONSTRAINT ck_unsigned_user_account_failed_count CHECK ([failed_count] >= 0),
    CONSTRAINT ck_unsigned_user_account_household_id CHECK ([household_id] >= 0),
    PRIMARY KEY (user_id),
    CONSTRAINT uk_user_username UNIQUE (username),
    CONSTRAINT fk_user_household FOREIGN KEY (household_id) REFERENCES dbo.household (household_id),
    CONSTRAINT ck_user_household_role CHECK (
    (role = 'HOUSEHOLD' AND household_id IS NOT NULL) OR
    (role <> 'HOUSEHOLD' AND household_id IS NULL))
);

GO

CREATE TABLE dbo.technician_site (
    [user_id] BIGINT NOT NULL,
    [site_id] BIGINT NOT NULL,
    CONSTRAINT ck_unsigned_technician_site_user_id CHECK ([user_id] >= 0),
    CONSTRAINT ck_unsigned_technician_site_site_id CHECK ([site_id] >= 0),
    PRIMARY KEY (user_id, site_id),
    CONSTRAINT fk_techsite_user FOREIGN KEY (user_id) REFERENCES dbo.user_account (user_id),
    CONSTRAINT fk_techsite_site FOREIGN KEY (site_id) REFERENCES dbo.site (site_id)
);

GO

CREATE TABLE dbo.invitation (
    [invitation_id] BIGINT IDENTITY(1,1) NOT NULL,
    [household_id] BIGINT NOT NULL,
    [code_verifier] CHAR(64)        NOT NULL,
    [expires_at] DATETIME2(0)        NOT NULL,
    [used_at] DATETIME2(0)        NULL,
    [issued_by] BIGINT NOT NULL,
    CONSTRAINT ck_unsigned_invitation_invitation_id CHECK ([invitation_id] >= 0),
    CONSTRAINT ck_unsigned_invitation_household_id CHECK ([household_id] >= 0),
    CONSTRAINT ck_unsigned_invitation_issued_by CHECK ([issued_by] >= 0),
    PRIMARY KEY (invitation_id),
    CONSTRAINT uk_invitation_code UNIQUE (code_verifier),
    CONSTRAINT fk_invitation_household FOREIGN KEY (household_id) REFERENCES dbo.household (household_id),
    CONSTRAINT fk_invitation_issuer    FOREIGN KEY (issued_by)    REFERENCES dbo.user_account (user_id)
);

GO

CREATE TABLE dbo.device (
    [device_id] VARCHAR(20)     NOT NULL,
    [site_id] BIGINT NOT NULL,
    [key_ref] VARCHAR(60)     NOT NULL,
    [status] VARCHAR(64) NOT NULL DEFAULT 'ACTIVE',
    [firmware_version] VARCHAR(20)     NOT NULL,
    CONSTRAINT ck_unsigned_device_site_id CHECK ([site_id] >= 0),
    CONSTRAINT ck_enum_device_status CHECK ([status] IN ('ACTIVE','MAINTENANCE','RETIRED')),
    PRIMARY KEY (device_id),
    CONSTRAINT fk_device_site FOREIGN KEY (site_id) REFERENCES dbo.site (site_id)
);

GO

CREATE TABLE dbo.device_nonce (
    [device_id] VARCHAR(20) NOT NULL,
    [nonce] CHAR(32)    NOT NULL,
    [seen_at] DATETIME2(6) NOT NULL DEFAULT SYSUTCDATETIME(),
    PRIMARY KEY (device_id, nonce),
    CONSTRAINT fk_nonce_device FOREIGN KEY (device_id) REFERENCES dbo.device (device_id)
);
CREATE INDEX ix_nonce_seen ON dbo.device_nonce (seen_at);
GO

CREATE TABLE dbo.calibration (
    [calibration_id] BIGINT IDENTITY(1,1) NOT NULL,
    [device_id] VARCHAR(20)     NOT NULL,
    [technician_id] BIGINT NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [points] NVARCHAR(MAX)            NOT NULL,
    [done_at] DATETIME2(0)        NOT NULL,
    [due_at] DATETIME2(0)        NOT NULL,
    CONSTRAINT ck_unsigned_calibration_calibration_id CHECK ([calibration_id] >= 0),
    CONSTRAINT ck_unsigned_calibration_technician_id CHECK ([technician_id] >= 0),
    CONSTRAINT ck_enum_calibration_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY')),
    CONSTRAINT ck_json_calibration_points CHECK ([points] IS NULL OR ISJSON([points]) = 1),
    PRIMARY KEY (calibration_id),
    CONSTRAINT fk_calibration_device     FOREIGN KEY (device_id)     REFERENCES dbo.device (device_id),
    CONSTRAINT fk_calibration_technician FOREIGN KEY (technician_id) REFERENCES dbo.user_account (user_id),
    CONSTRAINT ck_calibration_due CHECK (due_at > done_at)
);
CREATE INDEX ix_calibration_device ON dbo.calibration (device_id, parameter, done_at);
GO

CREATE TABLE dbo.source_reference (
    [source_ref_id] BIGINT IDENTITY(1,1) NOT NULL,
    [citation] VARCHAR(300)    NOT NULL,
    [url] VARCHAR(300)    NULL,
    [accessed_on] DATE            NOT NULL,
    CONSTRAINT ck_unsigned_source_reference_source_ref_id CHECK ([source_ref_id] >= 0),
    PRIMARY KEY (source_ref_id)
);

GO

CREATE TABLE dbo.rule_set (
    [version] BIGINT      NOT NULL,
    [status] VARCHAR(64) NOT NULL DEFAULT 'DRAFT',
    [approval_ref] VARCHAR(60)       NULL,
    [effective_from] DATE              NULL,
    [lab_max_age_days] INT NOT NULL,
    CONSTRAINT ck_unsigned_rule_set_version CHECK ([version] >= 0),
    CONSTRAINT ck_enum_rule_set_status CHECK ([status] IN ('DRAFT','PUBLISHED','RETIRED')),
    CONSTRAINT ck_unsigned_rule_set_lab_max_age_days CHECK ([lab_max_age_days] >= 0),
    PRIMARY KEY (version),
    CONSTRAINT ck_ruleset_approved CHECK (status = 'DRAFT' OR approval_ref IS NOT NULL)
);

GO

CREATE TABLE dbo.rule_limit (
    [rule_limit_id] BIGINT IDENTITY(1,1) NOT NULL,
    [rule_set_version] BIGINT    NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [source_type] VARCHAR(64)          NOT NULL DEFAULT 'ANY',
    [intended_use] VARCHAR(64) NOT NULL DEFAULT 'ANY',
    [rule_type] VARCHAR(64) NOT NULL,
    [operator] VARCHAR(64) NOT NULL,
    [min_value] DECIMAL(12,4)   NULL,
    [max_value] DECIMAL(12,4)   NULL,
    [unit] VARCHAR(20)     NOT NULL,
    [finding_code] VARCHAR(40)     NOT NULL,
    [finding_code_low] VARCHAR(40)     NULL,
    [citation] VARCHAR(300)    NOT NULL,
    CONSTRAINT ck_unsigned_rule_limit_rule_limit_id CHECK ([rule_limit_id] >= 0),
    CONSTRAINT ck_unsigned_rule_limit_rule_set_version CHECK ([rule_set_version] >= 0),
    CONSTRAINT ck_enum_rule_limit_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS')),
    CONSTRAINT ck_enum_rule_limit_source_type CHECK ([source_type] IN ('WELL','TAP','ANY')),
    CONSTRAINT ck_enum_rule_limit_intended_use CHECK ([intended_use] IN ('DRINKING','DOMESTIC','ANY')),
    CONSTRAINT ck_enum_rule_limit_rule_type CHECK ([rule_type] IN ('COMPLIANCE','SCREENING','SUPPORT_ONLY')),
    CONSTRAINT ck_enum_rule_limit_operator CHECK ([operator] IN ('RANGE','MAX','MIN','ABSENT')),
    PRIMARY KEY (rule_limit_id),
    CONSTRAINT fk_rulelimit_set FOREIGN KEY (rule_set_version) REFERENCES dbo.rule_set (version),
    CONSTRAINT ck_rulelimit_operator CHECK (
    (operator = 'RANGE'  AND min_value IS NOT NULL AND max_value IS NOT NULL AND min_value < max_value) OR
    (operator = 'MAX'    AND min_value IS NULL     AND max_value IS NOT NULL) OR
    (operator = 'MIN'    AND min_value IS NOT NULL AND max_value IS NULL) OR
    (operator = 'ABSENT' AND min_value IS NULL     AND max_value IS NULL)),
    CONSTRAINT ck_rulelimit_low_code CHECK (finding_code_low IS NULL OR operator IN ('RANGE','MIN'))
);
CREATE INDEX ix_rule_limit_lookup ON dbo.rule_limit (rule_set_version, parameter);
GO

CREATE TABLE dbo.required_test (
    [required_test_id] BIGINT IDENTITY(1,1) NOT NULL,
    [rule_set_version] BIGINT    NOT NULL,
    [source_type] VARCHAR(64)          NOT NULL DEFAULT 'ANY',
    [intended_use] VARCHAR(64) NOT NULL DEFAULT 'ANY',
    [parameter] VARCHAR(24) NOT NULL,
    CONSTRAINT ck_unsigned_required_test_required_test_id CHECK ([required_test_id] >= 0),
    CONSTRAINT ck_unsigned_required_test_rule_set_version CHECK ([rule_set_version] >= 0),
    CONSTRAINT ck_enum_required_test_source_type CHECK ([source_type] IN ('WELL','TAP','ANY')),
    CONSTRAINT ck_enum_required_test_intended_use CHECK ([intended_use] IN ('DRINKING','DOMESTIC','ANY')),
    CONSTRAINT ck_enum_required_test_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS')),
    PRIMARY KEY (required_test_id),
    CONSTRAINT uk_required_test UNIQUE (rule_set_version, source_type, intended_use, parameter),
    CONSTRAINT fk_requiredtest_set FOREIGN KEY (rule_set_version) REFERENCES dbo.rule_set (version)
);

GO

CREATE TABLE dbo.message_set (
    [version] BIGINT NOT NULL,
    [status] VARCHAR(64) NOT NULL DEFAULT 'DRAFT',
    [review_ref] VARCHAR(60)  NULL,
    CONSTRAINT ck_unsigned_message_set_version CHECK ([version] >= 0),
    CONSTRAINT ck_enum_message_set_status CHECK ([status] IN ('DRAFT','PUBLISHED','RETIRED')),
    PRIMARY KEY (version),
    CONSTRAINT ck_msgset_reviewed CHECK (status = 'DRAFT' OR review_ref IS NOT NULL)
);

GO

CREATE TABLE dbo.message_template (
    [message_set_version] BIGINT NOT NULL,
    [message_key] VARCHAR(60)  NOT NULL,
    [language] VARCHAR(64) NOT NULL,
    [text] NVARCHAR(MAX)         NOT NULL,
    CONSTRAINT ck_unsigned_message_template_message_set_version CHECK ([message_set_version] >= 0),
    CONSTRAINT ck_enum_message_template_language CHECK ([language] IN ('ta','si','en')),
    PRIMARY KEY (message_set_version, message_key, language),
    CONSTRAINT fk_msgtemplate_set FOREIGN KEY (message_set_version) REFERENCES dbo.message_set (version)
);

GO

CREATE TABLE dbo.health_guidance (
    [guidance_id] BIGINT IDENTITY(1,1) NOT NULL,
    [message_set_version] BIGINT    NOT NULL,
    [finding_code] VARCHAR(40)     NOT NULL,
    [source_type] VARCHAR(64)          NOT NULL DEFAULT 'ANY',
    [intended_use] VARCHAR(64) NOT NULL DEFAULT 'ANY',
    [guidance_key] VARCHAR(60)     NOT NULL,
    [source_ref_id] BIGINT NOT NULL,
    CONSTRAINT ck_unsigned_health_guidance_guidance_id CHECK ([guidance_id] >= 0),
    CONSTRAINT ck_unsigned_health_guidance_message_set_version CHECK ([message_set_version] >= 0),
    CONSTRAINT ck_enum_health_guidance_source_type CHECK ([source_type] IN ('WELL','TAP','ANY')),
    CONSTRAINT ck_enum_health_guidance_intended_use CHECK ([intended_use] IN ('DRINKING','DOMESTIC','ANY')),
    CONSTRAINT ck_unsigned_health_guidance_source_ref_id CHECK ([source_ref_id] >= 0),
    PRIMARY KEY (guidance_id),
    CONSTRAINT uk_guidance UNIQUE (message_set_version, finding_code, source_type, intended_use, guidance_key),
    CONSTRAINT fk_guidance_set    FOREIGN KEY (message_set_version) REFERENCES dbo.message_set (version),
    CONSTRAINT fk_guidance_source FOREIGN KEY (source_ref_id)       REFERENCES dbo.source_reference (source_ref_id)
);

GO

CREATE TABLE dbo.treatment_set (
    [version] BIGINT NOT NULL,
    [status] VARCHAR(64) NOT NULL DEFAULT 'DRAFT',
    [approval_ref] VARCHAR(60)  NULL,
    [review_ref] VARCHAR(60)  NULL,
    [effective_from] DATE         NULL,
    CONSTRAINT ck_unsigned_treatment_set_version CHECK ([version] >= 0),
    CONSTRAINT ck_enum_treatment_set_status CHECK ([status] IN ('DRAFT','PUBLISHED','RETIRED')),
    PRIMARY KEY (version),
    CONSTRAINT ck_trtset_approved CHECK (status = 'DRAFT' OR (approval_ref IS NOT NULL AND review_ref IS NOT NULL))
);

GO

CREATE TABLE dbo.treatment_technology (
    [technology_id] BIGINT IDENTITY(1,1)  NOT NULL,
    [treatment_set_version] BIGINT     NOT NULL,
    [category] VARCHAR(64) NOT NULL,
    [install_order] TINYINT NOT NULL,
    [needs_power] BIT          NOT NULL,
    [upkeep_level] VARCHAR(64) NOT NULL,
    [name_key] VARCHAR(60)      NOT NULL,
    [limitation_key] VARCHAR(60)      NOT NULL,
    [upkeep_key] VARCHAR(60)      NOT NULL,
    CONSTRAINT ck_unsigned_treatment_technology_technology_id CHECK ([technology_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_technology_treatment_set_version CHECK ([treatment_set_version] >= 0),
    CONSTRAINT ck_enum_treatment_technology_category CHECK ([category] IN ('DISINFECTION','IRON_REMOVAL','SOFTENING','REVERSE_OSMOSIS','FILTRATION')),
    CONSTRAINT ck_unsigned_treatment_technology_install_order CHECK ([install_order] >= 0),
    CONSTRAINT ck_enum_treatment_technology_upkeep_level CHECK ([upkeep_level] IN ('LOW','MEDIUM','HIGH')),
    PRIMARY KEY (technology_id),
    CONSTRAINT uk_technology_set UNIQUE (technology_id, treatment_set_version),
    CONSTRAINT uk_technology_category UNIQUE (treatment_set_version, category),
    CONSTRAINT fk_technology_set FOREIGN KEY (treatment_set_version) REFERENCES dbo.treatment_set (version)
);

GO

CREATE TABLE dbo.treatment_capability (
    [technology_id] BIGINT NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [effect] VARCHAR(64) NOT NULL,
    [prerequisite_key] VARCHAR(60)     NULL,
    [source_ref_id] BIGINT NOT NULL,
    CONSTRAINT ck_unsigned_treatment_capability_technology_id CHECK ([technology_id] >= 0),
    CONSTRAINT ck_enum_treatment_capability_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS')),
    CONSTRAINT ck_enum_treatment_capability_effect CHECK ([effect] IN ('REMOVES','REDUCES','NO_EFFECT')),
    CONSTRAINT ck_unsigned_treatment_capability_source_ref_id CHECK ([source_ref_id] >= 0),
    PRIMARY KEY (technology_id, parameter),
    CONSTRAINT fk_capability_technology FOREIGN KEY (technology_id) REFERENCES dbo.treatment_technology (technology_id),
    CONSTRAINT fk_capability_source     FOREIGN KEY (source_ref_id) REFERENCES dbo.source_reference (source_ref_id)
);

GO

CREATE TABLE dbo.recommendation_rule (
    [rule_id] BIGINT IDENTITY(1,1)  NOT NULL,
    [treatment_set_version] BIGINT     NOT NULL,
    [finding_code] VARCHAR(40)      NOT NULL,
    [source_type] VARCHAR(64)          NOT NULL DEFAULT 'ANY',
    [intended_use] VARCHAR(64) NOT NULL DEFAULT 'ANY',
    [min_evidence] VARCHAR(64) NOT NULL DEFAULT 'LAB_VERIFIED',
    [technology_id] BIGINT  NULL,
    [rank] TINYINT NOT NULL,
    [source_ref_id] BIGINT  NOT NULL,
    CONSTRAINT ck_unsigned_recommendation_rule_rule_id CHECK ([rule_id] >= 0),
    CONSTRAINT ck_unsigned_recommendation_rule_treatment_set_version CHECK ([treatment_set_version] >= 0),
    CONSTRAINT ck_enum_recommendation_rule_source_type CHECK ([source_type] IN ('WELL','TAP','ANY')),
    CONSTRAINT ck_enum_recommendation_rule_intended_use CHECK ([intended_use] IN ('DRINKING','DOMESTIC','ANY')),
    CONSTRAINT ck_enum_recommendation_rule_min_evidence CHECK ([min_evidence] IN ('LAB_VERIFIED','DEVICE_VALID')),
    CONSTRAINT ck_unsigned_recommendation_rule_technology_id CHECK ([technology_id] >= 0),
    CONSTRAINT ck_unsigned_recommendation_rule_rank CHECK ([rank] >= 0),
    CONSTRAINT ck_unsigned_recommendation_rule_source_ref_id CHECK ([source_ref_id] >= 0),
    PRIMARY KEY (rule_id),
    CONSTRAINT fk_rule_set        FOREIGN KEY (treatment_set_version) REFERENCES dbo.treatment_set (version),
    CONSTRAINT fk_rule_technology FOREIGN KEY (technology_id, treatment_set_version)
                                REFERENCES dbo.treatment_technology (technology_id, treatment_set_version),
    CONSTRAINT fk_rule_source     FOREIGN KEY (source_ref_id) REFERENCES dbo.source_reference (source_ref_id)
);
CREATE INDEX ix_rule_lookup ON dbo.recommendation_rule (treatment_set_version, finding_code);
GO

CREATE TABLE dbo.recommendation_rule_test (
    [rule_id] BIGINT NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [test_role] VARCHAR(64) NOT NULL,
    [reason_key] VARCHAR(60)     NOT NULL,
    CONSTRAINT ck_unsigned_recommendation_rule_test_rule_id CHECK ([rule_id] >= 0),
    CONSTRAINT ck_enum_recommendation_rule_test_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS')),
    CONSTRAINT ck_enum_recommendation_rule_test_test_role CHECK ([test_role] IN ('BLOCKING','CONFIRM_FIRST','PRE_PURCHASE')),
    PRIMARY KEY (rule_id, parameter, test_role),
    CONSTRAINT fk_ruletest_rule FOREIGN KEY (rule_id) REFERENCES dbo.recommendation_rule (rule_id)
);

GO

CREATE TABLE dbo.treatment_question (
    [treatment_set_version] BIGINT NOT NULL,
    [question_key] VARCHAR(60)  NOT NULL,
    [answer_type] VARCHAR(64) NOT NULL,
    [options] NVARCHAR(MAX)         NULL,
    [use_for] VARCHAR(64) NOT NULL,
    CONSTRAINT ck_unsigned_treatment_question_treatment_set_version CHECK ([treatment_set_version] >= 0),
    CONSTRAINT ck_enum_treatment_question_answer_type CHECK ([answer_type] IN ('YES_NO','CHOICE')),
    CONSTRAINT ck_json_treatment_question_options CHECK ([options] IS NULL OR ISJSON([options]) = 1),
    CONSTRAINT ck_enum_treatment_question_use_for CHECK ([use_for] IN ('FILTER','ORDER')),
    PRIMARY KEY (treatment_set_version, question_key),
    CONSTRAINT fk_question_set FOREIGN KEY (treatment_set_version) REFERENCES dbo.treatment_set (version),
    CONSTRAINT ck_question_options CHECK (answer_type = 'YES_NO' OR options IS NOT NULL)
);

GO

CREATE TABLE dbo.rule_package (
    [package_id] BIGINT IDENTITY(1,1) NOT NULL,
    [rule_set_version] BIGINT    NOT NULL,
    [message_set_version] BIGINT    NOT NULL,
    [treatment_set_version] BIGINT    NULL,
    [sha256] CHAR(64)        NOT NULL,
    [signature] VARBINARY(256)  NOT NULL,
    [issued_at] DATETIME2(0)        NOT NULL,
    [expires_at] DATETIME2(0)        NOT NULL,
    [revoked] BIT         NOT NULL DEFAULT 0,
    CONSTRAINT ck_unsigned_rule_package_package_id CHECK ([package_id] >= 0),
    CONSTRAINT ck_unsigned_rule_package_rule_set_version CHECK ([rule_set_version] >= 0),
    CONSTRAINT ck_unsigned_rule_package_message_set_version CHECK ([message_set_version] >= 0),
    CONSTRAINT ck_unsigned_rule_package_treatment_set_version CHECK ([treatment_set_version] >= 0),
    PRIMARY KEY (package_id),
    CONSTRAINT fk_package_ruleset FOREIGN KEY (rule_set_version)      REFERENCES dbo.rule_set (version),
    CONSTRAINT fk_package_msgset  FOREIGN KEY (message_set_version)   REFERENCES dbo.message_set (version),
    CONSTRAINT fk_package_trtset  FOREIGN KEY (treatment_set_version) REFERENCES dbo.treatment_set (version),
    CONSTRAINT ck_package_expiry CHECK (expires_at > issued_at)
);

GO

CREATE TABLE dbo.device_package (
    [device_id] VARCHAR(20)     NOT NULL,
    [package_id] BIGINT NOT NULL,
    [installed_at] DATETIME2(0)        NOT NULL,
    CONSTRAINT ck_unsigned_device_package_package_id CHECK ([package_id] >= 0),
    PRIMARY KEY (device_id, package_id),
    CONSTRAINT fk_devpkg_device  FOREIGN KEY (device_id)  REFERENCES dbo.device (device_id),
    CONSTRAINT fk_devpkg_package FOREIGN KEY (package_id) REFERENCES dbo.rule_package (package_id)
);

GO

CREATE TABLE dbo.test (
    [test_id] VARCHAR(40)     NOT NULL,
    [device_id] VARCHAR(20)     NOT NULL,
    [calibration_id] BIGINT NULL,
    [source_type] VARCHAR(64)          NOT NULL,
    [intended_use] VARCHAR(64) NOT NULL,
    [language] VARCHAR(64)        NOT NULL DEFAULT 'ta',
    [device_time] DATETIME2(6)     NOT NULL,
    [received_at] DATETIME2(6)     NOT NULL DEFAULT SYSUTCDATETIME(),
    [offline] BIT         NOT NULL DEFAULT 0,
    [content_hash] CHAR(64)        NOT NULL,
    [claim_code_verifier] CHAR(64)        NOT NULL,
    [claim_expires_at] DATETIME2(0)        NOT NULL,
    [claimed_at] DATETIME2(0)        NULL,
    CONSTRAINT ck_unsigned_test_calibration_id CHECK ([calibration_id] >= 0),
    CONSTRAINT ck_enum_test_source_type CHECK ([source_type] IN ('WELL','TAP')),
    CONSTRAINT ck_enum_test_intended_use CHECK ([intended_use] IN ('DRINKING','DOMESTIC')),
    CONSTRAINT ck_enum_test_language CHECK ([language] IN ('ta','si','en')),
    PRIMARY KEY (test_id),
    CONSTRAINT uk_test_content UNIQUE (content_hash),
    CONSTRAINT fk_test_device      FOREIGN KEY (device_id)      REFERENCES dbo.device (device_id),
    CONSTRAINT fk_test_calibration FOREIGN KEY (calibration_id) REFERENCES dbo.calibration (calibration_id)
);
CREATE INDEX ix_test_device_time ON dbo.test (device_id, received_at);
GO

CREATE TABLE dbo.measurement (
    [measurement_id] BIGINT IDENTITY(1,1) NOT NULL,
    [test_id] VARCHAR(40)     NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [value] DECIMAL(10,3)   NULL,
    [unit] VARCHAR(12)     NOT NULL,
    [valid] BIT         NOT NULL,
    [temp_c] DECIMAL(5,2)    NULL,
    CONSTRAINT ck_unsigned_measurement_measurement_id CHECK ([measurement_id] >= 0),
    CONSTRAINT ck_enum_measurement_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY')),
    PRIMARY KEY (measurement_id),
    CONSTRAINT uk_measurement_param UNIQUE (test_id, parameter),
    CONSTRAINT fk_measurement_test FOREIGN KEY (test_id) REFERENCES dbo.test (test_id),
    CONSTRAINT ck_measurement_valid CHECK (valid = 0 OR value IS NOT NULL)
);

GO

CREATE TABLE dbo.lab_sample (
    [sample_label] VARCHAR(24)     NOT NULL,
    [test_id] VARCHAR(40)     NOT NULL,
    [collected_by] BIGINT NOT NULL,
    [collected_at] DATETIME2(0)        NOT NULL,
    CONSTRAINT ck_unsigned_lab_sample_collected_by CHECK ([collected_by] >= 0),
    PRIMARY KEY (sample_label),
    CONSTRAINT fk_sample_test      FOREIGN KEY (test_id)      REFERENCES dbo.test (test_id),
    CONSTRAINT fk_sample_collector FOREIGN KEY (collected_by) REFERENCES dbo.user_account (user_id)
);

GO

CREATE TABLE dbo.lab_result (
    [lab_result_id] BIGINT IDENTITY(1,1) NOT NULL,
    [sample_label] VARCHAR(24)     NOT NULL,
    [supersedes_id] BIGINT NULL,
    [version] BIGINT    NOT NULL DEFAULT 1,
    [is_current] BIT         NOT NULL DEFAULT 1,
    [parameter] VARCHAR(24) NOT NULL,
    [current_key] AS (CASE WHEN is_current = 1 THEN CONCAT(sample_label, '|', parameter) END) PERSISTED,
    [value] DECIMAL(12,4)   NULL,
    [not_detected] BIT         NULL,
    [detection_limit] DECIMAL(12,4)   NULL,
    [unit] VARCHAR(20)     NOT NULL,
    [method] VARCHAR(60)     NOT NULL,
    [lab_name] VARCHAR(80)     NOT NULL,
    [report_ref] VARCHAR(40)     NOT NULL,
    [state] VARCHAR(64) NOT NULL DEFAULT 'SUBMITTED',
    [submitted_by] BIGINT NOT NULL,
    [verified_by] BIGINT NULL,
    [verified_at] DATETIME2(0)        NULL,
    [review_note] VARCHAR(300)    NULL,
    [correction_reason] VARCHAR(300)    NULL,
    CONSTRAINT ck_unsigned_lab_result_lab_result_id CHECK ([lab_result_id] >= 0),
    CONSTRAINT ck_unsigned_lab_result_supersedes_id CHECK ([supersedes_id] >= 0),
    CONSTRAINT ck_unsigned_lab_result_version CHECK ([version] >= 0),
    CONSTRAINT ck_enum_lab_result_parameter CHECK ([parameter] IN ('E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS','PH','EC','TURBIDITY')),
    CONSTRAINT ck_enum_lab_result_state CHECK ([state] IN ('SUBMITTED','VALIDATING','PENDING_REVIEW','RETURNED','VERIFIED')),
    CONSTRAINT ck_unsigned_lab_result_submitted_by CHECK ([submitted_by] >= 0),
    CONSTRAINT ck_unsigned_lab_result_verified_by CHECK ([verified_by] >= 0),
    PRIMARY KEY (lab_result_id),
    CONSTRAINT uk_labresult_version UNIQUE (sample_label, parameter, version),
    CONSTRAINT fk_labresult_sample     FOREIGN KEY (sample_label)  REFERENCES dbo.lab_sample (sample_label),
    CONSTRAINT fk_labresult_supersedes FOREIGN KEY (supersedes_id) REFERENCES dbo.lab_result (lab_result_id),
    CONSTRAINT fk_labresult_submitter  FOREIGN KEY (submitted_by)  REFERENCES dbo.user_account (user_id),
    CONSTRAINT fk_labresult_verifier   FOREIGN KEY (verified_by)   REFERENCES dbo.user_account (user_id),
    CONSTRAINT ck_labresult_value      CHECK ((CASE WHEN value IS NULL THEN 1 ELSE 0 END) <> (CASE WHEN not_detected IS NULL THEN 1 ELSE 0 END)),
    CONSTRAINT ck_labresult_two_person CHECK (verified_by IS NULL OR verified_by <> submitted_by),
    CONSTRAINT ck_labresult_verified   CHECK (state <> 'VERIFIED' OR (verified_by IS NOT NULL AND verified_at IS NOT NULL)),
    CONSTRAINT ck_labresult_returned   CHECK (state <> 'RETURNED' OR review_note IS NOT NULL),
    CONSTRAINT ck_labresult_version    CHECK ((version = 1 AND supersedes_id IS NULL) OR
                                            (version > 1 AND supersedes_id IS NOT NULL AND correction_reason IS NOT NULL))
);
CREATE UNIQUE INDEX uk_labresult_current ON dbo.lab_result (sample_label, parameter) WHERE is_current = 1;
GO

CREATE TABLE dbo.household_test (
    [household_test_id] BIGINT IDENTITY(1,1) NOT NULL,
    [household_id] BIGINT NOT NULL,
    [test_id] VARCHAR(40)     NOT NULL,
    [method] VARCHAR(64) NOT NULL,
    [linked_by] BIGINT NULL,
    [linked_at] DATETIME2(0)        NOT NULL DEFAULT SYSUTCDATETIME(),
    [unlinked_at] DATETIME2(0)        NULL,
    [unlink_reason] VARCHAR(120)    NULL,
    [active_key] AS (CASE WHEN unlinked_at IS NULL THEN CONCAT(household_id, '|', test_id) END) PERSISTED,
    CONSTRAINT ck_unsigned_household_test_household_test_id CHECK ([household_test_id] >= 0),
    CONSTRAINT ck_unsigned_household_test_household_id CHECK ([household_id] >= 0),
    CONSTRAINT ck_enum_household_test_method CHECK ([method] IN ('CLAIM','IN_PERSON')),
    CONSTRAINT ck_unsigned_household_test_linked_by CHECK ([linked_by] >= 0),
    PRIMARY KEY (household_test_id),
    CONSTRAINT fk_hhtest_household FOREIGN KEY (household_id) REFERENCES dbo.household (household_id),
    CONSTRAINT fk_hhtest_test      FOREIGN KEY (test_id)      REFERENCES dbo.test (test_id),
    CONSTRAINT fk_hhtest_linker    FOREIGN KEY (linked_by)    REFERENCES dbo.user_account (user_id),
    CONSTRAINT ck_hhtest_method CHECK ((method = 'IN_PERSON' AND linked_by IS NOT NULL) OR
                                     (method = 'CLAIM'     AND linked_by IS NULL)),
    CONSTRAINT ck_hhtest_unlink CHECK ((CASE WHEN unlinked_at IS NULL THEN 1 ELSE 0 END) = (CASE WHEN unlink_reason IS NULL THEN 1 ELSE 0 END))
);
CREATE UNIQUE INDEX uk_household_test_active ON dbo.household_test (household_id, test_id) WHERE unlinked_at IS NULL;
CREATE INDEX ix_household_test_test ON dbo.household_test (test_id);
GO

CREATE TABLE dbo.assessment (
    [assessment_id] BIGINT IDENTITY(1,1) NOT NULL,
    [test_id] VARCHAR(40)     NOT NULL,
    [kind] VARCHAR(64) NOT NULL,
    [assessed] BIT         NOT NULL,
    [result_state] VARCHAR(64) NOT NULL,
    [rule_set_version] BIGINT    NULL,
    [message_set_version] BIGINT    NULL,
    [treatment_set_version] BIGINT    NULL,
    [supersedes_id] BIGINT NULL,
    [created_at] DATETIME2(6)     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT ck_unsigned_assessment_assessment_id CHECK ([assessment_id] >= 0),
    CONSTRAINT ck_enum_assessment_kind CHECK ([kind] IN ('DEVICE','SERVER','REASSESSMENT')),
    CONSTRAINT ck_enum_assessment_result_state CHECK ([result_state] IN ('NOT_ASSESSED','MEASUREMENT_FAILED','OUTSIDE_LIMIT',
                             'LIMITED_SCREENING','ALL_EVALUATED_TESTS_WITHIN_LIMITS')),
    CONSTRAINT ck_unsigned_assessment_rule_set_version CHECK ([rule_set_version] >= 0),
    CONSTRAINT ck_unsigned_assessment_message_set_version CHECK ([message_set_version] >= 0),
    CONSTRAINT ck_unsigned_assessment_treatment_set_version CHECK ([treatment_set_version] >= 0),
    CONSTRAINT ck_unsigned_assessment_supersedes_id CHECK ([supersedes_id] >= 0),
    PRIMARY KEY (assessment_id),
    CONSTRAINT fk_assessment_test       FOREIGN KEY (test_id)               REFERENCES dbo.test (test_id),
    CONSTRAINT fk_assessment_ruleset    FOREIGN KEY (rule_set_version)      REFERENCES dbo.rule_set (version),
    CONSTRAINT fk_assessment_msgset     FOREIGN KEY (message_set_version)   REFERENCES dbo.message_set (version),
    CONSTRAINT fk_assessment_trtset     FOREIGN KEY (treatment_set_version) REFERENCES dbo.treatment_set (version),
    CONSTRAINT fk_assessment_supersedes FOREIGN KEY (supersedes_id)         REFERENCES dbo.assessment (assessment_id),
    CONSTRAINT ck_assessment_not_assessed CHECK (result_state <> 'NOT_ASSESSED' OR assessed = 0),
    CONSTRAINT ck_assessment_rules_used   CHECK (assessed = 0 OR rule_set_version IS NOT NULL),
    CONSTRAINT ck_assessment_reassess     CHECK (kind <> 'REASSESSMENT' OR supersedes_id IS NOT NULL)
);
CREATE INDEX ix_assessment_test ON dbo.assessment (test_id, created_at);
GO

CREATE TABLE dbo.assessment_input (
    [assessment_input_id] BIGINT IDENTITY(1,1) NOT NULL,
    [assessment_id] BIGINT NOT NULL,
    [evidence_type] VARCHAR(64) NOT NULL,
    [measurement_id] BIGINT NULL,
    [lab_result_id] BIGINT NULL,
    CONSTRAINT ck_unsigned_assessment_input_assessment_input_id CHECK ([assessment_input_id] >= 0),
    CONSTRAINT ck_unsigned_assessment_input_assessment_id CHECK ([assessment_id] >= 0),
    CONSTRAINT ck_enum_assessment_input_evidence_type CHECK ([evidence_type] IN ('MEASUREMENT','LAB_RESULT')),
    CONSTRAINT ck_unsigned_assessment_input_measurement_id CHECK ([measurement_id] >= 0),
    CONSTRAINT ck_unsigned_assessment_input_lab_result_id CHECK ([lab_result_id] >= 0),
    PRIMARY KEY (assessment_input_id),
    CONSTRAINT fk_input_assessment  FOREIGN KEY (assessment_id)  REFERENCES dbo.assessment (assessment_id),
    CONSTRAINT fk_input_measurement FOREIGN KEY (measurement_id) REFERENCES dbo.measurement (measurement_id),
    CONSTRAINT fk_input_labresult   FOREIGN KEY (lab_result_id)  REFERENCES dbo.lab_result (lab_result_id),
    CONSTRAINT ck_input_exactly_one CHECK (
    (evidence_type = 'MEASUREMENT' AND measurement_id IS NOT NULL AND lab_result_id IS NULL) OR
    (evidence_type = 'LAB_RESULT'  AND lab_result_id IS NOT NULL  AND measurement_id IS NULL))
);

GO

CREATE TABLE dbo.finding (
    [assessment_id] BIGINT NOT NULL,
    [finding_code] VARCHAR(40)     NOT NULL,
    [rule_limit_id] BIGINT NOT NULL,
    [finding_type] VARCHAR(64) NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [observed_value] DECIMAL(12,4)   NULL,
    [limit_value] DECIMAL(12,4)   NULL,
    [evidence_status] VARCHAR(64) NOT NULL,
    [evidence_source] VARCHAR(64) NOT NULL,
    CONSTRAINT ck_unsigned_finding_assessment_id CHECK ([assessment_id] >= 0),
    CONSTRAINT ck_unsigned_finding_rule_limit_id CHECK ([rule_limit_id] >= 0),
    CONSTRAINT ck_enum_finding_finding_type CHECK ([finding_type] IN ('COMPLIANCE','SCREENING')),
    CONSTRAINT ck_enum_finding_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS')),
    CONSTRAINT ck_enum_finding_evidence_status CHECK ([evidence_status] IN ('SUPPORTED','INSUFFICIENT_EVIDENCE','NOT_APPLICABLE')),
    CONSTRAINT ck_enum_finding_evidence_source CHECK ([evidence_source] IN ('DEVICE','LAB_VERIFIED')),
    PRIMARY KEY (assessment_id, finding_code),
    CONSTRAINT fk_finding_assessment FOREIGN KEY (assessment_id) REFERENCES dbo.assessment (assessment_id),
    CONSTRAINT fk_finding_rule       FOREIGN KEY (rule_limit_id) REFERENCES dbo.rule_limit (rule_limit_id)
);

GO

CREATE TABLE dbo.treatment_recommendation (
    [recommendation_id] BIGINT IDENTITY(1,1)  NOT NULL,
    [assessment_id] BIGINT  NOT NULL,
    [rank] TINYINT NOT NULL,
    [status] VARCHAR(64) NOT NULL,
    [technology_id] BIGINT  NULL,
    [rule_id] BIGINT  NOT NULL,
    [caution_key] VARCHAR(60)      NULL,
    CONSTRAINT ck_unsigned_treatment_recommendation_recommendation_id CHECK ([recommendation_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_recommendation_assessment_id CHECK ([assessment_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_recommendation_rank CHECK ([rank] >= 0),
    CONSTRAINT ck_enum_treatment_recommendation_status CHECK ([status] IN ('RECOMMEND','CONFIRM_FIRST','BLOCKED')),
    CONSTRAINT ck_unsigned_treatment_recommendation_technology_id CHECK ([technology_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_recommendation_rule_id CHECK ([rule_id] >= 0),
    PRIMARY KEY (recommendation_id),
    CONSTRAINT uk_recommendation_rank UNIQUE (assessment_id, [rank]),
    CONSTRAINT uk_recommendation_assessment UNIQUE (recommendation_id, assessment_id),
    CONSTRAINT fk_rec_assessment FOREIGN KEY (assessment_id) REFERENCES dbo.assessment (assessment_id),
    CONSTRAINT fk_rec_technology FOREIGN KEY (technology_id) REFERENCES dbo.treatment_technology (technology_id),
    CONSTRAINT fk_rec_rule       FOREIGN KEY (rule_id)       REFERENCES dbo.recommendation_rule (rule_id),
    CONSTRAINT ck_rec_rank       CHECK ([rank] BETWEEN 1 AND 3),
    CONSTRAINT ck_rec_technology CHECK (status <> 'RECOMMEND' OR technology_id IS NOT NULL)
);

GO

CREATE TABLE dbo.treatment_item_finding (
    [recommendation_id] BIGINT NOT NULL,
    [assessment_id] BIGINT NOT NULL,
    [finding_code] VARCHAR(40)     NOT NULL,
    CONSTRAINT ck_unsigned_treatment_item_finding_recommendation_id CHECK ([recommendation_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_item_finding_assessment_id CHECK ([assessment_id] >= 0),
    PRIMARY KEY (recommendation_id, finding_code),
    CONSTRAINT fk_itemfinding_item    FOREIGN KEY (recommendation_id, assessment_id)
                                    REFERENCES dbo.treatment_recommendation (recommendation_id, assessment_id),
    CONSTRAINT fk_itemfinding_finding FOREIGN KEY (assessment_id, finding_code)
                                    REFERENCES dbo.finding (assessment_id, finding_code)
);

GO

CREATE TABLE dbo.treatment_item_test (
    [recommendation_id] BIGINT NOT NULL,
    [parameter] VARCHAR(24) NOT NULL,
    [test_role] VARCHAR(64) NOT NULL,
    CONSTRAINT ck_unsigned_treatment_item_test_recommendation_id CHECK ([recommendation_id] >= 0),
    CONSTRAINT ck_enum_treatment_item_test_parameter CHECK ([parameter] IN ('PH','EC','TEMPERATURE','TURBIDITY','E_COLI','HARDNESS','IRON','MANGANESE','CHLORIDE','TDS')),
    CONSTRAINT ck_enum_treatment_item_test_test_role CHECK ([test_role] IN ('BLOCKING','CONFIRM_FIRST','PRE_PURCHASE')),
    PRIMARY KEY (recommendation_id, parameter, test_role),
    CONSTRAINT fk_itemtest_item FOREIGN KEY (recommendation_id) REFERENCES dbo.treatment_recommendation (recommendation_id)
);

GO

CREATE TABLE dbo.treatment_answer (
    [answer_id] BIGINT IDENTITY(1,1) NOT NULL,
    [household_test_id] BIGINT NOT NULL,
    [treatment_set_version] BIGINT    NOT NULL,
    [question_key] VARCHAR(60)     NOT NULL,
    [answer] VARCHAR(120)    NOT NULL,
    [answered_at] DATETIME2(0)        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT ck_unsigned_treatment_answer_answer_id CHECK ([answer_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_answer_household_test_id CHECK ([household_test_id] >= 0),
    CONSTRAINT ck_unsigned_treatment_answer_treatment_set_version CHECK ([treatment_set_version] >= 0),
    PRIMARY KEY (answer_id),
    CONSTRAINT uk_answer UNIQUE (household_test_id, treatment_set_version, question_key),
    CONSTRAINT fk_answer_link     FOREIGN KEY (household_test_id) REFERENCES dbo.household_test (household_test_id),
    CONSTRAINT fk_answer_question FOREIGN KEY (treatment_set_version, question_key)
                                REFERENCES dbo.treatment_question (treatment_set_version, question_key)
);

GO

CREATE TABLE dbo.notice (
    [notice_id] BIGINT IDENTITY(1,1) NOT NULL,
    [household_id] BIGINT NOT NULL,
    [test_id] VARCHAR(40)     NOT NULL,
    [event] VARCHAR(64) NOT NULL,
    [created_at] DATETIME2(0)        NOT NULL DEFAULT SYSUTCDATETIME(),
    [read_at] DATETIME2(0)        NULL,
    CONSTRAINT ck_unsigned_notice_notice_id CHECK ([notice_id] >= 0),
    CONSTRAINT ck_unsigned_notice_household_id CHECK ([household_id] >= 0),
    CONSTRAINT ck_enum_notice_event CHECK ([event] IN ('NEW_RESULT','RESULT_UPDATED','RETEST_NEEDED')),
    PRIMARY KEY (notice_id),
    CONSTRAINT fk_notice_household FOREIGN KEY (household_id) REFERENCES dbo.household (household_id),
    CONSTRAINT fk_notice_test      FOREIGN KEY (test_id)      REFERENCES dbo.test (test_id)
);
CREATE INDEX ix_notice_inbox ON dbo.notice (household_id, read_at, created_at);
GO

CREATE TABLE dbo.delivery (
    [delivery_id] BIGINT IDENTITY(1,1)  NOT NULL,
    [notice_id] BIGINT  NOT NULL,
    [channel] VARCHAR(64) NOT NULL,
    [status] VARCHAR(64) NOT NULL DEFAULT 'QUEUED',
    [attempts] TINYINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_unsigned_delivery_delivery_id CHECK ([delivery_id] >= 0),
    CONSTRAINT ck_unsigned_delivery_notice_id CHECK ([notice_id] >= 0),
    CONSTRAINT ck_enum_delivery_channel CHECK ([channel] IN ('PUSH','SMS')),
    CONSTRAINT ck_enum_delivery_status CHECK ([status] IN ('QUEUED','SENT','FAILED')),
    CONSTRAINT ck_unsigned_delivery_attempts CHECK ([attempts] >= 0),
    PRIMARY KEY (delivery_id),
    CONSTRAINT fk_delivery_notice FOREIGN KEY (notice_id) REFERENCES dbo.notice (notice_id)
);

GO

CREATE TABLE dbo.outbox_event (
    [event_id] BIGINT IDENTITY(1,1) NOT NULL,
    [event_key] VARCHAR(80)     NOT NULL,
    [type] VARCHAR(40)     NOT NULL,
    [payload] NVARCHAR(MAX)            NOT NULL,
    [status] VARCHAR(64) NOT NULL DEFAULT 'PENDING',
    [attempts] BIGINT    NOT NULL DEFAULT 0,
    [next_try_at] DATETIME2(0)        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT ck_unsigned_outbox_event_event_id CHECK ([event_id] >= 0),
    CONSTRAINT ck_json_outbox_event_payload CHECK ([payload] IS NULL OR ISJSON([payload]) = 1),
    CONSTRAINT ck_enum_outbox_event_status CHECK ([status] IN ('PENDING','DONE','FAILED')),
    CONSTRAINT ck_unsigned_outbox_event_attempts CHECK ([attempts] >= 0),
    PRIMARY KEY (event_id),
    CONSTRAINT uk_outbox_key UNIQUE (event_key)
);
CREATE INDEX ix_outbox_queue ON dbo.outbox_event (status, next_try_at);
GO

CREATE TABLE dbo.audit_event (
    [event_id] BIGINT IDENTITY(1,1) NOT NULL,
    [actor_id] BIGINT NULL,
    [actor_role] VARCHAR(64) NOT NULL,
    [action] VARCHAR(60)     NOT NULL,
    [entity] VARCHAR(40)     NOT NULL,
    [entity_id] VARCHAR(40)     NOT NULL,
    [at] DATETIME2(6)     NOT NULL DEFAULT SYSUTCDATETIME(),
    [request_id] VARCHAR(40)     NULL,
    [details] NVARCHAR(MAX)            NULL,
    CONSTRAINT ck_unsigned_audit_event_event_id CHECK ([event_id] >= 0),
    CONSTRAINT ck_unsigned_audit_event_actor_id CHECK ([actor_id] >= 0),
    CONSTRAINT ck_enum_audit_event_actor_role CHECK ([actor_role] IN ('HOUSEHOLD','TECHNICIAN','LAB_REVIEWER','ADMIN','DEVICE','SYSTEM')),
    CONSTRAINT ck_json_audit_event_details CHECK ([details] IS NULL OR ISJSON([details]) = 1),
    PRIMARY KEY (event_id)
);
CREATE INDEX ix_audit_entity ON dbo.audit_event (entity, entity_id);
CREATE INDEX ix_audit_at ON dbo.audit_event ([at]);
GO
CREATE PROCEDURE dbo.swi_assert_draft @p_kind VARCHAR(10), @p_version BIGINT AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @v_status VARCHAR(64);
 IF @p_kind = 'RULE' SELECT @v_status=status FROM dbo.rule_set WHERE version=@p_version;
 ELSE IF @p_kind = 'MESSAGE' SELECT @v_status=status FROM dbo.message_set WHERE version=@p_version;
 ELSE SELECT @v_status=status FROM dbo.treatment_set WHERE version=@p_version;
 IF @v_status IS NULL OR @v_status <> 'DRAFT' THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO
CREATE TRIGGER dbo.trg_rule_set_bu ON dbo.rule_set AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [version] FROM inserted EXCEPT SELECT [version] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[version]=d.[version] WHERE d.status <> 'DRAFT' AND NOT (d.status = 'PUBLISHED' AND i.status = 'RETIRED'))
        THROW 51000, 'rule_set: only DRAFT can change; PUBLISHED may only be RETIRED', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[version]=d.[version] WHERE d.status = 'PUBLISHED' AND NOT (((d.approval_ref IS NULL AND i.approval_ref IS NULL) OR (d.approval_ref IS NOT NULL AND i.approval_ref IS NOT NULL AND d.approval_ref = i.approval_ref)) AND ((d.effective_from IS NULL AND i.effective_from IS NULL) OR (d.effective_from IS NOT NULL AND i.effective_from IS NOT NULL AND d.effective_from = i.effective_from))
                                       AND ((d.lab_max_age_days IS NULL AND i.lab_max_age_days IS NULL) OR (d.lab_max_age_days IS NOT NULL AND i.lab_max_age_days IS NOT NULL AND d.lab_max_age_days = i.lab_max_age_days))))
        THROW 51000, 'rule_set: a PUBLISHED set cannot be edited', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_set_bd ON dbo.rule_set AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted d WHERE d.status <> 'DRAFT')
        THROW 51000, 'rule_set: only DRAFT sets can be deleted', 1;
END;
GO

CREATE TRIGGER dbo.trg_message_set_bu ON dbo.message_set AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [version] FROM inserted EXCEPT SELECT [version] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[version]=d.[version] WHERE d.status <> 'DRAFT' AND NOT (d.status = 'PUBLISHED' AND i.status = 'RETIRED'))
        THROW 51000, 'message_set: only DRAFT can change; PUBLISHED may only be RETIRED', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[version]=d.[version] WHERE d.status = 'PUBLISHED' AND NOT (((d.review_ref IS NULL AND i.review_ref IS NULL) OR (d.review_ref IS NOT NULL AND i.review_ref IS NOT NULL AND d.review_ref = i.review_ref))))
        THROW 51000, 'message_set: a PUBLISHED set cannot be edited', 1;
END;
GO

CREATE TRIGGER dbo.trg_message_set_bd ON dbo.message_set AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted d WHERE d.status <> 'DRAFT')
        THROW 51000, 'message_set: only DRAFT sets can be deleted', 1;
END;
GO

CREATE TRIGGER dbo.trg_treatment_set_bu ON dbo.treatment_set AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [version] FROM inserted EXCEPT SELECT [version] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[version]=d.[version] WHERE d.status <> 'DRAFT' AND NOT (d.status = 'PUBLISHED' AND i.status = 'RETIRED'))
        THROW 51000, 'treatment_set: only DRAFT can change; PUBLISHED may only be RETIRED', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[version]=d.[version] WHERE d.status = 'PUBLISHED' AND NOT (((d.approval_ref IS NULL AND i.approval_ref IS NULL) OR (d.approval_ref IS NOT NULL AND i.approval_ref IS NOT NULL AND d.approval_ref = i.approval_ref)) AND ((d.review_ref IS NULL AND i.review_ref IS NULL) OR (d.review_ref IS NOT NULL AND i.review_ref IS NOT NULL AND d.review_ref = i.review_ref))
                                       AND ((d.effective_from IS NULL AND i.effective_from IS NULL) OR (d.effective_from IS NOT NULL AND i.effective_from IS NOT NULL AND d.effective_from = i.effective_from))))
        THROW 51000, 'treatment_set: a PUBLISHED set cannot be edited', 1;
END;
GO

CREATE TRIGGER dbo.trg_treatment_set_bd ON dbo.treatment_set AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted d WHERE d.status <> 'DRAFT')
        THROW 51000, 'treatment_set: only DRAFT sets can be deleted', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_limit_bi ON dbo.rule_limit AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_limit_bu ON dbo.rule_limit AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_limit_bd ON dbo.rule_limit AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_required_test_bi ON dbo.required_test AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_required_test_bu ON dbo.required_test AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_required_test_bd ON dbo.required_test AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.rule_set p ON p.version=r.rule_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_message_template_bi ON dbo.message_template AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_message_template_bu ON dbo.message_template AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_message_template_bd ON dbo.message_template AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_health_guidance_bi ON dbo.health_guidance AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_health_guidance_bu ON dbo.health_guidance AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_health_guidance_bd ON dbo.health_guidance AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.message_set p ON p.version=r.message_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_technology_bi ON dbo.treatment_technology AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_technology_bu ON dbo.treatment_technology AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_technology_bd ON dbo.treatment_technology AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_capability_bi ON dbo.treatment_capability AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r JOIN dbo.treatment_technology x ON x.technology_id=r.technology_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_capability_bu ON dbo.treatment_capability AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r JOIN dbo.treatment_technology x ON x.technology_id=r.technology_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r JOIN dbo.treatment_technology x ON x.technology_id=r.technology_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_capability_bd ON dbo.treatment_capability AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r JOIN dbo.treatment_technology x ON x.technology_id=r.technology_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_bi ON dbo.recommendation_rule AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_bu ON dbo.recommendation_rule AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_rule_bd ON dbo.recommendation_rule AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_ruletest_bi ON dbo.recommendation_rule_test AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r JOIN dbo.recommendation_rule x ON x.rule_id=r.rule_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_ruletest_bu ON dbo.recommendation_rule_test AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r JOIN dbo.recommendation_rule x ON x.rule_id=r.rule_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r JOIN dbo.recommendation_rule x ON x.rule_id=r.rule_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_ruletest_bd ON dbo.recommendation_rule_test AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r JOIN dbo.recommendation_rule x ON x.rule_id=r.rule_id LEFT JOIN dbo.treatment_set p ON p.version=x.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_question_bi ON dbo.treatment_question AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_question_bu ON dbo.treatment_question AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_question_bd ON dbo.treatment_question AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted r LEFT JOIN dbo.treatment_set p ON p.version=r.treatment_set_version WHERE p.status IS NULL OR p.status <> 'DRAFT')
        THROW 51000, 'Only DRAFT content can be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_technician_site_bi ON dbo.technician_site AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE (SELECT role FROM dbo.user_account WHERE user_id = i.user_id) <> 'TECHNICIAN')
        THROW 51000, 'technician_site: user must have role TECHNICIAN', 1;
END;
GO

CREATE TRIGGER dbo.trg_test_bu ON dbo.test AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [test_id] FROM inserted EXCEPT SELECT [test_id] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[test_id]=d.[test_id] WHERE NOT (((d.test_id IS NULL AND i.test_id IS NULL) OR (d.test_id IS NOT NULL AND i.test_id IS NOT NULL AND d.test_id = i.test_id)) AND ((d.device_id IS NULL AND i.device_id IS NULL) OR (d.device_id IS NOT NULL AND i.device_id IS NOT NULL AND d.device_id = i.device_id)) AND ((d.calibration_id IS NULL AND i.calibration_id IS NULL) OR (d.calibration_id IS NOT NULL AND i.calibration_id IS NOT NULL AND d.calibration_id = i.calibration_id))
          AND ((d.source_type IS NULL AND i.source_type IS NULL) OR (d.source_type IS NOT NULL AND i.source_type IS NOT NULL AND d.source_type = i.source_type)) AND ((d.intended_use IS NULL AND i.intended_use IS NULL) OR (d.intended_use IS NOT NULL AND i.intended_use IS NOT NULL AND d.intended_use = i.intended_use)) AND ((d.language IS NULL AND i.language IS NULL) OR (d.language IS NOT NULL AND i.language IS NOT NULL AND d.language = i.language))
          AND ((d.device_time IS NULL AND i.device_time IS NULL) OR (d.device_time IS NOT NULL AND i.device_time IS NOT NULL AND d.device_time = i.device_time)) AND ((d.received_at IS NULL AND i.received_at IS NULL) OR (d.received_at IS NOT NULL AND i.received_at IS NOT NULL AND d.received_at = i.received_at)) AND ((d.offline IS NULL AND i.offline IS NULL) OR (d.offline IS NOT NULL AND i.offline IS NOT NULL AND d.offline = i.offline))
          AND ((d.content_hash IS NULL AND i.content_hash IS NULL) OR (d.content_hash IS NOT NULL AND i.content_hash IS NOT NULL AND d.content_hash = i.content_hash)) AND ((d.claim_code_verifier IS NULL AND i.claim_code_verifier IS NULL) OR (d.claim_code_verifier IS NOT NULL AND i.claim_code_verifier IS NOT NULL AND d.claim_code_verifier = i.claim_code_verifier))
          AND ((d.claim_expires_at IS NULL AND i.claim_expires_at IS NULL) OR (d.claim_expires_at IS NOT NULL AND i.claim_expires_at IS NOT NULL AND d.claim_expires_at = i.claim_expires_at))))
        THROW 51000, 'test: uploaded values cannot change; only claimed_at may be set', 1;
END;
GO

CREATE TRIGGER dbo.trg_test_bd ON dbo.test AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'test: tests are never deleted', 1;
END;
GO

CREATE TRIGGER dbo.trg_measurement_bu ON dbo.measurement AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'measurement: insert-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_measurement_bd ON dbo.measurement AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'measurement: insert-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_lab_sample_bu ON dbo.lab_sample AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'lab_sample: insert-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_lab_sample_bd ON dbo.lab_sample AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'lab_sample: insert-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_lab_result_bi ON dbo.lab_result AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.state <> 'SUBMITTED')
        THROW 51000, 'lab_result: new rows start as SUBMITTED', 1;
END;
GO

CREATE TRIGGER dbo.trg_lab_result_bu ON dbo.lab_result AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [lab_result_id] FROM inserted EXCEPT SELECT [lab_result_id] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[lab_result_id]=d.[lab_result_id] WHERE NOT (((d.sample_label IS NULL AND i.sample_label IS NULL) OR (d.sample_label IS NOT NULL AND i.sample_label IS NOT NULL AND d.sample_label = i.sample_label)) AND ((d.supersedes_id IS NULL AND i.supersedes_id IS NULL) OR (d.supersedes_id IS NOT NULL AND i.supersedes_id IS NOT NULL AND d.supersedes_id = i.supersedes_id)) AND ((d.version IS NULL AND i.version IS NULL) OR (d.version IS NOT NULL AND i.version IS NOT NULL AND d.version = i.version))
          AND ((d.parameter IS NULL AND i.parameter IS NULL) OR (d.parameter IS NOT NULL AND i.parameter IS NOT NULL AND d.parameter = i.parameter)) AND ((d.value IS NULL AND i.value IS NULL) OR (d.value IS NOT NULL AND i.value IS NOT NULL AND d.value = i.value)) AND ((d.not_detected IS NULL AND i.not_detected IS NULL) OR (d.not_detected IS NOT NULL AND i.not_detected IS NOT NULL AND d.not_detected = i.not_detected))
          AND ((d.detection_limit IS NULL AND i.detection_limit IS NULL) OR (d.detection_limit IS NOT NULL AND i.detection_limit IS NOT NULL AND d.detection_limit = i.detection_limit)) AND ((d.unit IS NULL AND i.unit IS NULL) OR (d.unit IS NOT NULL AND i.unit IS NOT NULL AND d.unit = i.unit)) AND ((d.method IS NULL AND i.method IS NULL) OR (d.method IS NOT NULL AND i.method IS NOT NULL AND d.method = i.method))
          AND ((d.lab_name IS NULL AND i.lab_name IS NULL) OR (d.lab_name IS NOT NULL AND i.lab_name IS NOT NULL AND d.lab_name = i.lab_name)) AND ((d.report_ref IS NULL AND i.report_ref IS NULL) OR (d.report_ref IS NOT NULL AND i.report_ref IS NOT NULL AND d.report_ref = i.report_ref)) AND ((d.submitted_by IS NULL AND i.submitted_by IS NULL) OR (d.submitted_by IS NOT NULL AND i.submitted_by IS NOT NULL AND d.submitted_by = i.submitted_by))
          AND ((d.correction_reason IS NULL AND i.correction_reason IS NULL) OR (d.correction_reason IS NOT NULL AND i.correction_reason IS NOT NULL AND d.correction_reason = i.correction_reason))))
        THROW 51000, 'lab_result: submitted values cannot change; submit a corrected version', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[lab_result_id]=d.[lab_result_id] WHERE d.state <> i.state AND NOT (
       (d.state = 'SUBMITTED'      AND i.state = 'VALIDATING') OR
       (d.state = 'VALIDATING'     AND i.state IN ('PENDING_REVIEW','RETURNED')) OR
       (d.state = 'PENDING_REVIEW' AND i.state IN ('VERIFIED','RETURNED'))))
        THROW 51000, 'lab_result: state change not allowed by the workflow', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[lab_result_id]=d.[lab_result_id] WHERE i.state = 'VERIFIED' AND d.state <> 'VERIFIED'
     AND (SELECT role FROM dbo.user_account WHERE user_id = i.verified_by) <> 'LAB_REVIEWER')
        THROW 51000, 'lab_result: only a LAB_REVIEWER can verify', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[lab_result_id]=d.[lab_result_id] WHERE d.state = 'VERIFIED' AND NOT (((d.verified_by IS NULL AND i.verified_by IS NULL) OR (d.verified_by IS NOT NULL AND i.verified_by IS NOT NULL AND d.verified_by = i.verified_by)) AND ((d.verified_at IS NULL AND i.verified_at IS NULL) OR (d.verified_at IS NOT NULL AND i.verified_at IS NOT NULL AND d.verified_at = i.verified_at))))
        THROW 51000, 'lab_result: verification cannot be changed', 1;
END;
GO

CREATE TRIGGER dbo.trg_lab_result_bd ON dbo.lab_result AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'lab_result: lab results are never deleted', 1;
END;
GO

CREATE TRIGGER dbo.trg_household_test_bu ON dbo.household_test AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT [household_test_id] FROM inserted EXCEPT SELECT [household_test_id] FROM deleted)
        THROW 51000, 'Primary key changes are not allowed', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON i.[household_test_id]=d.[household_test_id] WHERE NOT (((d.household_id IS NULL AND i.household_id IS NULL) OR (d.household_id IS NOT NULL AND i.household_id IS NOT NULL AND d.household_id = i.household_id)) AND ((d.test_id IS NULL AND i.test_id IS NULL) OR (d.test_id IS NOT NULL AND i.test_id IS NOT NULL AND d.test_id = i.test_id)) AND ((d.method IS NULL AND i.method IS NULL) OR (d.method IS NOT NULL AND i.method IS NOT NULL AND d.method = i.method))
          AND ((d.linked_by IS NULL AND i.linked_by IS NULL) OR (d.linked_by IS NOT NULL AND i.linked_by IS NOT NULL AND d.linked_by = i.linked_by)) AND ((d.linked_at IS NULL AND i.linked_at IS NULL) OR (d.linked_at IS NOT NULL AND i.linked_at IS NOT NULL AND d.linked_at = i.linked_at))) OR d.unlinked_at IS NOT NULL)
        THROW 51000, 'household_test: only an active link can be unlinked; nothing else changes', 1;
END;
GO

CREATE TRIGGER dbo.trg_household_test_bd ON dbo.household_test AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'household_test: links are never deleted; set unlinked_at', 1;
END;
GO

CREATE TRIGGER dbo.trg_assessment_bu ON dbo.assessment AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'assessment: append-only; write a REASSESSMENT instead', 1;
END;
GO

CREATE TRIGGER dbo.trg_assessment_bd ON dbo.assessment AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'assessment: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_assessment_input_bi ON dbo.assessment_input AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.lab_result_id IS NOT NULL
     AND (SELECT state FROM dbo.lab_result WHERE lab_result_id = i.lab_result_id) <> 'VERIFIED')
        THROW 51000, 'assessment_input: only VERIFIED lab results can be evidence', 1;
END;
GO

CREATE TRIGGER dbo.trg_assessment_input_bu ON dbo.assessment_input AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'assessment_input: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_assessment_input_bd ON dbo.assessment_input AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'assessment_input: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_finding_bi ON dbo.finding AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE (SELECT rule_type FROM dbo.rule_limit WHERE rule_limit_id = i.rule_limit_id) = 'SUPPORT_ONLY' OR (SELECT rule_type FROM dbo.rule_limit WHERE rule_limit_id = i.rule_limit_id) <> i.finding_type)
        THROW 51000, 'finding: finding_type must match the rule''s rule_type', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE NOT ((((SELECT rule_set_version FROM dbo.rule_limit WHERE rule_limit_id = i.rule_limit_id) IS NULL AND (SELECT rule_set_version FROM dbo.assessment WHERE assessment_id = i.assessment_id) IS NULL) OR ((SELECT rule_set_version FROM dbo.rule_limit WHERE rule_limit_id = i.rule_limit_id) IS NOT NULL AND (SELECT rule_set_version FROM dbo.assessment WHERE assessment_id = i.assessment_id) IS NOT NULL AND (SELECT rule_set_version FROM dbo.rule_limit WHERE rule_limit_id = i.rule_limit_id) = (SELECT rule_set_version FROM dbo.assessment WHERE assessment_id = i.assessment_id)))))
        THROW 51000, 'finding: the rule must come from the assessment''s rule set', 1;
END;
GO

CREATE TRIGGER dbo.trg_finding_bu ON dbo.finding AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'finding: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_finding_bd ON dbo.finding AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'finding: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_recommendation_bi ON dbo.treatment_recommendation AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i WHERE (SELECT treatment_set_version FROM dbo.assessment WHERE assessment_id = i.assessment_id) IS NULL OR (SELECT treatment_set_version FROM dbo.recommendation_rule WHERE rule_id = i.rule_id) <> (SELECT treatment_set_version FROM dbo.assessment WHERE assessment_id = i.assessment_id))
        THROW 51000, 'treatment_recommendation: rule must come from the assessment''s treatment set', 1;
    IF EXISTS (SELECT 1 FROM inserted i WHERE i.technology_id IS NOT NULL AND NOT (((i.technology_id IS NULL AND (SELECT technology_id FROM dbo.recommendation_rule WHERE rule_id = i.rule_id) IS NULL) OR (i.technology_id IS NOT NULL AND (SELECT technology_id FROM dbo.recommendation_rule WHERE rule_id = i.rule_id) IS NOT NULL AND i.technology_id = (SELECT technology_id FROM dbo.recommendation_rule WHERE rule_id = i.rule_id)))))
        THROW 51000, 'treatment_recommendation: technology must be the one named by the rule', 1;
END;
GO

CREATE TRIGGER dbo.trg_recommendation_bu ON dbo.treatment_recommendation AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'treatment_recommendation: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_recommendation_bd ON dbo.treatment_recommendation AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'treatment_recommendation: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_item_finding_bu ON dbo.treatment_item_finding AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'treatment_item_finding: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_item_finding_bd ON dbo.treatment_item_finding AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'treatment_item_finding: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_item_test_bu ON dbo.treatment_item_test AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'treatment_item_test: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_item_test_bd ON dbo.treatment_item_test AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'treatment_item_test: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_audit_bu ON dbo.audit_event AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted)
        THROW 51000, 'audit_event: append-only', 1;
END;
GO

CREATE TRIGGER dbo.trg_audit_bd ON dbo.audit_event AFTER DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51000, 'audit_event: append-only', 1;
END;
GO

COMMIT TRANSACTION;
GO
PRINT 'V001 completed';
GO
