# AML Compliance Analytics Project

This project simulates an industrial-style compliance analytics workflow similar to what a Data Analyst, Data Engineer, or Model Development Analyst may work on in a banking environment.

## Project Goal

Build an end-to-end AML compliance analytics pipeline that:

1. Extracts customer, account, transaction, and alert data from SQL Server.
2. Cleans and transforms the data.
3. Builds customer-level AML risk features.
4. Prepares model-ready feature tables.
5. Trains and evaluates a machine learning model.
6. Saves customer risk scores back into SQL Server.
7. Supports scheduled pipeline execution.
8. Provides final tables that can be connected to Power BI.

## Tools

- SQL Server
- SQL Server Management Studio
- VS Code
- Python
- pandas
- scikit-learn
- SQLAlchemy
- pyodbc
- GitHub
- Power BI

## Project Workflow

This project follows an industrial-style AML compliance analytics workflow:

1. Create raw banking tables in SQL Server.
2. Insert customer, account, transaction, and alert data.
3. Build customer-level AML feature tables using SQL.
4. Run SQL data quality checks.
5. Connect Python to SQL Server from VS Code.
6. Extract features into pandas.
7. Clean and validate model input data.
8. Prepare the model training dataset.
9. Train a Logistic Regression AML risk model.
10. Score all customers.
11. Save risk scores back to SQL Server.
12. Run the full pipeline using `main_pipeline.py`.
13. Schedule the pipeline using Windows Task Scheduler.

## Main Output Table

The final risk score table is:

```sql
analytics.customer_aml_risk_scores