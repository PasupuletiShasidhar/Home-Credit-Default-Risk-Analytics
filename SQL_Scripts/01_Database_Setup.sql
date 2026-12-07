-- ============================================================================
-- SCRIPT 01: DATABASE SETUP & BULK DATA LOADING
-- Project: Home Credit Default Risk & Portfolio Optimization
-- ============================================================================

-- 1. Create Database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'HomeCredit_Risk_DB')
BEGIN
    CREATE DATABASE HomeCredit_Risk_DB;
END
GO

USE HomeCredit_Risk_DB;
GO

-- 2. Create Staging/Core Tables matching our 5 cleaned CSVs
DROP TABLE IF EXISTS dbo.applications;
CREATE TABLE dbo.applications (
    SK_ID_CURR INT PRIMARY KEY,
    TARGET INT,
    NAME_CONTRACT_TYPE VARCHAR(50),
    CODE_GENDER VARCHAR(20),
    FLAG_OWN_CAR VARCHAR(5),
    FLAG_OWN_REALTY VARCHAR(5),
    CNT_CHILDREN INT,
    AMT_INCOME_TOTAL FLOAT,
    AMT_CREDIT FLOAT,
    AMT_ANNUITY FLOAT,
    AMT_GOODS_PRICE FLOAT,
    NAME_INCOME_TYPE VARCHAR(50),
    NAME_EDUCATION_TYPE VARCHAR(50),
    NAME_FAMILY_STATUS VARCHAR(50),
    NAME_HOUSING_TYPE VARCHAR(50),
    OCCUPATION_TYPE VARCHAR(50),
    CNT_FAM_MEMBERS FLOAT,
    REGION_RATING_CLIENT INT,
    ORGANIZATION_TYPE VARCHAR(60),
    EXT_SOURCE_1 FLOAT,
    EXT_SOURCE_2 FLOAT,
    EXT_SOURCE_3 FLOAT,
    AMT_REQ_CREDIT_BUREAU_YEAR FLOAT,
    IS_UNEMPLOYED_OR_PENSIONER INT,
    AGE_YEARS FLOAT,
    EMPLOYED_YEARS FLOAT,
    EXT_SOURCE_AVG FLOAT,
    CREDIT_TO_INCOME_RATIO FLOAT,
    ANNUITY_TO_INCOME_PCT FLOAT
);

DROP TABLE IF EXISTS dbo.bureau_summary;
CREATE TABLE dbo.bureau_summary (
    SK_ID_CURR INT PRIMARY KEY,
    BUREAU_LOAN_COUNT INT,
    BUREAU_ACTIVE_LOANS INT,
    BUREAU_TOTAL_DEBT FLOAT,
    BUREAU_TOTAL_OVERDUE FLOAT,
    BUREAU_MAX_DAYS_OVERDUE FLOAT
);

DROP TABLE IF EXISTS dbo.prev_app_summary;
CREATE TABLE dbo.prev_app_summary (
    SK_ID_CURR INT PRIMARY KEY,
    PREV_APP_COUNT INT,
    PREV_APPROVED_COUNT INT,
    PREV_REFUSED_COUNT INT,
    PREV_AVG_CREDIT FLOAT
);

DROP TABLE IF EXISTS dbo.installments_summary;
CREATE TABLE dbo.installments_summary (
    SK_ID_CURR INT PRIMARY KEY,
    TOTAL_INSTALLMENTS INT,
    LATE_INSTALLMENTS INT,
    AVG_DAYS_LATE FLOAT,
    TOTAL_UNDERPAID_AMT FLOAT
);

DROP TABLE IF EXISTS dbo.pos_cc_summary;
CREATE TABLE dbo.pos_cc_summary (
    SK_ID_CURR INT PRIMARY KEY,
    POS_MONTHS_COUNT FLOAT,
    POS_MAX_DPD FLOAT,
    CC_MONTHS_COUNT FLOAT,
    CC_AVG_BALANCE FLOAT,
    CC_MAX_DPD FLOAT
);
GO

-- 3. Bulk Load all 5 CSVs from cleaned_data folder
BULK INSERT dbo.applications
FROM 'D:\Projects\home_credit_default_risk\cleaned_data\clean_applications.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);

BULK INSERT dbo.bureau_summary
FROM 'D:\Projects\home_credit_default_risk\cleaned_data\clean_bureau_summary.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);

BULK INSERT dbo.prev_app_summary
FROM 'D:\Projects\home_credit_default_risk\cleaned_data\clean_prev_app_summary.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);

BULK INSERT dbo.installments_summary
FROM 'D:\Projects\home_credit_default_risk\cleaned_data\clean_installments_summary.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);

BULK INSERT dbo.pos_cc_summary
FROM 'D:\Projects\home_credit_default_risk\cleaned_data\clean_pos_cc_summary.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);
GO

-- 4. Verify Row Counts Across All 5 Tables
SELECT 'applications' AS Table_Name, COUNT(*) AS Row_Count FROM dbo.applications
UNION ALL
SELECT 'bureau_summary', COUNT(*) FROM dbo.bureau_summary
UNION ALL
SELECT 'prev_app_summary', COUNT(*) FROM dbo.prev_app_summary
UNION ALL
SELECT 'installments_summary', COUNT(*) FROM dbo.installments_summary
UNION ALL
SELECT 'pos_cc_summary', COUNT(*) FROM dbo.pos_cc_summary;
