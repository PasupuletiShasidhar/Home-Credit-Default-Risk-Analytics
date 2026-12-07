-- ============================================================================
-- SCRIPT 02: DATA VALIDATION, RELATIONAL INTEGRITY & MASTER ANALYTICAL VIEW
-- Project: Home Credit Default Risk & Portfolio Optimization
-- ============================================================================

USE HomeCredit_Risk_DB;
GO

-- 1. Validate Join Coverage (How many applicants have historical records in child tables?)
SELECT 
    COUNT(a.SK_ID_CURR) AS Total_Applications,
    COUNT(b.SK_ID_CURR) AS With_Bureau_History,
    ROUND(COUNT(b.SK_ID_CURR) * 100.0 / COUNT(a.SK_ID_CURR), 2) AS Pct_Bureau_Coverage,
    COUNT(p.SK_ID_CURR) AS With_Prev_App_History,
    ROUND(COUNT(p.SK_ID_CURR) * 100.0 / COUNT(a.SK_ID_CURR), 2) AS Pct_Prev_App_Coverage,
    COUNT(i.SK_ID_CURR) AS With_Installment_History,
    ROUND(COUNT(i.SK_ID_CURR) * 100.0 / COUNT(a.SK_ID_CURR), 2) AS Pct_Installment_Coverage,
    COUNT(pc.SK_ID_CURR) AS With_POS_CC_History,
    ROUND(COUNT(pc.SK_ID_CURR) * 100.0 / COUNT(a.SK_ID_CURR), 2) AS Pct_POS_CC_Coverage
FROM dbo.applications a
LEFT JOIN dbo.bureau_summary b ON a.SK_ID_CURR = b.SK_ID_CURR
LEFT JOIN dbo.prev_app_summary p ON a.SK_ID_CURR = p.SK_ID_CURR
LEFT JOIN dbo.installments_summary i ON a.SK_ID_CURR = i.SK_ID_CURR
LEFT JOIN dbo.pos_cc_summary pc ON a.SK_ID_CURR = pc.SK_ID_CURR;
GO

-- 2. Check Data Quality & Outliers (Extreme Income or Negative/Zero Credit)
SELECT 
    MIN(AMT_INCOME_TOTAL) AS Min_Income,
    MAX(AMT_INCOME_TOTAL) AS Max_Income,
    COUNT(CASE WHEN AMT_INCOME_TOTAL > 1000000 THEN 1 END) AS Ultra_High_Income_Count,
    COUNT(CASE WHEN EXT_SOURCE_AVG IS NULL THEN 1 END) AS Missing_All_Ext_Scores,
    COUNT(CASE WHEN EMPLOYED_YEARS IS NULL THEN 1 END) AS Unemployed_Or_Pensioner_Count
FROM dbo.applications;
GO

-- 3. Create Master Analytical View joining all 5 tables with clean COALESCE defaults & Risk Tiers
CREATE OR ALTER VIEW dbo.vw_Master_Credit_Risk AS
SELECT 
    -- Primary Keys & Target
    a.SK_ID_CURR,
    a.TARGET,
    CASE WHEN a.TARGET = 1 THEN 'Defaulted' ELSE 'Repaid' END AS Loan_Status,

    -- Applicant Demographics & Segments
    a.NAME_CONTRACT_TYPE,
    a.CODE_GENDER,
    a.FLAG_OWN_CAR,
    a.FLAG_OWN_REALTY,
    a.CNT_CHILDREN,
    a.CNT_FAM_MEMBERS,
    a.AGE_YEARS,
    CASE 
        WHEN a.AGE_YEARS < 30 THEN '18-29 (Young)'
        WHEN a.AGE_YEARS BETWEEN 30 AND 39.9 THEN '30-39 (Early Career)'
        WHEN a.AGE_YEARS BETWEEN 40 AND 49.9 THEN '40-49 (Mid Career)'
        WHEN a.AGE_YEARS BETWEEN 50 AND 59.9 THEN '50-59 (Pre-Retirement)'
        ELSE '60+ (Senior)'
    END AS Age_Group,

    -- Employment & Income
    a.NAME_INCOME_TYPE,
    a.NAME_EDUCATION_TYPE,
    a.NAME_FAMILY_STATUS,
    a.NAME_HOUSING_TYPE,
    a.OCCUPATION_TYPE,
    a.ORGANIZATION_TYPE,
    a.REGION_RATING_CLIENT,
    a.IS_UNEMPLOYED_OR_PENSIONER,
    COALESCE(a.EMPLOYED_YEARS, 0) AS Employed_Years_Clean,
    CASE 
        WHEN a.IS_UNEMPLOYED_OR_PENSIONER = 1 THEN 'Pensioner / Unemployed'
        WHEN a.EMPLOYED_YEARS < 1 THEN '< 1 Year'
        WHEN a.EMPLOYED_YEARS BETWEEN 1 AND 3 THEN '1-3 Years'
        WHEN a.EMPLOYED_YEARS BETWEEN 3.01 AND 7 THEN '3-7 Years'
        ELSE '7+ Years'
    END AS Employment_Tenure_Tier,

    -- Loan & Financial Ratios
    a.AMT_INCOME_TOTAL,
    CASE 
        WHEN a.AMT_INCOME_TOTAL < 100000 THEN 'Low (<100K)'
        WHEN a.AMT_INCOME_TOTAL BETWEEN 100000 AND 199999 THEN 'Lower-Mid (100K-200K)'
        WHEN a.AMT_INCOME_TOTAL BETWEEN 200000 AND 299999 THEN 'Upper-Mid (200K-300K)'
        ELSE 'High (300K+)'
    END AS Income_Bracket,
    a.AMT_CREDIT,
    a.AMT_ANNUITY,
    a.AMT_GOODS_PRICE,
    a.CREDIT_TO_INCOME_RATIO,
    a.ANNUITY_TO_INCOME_PCT,
    CASE 
        WHEN a.ANNUITY_TO_INCOME_PCT < 10 THEN 'Low Burden (<10%)'
        WHEN a.ANNUITY_TO_INCOME_PCT BETWEEN 10 AND 20 THEN 'Moderate Burden (10-20%)'
        WHEN a.ANNUITY_TO_INCOME_PCT BETWEEN 20.01 AND 30 THEN 'High Burden (20-30%)'
        ELSE 'Severe Burden (>30%)'
    END AS Debt_Burden_Tier,

    -- External Credit Scores (Normalized 0 to 1; Higher = Better Credit)
    ROUND(a.EXT_SOURCE_AVG, 3) AS EXT_SOURCE_AVG,
    CASE 
        WHEN a.EXT_SOURCE_AVG IS NULL THEN 'No External Score'
        WHEN a.EXT_SOURCE_AVG < 0.35 THEN 'High Risk (<0.35)'
        WHEN a.EXT_SOURCE_AVG BETWEEN 0.35 AND 0.55 THEN 'Medium Risk (0.35-0.55)'
        ELSE 'Low Risk (>0.55)'
    END AS External_Score_Tier,

    -- Bureau History (Table 2)
    CASE WHEN b.SK_ID_CURR IS NOT NULL THEN 1 ELSE 0 END AS Has_Bureau_History,
    COALESCE(b.BUREAU_LOAN_COUNT, 0) AS Bureau_Loan_Count,
    COALESCE(b.BUREAU_ACTIVE_LOANS, 0) AS Bureau_Active_Loans,
    COALESCE(b.BUREAU_TOTAL_DEBT, 0) AS Bureau_Total_Debt,
    COALESCE(b.BUREAU_TOTAL_OVERDUE, 0) AS Bureau_Total_Overdue,
    COALESCE(b.BUREAU_MAX_DAYS_OVERDUE, 0) AS Bureau_Max_Days_Overdue,

    -- Previous Home Credit Applications (Table 3)
    CASE WHEN p.SK_ID_CURR IS NOT NULL THEN 1 ELSE 0 END AS Has_Prev_App,
    COALESCE(p.PREV_APP_COUNT, 0) AS Prev_App_Count,
    COALESCE(p.PREV_APPROVED_COUNT, 0) AS Prev_Approved_Count,
    COALESCE(p.PREV_REFUSED_COUNT, 0) AS Prev_Refused_Count,
    CASE 
        WHEN COALESCE(p.PREV_APP_COUNT, 0) = 0 THEN 0
        ELSE ROUND(COALESCE(p.PREV_REFUSED_COUNT, 0) * 100.0 / p.PREV_APP_COUNT, 2)
    END AS Prev_Refusal_Rate_Pct,

    -- Installment Repayment History (Table 4)
    COALESCE(i.TOTAL_INSTALLMENTS, 0) AS Total_Installments,
    COALESCE(i.LATE_INSTALLMENTS, 0) AS Late_Installments,
    CASE 
        WHEN COALESCE(i.TOTAL_INSTALLMENTS, 0) = 0 THEN 0
        ELSE ROUND(COALESCE(i.LATE_INSTALLMENTS, 0) * 100.0 / i.TOTAL_INSTALLMENTS, 2)
    END AS Late_Payment_Rate_Pct,
    COALESCE(i.AVG_DAYS_LATE, 0) AS Avg_Days_Late,
    COALESCE(i.TOTAL_UNDERPAID_AMT, 0) AS Total_Underpaid_Amt,

    -- POS & Credit Card Behavior (Table 5)
    COALESCE(pc.POS_MONTHS_COUNT, 0) AS POS_Months_Count,
    COALESCE(pc.POS_MAX_DPD, 0) AS POS_Max_DPD,
    COALESCE(pc.CC_MONTHS_COUNT, 0) AS CC_Months_Count,
    COALESCE(pc.CC_AVG_BALANCE, 0) AS CC_Avg_Balance,
    COALESCE(pc.CC_MAX_DPD, 0) AS CC_Max_DPD

FROM dbo.applications a
LEFT JOIN dbo.bureau_summary b ON a.SK_ID_CURR = b.SK_ID_CURR
LEFT JOIN dbo.prev_app_summary p ON a.SK_ID_CURR = p.SK_ID_CURR
LEFT JOIN dbo.installments_summary i ON a.SK_ID_CURR = i.SK_ID_CURR
LEFT JOIN dbo.pos_cc_summary pc ON a.SK_ID_CURR = pc.SK_ID_CURR;
GO

-- 4. Verify the Master View works cleanly
SELECT TOP 10 * FROM dbo.vw_Master_Credit_Risk;