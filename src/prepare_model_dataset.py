from pathlib import Path
import json

import pandas as pd

from src.extract_features import extract_customer_aml_features
from src.clean_validate_features import (
    clean_customer_aml_features,
    validate_customer_aml_features,
)


PROJECT_ROOT = Path(__file__).resolve().parents[1]
OUTPUTS_DIR = PROJECT_ROOT / "outputs"

MODEL_DATASET_PATH = OUTPUTS_DIR / "model_training_dataset.csv"
MODEL_FEATURE_COLUMNS_PATH = OUTPUTS_DIR / "model_feature_columns.json"


TARGET_COLUMN = "confirmed_suspicious"


NUMERIC_MODEL_FEATURES = [
    "customer_tenure_days",
    "total_transactions",
    "total_transaction_amount",
    "avg_transaction_amount",
    "max_transaction_amount",
    "cash_transaction_count",
    "international_transaction_count",
    "large_transaction_count",
    "near_threshold_cash_count",
    "international_wire_count",
    "unique_counterparty_country_count",
    "cash_transaction_ratio",
    "international_transaction_ratio",
    "large_transaction_ratio",
]


CATEGORICAL_MODEL_FEATURES = [
    "country_code",
    "customer_segment",
    "kyc_risk_rating",
]


METADATA_COLUMNS = [
    "customer_id",
    "full_name",
    "occupation",
    "customer_status",
    "onboarding_date",
    "feature_snapshot_date",
]


EXCLUDED_LEAKAGE_COLUMNS = [
    "total_alerts",
    "has_open_alert",
]


def create_model_training_dataset(df: pd.DataFrame):
    """
    Create model-ready X, y, and metadata datasets.

    Why:
    Machine learning models require numeric input features.
    This function separates model features, target variable, and customer metadata.
    """

    df = df.copy()

    required_columns = (
        METADATA_COLUMNS
        + NUMERIC_MODEL_FEATURES
        + CATEGORICAL_MODEL_FEATURES
        + [TARGET_COLUMN]
    )

    missing_columns = [col for col in required_columns if col not in df.columns]

    if missing_columns:
        raise ValueError(f"Missing required columns for modeling: {missing_columns}")

    # Keep customer details separately.
    metadata = df[METADATA_COLUMNS].copy()

    # Numeric features.
    X_numeric = df[NUMERIC_MODEL_FEATURES].copy()

    # Categorical features converted to dummy/indicator variables.
    X_categorical = pd.get_dummies(
        df[CATEGORICAL_MODEL_FEATURES],
        columns=CATEGORICAL_MODEL_FEATURES,
        drop_first=False,
        dtype=int,
    )

    # Final model feature matrix.
    X = pd.concat([X_numeric, X_categorical], axis=1)

    # Target variable.
    y = df[TARGET_COLUMN].astype(int)

    # Final model training dataset for saving.
    model_dataset = pd.concat(
        [
            metadata.reset_index(drop=True),
            X.reset_index(drop=True),
            y.reset_index(drop=True),
        ],
        axis=1,
    )

    return X, y, metadata, model_dataset


def validate_model_training_dataset(X: pd.DataFrame, y: pd.Series, metadata: pd.DataFrame):
    """
    Validate the final model training dataset before model training.
    """

    validation_results = []

    def add_result(check_name, failed_count, notes):
        validation_results.append(
            {
                "check_name": check_name,
                "check_status": "PASS" if failed_count == 0 else "FAIL",
                "failed_row_count": int(failed_count),
                "notes": notes,
            }
        )

    add_result(
        check_name="same_number_of_rows_in_X_y_metadata",
        failed_count=0 if len(X) == len(y) == len(metadata) else 1,
        notes="X, y, and metadata must have the same number of rows.",
    )

    add_result(
        check_name="model_features_not_empty",
        failed_count=1 if X.empty else 0,
        notes="Model feature matrix X should not be empty.",
    )

    add_result(
        check_name="target_not_empty",
        failed_count=1 if y.empty else 0,
        notes="Target vector y should not be empty.",
    )

    add_result(
        check_name="no_missing_model_features",
        failed_count=X.isna().sum().sum(),
        notes="Model features should not contain missing values.",
    )

    add_result(
        check_name="target_only_0_or_1",
        failed_count=(~y.isin([0, 1])).sum(),
        notes="Target variable should contain only 0 or 1.",
    )

    add_result(
        check_name="target_has_at_least_two_classes",
        failed_count=0 if y.nunique() >= 2 else 1,
        notes="Classification model requires both suspicious and non-suspicious examples.",
    )

    add_result(
        check_name="no_duplicate_customer_id_in_metadata",
        failed_count=metadata["customer_id"].duplicated().sum(),
        notes="Each customer should appear once in the model training dataset.",
    )

    return validation_results


def save_model_outputs(model_dataset: pd.DataFrame, feature_columns: list):
    """
    Save the model-ready dataset and feature column list.
    """

    OUTPUTS_DIR.mkdir(exist_ok=True)

    model_dataset.to_csv(MODEL_DATASET_PATH, index=False)

    feature_info = {
        "target_column": TARGET_COLUMN,
        "numeric_model_features": NUMERIC_MODEL_FEATURES,
        "categorical_model_features": CATEGORICAL_MODEL_FEATURES,
        "final_encoded_feature_columns": feature_columns,
        "excluded_leakage_columns": EXCLUDED_LEAKAGE_COLUMNS,
    }

    with open(MODEL_FEATURE_COLUMNS_PATH, "w", encoding="utf-8") as file:
        json.dump(feature_info, file, indent=4)


def main():
    print("Extracting customer AML features from SQL Server...")
    raw_df = extract_customer_aml_features()

    print("Cleaning feature data...")
    clean_df = clean_customer_aml_features(raw_df)

    print("Validating cleaned feature data...")
    feature_validation_results = validate_customer_aml_features(clean_df)
    feature_validation_df = pd.DataFrame(feature_validation_results)

    failed_feature_checks = feature_validation_df[
        feature_validation_df["check_status"] == "FAIL"
    ]

    if not failed_feature_checks.empty:
        print(feature_validation_df)
        raise ValueError("Feature validation failed. Cannot prepare model dataset.")

    print("Creating model training dataset...")
    X, y, metadata, model_dataset = create_model_training_dataset(clean_df)

    print("Validating model training dataset...")
    model_validation_results = validate_model_training_dataset(X, y, metadata)
    model_validation_df = pd.DataFrame(model_validation_results)

    print("\nModel dataset validation results:")
    print(model_validation_df)

    failed_model_checks = model_validation_df[
        model_validation_df["check_status"] == "FAIL"
    ]

    if not failed_model_checks.empty:
        raise ValueError("Model dataset validation failed.")

    save_model_outputs(model_dataset, list(X.columns))

    print("\nModel training dataset created successfully.")
    print(f"X shape: {X.shape}")
    print(f"y shape: {y.shape}")
    print(f"Metadata shape: {metadata.shape}")

    print("\nTarget distribution:")
    print(y.value_counts().rename_axis("confirmed_suspicious").reset_index(name="count"))

    print(f"\nSaved model training dataset to: {MODEL_DATASET_PATH}")
    print(f"Saved model feature columns to: {MODEL_FEATURE_COLUMNS_PATH}")

    print("\nFinal model feature columns:")
    for col in X.columns:
        print(f"- {col}")


if __name__ == "__main__":
    main()