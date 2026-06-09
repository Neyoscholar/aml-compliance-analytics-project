from pathlib import Path
import json

import joblib
import pandas as pd

from src.db_connection import get_sql_server_engine
from src.extract_features import extract_customer_aml_features
from src.clean_validate_features import (
    clean_customer_aml_features,
    validate_customer_aml_features,
)
from src.prepare_model_dataset import create_model_training_dataset


PROJECT_ROOT = Path(__file__).resolve().parents[1]
OUTPUTS_DIR = PROJECT_ROOT / "outputs"

MODEL_PATH = OUTPUTS_DIR / "aml_logistic_regression_model.joblib"
FEATURE_COLUMNS_PATH = OUTPUTS_DIR / "model_feature_columns.json"
CUSTOMER_SCORES_CSV_PATH = OUTPUTS_DIR / "customer_aml_risk_scores.csv"

SQL_SCHEMA = "analytics"
SQL_TABLE = "customer_aml_risk_scores"


def load_model():
    """
    Load the trained AML model from the outputs folder.

    Why:
    In production-style workflows, scoring should reuse the saved model
    instead of retraining the model every time.
    """

    if not MODEL_PATH.exists():
        raise FileNotFoundError(
            f"Model file not found: {MODEL_PATH}. Run Step 11 training first."
        )

    model = joblib.load(MODEL_PATH)
    return model


def load_feature_columns():
    """
    Load the feature column list used during training.

    Why:
    The scoring dataset must have the same columns as the training dataset.
    This prevents errors when dummy variables are created.
    """

    if not FEATURE_COLUMNS_PATH.exists():
        raise FileNotFoundError(
            f"Feature columns file not found: {FEATURE_COLUMNS_PATH}. Run Step 10 first."
        )

    with open(FEATURE_COLUMNS_PATH, "r", encoding="utf-8") as file:
        feature_info = json.load(file)

    return feature_info["final_encoded_feature_columns"]


def align_scoring_features(X: pd.DataFrame, training_feature_columns: list) -> pd.DataFrame:
    """
    Align scoring features to match the exact training feature columns.

    Why:
    If a category appears during training but is missing during scoring,
    or appears during scoring but was not in training, the model can fail.
    This function keeps only the training columns and fills missing ones with 0.
    """

    X_aligned = X.copy()

    for col in training_feature_columns:
        if col not in X_aligned.columns:
            X_aligned[col] = 0

    X_aligned = X_aligned[training_feature_columns]

    return X_aligned


def assign_risk_band(score: float) -> str:
    """
    Convert model probability into business-friendly risk band.
    """

    if score >= 0.70:
        return "High"
    elif score >= 0.40:
        return "Medium"
    else:
        return "Low"


def score_all_customers():
    """
    Score all customers using the trained AML model.
    """

    print("Extracting customer AML features from SQL Server...")
    raw_df = extract_customer_aml_features()

    print("Cleaning feature data...")
    clean_df = clean_customer_aml_features(raw_df)

    print("Validating feature data...")
    validation_results = validate_customer_aml_features(clean_df)
    validation_df = pd.DataFrame(validation_results)

    failed_checks = validation_df[validation_df["check_status"] == "FAIL"]

    if not failed_checks.empty:
        print(validation_df)
        raise ValueError("Feature validation failed. Cannot score customers.")

    print("Creating scoring dataset...")
    X, y, metadata, model_dataset = create_model_training_dataset(clean_df)

    print("Loading trained model...")
    model = load_model()

    print("Loading training feature columns...")
    training_feature_columns = load_feature_columns()

    print("Aligning scoring features with training features...")
    X_aligned = align_scoring_features(X, training_feature_columns)

    print("Scoring all customers...")
    risk_scores = model.predict_proba(X_aligned)[:, 1]
    predicted_labels = model.predict(X_aligned)

    scores_df = metadata.copy()

    scores_df["aml_risk_score"] = risk_scores
    scores_df["aml_risk_band"] = scores_df["aml_risk_score"].apply(assign_risk_band)
    scores_df["predicted_confirmed_suspicious"] = predicted_labels
    scores_df["actual_confirmed_suspicious"] = y.values

    scores_df["model_name"] = "logistic_regression"
    scores_df["model_version"] = "v1"
    scores_df["score_timestamp"] = pd.Timestamp.now()

    final_columns = [
        "customer_id",
        "full_name",
        "occupation",
        "customer_status",
        "onboarding_date",
        "feature_snapshot_date",
        "aml_risk_score",
        "aml_risk_band",
        "predicted_confirmed_suspicious",
        "actual_confirmed_suspicious",
        "model_name",
        "model_version",
        "score_timestamp",
    ]

    scores_df = scores_df[final_columns]

    return scores_df


def save_scores_to_sql(scores_df: pd.DataFrame):
    """
    Save customer AML risk scores back to SQL Server.

    Why:
    The model output should be available in the database for dashboards,
    reporting, audit review, and downstream analytics.
    """

    engine = get_sql_server_engine()

    scores_df.to_sql(
        name=SQL_TABLE,
        con=engine,
        schema=SQL_SCHEMA,
        if_exists="replace",
        index=False,
    )


def save_scores_to_csv(scores_df: pd.DataFrame):
    """
    Save a local CSV copy of the customer scores.
    """

    OUTPUTS_DIR.mkdir(exist_ok=True)
    scores_df.to_csv(CUSTOMER_SCORES_CSV_PATH, index=False)


def main():
    scores_df = score_all_customers()

    print("\nCustomer AML risk scores preview:")
    print(scores_df.sort_values("aml_risk_score", ascending=False))

    print("\nSaving scores to SQL Server...")
    save_scores_to_sql(scores_df)

    print("Saving scores to local CSV...")
    save_scores_to_csv(scores_df)

    print("\nCustomer scoring completed successfully.")
    print(f"Rows scored: {scores_df.shape[0]}")
    print(f"Columns saved: {scores_df.shape[1]}")
    print(f"SQL table created/updated: {SQL_SCHEMA}.{SQL_TABLE}")
    print(f"CSV saved to: {CUSTOMER_SCORES_CSV_PATH}")


if __name__ == "__main__":
    main()