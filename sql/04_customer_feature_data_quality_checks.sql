/* ============================================================
   Project: AML Compliance Analytics Project
   Step 6: Data Quality Checks for Customer AML Feature Table

   Purpose:
   Validate the analytics.customer_aml_features table before using
   it for Python modeling, scoring, dashboards, or scheduled jobs.
   ============================================================ */

USE AML_Compliance_DB;
GO

/* ============================================================
   Clear previous data quality logs for this pipeline step
   Why:
   During development, we want each run to show the latest results.
   ============================================================ */

DELETE FROM audit.data_quality_log
WHERE pipeline_name = 'customer_aml_feature_build';
GO


/* ============================================================
   Create a temporary table to store data quality check results
   ============================================================ */

IF OBJECT_ID('tempdb..#dq_results') IS NOT NULL
BEGIN
    DROP TABLE #dq_results;
END;

CREATE TABLE #dq_results (
    check_name VARCHAR(150),
    check_status VARCHAR(30),
    failed_row_count INT,
    notes VARCHAR(500)
);


/* ============================================================
   Check 1: Feature table row count should match raw customer count

   Why:
   The feature table should have exactly one row per customer.
   If raw.customers has 12 customers, analytics.customer_aml_features
   should also have 12 rows.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'row_count_matches_raw_customers' AS check_name,
    CASE 
        WHEN 
            (SELECT COUNT(*) FROM raw.customers)
            =
            (SELECT COUNT(*) FROM analytics.customer_aml_features)
        THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    ABS(
        (SELECT COUNT(*) FROM raw.customers)
        -
        (SELECT COUNT(*) FROM analytics.customer_aml_features)
    ) AS failed_row_count,
    'Feature table should have one row per customer.' AS notes;


/* ============================================================
   Check 2: No duplicate customer_id in feature table

   Why:
   A customer-level modeling table must not have duplicate customers.
   Duplicate rows can cause wrong model training and wrong risk scores.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'no_duplicate_customer_id' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'Each customer_id should appear only once in the feature table.' AS notes
FROM (
    SELECT customer_id
    FROM analytics.customer_aml_features
    GROUP BY customer_id
    HAVING COUNT(*) > 1
) d;


/* ============================================================
   Check 3: No missing customer_id

   Why:
   customer_id is the primary identifier for joining model scores,
   dashboards, and business reports.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'no_missing_customer_id' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'customer_id should never be NULL.' AS notes
FROM analytics.customer_aml_features
WHERE customer_id IS NULL;


/* ============================================================
   Check 4: Important customer profile fields should not be missing

   Why:
   These fields are needed for segmentation, model interpretation,
   and business reporting.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'no_missing_required_customer_fields' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'country_code, customer_segment, kyc_risk_rating, and customer_status should not be NULL.' AS notes
FROM analytics.customer_aml_features
WHERE 
    country_code IS NULL
    OR customer_segment IS NULL
    OR kyc_risk_rating IS NULL
    OR customer_status IS NULL;


/* ============================================================
   Check 5: Transaction count should not be negative

   Why:
   Count-based features must be zero or positive.
   Negative values would indicate broken feature logic.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'non_negative_transaction_counts' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'Transaction count features should be zero or positive.' AS notes
FROM analytics.customer_aml_features
WHERE 
    total_transactions < 0
    OR cash_transaction_count < 0
    OR international_transaction_count < 0
    OR large_transaction_count < 0
    OR near_threshold_cash_count < 0
    OR international_wire_count < 0;


/* ============================================================
   Check 6: Transaction amount features should not be negative

   Why:
   In this project, all transaction amounts are stored as positive values.
   Negative feature amounts would indicate a data or transformation issue.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'non_negative_transaction_amount_features' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'Amount-based features should be zero or positive.' AS notes
FROM analytics.customer_aml_features
WHERE 
    total_transaction_amount < 0
    OR avg_transaction_amount < 0
    OR max_transaction_amount < 0;


/* ============================================================
   Check 7: Ratio features should be between 0 and 1

   Why:
   Ratio features such as cash_transaction_ratio should not be less
   than 0 or greater than 1.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'valid_ratio_features_between_0_and_1' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'cash_transaction_ratio, international_transaction_ratio, and large_transaction_ratio should be between 0 and 1.' AS notes
FROM analytics.customer_aml_features
WHERE 
    cash_transaction_ratio IS NULL
    OR international_transaction_ratio IS NULL
    OR large_transaction_ratio IS NULL
    OR cash_transaction_ratio < 0
    OR cash_transaction_ratio > 1
    OR international_transaction_ratio < 0
    OR international_transaction_ratio > 1
    OR large_transaction_ratio < 0
    OR large_transaction_ratio > 1;


/* ============================================================
   Check 8: Target variable should only be 0 or 1

   Why:
   confirmed_suspicious will become the target variable for modeling.
   Classification targets must be valid and consistent.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'valid_confirmed_suspicious_target' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'confirmed_suspicious should only contain 0 or 1.' AS notes
FROM analytics.customer_aml_features
WHERE 
    confirmed_suspicious IS NULL
    OR confirmed_suspicious NOT IN (0, 1);


/* ============================================================
   Check 9: Feature snapshot date should not be missing

   Why:
   Feature tables should have a snapshot date so we know when the
   features were generated.
   ============================================================ */

INSERT INTO #dq_results (
    check_name,
    check_status,
    failed_row_count,
    notes
)
SELECT
    'feature_snapshot_date_not_missing' AS check_name,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status,
    COUNT(*) AS failed_row_count,
    'feature_snapshot_date should not be NULL.' AS notes
FROM analytics.customer_aml_features
WHERE feature_snapshot_date IS NULL;


/* ============================================================
   Save data quality results into audit.data_quality_log

   Why:
   This creates an audit trail showing whether the feature table
   passed or failed validation.
   ============================================================ */

INSERT INTO audit.data_quality_log (
    pipeline_name,
    table_name,
    check_name,
    check_status,
    failed_row_count
)
SELECT
    'customer_aml_feature_build' AS pipeline_name,
    'analytics.customer_aml_features' AS table_name,
    check_name,
    check_status,
    failed_row_count
FROM #dq_results;


/* ============================================================
   Display data quality check results
   ============================================================ */

SELECT
    check_name,
    check_status,
    failed_row_count,
    notes
FROM #dq_results
ORDER BY check_name;


/* ============================================================
   Display saved audit log
   ============================================================ */

SELECT
    pipeline_name,
    table_name,
    check_name,
    check_status,
    failed_row_count,
    check_timestamp
FROM audit.data_quality_log
WHERE pipeline_name = 'customer_aml_feature_build'
ORDER BY check_timestamp DESC;