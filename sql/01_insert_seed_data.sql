/* ============================================================
   Project: AML Compliance Analytics Project
   Step: Insert Seed Data
   Purpose:
   Insert realistic sample banking/compliance data for customers,
   accounts, transactions, and AML alerts.
   ============================================================ */

USE AML_Compliance_DB;
GO

/* ============================================================
   Clear existing sample data first
   This prevents duplicate primary key errors if you rerun the script.
   Delete child tables first because of foreign key relationships.
   ============================================================ */

DELETE FROM raw.alerts;
DELETE FROM raw.transactions;
DELETE FROM raw.accounts;
DELETE FROM raw.customers;
GO

/* ============================================================
   Insert customers
   ============================================================ */

INSERT INTO raw.customers (
    customer_id,
    full_name,
    date_of_birth,
    country_code,
    customer_segment,
    occupation,
    onboarding_date,
    kyc_risk_rating,
    customer_status
)
VALUES
(1,  'John Smith',        '1982-05-12', 'CA', 'Retail',     'Engineer',          '2020-01-15', 'Low',    'Active'),
(2,  'Mary Johnson',      '1976-09-20', 'CA', 'Retail',     'Small Business',    '2019-03-10', 'Medium', 'Active'),
(3,  'Ahmed Khan',        '1990-02-03', 'AE', 'Commercial', 'Importer',          '2021-06-22', 'High',   'Active'),
(4,  'Linda Brown',       '1988-11-30', 'CA', 'Retail',     'Nurse',             '2022-08-01', 'Low',    'Active'),
(5,  'Carlos Gomez',      '1981-07-18', 'MX', 'Commercial', 'Exporter',          '2020-12-05', 'High',   'Active'),
(6,  'Emily Wilson',      '1995-04-25', 'CA', 'Retail',     'Teacher',           '2023-02-14', 'Low',    'Active'),
(7,  'Robert Lee',        '1970-01-10', 'CA', 'Wealth',     'Investor',          '2018-07-19', 'Medium', 'Active'),
(8,  'Fatima Hassan',     '1985-12-08', 'NG', 'Commercial', 'Trading Consultant','2021-11-03', 'High',   'Active'),
(9,  'David Chen',        '1992-06-17', 'CA', 'Retail',     'Software Developer','2022-01-09', 'Low',    'Active'),
(10, 'Sofia Martinez',    '1984-03-29', 'CO', 'Commercial', 'Restaurant Owner',  '2020-05-21', 'Medium', 'Active'),
(11, 'Michael Thompson',  '1979-10-02', 'CA', 'Retail',     'Contractor',        '2019-09-12', 'Medium', 'Active'),
(12, 'Grace Williams',    '1998-08-14', 'CA', 'Retail',     'Student',           '2024-01-05', 'Low',    'Active');
GO

/* ============================================================
   Insert accounts
   ============================================================ */

INSERT INTO raw.accounts (
    account_id,
    customer_id,
    account_type,
    open_date,
    close_date,
    account_status,
    branch_code
)
VALUES
(101, 1,  'Chequing',     '2020-01-15', NULL, 'Active', 'TOR001'),
(102, 2,  'Chequing',     '2019-03-10', NULL, 'Active', 'TOR002'),
(103, 3,  'Business',     '2021-06-22', NULL, 'Active', 'TOR003'),
(104, 4,  'Savings',      '2022-08-01', NULL, 'Active', 'TOR001'),
(105, 5,  'Business',     '2020-12-05', NULL, 'Active', 'TOR004'),
(106, 6,  'Chequing',     '2023-02-14', NULL, 'Active', 'TOR002'),
(107, 7,  'Investment',   '2018-07-19', NULL, 'Active', 'TOR005'),
(108, 8,  'Business',     '2021-11-03', NULL, 'Active', 'TOR003'),
(109, 9,  'Chequing',     '2022-01-09', NULL, 'Active', 'TOR001'),
(110, 10, 'Business',     '2020-05-21', NULL, 'Active', 'TOR004'),
(111, 11, 'Chequing',     '2019-09-12', NULL, 'Active', 'TOR002'),
(112, 12, 'Student',      '2024-01-05', NULL, 'Active', 'TOR001'),
(113, 3,  'USD Business', '2021-07-01', NULL, 'Active', 'TOR003'),
(114, 5,  'USD Business', '2021-01-15', NULL, 'Active', 'TOR004');
GO

/* ============================================================
   Insert transactions
   ============================================================ */

INSERT INTO raw.transactions (
    transaction_id,
    account_id,
    transaction_datetime,
    transaction_type,
    amount,
    currency_code,
    channel,
    merchant_category,
    counterparty_country_code,
    is_cash_transaction,
    is_international
)
VALUES
-- Normal retail customer activity
(1001, 101, '2026-01-05 10:30:00', 'Deposit',       1200.00,  'CAD', 'Branch', 'Payroll',        'CA', 1, 0),
(1002, 101, '2026-01-10 12:15:00', 'Withdrawal',     300.00,  'CAD', 'ATM',    'Personal',       'CA', 1, 0),
(1003, 101, '2026-01-15 09:20:00', 'Debit Card',      85.75,  'CAD', 'POS',    'Grocery',        'CA', 0, 0),

-- Medium-risk small business
(1004, 102, '2026-01-07 11:05:00', 'Deposit',       4500.00,  'CAD', 'Branch', 'Business Sales', 'CA', 1, 0),
(1005, 102, '2026-01-12 15:45:00', 'Transfer',      3500.00,  'CAD', 'Online', 'Supplier',       'CA', 0, 0),
(1006, 102, '2026-01-25 13:10:00', 'Deposit',       9200.00,  'CAD', 'Branch', 'Business Sales', 'CA', 1, 0),

-- High-risk commercial customer with international wires
(1007, 103, '2026-01-08 14:45:00', 'Wire Transfer', 25000.00, 'USD', 'Online', 'Import Export',   'AE', 0, 1),
(1008, 103, '2026-01-16 16:10:00', 'Wire Transfer', 30000.00, 'USD', 'Online', 'Import Export',   'PA', 0, 1),
(1009, 103, '2026-01-27 10:00:00', 'Withdrawal',     9800.00, 'CAD', 'Branch', 'Business Cash',   'CA', 1, 0),
(1010, 113, '2026-01-29 17:30:00', 'Wire Transfer', 45000.00, 'USD', 'Online', 'Import Export',   'KY', 0, 1),

-- Low-risk retail customer
(1011, 104, '2026-01-04 11:00:00', 'Deposit',        800.00,  'CAD', 'Branch', 'Payroll',        'CA', 1, 0),
(1012, 104, '2026-01-13 08:50:00', 'Debit Card',      65.20,  'CAD', 'POS',    'Pharmacy',       'CA', 0, 0),

-- High-risk commercial customer with large cash and international wires
(1013, 105, '2026-01-06 09:30:00', 'Deposit',      15000.00,  'CAD', 'Branch', 'Business Cash',   'CA', 1, 0),
(1014, 105, '2026-01-14 13:25:00', 'Wire Transfer',45000.00,  'USD', 'Online', 'Export Payment',  'MX', 0, 1),
(1015, 105, '2026-01-22 15:40:00', 'Deposit',      17500.00,  'CAD', 'Branch', 'Business Cash',   'CA', 1, 0),
(1016, 114, '2026-01-30 17:30:00', 'Wire Transfer',50000.00,  'USD', 'Online', 'Offshore Vendor', 'KY', 0, 1),

-- Normal retail customer
(1017, 106, '2026-01-03 10:15:00', 'Deposit',       2200.00,  'CAD', 'Branch', 'Payroll',        'CA', 1, 0),
(1018, 106, '2026-01-18 14:10:00', 'Debit Card',     120.40,  'CAD', 'POS',    'Retail',         'CA', 0, 0),

-- Wealth customer
(1019, 107, '2026-01-09 10:30:00', 'Transfer',     20000.00,  'CAD', 'Online', 'Investment',     'CA', 0, 0),
(1020, 107, '2026-01-21 12:00:00', 'Wire Transfer',35000.00,  'USD', 'Online', 'Investment',     'US', 0, 1),

-- High-risk trading consultant
(1021, 108, '2026-01-05 09:15:00', 'Wire Transfer',27000.00,  'USD', 'Online', 'Consulting',     'NG', 0, 1),
(1022, 108, '2026-01-11 11:35:00', 'Deposit',       9900.00,  'CAD', 'Branch', 'Business Cash',  'CA', 1, 0),
(1023, 108, '2026-01-19 16:50:00', 'Deposit',       9700.00,  'CAD', 'Branch', 'Business Cash',  'CA', 1, 0),
(1024, 108, '2026-01-28 18:00:00', 'Wire Transfer',32000.00,  'USD', 'Online', 'Consulting',     'GH', 0, 1),

-- Normal retail software developer
(1025, 109, '2026-01-06 08:45:00', 'Deposit',       5200.00,  'CAD', 'Online', 'Payroll',        'CA', 0, 0),
(1026, 109, '2026-01-17 19:20:00', 'Debit Card',     210.10,  'CAD', 'POS',    'Electronics',    'CA', 0, 0),

-- Restaurant owner
(1027, 110, '2026-01-08 11:25:00', 'Deposit',       7800.00,  'CAD', 'Branch', 'Restaurant Cash','CA', 1, 0),
(1028, 110, '2026-01-15 11:55:00', 'Deposit',       8200.00,  'CAD', 'Branch', 'Restaurant Cash','CA', 1, 0),
(1029, 110, '2026-01-25 14:45:00', 'Transfer',      6000.00,  'CAD', 'Online', 'Supplier',       'CA', 0, 0),

-- Contractor
(1030, 111, '2026-01-10 09:05:00', 'Deposit',       6500.00,  'CAD', 'Branch', 'Contract Work',  'CA', 1, 0),
(1031, 111, '2026-01-26 13:40:00', 'Withdrawal',    2500.00,  'CAD', 'ATM',    'Personal',       'CA', 1, 0),

-- Student
(1032, 112, '2026-01-05 10:10:00', 'Deposit',        700.00,  'CAD', 'Online', 'Allowance',      'CA', 0, 0),
(1033, 112, '2026-01-20 16:30:00', 'Debit Card',      45.50,  'CAD', 'POS',    'Food',           'CA', 0, 0);
GO

/* ============================================================
   Insert AML alerts
   ============================================================ */

INSERT INTO raw.alerts (
    alert_id,
    customer_id,
    alert_date,
    alert_type,
    alert_status,
    investigation_outcome,
    confirmed_suspicious
)
VALUES
(201, 3,  '2026-01-30', 'Large International Wire Activity', 'Closed', 'Suspicious activity confirmed', 1),
(202, 5,  '2026-01-31', 'High Value Cash and Offshore Wire', 'Open',   'Under investigation',           1),
(203, 2,  '2026-02-01', 'Unusual Business Deposit Pattern',  'Closed', 'No suspicious activity found',  0),
(204, 8,  '2026-02-02', 'Structuring-Like Cash Deposits',    'Open',   'Under investigation',           1),
(205, 7,  '2026-02-04', 'Large Investment Wire Review',      'Closed', 'Expected customer activity',    0);
GO