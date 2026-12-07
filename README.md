# Home Credit Default Risk & Underwriting Policy Analytics

An end-to-end credit risk analytics and underwriting policy simulation project built with **Python, SQL Server, Power BI, and Excel**. Analyzing **307,511 loan applications** across **7 relational datasets**, this project identifies key borrower default drivers, segments applicants into 4 composite risk tiers, and quantifies **$3.59B (25.9%)** in preventable default exposure through targeted underwriting rules.

---

## Business Problem & Objective
Consumer lenders face a core trade-off: approving too broadly inflates credit write-offs, while rejecting indiscriminately sacrifices profitable volume. Using Home Credit's multi-table lending dataset (`application_train`, `bureau`, `bureau_balance`, `previous_application`, `POS_CASH_balance`, `credit_card_balance`, and `installments_payments`), this pipeline answers three operational questions:
1. **Portfolio Exposure:** How much principal is currently at risk across borrower segments?
2. **Behavioral & Demographic Drivers:** Which external credit scores, repayment histories, and employment profiles drive elevated default rates?
3. **Policy Simulation:** How much defaulted principal can be saved by applying tier-specific approval caps and loan-size limits?

---

## Tech Stack & Pipeline Architecture
* **Python (`Pandas`, `NumPy`, `SQLAlchemy`):** Automated ingestion, missing-value imputation, outlier handling, feature engineering across 7 CSV datasets, and direct loading into SQL Server (`Python_Scripts/`).
* **SQL Server (`T-SQL`):** Modular scripts for schema setup (`01_database_setup.sql`), anomaly checks (`02_data_cleaning.sql`), EDA (`03_data_exploration.sql`), and analytical views (`vw_Master_Credit_Risk` & `vw_Composite_Risk_Tiers` in `04_business_analysis.sql`).
* **Power BI (`DAX` & Data Modeling):** 3-page interactive executive dashboard (`PowerBI/`) tracking portfolio KPIs, demographic risk drivers, and composite underwriting tiers.
* **Microsoft Excel (`Power Query` & What-If Modeling):** Live SQL-connected policy simulator (`Excel_Models/Credit_Policy_Impact_Model.xlsx`) quantifying default loss reductions across approval and loan-cap scenarios.

---

## Key Analytical Findings
* **Baseline Portfolio Scale:** Across **307,511 applications** (`$184.21B` total credit disbursed), **24,825 borrowers defaulted** (**8.07%** overall default rate), representing **$13.85B** in defaulted principal exposure.
* **External Credit Score Signal:** Borrowers in the lowest external score band default at **>3x** the rate of prime applicants, making normalized external bureau scores the strongest single predictor of repayment.
* **Composite Risk Tier Segmentation (`vw_Composite_Risk_Tiers`):**
  * **Tier 1 — Prime / Low Risk (30.05% of portfolio):** `92,407` apps | **2.75%** default rate | `$1.66B` defaulted principal *(Action: Fast-Track & Upsell)*
  * **Tier 2 — Moderate Risk (32.76% of portfolio):** `100,726` apps | **6.26%** default rate | `$3.81B` defaulted principal *(Action: Standard Approval)*
  * **Tier 3 — High Risk (32.12% of portfolio):** `98,759` apps | **12.09%** default rate | `$6.41B` defaulted principal *(Action: Cap Loan Size / Higher Rate)*
  * **Tier 4 — Critical Risk (5.08% of portfolio):** `15,619` apps | **25.87%** default rate | `$1.96B` defaulted principal *(Action: Reject / Require Collateral)*
* **Quantified Underwriting Policy Impact:** Tightening Tier 3 approvals to **85%** (with an **80%** loan-size cap) and restricting Tier 4 approvals to **20%** collateralized loans (at a **75%** cap) retains **91.1%** of total application volume while reducing defaulted principal exposure by **$3.59B (-25.9%)**.

---

## Dashboard & Model Previews

### 1. Executive Portfolio Overview
![Executive Overview](screenshots/Executive%20Portfolio%20Overview.png)

### 2. Repayment & Demographic Drivers
![Repayment Drivers](screenshots/Repayment%20%26%20Demographic%20Drivers.png)

### 3. Composite Risk Tiers & Policy Action
![Composite Risk Tiers](screenshots/Composite%20Risk%20Tiers%20%26%20Policy%20Action.png)

### 4. Excel Underwriting Policy What-If Simulator
![Excel Policy Simulator](screenshots/04_excel_policy_simulator.png)

---

## Repository Structure
* `Python_Scripts/` — Python ETL, multi-table feature aggregation, and SQL Server ingestion script.
* `SQL_Scripts/` — Modular T-SQL scripts (`01_database_setup.sql` through `04_business_analysis.sql`).
* `PowerBI/` — Interactive `.pbix` report connected to `HomeCredit_Risk_DB`.
* `Excel_Models/` — Live Power Query-connected `.xlsx` policy simulator.
* `screenshots/` — High-resolution previews of all dashboard pages and the Excel model.
