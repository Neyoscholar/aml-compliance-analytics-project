USE AML_Compliance_DB;
GO

SELECT 
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables t
INNER JOIN sys.schemas s
    ON t.schema_id = s.schema_id
ORDER BY 
    s.name,
    t.name;


/* ===================== */

USE AML_Compliance_DB;
GO

SELECT COUNT(*) AS customer_count FROM raw.customers;
SELECT COUNT(*) AS account_count FROM raw.accounts;
SELECT COUNT(*) AS transaction_count FROM raw.transactions;
SELECT COUNT(*) AS alert_count FROM raw.alerts;

/* ==================================== */

USE AML_Compliance_DB;
GO

SELECT TOP 20
    c.customer_id,
    c.full_name,
    c.country_code,
    c.customer_segment,
    c.kyc_risk_rating,
    a.account_id,
    a.account_type,
    t.transaction_id,
    t.transaction_datetime,
    t.transaction_type,
    t.amount,
    t.currency_code,
    t.channel,
    t.counterparty_country_code,
    t.is_cash_transaction,
    t.is_international
FROM raw.customers c
LEFT JOIN raw.accounts a
    ON c.customer_id = a.customer_id
LEFT JOIN raw.transactions t
    ON a.account_id = t.account_id
ORDER BY 
    c.customer_id,
    t.transaction_datetime;

/* ===================================== */

USE AML_Compliance_DB;
GO

SELECT
    c.customer_id,
    c.full_name,
    c.kyc_risk_rating,
    al.alert_type,
    al.alert_status,
    al.investigation_outcome,
    al.confirmed_suspicious
FROM raw.customers c
INNER JOIN raw.alerts al
    ON c.customer_id = al.customer_id
ORDER BY al.alert_date;

/* ======================================== */
/* ======= Normal Query Start from here */
/* ============================================================
   Project: AML Compliance Analytics Project
   Step 4: Exploratory SQL Analysis
   Purpose:
   Understand raw data before building features, models, dashboards,
   and scheduled pipelines.
   ============================================================ */

USE AML_Compliance_DB;
GO

/* ============================================================
   1. Check row counts in each raw table
   Why:
   This confirms that source data exists and gives a quick volume check.
   ============================================================ */

SELECT 'raw.customers' AS table_name, COUNT(*) AS row_count FROM raw.customers
UNION ALL
SELECT 'raw.accounts' AS table_name, COUNT(*) AS row_count FROM raw.accounts
UNION ALL
SELECT 'raw.transactions' AS table_name, COUNT(*) AS row_count FROM raw.transactions
UNION ALL
SELECT 'raw.alerts' AS table_name, COUNT(*) AS row_count FROM raw.alerts;
GO


/* ============================================================
   2. Check customer distribution by KYC risk rating
   Why:
   AML teams care about Low, Medium, and High-risk customer groups.
   ============================================================ */

SELECT
    kyc_risk_rating,
    COUNT(*) AS customer_count
FROM raw.customers
GROUP BY kyc_risk_rating
ORDER BY customer_count DESC;
GO


/* ============================================================
   3. Check customer distribution by segment
   Why:
   Retail, Commercial, and Wealth customers may behave differently.
   ============================================================ */

SELECT
    customer_segment,
    COUNT(*) AS customer_count
FROM raw.customers
GROUP BY customer_segment
ORDER BY customer_count DESC;
GO


/* ============================================================
   4. Check transaction volume and amount by transaction type
   Why:
   This helps us understand whether activity is mostly deposits,
   withdrawals, debit card purchases, transfers, or wire transfers.
   ============================================================ */

SELECT
    transaction_type,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount,
    AVG(amount) AS avg_amount,
    MAX(amount) AS max_amount
FROM raw.transactions
GROUP BY transaction_type
ORDER BY total_amount DESC;
GO


/* ============================================================
   5. Check transactions by channel
   Why:
   Channel patterns matter in banking analytics:
   Branch, ATM, Online, POS, etc.
   ============================================================ */

SELECT
    channel,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount,
    AVG(amount) AS avg_amount
FROM raw.transactions
GROUP BY channel
ORDER BY total_amount DESC;
GO


/* ============================================================
   6. Find large transactions
   Why:
   Large transactions are important in AML monitoring.
   Here we define large transaction as amount >= 10000.
   ============================================================ */

SELECT
    t.transaction_id,
    c.customer_id,
    c.full_name,
    c.kyc_risk_rating,
    a.account_id,
    t.transaction_datetime,
    t.transaction_type,
    t.amount,
    t.currency_code,
    t.channel,
    t.counterparty_country_code,
    t.is_cash_transaction,
    t.is_international
FROM raw.transactions t
INNER JOIN raw.accounts a
    ON t.account_id = a.account_id
INNER JOIN raw.customers c
    ON a.customer_id = c.customer_id
WHERE t.amount >= 10000
ORDER BY t.amount DESC;
GO


/* ============================================================
   7. Find international transactions
   Why:
   International wires and foreign counterparties are common AML features.
   ============================================================ */

SELECT
    t.transaction_id,
    c.customer_id,
    c.full_name,
    c.country_code AS customer_country,
    c.kyc_risk_rating,
    t.transaction_datetime,
    t.transaction_type,
    t.amount,
    t.currency_code,
    t.counterparty_country_code,
    t.channel
FROM raw.transactions t
INNER JOIN raw.accounts a
    ON t.account_id = a.account_id
INNER JOIN raw.customers c
    ON a.customer_id = c.customer_id
WHERE t.is_international = 1
ORDER BY t.amount DESC;
GO


/* ============================================================
   8. Find cash transactions close to 10000
   Why:
   AML teams often monitor repeated cash activity close to reporting
   thresholds. This is useful for practicing structuring-like logic.
   ============================================================ */

SELECT
    t.transaction_id,
    c.customer_id,
    c.full_name,
    c.kyc_risk_rating,
    t.transaction_datetime,
    t.transaction_type,
    t.amount,
    t.channel,
    t.merchant_category
FROM raw.transactions t
INNER JOIN raw.accounts a
    ON t.account_id = a.account_id
INNER JOIN raw.customers c
    ON a.customer_id = c.customer_id
WHERE 
    t.is_cash_transaction = 1
    AND t.amount BETWEEN 9000 AND 9999.99
ORDER BY 
    c.customer_id,
    t.transaction_datetime;
GO


/* ============================================================
   9. Customer-level transaction summary
   Why:
   This begins the process of converting transaction-level data
   into customer-level modeling features.
   ============================================================ */

SELECT
    c.customer_id,
    c.full_name,
    c.customer_segment,
    c.kyc_risk_rating,
    COUNT(t.transaction_id) AS total_transactions,
    SUM(t.amount) AS total_transaction_amount,
    AVG(t.amount) AS avg_transaction_amount,
    MAX(t.amount) AS max_transaction_amount,
    SUM(CASE WHEN t.is_cash_transaction = 1 THEN 1 ELSE 0 END) AS cash_transaction_count,
    SUM(CASE WHEN t.is_international = 1 THEN 1 ELSE 0 END) AS international_transaction_count,
    SUM(CASE WHEN t.amount >= 10000 THEN 1 ELSE 0 END) AS large_transaction_count
FROM raw.customers c
LEFT JOIN raw.accounts a
    ON c.customer_id = a.customer_id
LEFT JOIN raw.transactions t
    ON a.account_id = t.account_id
GROUP BY
    c.customer_id,
    c.full_name,
    c.customer_segment,
    c.kyc_risk_rating
ORDER BY total_transaction_amount DESC;
GO


/* ============================================================
   10. Alert outcome distribution
   Why:
   This helps us understand the target variable for modeling.
   confirmed_suspicious will later become our model target.
   ============================================================ */

SELECT
    confirmed_suspicious,
    COUNT(*) AS alert_count
FROM raw.alerts
GROUP BY confirmed_suspicious;
GO


/* ============================================================
   11. Join customers with alert outcomes
   Why:
   This lets us see which customers had AML alerts and whether they
   were confirmed suspicious.
   ============================================================ */

SELECT
    c.customer_id,
    c.full_name,
    c.customer_segment,
    c.kyc_risk_rating,
    al.alert_id,
    al.alert_date,
    al.alert_type,
    al.alert_status,
    al.investigation_outcome,
    al.confirmed_suspicious
FROM raw.customers c
LEFT JOIN raw.alerts al
    ON c.customer_id = al.customer_id
ORDER BY
    al.confirmed_suspicious DESC,
    c.customer_id;
GO


/* ============================================================
   12. Daily transaction trend
   Why:
   This is useful later for dashboarding and monitoring pipeline output.
   ============================================================ */

SELECT
    CAST(transaction_datetime AS DATE) AS transaction_date,
    COUNT(*) AS transaction_count,
    SUM(amount) AS total_amount
FROM raw.transactions
GROUP BY CAST(transaction_datetime AS DATE)
ORDER BY transaction_date;
GO

/* ===============================================================================*/
/* ======== This check feature table for ML we just created (file 03) ============= */

USE AML_Compliance_DB;
GO

SELECT COUNT(*) AS feature_table_row_count
FROM analytics.customer_aml_features;

/* ======= This view the feature table (file 03) ============= */

USE AML_Compliance_DB;
GO

SELECT TOP 20 *
FROM analytics.customer_aml_features
ORDER BY customer_id;

/* ========== This check the modeling targest (file 03) ========= */

USE AML_Compliance_DB;
GO

SELECT
    confirmed_suspicious,
    COUNT(*) AS customer_count
FROM analytics.customer_aml_features
GROUP BY confirmed_suspicious;


/* =============================================*/
/* =========  Check model scoring table from ML work ============== */

USE AML_Compliance_DB;
GO

SELECT *
FROM analytics.customer_aml_risk_scores
ORDER BY aml_risk_score DESC;


/* =============================================*/
/* =========  Check risk band distribution ============== */

USE AML_Compliance_DB;
GO

SELECT
    aml_risk_band,
    COUNT(*) AS customer_count,
    AVG(aml_risk_score) AS avg_risk_score
FROM analytics.customer_aml_risk_scores
GROUP BY aml_risk_band
ORDER BY avg_risk_score DESC;


/* =============================================*/
/* =========  Verify pipeline log ============== */

USE AML_Compliance_DB;
GO

SELECT TOP 10
    run_id,
    pipeline_name,
    run_start_time,
    run_end_time,
    run_status,
    rows_processed,
    error_message
FROM audit.pipeline_run_log
ORDER BY run_id DESC;


/* =============================================*/
/* =========  Verify scores still exist ============== */

USE AML_Compliance_DB;
GO

SELECT
    customer_id,
    full_name,
    aml_risk_score,
    aml_risk_band,
    predicted_confirmed_suspicious,
    actual_confirmed_suspicious,
    model_name,
    model_version,
    score_timestamp
FROM analytics.customer_aml_risk_scores
ORDER BY aml_risk_score DESC;













