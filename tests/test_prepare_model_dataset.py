import pandas as pd

from src.prepare_model_dataset import (
    create_model_training_dataset,
    validate_model_training_dataset,
)


def create_sample_clean_dataframe():
    return pd.DataFrame(
        {
            "customer_id": [1, 2, 3],
            "full_name": ["John Smith", "Mary Johnson", "Ahmed Khan"],
            "country_code": ["CA", "CA", "AE"],
            "customer_segment": ["Retail", "Commercial", "Commercial"],
            "occupation": ["Engineer", "Business Owner", "Importer"],
            "kyc_risk_rating": ["Low", "Medium", "High"],
            "customer_status": ["Active", "Active", "Active"],
            "onboarding_date": pd.to_datetime(
                ["2020-01-15", "2021-06-22", "2022-01-01"]
            ),
            "customer_tenure_days": [2200, 1700, 1500],
            "total_transactions": [3, 5, 8],
            "total_transaction_amount": [1500.00, 50000.00, 90000.00],
            "avg_transaction_amount": [500.00, 10000.00, 11250.00],
            "max_transaction_amount": [1000.00, 25000.00, 45000.00],
            "cash_transaction_count": [1, 2, 2],
            "international_transaction_count": [0, 3, 5],
            "large_transaction_count": [0, 3, 5],
            "near_threshold_cash_count": [0, 1, 1],
            "international_wire_count": [0, 2, 4],
            "unique_counterparty_country_count": [1, 3, 4],
            "cash_transaction_ratio": [0.3333, 0.4, 0.25],
            "international_transaction_ratio": [0.0, 0.6, 0.625],
            "large_transaction_ratio": [0.0, 0.6, 0.625],
            "total_alerts": [0, 1, 1],
            "has_open_alert": [0, 1, 1],
            "confirmed_suspicious": [0, 1, 1],
            "feature_snapshot_date": pd.to_datetime(
                ["2026-02-05", "2026-02-05", "2026-02-05"]
            ),
        }
    )


def test_create_model_training_dataset_shapes_are_correct():
    df = create_sample_clean_dataframe()

    X, y, metadata, model_dataset = create_model_training_dataset(df)

    assert X.shape[0] == 3
    assert y.shape[0] == 3
    assert metadata.shape[0] == 3
    assert model_dataset.shape[0] == 3


def test_create_model_training_dataset_excludes_leakage_columns_from_X():
    df = create_sample_clean_dataframe()

    X, y, metadata, model_dataset = create_model_training_dataset(df)

    assert "total_alerts" not in X.columns
    assert "has_open_alert" not in X.columns
    assert "confirmed_suspicious" not in X.columns


def test_create_model_training_dataset_includes_encoded_categorical_features():
    df = create_sample_clean_dataframe()

    X, y, metadata, model_dataset = create_model_training_dataset(df)

    assert "country_code_CA" in X.columns
    assert "customer_segment_Retail" in X.columns
    assert "kyc_risk_rating_High" in X.columns


def test_validate_model_training_dataset_passes_good_data():
    df = create_sample_clean_dataframe()

    X, y, metadata, model_dataset = create_model_training_dataset(df)

    results = validate_model_training_dataset(X, y, metadata)

    failed_checks = [result for result in results if result["check_status"] == "FAIL"]

    assert len(failed_checks) == 0