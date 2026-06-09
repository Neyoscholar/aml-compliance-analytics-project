/* ============================================================
   Project: AML Compliance Analytics Project
   Step 18: Create Power BI Reporting Views

   Purpose:
   Create clean reporting views that Power BI can connect to for
   AML risk monitoring dashboards.
   ============================================================ */

USE AML_Compliance_DB;
GO

/* ============================================================
   View 1: Customer AML Risk Detail

   Purpose:
   This view combines model risk scores with customer-level AML
   features so Power BI can show detailed customer risk information.
   ============================================================ */

IF OBJECT_ID('analytics.vw_powerbi_aml_customer_risk_detail', 'V') IS NOT NULL
BEGIN
    DROP VIEW analytics.vw_powerbi_aml_customer_risk_detail;
END;
GO

CREATE VIEW analytics.vw_powerbi_aml_customer_risk_detail AS
SELECT
    s.customer_id,
    s.full_name,
    f.country_code,
    f.customer_segment,
    s.occupation,
    f.kyc_risk_rating,
    s.customer_status,
    s.onboarding_date,
    s.feature_snapshot_date,

    f.customer_tenure_days,
    f.total_transactions,
    f.total_transaction_amount,
    f.avg_transaction_amount,
    f.max_transaction_amount,

    f.cash_transaction_count,
    f.international_transaction_count,
    f.large_transaction_count,
    f.near_threshold_cash_count,
    f.international_wire_count,
    f.unique_counterparty_country_count,

    f.cash_transaction_ratio,
    f.international_transaction_ratio,
    f.large_transaction_ratio,

    s.aml_risk_score,
    s.aml_risk_band,
    s.predicted_confirmed_suspicious,
    s.actual_confirmed_suspicious,
    s.model_name,
    s.model_version,
    s.score_timestamp,

    CASE 
        WHEN s.predicted_confirmed_suspicious = 1 
             AND s.actual_confirmed_suspicious = 1 THEN 'True Positive'
        WHEN s.predicted_confirmed_suspicious = 1 
             AND s.actual_confirmed_suspicious = 0 THEN 'False Positive'
        WHEN s.predicted_confirmed_suspicious = 0 
             AND s.actual_confirmed_suspicious = 1 THEN 'False Negative'
        WHEN s.predicted_confirmed_suspicious = 0 
             AND s.actual_confirmed_suspicious = 0 THEN 'True Negative'
        ELSE 'Unknown'
    END AS prediction_outcome,

    CASE
        WHEN s.aml_risk_score >= 0.70 THEN 1
        ELSE 0
    END AS high_risk_flag,

    CASE
        WHEN f.near_threshold_cash_count > 0 THEN 1
        ELSE 0
    END AS near_threshold_cash_flag,

    CASE
        WHEN f.international_wire_count > 0 THEN 1
        ELSE 0
    END AS international_wire_flag

FROM analytics.customer_aml_risk_scores s
LEFT JOIN analytics.customer_aml_features f
    ON s.customer_id = f.customer_id;
GO


/* ============================================================
   View 2: AML Risk Band Summary

   Purpose:
   This view summarizes customer counts and average risk score by
   AML risk band. This is useful for Power BI cards and bar charts.
   ============================================================ */

IF OBJECT_ID('analytics.vw_powerbi_aml_risk_band_summary', 'V') IS NOT NULL
BEGIN
    DROP VIEW analytics.vw_powerbi_aml_risk_band_summary;
END;
GO

CREATE VIEW analytics.vw_powerbi_aml_risk_band_summary AS
SELECT
    aml_risk_band,
    COUNT(*) AS customer_count,
    AVG(aml_risk_score) AS avg_aml_risk_score,
    MIN(aml_risk_score) AS min_aml_risk_score,
    MAX(aml_risk_score) AS max_aml_risk_score,
    SUM(CASE WHEN predicted_confirmed_suspicious = 1 THEN 1 ELSE 0 END) AS predicted_suspicious_count,
    SUM(CASE WHEN actual_confirmed_suspicious = 1 THEN 1 ELSE 0 END) AS actual_suspicious_count
FROM analytics.customer_aml_risk_scores
GROUP BY aml_risk_band;
GO


/* ============================================================
   View 3: Daily Transaction Trend

   Purpose:
   This view summarizes transaction volume and amount by date.
   This is useful for Power BI trend charts.
   ============================================================ */

IF OBJECT_ID('analytics.vw_powerbi_aml_daily_transaction_trend', 'V') IS NOT NULL
BEGIN
    DROP VIEW analytics.vw_powerbi_aml_daily_transaction_trend;
END;
GO

CREATE VIEW analytics.vw_powerbi_aml_daily_transaction_trend AS
SELECT
    CAST(t.transaction_datetime AS DATE) AS transaction_date,
    COUNT(*) AS transaction_count,
    SUM(t.amount) AS total_transaction_amount,
    AVG(t.amount) AS avg_transaction_amount,
    SUM(CASE WHEN t.is_cash_transaction = 1 THEN 1 ELSE 0 END) AS cash_transaction_count,
    SUM(CASE WHEN t.is_international = 1 THEN 1 ELSE 0 END) AS international_transaction_count,
    SUM(CASE WHEN t.amount >= 10000 THEN 1 ELSE 0 END) AS large_transaction_count
FROM raw.transactions t
GROUP BY CAST(t.transaction_datetime AS DATE);
GO