/* ============================================================
   Project: AML Compliance Analytics Project
   Step: Create Database, Schemas, and Core Tables
   Purpose:
   This script creates a local SQL Server database that simulates
   a banking compliance analytics environment.
   ============================================================ */

-- Create database if it does not already exist
IF DB_ID('AML_Compliance_DB') IS NULL
BEGIN
    CREATE DATABASE AML_Compliance_DB;
END;
GO

USE AML_Compliance_DB;
GO

/* ============================================================
   Create schemas
   raw       = source-like tables
   staging   = cleaned/intermediate tables
   analytics = feature tables, model outputs, reporting tables
   audit     = pipeline logs and data quality logs
   ============================================================ */

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'raw')
BEGIN
    EXEC('CREATE SCHEMA raw');
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'staging')
BEGIN
    EXEC('CREATE SCHEMA staging');
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'analytics')
BEGIN
    EXEC('CREATE SCHEMA analytics');
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'audit')
BEGIN
    EXEC('CREATE SCHEMA audit');
END;
GO

/* ============================================================
   raw.customers
   Stores customer demographic and KYC information
   ============================================================ */

IF OBJECT_ID('raw.customers', 'U') IS NULL
BEGIN
    CREATE TABLE raw.customers (
        customer_id INT NOT NULL PRIMARY KEY,
        full_name VARCHAR(150) NOT NULL,
        date_of_birth DATE NULL,
        country_code VARCHAR(10) NOT NULL,
        customer_segment VARCHAR(50) NOT NULL,
        occupation VARCHAR(100) NULL,
        onboarding_date DATE NOT NULL,
        kyc_risk_rating VARCHAR(20) NOT NULL,
        customer_status VARCHAR(30) NOT NULL DEFAULT 'Active',
        created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        updated_at DATETIME2 NULL
    );
END;
GO

/* ============================================================
   raw.accounts
   Stores bank account information
   ============================================================ */

IF OBJECT_ID('raw.accounts', 'U') IS NULL
BEGIN
    CREATE TABLE raw.accounts (
        account_id INT NOT NULL PRIMARY KEY,
        customer_id INT NOT NULL,
        account_type VARCHAR(50) NOT NULL,
        open_date DATE NOT NULL,
        close_date DATE NULL,
        account_status VARCHAR(30) NOT NULL DEFAULT 'Active',
        branch_code VARCHAR(20) NULL,
        created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        updated_at DATETIME2 NULL,

        CONSTRAINT FK_accounts_customers
            FOREIGN KEY (customer_id)
            REFERENCES raw.customers(customer_id)
    );
END;
GO

/* ============================================================
   raw.transactions
   Stores customer transaction activity
   ============================================================ */

IF OBJECT_ID('raw.transactions', 'U') IS NULL
BEGIN
    CREATE TABLE raw.transactions (
        transaction_id BIGINT NOT NULL PRIMARY KEY,
        account_id INT NOT NULL,
        transaction_datetime DATETIME2 NOT NULL,
        transaction_type VARCHAR(50) NOT NULL,
        amount DECIMAL(18, 2) NOT NULL,
        currency_code VARCHAR(10) NOT NULL,
        channel VARCHAR(50) NOT NULL,
        merchant_category VARCHAR(100) NULL,
        counterparty_country_code VARCHAR(10) NULL,
        is_cash_transaction BIT NOT NULL DEFAULT 0,
        is_international BIT NOT NULL DEFAULT 0,
        created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT FK_transactions_accounts
            FOREIGN KEY (account_id)
            REFERENCES raw.accounts(account_id)
    );
END;
GO

/* ============================================================
   raw.alerts
   Stores AML/compliance alerts and investigation outcomes
   ============================================================ */

IF OBJECT_ID('raw.alerts', 'U') IS NULL
BEGIN
    CREATE TABLE raw.alerts (
        alert_id INT NOT NULL PRIMARY KEY,
        customer_id INT NOT NULL,
        alert_date DATE NOT NULL,
        alert_type VARCHAR(100) NOT NULL,
        alert_status VARCHAR(50) NOT NULL,
        investigation_outcome VARCHAR(100) NULL,
        confirmed_suspicious BIT NOT NULL DEFAULT 0,
        created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT FK_alerts_customers
            FOREIGN KEY (customer_id)
            REFERENCES raw.customers(customer_id)
    );
END;
GO

/* ============================================================
   audit.pipeline_run_log
   Stores information about pipeline runs
   Later Python will write to this table whenever the job runs
   ============================================================ */

IF OBJECT_ID('audit.pipeline_run_log', 'U') IS NULL
BEGIN
    CREATE TABLE audit.pipeline_run_log (
        run_id INT IDENTITY(1,1) PRIMARY KEY,
        pipeline_name VARCHAR(100) NOT NULL,
        run_start_time DATETIME2 NOT NULL,
        run_end_time DATETIME2 NULL,
        run_status VARCHAR(30) NOT NULL,
        rows_processed INT NULL,
        error_message VARCHAR(MAX) NULL,
        created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
END;
GO

/* ============================================================
   audit.data_quality_log
   Stores results of data quality checks
   ============================================================ */

IF OBJECT_ID('audit.data_quality_log', 'U') IS NULL
BEGIN
    CREATE TABLE audit.data_quality_log (
        check_id INT IDENTITY(1,1) PRIMARY KEY,
        pipeline_name VARCHAR(100) NOT NULL,
        table_name VARCHAR(100) NOT NULL,
        check_name VARCHAR(100) NOT NULL,
        check_status VARCHAR(30) NOT NULL,
        failed_row_count INT NULL,
        check_timestamp DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
END;
GO