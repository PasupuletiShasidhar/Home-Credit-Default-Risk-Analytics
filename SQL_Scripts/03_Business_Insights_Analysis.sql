-- ============================================================================
-- SCRIPT 03: CORE BUSINESS ANALYSIS, DEFAULT DRIVERS & RISK SEGMENTATION
-- Project: Home Credit Default Risk & Portfolio Optimization
-- ============================================================================

USE HomeCredit_Risk_DB;
GO

-- ----------------------------------------------------------------------------
-- INSIGHT 1: Executive Portfolio Baseline (Total Exposure, Defaults & Loss Risk)
-- ----------------------------------------------------------------------------
SELECT 
    COUNT(*) AS Total_Loans,
    SUM(CASE WHEN TARGET = 1 THEN 1 ELSE 0 END) AS Total_Defaults,
    ROUND(AVG(CAST(TARGET AS FLOAT)) * 100, 2) AS Default_Rate_Pct,
    ROUND(SUM(AMT_CREDIT) / 1000000000.0, 2) AS Total_Credit_Exposure_Billions,
    ROUND(SUM(CASE WHEN TARGET = 1 THEN AMT_CREDIT ELSE 0 END) / 1000000000.0, 2) AS Defaulted_Credit_Exposure_Billions,
    ROUND(AVG(AMT_CREDIT), 0) AS Avg_Loan_Size
FROM dbo.vw_Master_Credit_Risk;

-- ----------------------------------------------------------------------------
-- INSIGHT 2: External Credit Score Tier vs. Default Rate (Strongest Predictor)
-- ----------------------------------------------------------------------------
SELECT 
    External_Score_Tier,
    COUNT(*) AS Applications,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS Portfolio_Share_Pct,
    SUM(TARGET) AS Defaults,
    ROUND(AVG(CAST(TARGET AS FLOAT)) * 100, 2) AS Default_Rate_Pct,
    ROUND(SUM(CASE WHEN TARGET = 1 THEN AMT_CREDIT ELSE 0 END) / 1000000.0, 2) AS Defaulted_Amount_Millions
FROM dbo.vw_Master_Credit_Risk
GROUP BY External_Score_Tier
ORDER BY Default_Rate_Pct DESC;

-- ----------------------------------------------------------------------------
-- INSIGHT 3: Past Repayment Behavior (Late Installments & Previous Refusals)
-- ----------------------------------------------------------------------------
WITH Repayment_Buckets AS (
    SELECT 
        TARGET,
        AMT_CREDIT,
        CASE 
            WHEN Total_Installments = 0 THEN 'New Borrower (No Installment History)'
            WHEN Late_Payment_Rate_Pct = 0 THEN '0% Late (Always On-Time)'
            WHEN Late_Payment_Rate_Pct <= 10 THEN '1-10% Late Payments'
            WHEN Late_Payment_Rate_Pct <= 25 THEN '10-25% Late Payments'
            ELSE '>25% Frequent Late Payer'
        END AS Historical_Payment_Behavior
    FROM dbo.vw_Master_Credit_Risk
)
SELECT 
    Historical_Payment_Behavior,
    COUNT(*) AS Applications,
    SUM(TARGET) AS Defaults,
    ROUND(AVG(CAST(TARGET AS FLOAT)) * 100, 2) AS Default_Rate_Pct,
    ROUND(SUM(CASE WHEN TARGET = 1 THEN AMT_CREDIT ELSE 0 END) / 1000000.0, 2) AS Defaulted_Amount_Millions
FROM Repayment_Buckets
GROUP BY Historical_Payment_Behavior
ORDER BY Default_Rate_Pct DESC;

-- ----------------------------------------------------------------------------
-- INSIGHT 4: Previous Refusal Rate Impact (Repeat Rejected Applicants)
-- ----------------------------------------------------------------------------
SELECT 
    CASE 
        WHEN Prev_App_Count = 0 THEN 'First-Time Applicant'
        WHEN Prev_Refused_Count = 0 THEN 'Past Applicant (0 Refusals)'
        WHEN Prev_Refused_Count BETWEEN 1 AND 2 THEN '1-2 Past Refusals'
        ELSE '3+ Past Refusals'
    END AS Prior_Refusal_Segment,
    COUNT(*) AS Applications,
    SUM(TARGET) AS Defaults,
    ROUND(AVG(CAST(TARGET AS FLOAT)) * 100, 2) AS Default_Rate_Pct
FROM dbo.vw_Master_Credit_Risk
GROUP BY 
    CASE 
        WHEN Prev_App_Count = 0 THEN 'First-Time Applicant'
        WHEN Prev_Refused_Count = 0 THEN 'Past Applicant (0 Refusals)'
        WHEN Prev_Refused_Count BETWEEN 1 AND 2 THEN '1-2 Past Refusals'
        ELSE '3+ Past Refusals'
    END
ORDER BY Default_Rate_Pct DESC;

-- ----------------------------------------------------------------------------
-- INSIGHT 5: Demographics, Age & Employment Stability Risk
-- ----------------------------------------------------------------------------
SELECT 
    Age_Group,
    Employment_Tenure_Tier,
    COUNT(*) AS Applications,
    ROUND(AVG(CAST(TARGET AS FLOAT)) * 100, 2) AS Default_Rate_Pct,
    RANK() OVER (ORDER BY AVG(CAST(TARGET AS FLOAT)) DESC) AS Risk_Rank
FROM dbo.vw_Master_Credit_Risk
GROUP BY Age_Group, Employment_Tenure_Tier
HAVING COUNT(*) >= 1000
ORDER BY Default_Rate_Pct DESC;

-- ----------------------------------------------------------------------------
-- INSIGHT 6: Create Composite Risk Tier Summary View (For Excel What-If & Power BI)
-- Combines External Credit Score + Late Payment Rate + Past Refusals
-- ----------------------------------------------------------------------------
GO
CREATE OR ALTER VIEW dbo.vw_Composite_Risk_Tiers AS
WITH Scored_Borrowers AS (
    SELECT 
        SK_ID_CURR,
        TARGET,
        AMT_CREDIT,
        AMT_ANNUITY,
        AMT_INCOME_TOTAL,
        External_Score_Tier,
        Late_Payment_Rate_Pct,
        Prev_Refused_Count,
        Bureau_Total_Overdue,
        CASE 
            WHEN (EXT_SOURCE_AVG < 0.35 AND Late_Payment_Rate_Pct > 15) 
                 OR (EXT_SOURCE_AVG < 0.30 AND Prev_Refused_Count >= 2)
                 OR (Bureau_Total_Overdue > 5000 AND EXT_SOURCE_AVG < 0.40) THEN 'Tier 4: Critical Risk (Reject / Collateral)'
            WHEN EXT_SOURCE_AVG < 0.40 
                 OR Late_Payment_Rate_Pct > 20 
                 OR Prev_Refused_Count >= 3 THEN 'Tier 3: High Risk (Cap Loan / Higher Rate)'
            WHEN EXT_SOURCE_AVG BETWEEN 0.40 AND 0.58 THEN 'Tier 2: Moderate Risk (Standard Approval)'
            ELSE 'Tier 1: Prime / Low Risk (Fast-Track & Upsell)'
        END AS Composite_Risk_Tier
    FROM dbo.vw_Master_Credit_Risk
)
SELECT 
    Composite_Risk_Tier,
    COUNT(*) AS Total_Applications,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS Pct_Of_Portfolio,
    SUM(TARGET) AS Total_Defaults,
    ROUND(AVG(CAST(TARGET AS FLOAT)) * 100, 2) AS Default_Rate_Pct,
    ROUND(SUM(AMT_CREDIT), 0) AS Total_Credit_Disbursed,
    ROUND(SUM(CASE WHEN TARGET = 1 THEN AMT_CREDIT ELSE 0 END), 0) AS Defaulted_Principal_Exposure,
    ROUND(AVG(AMT_CREDIT), 0) AS Avg_Loan_Amount
FROM Scored_Borrowers
GROUP BY Composite_Risk_Tier;
GO

-- View the final Composite Risk Tier breakdown
SELECT * FROM dbo.vw_Composite_Risk_Tiers ORDER BY Default_Rate_Pct DESC;