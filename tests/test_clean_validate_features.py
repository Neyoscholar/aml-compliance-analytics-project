import pandas as pd

from src.clean_validate_features import (
    clean_customer_aml_features,
    validate_customer_aml_features,
)


def create_sample_feature_dataframe():
    return pd.DataFrame(
        {
            "customer_id": [1, 2],
            "full_name": ["John Smith", "Mary Johnson"],
            "country_code": ["CA", "CA"],
            "customer_segment": ["Retail", "Commercial"],
            "occupation": ["Engineer", "Business Owner"],
            "kyc_risk_rating": ["Low", "High"],
            "customer_status": ["Active", "Active"],
            "onboarding_date": ["2020-01-15", "2021-06-22"],
            "customer_tenure_days": [2200, 1700],
            "total_transactions": [3, 5],
            "total_transaction_amount": [1500.00, 50000.00],
            "avg_transaction_amount": [500.00, 10000.00],
            "max_transaction_amount": [1000.00, 25000.00],
            "cash_transaction_count": [1, 2],
            "international_transaction_count": [0, 3],
            "large_transaction_count": [0, 3],
            "near_threshold_cash_count": [0, 1],
            "international_wire_count": [0, 2],
            "unique_counterparty_country_count": [1, 3],
            "cash_transaction_ratio": [0.3333, 0.4],
            "international_transaction_ratio": [0.0, 0.6],
            "large_transaction_ratio": [0.0, 0.6],
            "total_alerts": [0, 1],
            "has_open_alert": [0, 1],
            "confirmed_suspicious": [0, 1],
            "feature_snapshot_date": ["2026-02-05", "2026-02-05"],
        }
    )


def test_clean_customer_aml_features_returns_no_missing_numeric_values():
    df = create_sample_feature_dataframe()

    # Create one missing numeric value to confirm cleaning fills it.
    df.loc[0, "total_transaction_amount"] = None

    clean_df = clean_customer_aml_features(df)

    assert clean_df["total_transaction_amount"].isna().sum() == 0
    assert clean_df.loc[0, "total_transaction_amount"] == 0


def test_clean_customer_aml_features_converts_target_to_integer():
    df = create_sample_feature_dataframe()

    clean_df = clean_customer_aml_features(df)

    assert clean_df["confirmed_suspicious"].dtype == "int32" or clean_df["confirmed_suspicious"].dtype == "int64"


def test_validate_customer_aml_features_passes_good_data():
    df = create_sample_feature_dataframe()
    clean_df = clean_customer_aml_features(df)

    results = validate_customer_aml_features(clean_df)
    failed_checks = [result for result in results if result["check_status"] == "FAIL"]

    assert len(failed_checks) == 0


def test_validate_customer_aml_features_fails_invalid_ratio():
    df = create_sample_feature_dataframe()
    df.loc[0, "cash_transaction_ratio"] = 1.5

    clean_df = clean_customer_aml_features(df)
    results = validate_customer_aml_features(clean_df)

    ratio_check = [
        result
        for result in results
        if result["check_name"] == "valid_ratio_features_between_0_and_1"
    ][0]

    assert ratio_check["check_status"] == "FAIL"
    assert ratio_check["failed_row_count"] > 0