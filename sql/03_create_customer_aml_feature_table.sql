/* ============================================================
   Project: AML Compliance Analytics Project
   Step 5: Create Customer-Level AML Feature Table
   Purpose:
   Transform raw customer, account, transaction, and alert data
   into a model-ready customer-level feature table.
   ============================================================ */

USE AML_Compliance_DB;
GO

/* ============================================================
   Drop feature table if it already exists
   Why:
   During development, we recreate the feature table so the latest
   logic is always reflected.
   ============================================================ */

IF OBJECT_ID('analytics.customer_aml_features', 'U') IS NOT NULL
BEGIN
    DROP TABLE analytics.customer_aml_features;
END;
GO

/* ============================================================
   Create customer-level transaction features
   Why:
   Raw transactions are at transaction level.
   Models usually need customer-level features.
   ============================================================ */

WITH transaction_features AS (
    SELECT
        c.customer_id,

        COUNT(t.transaction_id) AS total_transactions,

        COALESCE(SUM(t.amount), 0) AS total_transaction_amount,
        COALESCE(AVG(t.amount), 0) AS avg_transaction_amount,
        COALESCE(MAX(t.amount), 0) AS max_transaction_amount,

        SUM(CASE 
                WHEN t.is_cash_transaction = 1 THEN 1 
                ELSE 0 
            END) AS cash_transaction_count,

        SUM(CASE 
                WHEN t.is_international = 1 THEN 1 
                ELSE 0 
            END) AS international_transaction_count,

        SUM(CASE 
                WHEN t.amount >= 10000 THEN 1 
                ELSE 0 
            END) AS large_transaction_count,

        SUM(CASE 
                WHEN t.is_cash_transaction = 1 
                     AND t.amount BETWEEN 9000 AND 9999.99 
                THEN 1 
                ELSE 0 
            END) AS near_threshold_cash_count,

        SUM(CASE 
                WHEN t.transaction_type = 'Wire Transfer'
                     AND t.is_international = 1
                THEN 1 
                ELSE 0 
            END) AS international_wire_count,

        COUNT(DISTINCT t.counterparty_country_code) AS unique_counterparty_country_count,

        MAX(t.transaction_datetime) AS last_transaction_datetime

    FROM raw.customers c
    LEFT JOIN raw.accounts a
        ON c.customer_id = a.customer_id
    LEFT JOIN raw.transactions t
        ON a.account_id = t.account_id
    GROUP BY
        c.customer_id
),

alert_features AS (
    SELECT
        customer_id,

        COUNT(alert_id) AS total_alerts,

        MAX(CAST(confirmed_suspicious AS INT)) AS confirmed_suspicious,

        MAX(CASE 
                WHEN alert_status = 'Open' THEN 1 
                ELSE 0 
            END) AS has_open_alert

    FROM raw.alerts
    GROUP BY customer_id
)

SELECT
    c.customer_id,
    c.full_name,
    c.country_code,
    c.customer_segment,
    c.occupation,
    c.kyc_risk_rating,
    c.customer_status,
    c.onboarding_date,

    DATEDIFF(DAY, c.onboarding_date, CAST('2026-02-05' AS DATE)) AS customer_tenure_days,

    tf.total_transactions,
    tf.total_transaction_amount,
    tf.avg_transaction_amount,
    tf.max_transaction_amount,
    tf.cash_transaction_count,
    tf.international_transaction_count,
    tf.large_transaction_count,
    tf.near_threshold_cash_count,
    tf.international_wire_count,
    tf.unique_counterparty_country_count,
    tf.last_transaction_datetime,

    CAST(tf.cash_transaction_count AS FLOAT) 
        / NULLIF(tf.total_transactions, 0) AS cash_transaction_ratio,

    CAST(tf.international_transaction_count AS FLOAT) 
        / NULLIF(tf.total_transactions, 0) AS international_transaction_ratio,

    CAST(tf.large_transaction_count AS FLOAT) 
        / NULLIF(tf.total_transactions, 0) AS large_transaction_ratio,

    COALESCE(af.total_alerts, 0) AS total_alerts,
    COALESCE(af.has_open_alert, 0) AS has_open_alert,
    COALESCE(af.confirmed_suspicious, 0) AS confirmed_suspicious,

    CAST('2026-02-05' AS DATE) AS feature_snapshot_date,
    SYSDATETIME() AS created_at

INTO analytics.customer_aml_features

FROM raw.customers c
LEFT JOIN transaction_features tf
    ON c.customer_id = tf.customer_id
LEFT JOIN alert_features af
    ON c.customer_id = af.customer_id;
GO
