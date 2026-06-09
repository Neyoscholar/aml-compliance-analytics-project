from pathlib import Path
import json

import pandas as pd

from src.extract_features import extract_customer_aml_features


PROJECT_ROOT = Path(__file__).resolve().parents[1]
OUTPUTS_DIR = PROJECT_ROOT / "outputs"
VALIDATION_REPORT_PATH = OUTPUTS_DIR / "feature_validation_report.json"


REQUIRED_COLUMNS = [
    "customer_id",
    "full_name",
    "country_code",
    "customer_segment",
    "occupation",
    "kyc_risk_rating",
    "customer_status",
    "onboarding_date",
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
    "total_alerts",
    "has_open_alert",
    "confirmed_suspicious",
    "feature_snapshot_date",
]


NUMERIC_COLUMNS = [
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
    "total_alerts",
    "has_open_alert",
    "confirmed_suspicious",
]


CATEGORICAL_COLUMNS = [
    "country_code",
    "customer_segment",
    "occupation",
    "kyc_risk_rating",
    "customer_status",
]


DATE_COLUMNS = [
    "onboarding_date",
    "feature_snapshot_date",
]


RATIO_COLUMNS = [
    "cash_transaction_ratio",
    "international_transaction_ratio",
    "large_transaction_ratio",
]


def clean_customer_aml_features(df: pd.DataFrame) -> pd.DataFrame:
    """
    Clean the extracted AML feature table before modeling.

    Why:
    SQL created the feature table, but Python modeling requires clean
    datatypes, no unexpected missing values, and consistent feature columns.
    """

    df = df.copy()

    # Convert date columns to proper pandas datetime format.
    for col in DATE_COLUMNS:
        df[col] = pd.to_datetime(df[col], errors="coerce")

    # Convert numeric columns safely.
    for col in NUMERIC_COLUMNS:
        df[col] = pd.to_numeric(df[col], errors="coerce")

    # Fill missing numeric values with zero.
    for col in NUMERIC_COLUMNS:
        df[col] = df[col].fillna(0)

    # Fill missing categorical values with "Unknown".
    for col in CATEGORICAL_COLUMNS:
        df[col] = df[col].fillna("Unknown")

    # Target variable should be integer 0 or 1.
    df["confirmed_suspicious"] = df["confirmed_suspicious"].astype(int)

    # Binary alert flag should be integer 0 or 1.
    df["has_open_alert"] = df["has_open_alert"].astype(int)

    return df


def add_validation_result(results, check_name, failed_count, notes):
    """
    Store one validation check result.
    """
    results.append(
        {
            "check_name": check_name,
            "check_status": "PASS" if failed_count == 0 else "FAIL",
            "failed_row_count": int(failed_count),
            "notes": notes,
        }
    )


def validate_customer_aml_features(df: pd.DataFrame) -> list:
    """
    Validate the cleaned customer AML feature table.

    Returns:
        A list of validation check results.
    """

    results = []

    # Check 1: DataFrame should not be empty.
    add_validation_result(
        results=results,
        check_name="dataframe_not_empty",
        failed_count=1 if df.empty else 0,
        notes="Extracted feature dataset should not be empty.",
    )

    # Check 2: All required columns should exist.
    missing_columns = [col for col in REQUIRED_COLUMNS if col not in df.columns]
    add_validation_result(
        results=results,
        check_name="required_columns_exist",
        failed_count=len(missing_columns),
        notes=f"Missing columns: {missing_columns}",
    )

    # Stop deeper checks if required columns are missing.
    if missing_columns:
        return results

    # Check 3: No missing customer_id.
    add_validation_result(
        results=results,
        check_name="no_missing_customer_id",
        failed_count=df["customer_id"].isna().sum(),
        notes="customer_id should never be missing.",
    )

    # Check 4: No duplicate customer_id.
    duplicate_count = df["customer_id"].duplicated().sum()
    add_validation_result(
        results=results,
        check_name="no_duplicate_customer_id",
        failed_count=duplicate_count,
        notes="Each customer should appear only once in the model-ready table.",
    )

    # Check 5: Numeric columns should not contain missing values.
    numeric_missing_count = df[NUMERIC_COLUMNS].isna().sum().sum()
    add_validation_result(
        results=results,
        check_name="no_missing_numeric_features",
        failed_count=numeric_missing_count,
        notes="Numeric model features should not contain missing values.",
    )

    # Check 6: Important categorical columns should not be missing.
    categorical_missing_count = df[CATEGORICAL_COLUMNS].isna().sum().sum()
    add_validation_result(
        results=results,
        check_name="no_missing_categorical_features",
        failed_count=categorical_missing_count,
        notes="Categorical business fields should not contain missing values.",
    )

    # Check 7: Ratio columns should be between 0 and 1.
    invalid_ratio_count = 0

    for col in RATIO_COLUMNS:
        invalid_ratio_count += ((df[col] < 0) | (df[col] > 1)).sum()

    add_validation_result(
        results=results,
        check_name="valid_ratio_features_between_0_and_1",
        failed_count=invalid_ratio_count,
        notes="Ratio features must be between 0 and 1.",
    )

    # Check 8: Count features should not be negative.
    count_columns = [
        "total_transactions",
        "cash_transaction_count",
        "international_transaction_count",
        "large_transaction_count",
        "near_threshold_cash_count",
        "international_wire_count",
        "unique_counterparty_country_count",
        "total_alerts",
    ]

    negative_count_features = 0

    for col in count_columns:
        negative_count_features += (df[col] < 0).sum()

    add_validation_result(
        results=results,
        check_name="non_negative_count_features",
        failed_count=negative_count_features,
        notes="Count-based features should not be negative.",
    )

    # Check 9: Amount features should not be negative.
    amount_columns = [
        "total_transaction_amount",
        "avg_transaction_amount",
        "max_transaction_amount",
    ]

    negative_amount_features = 0

    for col in amount_columns:
        negative_amount_features += (df[col] < 0).sum()

    add_validation_result(
        results=results,
        check_name="non_negative_amount_features",
        failed_count=negative_amount_features,
        notes="Amount-based features should not be negative in this project.",
    )

    # Check 10: Target variable should contain only 0 and 1.
    invalid_target_count = (~df["confirmed_suspicious"].isin([0, 1])).sum()

    add_validation_result(
        results=results,
        check_name="valid_confirmed_suspicious_target",
        failed_count=invalid_target_count,
        notes="Target variable confirmed_suspicious should only contain 0 or 1.",
    )

    return results


def save_validation_report(validation_results: list) -> None:
    """
    Save validation results as a JSON file.

    Why:
    This creates an audit-friendly output showing whether the Python
    model input data passed validation.
    """

    OUTPUTS_DIR.mkdir(exist_ok=True)

    with open(VALIDATION_REPORT_PATH, "w", encoding="utf-8") as file:
        json.dump(validation_results, file, indent=4)


def main():
    print("Extracting customer AML features from SQL Server...")
    raw_df = extract_customer_aml_features()

    print("Cleaning extracted feature data...")
    clean_df = clean_customer_aml_features(raw_df)

    print("Validating cleaned feature data...")
    validation_results = validate_customer_aml_features(clean_df)

    validation_df = pd.DataFrame(validation_results)

    print("\nPython feature validation results:")
    print(validation_df)

    save_validation_report(validation_results)

    print(f"\nValidation report saved to: {VALIDATION_REPORT_PATH}")

    failed_checks = validation_df[validation_df["check_status"] == "FAIL"]

    if not failed_checks.empty:
        raise ValueError("One or more feature validation checks failed.")

    print("\nAll Python feature validation checks passed.")
    print(f"Cleaned data shape: {clean_df.shape}")


if __name__ == "__main__":
    main()