# Data Dictionary

## Project: AML Compliance Analytics Project

This document describes the main tables used in the AML compliance analytics pipeline.

---

## 1. raw.customers

Stores customer profile and KYC information.

| Column | Description |
|---|---|
| customer_id | Unique customer identifier |
| full_name | Customer full name |
| date_of_birth | Customer date of birth |
| country_code | Customer country code |
| customer_segment | Customer segment such as Retail, Commercial, or Wealth |
| occupation | Customer occupation or business type |
| onboarding_date | Date the customer joined the bank |
| kyc_risk_rating | KYC risk rating such as Low, Medium, or High |
| customer_status | Customer account status |
| created_at | Record creation timestamp |
| updated_at | Record update timestamp |

---

## 2. raw.accounts

Stores account-level information.

| Column | Description |
|---|---|
| account_id | Unique account identifier |
| customer_id | Customer linked to the account |
| account_type | Account type such as Chequing, Savings, Business, or Investment |
| open_date | Date the account was opened |
| close_date | Date the account was closed, if applicable |
| account_status | Active or closed account status |
| branch_code | Branch where the account is managed |
| created_at | Record creation timestamp |
| updated_at | Record update timestamp |

---

## 3. raw.transactions

Stores transaction-level banking activity.

| Column | Description |
|---|---|
| transaction_id | Unique transaction identifier |
| account_id | Account linked to the transaction |
| transaction_datetime | Date and time of transaction |
| transaction_type | Deposit, withdrawal, transfer, wire transfer, debit card, etc. |
| amount | Transaction amount |
| currency_code | Currency used for transaction |
| channel | Transaction channel such as Branch, ATM, Online, or POS |
| merchant_category | Transaction category |
| counterparty_country_code | Country linked to counterparty |
| is_cash_transaction | Flag showing whether transaction involved cash |
| is_international | Flag showing whether transaction was international |
| created_at | Record creation timestamp |

---

## 4. raw.alerts

Stores AML alert and investigation information.

| Column | Description |
|---|---|
| alert_id | Unique alert identifier |
| customer_id | Customer linked to alert |
| alert_date | Date alert was created |
| alert_type | Type of AML alert |
| alert_status | Open or closed alert status |
| investigation_outcome | Investigation result |
| confirmed_suspicious | Target variable; 1 if suspicious activity was confirmed, otherwise 0 |
| created_at | Record creation timestamp |

---

## 5. analytics.customer_aml_features

Customer-level feature table created from raw customer, account, transaction, and alert data.

| Column | Description |
|---|---|
| customer_id | Unique customer identifier |
| full_name | Customer full name |
| country_code | Customer country code |
| customer_segment | Customer segment |
| occupation | Customer occupation |
| kyc_risk_rating | Customer KYC risk rating |
| customer_status | Customer status |
| onboarding_date | Customer onboarding date |
| customer_tenure_days | Number of days since onboarding |
| total_transactions | Total number of transactions |
| total_transaction_amount | Sum of transaction amounts |
| avg_transaction_amount | Average transaction amount |
| max_transaction_amount | Maximum transaction amount |
| cash_transaction_count | Number of cash transactions |
| international_transaction_count | Number of international transactions |
| large_transaction_count | Number of transactions with amount >= 10000 |
| near_threshold_cash_count | Number of cash transactions between 9000 and 9999.99 |
| international_wire_count | Number of international wire transfers |
| unique_counterparty_country_count | Number of unique counterparty countries |
| last_transaction_datetime | Most recent transaction timestamp |
| cash_transaction_ratio | Cash transactions divided by total transactions |
| international_transaction_ratio | International transactions divided by total transactions |
| large_transaction_ratio | Large transactions divided by total transactions |
| total_alerts | Number of AML alerts linked to customer |
| has_open_alert | 1 if customer has an open alert, otherwise 0 |
| confirmed_suspicious | Model target variable |
| feature_snapshot_date | Date the features were generated |
| created_at | Feature table creation timestamp |

---

## 6. analytics.customer_aml_risk_scores

Final model output table saved back to SQL Server.

| Column | Description |
|---|---|
| customer_id | Unique customer identifier |
| full_name | Customer full name |
| occupation | Customer occupation |
| customer_status | Customer status |
| onboarding_date | Customer onboarding date |
| feature_snapshot_date | Date of feature snapshot |
| aml_risk_score | Model-generated suspicious activity probability |
| aml_risk_band | Low, Medium, or High risk band |
| predicted_confirmed_suspicious | Model prediction |
| actual_confirmed_suspicious | Known historical alert outcome |
| model_name | Name of model used |
| model_version | Version of model used |
| score_timestamp | Timestamp when score was generated |