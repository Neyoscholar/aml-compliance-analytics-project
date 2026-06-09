# Data Lineage

## Project: AML Compliance Analytics Project

This document explains how data flows through the AML compliance analytics pipeline, from raw SQL Server tables to the final AML customer risk score table.

---

## 1. Source Tables

The pipeline begins with four raw tables in SQL Server:

```text
raw.customers
raw.accounts
raw.transactions
raw.alerts
```

These tables simulate source banking systems.

---

## 2. Raw Data Relationships

The raw tables are connected using customer and account identifiers.

```text
raw.customers
      |
      | customer_id
      ↓
raw.accounts
      |
      | account_id
      ↓
raw.transactions
```

A customer can have one or more accounts.
An account can have one or more transactions.

AML alerts are linked directly to customers:

```text
raw.customers
      |
      | customer_id
      ↓
raw.alerts
```

This means customer profile data, account data, transaction data, and AML alert outcomes can be joined together to create customer-level analytics features.

---

## 3. Feature Engineering Layer

The SQL script below creates the customer-level AML feature table:

```text
sql/03_create_customer_aml_feature_table.sql
```

Input tables:

```text
raw.customers
raw.accounts
raw.transactions
raw.alerts
```

Output table:

```text
analytics.customer_aml_features
```

The purpose of this step is to convert transaction-level data into one row per customer.

Example engineered features include:

```text
total_transactions
total_transaction_amount
avg_transaction_amount
max_transaction_amount
cash_transaction_count
international_transaction_count
large_transaction_count
near_threshold_cash_count
international_wire_count
unique_counterparty_country_count
cash_transaction_ratio
international_transaction_ratio
large_transaction_ratio
```

The model target variable is:

```text
confirmed_suspicious
```

---

## 4. SQL Data Quality Layer

The SQL data quality script is:

```text
sql/04_customer_feature_data_quality_checks.sql
```

This script checks the quality of the feature table before Python uses it for modeling.

It validates:

```text
row count matches raw customer count
no duplicate customer IDs
no missing customer IDs
no missing required customer fields
non-negative transaction count features
non-negative transaction amount features
valid ratio features between 0 and 1
valid confirmed_suspicious target values
feature snapshot date is not missing
```

Data quality results are saved to:

```text
audit.data_quality_log
```

This creates an audit trail showing whether the feature table passed or failed validation.

---

## 5. Python Extraction Layer

Python reads the feature table using:

```text
src/extract_features.py
```

Input:

```text
analytics.customer_aml_features
```

Output:

```text
pandas DataFrame
```

The extraction logic uses the SQL query stored in:

```text
sql/05_select_customer_aml_features_for_modeling.sql
```

This separates SQL logic from Python code and makes the project easier to maintain.

---

## 6. Python Cleaning and Validation Layer

Python cleaning and validation are handled by:

```text
src/clean_validate_features.py
```

This step performs the following tasks:

```text
converts date columns to datetime format
converts numeric columns to numeric format
fills missing numeric values with 0
fills missing categorical values with "Unknown"
validates required columns
checks duplicate customer IDs
checks invalid ratio values
checks invalid target values
saves a validation report
```

Validation report output:

```text
outputs/feature_validation_report.json
```

This step confirms that the feature data is ready for model development.

---

## 7. Model Dataset Preparation Layer

Model dataset preparation is handled by:

```text
src/prepare_model_dataset.py
```

This step separates the data into:

```text
X = model features
y = target variable
metadata = customer identifiers and business information
```

Target variable:

```text
confirmed_suspicious
```

The following columns are excluded from training to avoid target leakage:

```text
total_alerts
has_open_alert
```

These columns are excluded because they are related to alert/investigation outcomes and could unfairly reveal information about the target variable.

Model-ready output files:

```text
outputs/model_training_dataset.csv
outputs/model_feature_columns.json
```

---

## 8. Model Training Layer

Model training is handled by:

```text
src/train_aml_model.py
```

The first model used in this project is:

```text
Logistic Regression
```

The training script performs:

```text
train/test split
model training
model evaluation
metric calculation
test prediction generation
model artifact saving
```

Model artifacts are saved to:

```text
outputs/aml_logistic_regression_model.joblib
outputs/aml_model_metrics.json
outputs/aml_test_predictions.csv
```

---

## 9. Customer Scoring Layer

Customer scoring is handled by:

```text
src/score_customers.py
```

This script performs the following tasks:

```text
loads the saved model
extracts current customer features
cleans and validates the features
creates the scoring dataset
aligns scoring columns with training columns
generates AML risk scores
assigns risk bands
saves output to SQL Server
saves output to CSV
```

Final SQL output table:

```text
analytics.customer_aml_risk_scores
```

Final local CSV output:

```text
outputs/customer_aml_risk_scores.csv
```

---

## 10. Full Pipeline Orchestration

The full pipeline is controlled by:

```text
main_pipeline.py
```

This script runs the full workflow:

```text
extract features
clean features
validate features
prepare model dataset
train model
evaluate model
save model artifacts
score all customers
save customer risk scores to SQL Server
save pipeline logs
```

Pipeline run status is stored in:

```text
audit.pipeline_run_log
```

This table records:

```text
pipeline name
run start time
run end time
run status
rows processed
error message
```

---

## 11. Scheduled Execution

The pipeline can be run manually using:

```powershell
python main_pipeline.py
```

The pipeline can also be run using the batch file:

```powershell
.\run_pipeline.bat
```

The batch file can be scheduled using Windows Task Scheduler so the pipeline runs automatically.

Recommended schedule:

```text
Daily at 7:00 AM
```

---

## 12. End-to-End Data Flow Summary

The full data lineage is:

```text
raw.customers
raw.accounts
raw.transactions
raw.alerts
        ↓
sql/03_create_customer_aml_feature_table.sql
        ↓
analytics.customer_aml_features
        ↓
sql/04_customer_feature_data_quality_checks.sql
        ↓
audit.data_quality_log
        ↓
src/extract_features.py
        ↓
src/clean_validate_features.py
        ↓
src/prepare_model_dataset.py
        ↓
src/train_aml_model.py
        ↓
outputs/aml_logistic_regression_model.joblib
        ↓
src/score_customers.py
        ↓
analytics.customer_aml_risk_scores
        ↓
Power BI dashboard or business reporting
```

---

## 13. Final Output

The final business-ready table is:

```text
analytics.customer_aml_risk_scores
```

This table contains:

```text
customer_id
full_name
occupation
customer_status
onboarding_date
feature_snapshot_date
aml_risk_score
aml_risk_band
predicted_confirmed_suspicious
actual_confirmed_suspicious
model_name
model_version
score_timestamp
```

This final table can be used for:

```text
AML risk reporting
Power BI dashboards
compliance monitoring
business review
model output validation
```
