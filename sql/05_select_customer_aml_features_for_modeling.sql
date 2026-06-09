/* ============================================================
   Project: AML Compliance Analytics Project
   Step 8: Select Customer AML Features for Python Modeling
   Purpose:
   This query selects the model-ready customer-level AML feature table.
   ============================================================ */

SELECT
    customer_id,
    full_name,
    country_code,
    customer_segment,
    occupation,
    kyc_risk_rating,
    customer_status,
    onboarding_date,
    customer_tenure_days,

    total_transactions,
    total_transaction_amount,
    avg_transaction_amount,
    max_transaction_amount,

    cash_transaction_count,
    international_transaction_count,
    large_transaction_count,
    near_threshold_cash_count,
    international_wire_count,
    unique_counterparty_country_count,

    cash_transaction_ratio,
    international_transaction_ratio,
    large_transaction_ratio,

    total_alerts,
    has_open_alert,
    confirmed_suspicious,

    feature_snapshot_date

FROM analytics.customer_aml_features
ORDER BY customer_id;