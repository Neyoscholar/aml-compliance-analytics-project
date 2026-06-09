# Pipeline Runbook

## Project: AML Compliance Analytics Project

This runbook explains how to run, monitor, and troubleshoot the AML compliance analytics pipeline.

---

## 1. Purpose

The purpose of this pipeline is to build an end-to-end AML compliance analytics workflow.

The pipeline:

1. Extracts customer-level AML features from SQL Server.
2. Cleans and validates the data.
3. Prepares the model training dataset.
4. Trains a Logistic Regression AML risk model.
5. Scores all customers.
6. Saves AML risk scores back to SQL Server.
7. Logs pipeline run status for monitoring and troubleshooting.

Final output table:

```text
analytics.customer_aml_risk_scores
```

---

## 2. Main Tools Used

This project uses:

```text
SQL Server
SQL Server Management Studio
VS Code
Python
pandas
scikit-learn
SQLAlchemy
pyodbc
GitHub
Windows Task Scheduler
Power BI
```

---

## 3. Main Pipeline Command

From the project root folder, run:

```powershell
python main_pipeline.py
```

Alternative batch command:

```powershell
.\run_pipeline.bat
```

The batch file is useful for Windows Task Scheduler because it activates the virtual environment and runs the pipeline automatically.

---

## 4. Expected Successful Output

A successful pipeline run should show something similar to:

```text
Pipeline completed successfully.
Rows scored: 12
SQL output table: analytics.customer_aml_risk_scores
Log file: logs/main_pipeline.log
```

---

## 5. SQL Tables Used

### Raw source-like tables

```text
raw.customers
raw.accounts
raw.transactions
raw.alerts
```

These tables simulate source banking data.

### Feature table

```text
analytics.customer_aml_features
```

This table contains customer-level AML features used for modeling.

### Final model output table

```text
analytics.customer_aml_risk_scores
```

This table contains the final AML risk scores and risk bands.

### Audit tables

```text
audit.pipeline_run_log
audit.data_quality_log
```

These tables store pipeline run logs and data quality check results.

---

## 6. How to Check Pipeline Run Status

Run this query in SQL Server Management Studio:

```sql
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
```

Expected successful status:

```text
SUCCESS
```

If the pipeline failed, check the `error_message` column.

---

## 7. How to Check Data Quality Results

Run this query in SQL Server Management Studio:

```sql
USE AML_Compliance_DB;
GO

SELECT TOP 20
    pipeline_name,
    table_name,
    check_name,
    check_status,
    failed_row_count,
    check_timestamp
FROM audit.data_quality_log
ORDER BY check_timestamp DESC;
```

Expected result:

```text
All important checks should show PASS.
```

If any check shows `FAIL`, inspect the feature table:

```sql
SELECT *
FROM analytics.customer_aml_features;
```

---

## 8. How to Check Final AML Risk Scores

Run this query in SQL Server Management Studio:

```sql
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
```

This shows the highest-risk customers first.

---

## 9. How to Check Risk Band Distribution

Run:

```sql
USE AML_Compliance_DB;
GO

SELECT
    aml_risk_band,
    COUNT(*) AS customer_count,
    AVG(aml_risk_score) AS avg_risk_score
FROM analytics.customer_aml_risk_scores
GROUP BY aml_risk_band
ORDER BY avg_risk_score DESC;
```

This gives a business-friendly summary of Low, Medium, and High-risk customers.

---

## 10. Main Python Files

| File                             | Purpose                                        |
| -------------------------------- | ---------------------------------------------- |
| `src/db_connection.py`           | Connects Python to SQL Server                  |
| `src/extract_features.py`        | Extracts AML feature data from SQL Server      |
| `src/clean_validate_features.py` | Cleans and validates feature data              |
| `src/prepare_model_dataset.py`   | Creates X, y, and metadata for modeling        |
| `src/train_aml_model.py`         | Trains and evaluates the AML model             |
| `src/score_customers.py`         | Scores all customers and saves results         |
| `main_pipeline.py`               | Runs the full pipeline end-to-end              |
| `run_pipeline.bat`               | Runs the pipeline through a Windows batch file |

---

## 11. Main SQL Files

| File                                                   | Purpose                                                       |
| ------------------------------------------------------ | ------------------------------------------------------------- |
| `sql/00_create_database_and_tables.sql`                | Creates database, schemas, and tables                         |
| `sql/01_insert_seed_data.sql`                          | Inserts sample customer, account, transaction, and alert data |
| `sql/02_exploratory_analysis_queries.sql`              | Contains exploratory SQL queries                              |
| `sql/03_create_customer_aml_feature_table.sql`         | Builds the customer-level AML feature table                   |
| `sql/04_customer_feature_data_quality_checks.sql`      | Runs SQL data quality checks                                  |
| `sql/05_select_customer_aml_features_for_modeling.sql` | Selects features for Python modeling                          |

---

## 12. Common Issues and Fixes

### Issue 1: Python cannot find database settings

Possible error:

```text
Missing database connection settings
```

Fix:

Check that `.env` exists in the project root and contains:

```text
DB_SERVER=localhost
DB_NAME=AML_Compliance_DB
DB_DRIVER=ODBC Driver 17 for SQL Server
```

If your SQL Server uses a different server name, update `DB_SERVER`.

---

### Issue 2: SQL Server connection fails

Possible causes:

```text
SQL Server is not running
Wrong DB_SERVER value
Wrong ODBC driver name
Database does not exist
Windows Authentication issue
```

Fix:

Check available ODBC drivers:

```powershell
python -c "import pyodbc; print(pyodbc.drivers())"
```

Then make sure `.env` uses the exact driver name.

Example:

```text
DB_DRIVER=ODBC Driver 17 for SQL Server
```

or:

```text
DB_DRIVER=ODBC Driver 18 for SQL Server
```

---

### Issue 3: Feature validation fails

Fix:

Check the Python validation report:

```text
outputs/feature_validation_report.json
```

Also check the SQL data quality table:

```sql
USE AML_Compliance_DB;
GO

SELECT *
FROM audit.data_quality_log
ORDER BY check_timestamp DESC;
```

Then inspect:

```sql
SELECT *
FROM analytics.customer_aml_features;
```

---

### Issue 4: Model training fails

Possible causes:

```text
Target variable has only one class
Missing feature columns
Feature table is empty
Invalid data types
```

Fix:

Run:

```powershell
python -m src.prepare_model_dataset
```

Check that the target distribution has both 0 and 1 values.

---

### Issue 5: Scoring fails because feature columns do not match

Possible cause:

```text
The scoring dataset has different dummy-variable columns from the training dataset.
```

Fix:

Check:

```text
outputs/model_feature_columns.json
```

The scoring script should align the current scoring data to the training feature columns.

---

### Issue 6: Git push fails

Possible error:

```text
Authentication failed
```

Fix:

Authenticate using GitHub CLI:

```powershell
gh auth login
gh auth setup-git
git push
```

If `gh` is not recognized, use the full path:

```powershell
& "C:\Program Files\GitHub CLI\gh.exe" auth login
& "C:\Program Files\GitHub CLI\gh.exe" auth setup-git
git push
```

---

## 13. Scheduled Job

The pipeline is scheduled through Windows Task Scheduler using:

```text
run_pipeline.bat
```

Recommended schedule:

```text
Daily at 7:00 AM
```

The scheduled job should use the project folder as the working directory.

---

## 14. How to Manually Test the Scheduled Job

Before relying on Task Scheduler, run the batch file manually:

```powershell
.\run_pipeline.bat
```

Then check:

```sql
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
```

Expected result:

```text
run_status = SUCCESS
rows_processed = 12
```

---

## 15. Maintenance Workflow

When changing SQL or Python logic:

1. Update the code.
2. Run the affected script manually.
3. Run the full pipeline with `python main_pipeline.py`.
4. Check `audit.pipeline_run_log`.
5. Check `audit.data_quality_log`.
6. Check final risk scores in `analytics.customer_aml_risk_scores`.
7. Commit changes with Git.
8. Push changes to GitHub.

Recommended Git commands:

```powershell
git status
git add .
git commit -m "Describe the change made"
git push
```

---

## 16. Final Business Output

The final business-ready output is:

```text
analytics.customer_aml_risk_scores
```

This table can be used for:

```text
AML risk reporting
Power BI dashboards
compliance monitoring
business review
model output validation
scheduled analytics reporting
```
