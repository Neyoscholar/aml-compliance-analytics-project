from pathlib import Path
import json

import joblib
import pandas as pd

from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    roc_auc_score,
    confusion_matrix,
    classification_report,
)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

from src.extract_features import extract_customer_aml_features
from src.clean_validate_features import (
    clean_customer_aml_features,
    validate_customer_aml_features,
)
from src.prepare_model_dataset import create_model_training_dataset


PROJECT_ROOT = Path(__file__).resolve().parents[1]
OUTPUTS_DIR = PROJECT_ROOT / "outputs"

MODEL_PATH = OUTPUTS_DIR / "aml_logistic_regression_model.joblib"
METRICS_PATH = OUTPUTS_DIR / "aml_model_metrics.json"
PREDICTIONS_PATH = OUTPUTS_DIR / "aml_test_predictions.csv"


def train_test_split_data(X, y, metadata):
    """
    Split the modeling dataset into training and test sets.

    Why:
    We train the model on one part of the data and test it on unseen data.
    This helps us check whether the model generalizes.
    """

    X_train, X_test, y_train, y_test, meta_train, meta_test = train_test_split(
        X,
        y,
        metadata,
        test_size=0.33,
        random_state=42,
        stratify=y,
    )

    return X_train, X_test, y_train, y_test, meta_train, meta_test


def build_model():
    """
    Build a simple Logistic Regression model pipeline.

    Why Logistic Regression:
    It is a good first model for compliance/risk analytics because it is easier
    to explain than many black-box models.
    """

    model = Pipeline(
        steps=[
            ("scaler", StandardScaler()),
            (
                "classifier",
                LogisticRegression(
                    max_iter=1000,
                    class_weight="balanced",
                    random_state=42,
                ),
            ),
        ]
    )

    return model


def evaluate_model(model, X_test, y_test):
    """
    Evaluate the trained model on test data.
    """

    y_pred = model.predict(X_test)
    y_prob = model.predict_proba(X_test)[:, 1]

    metrics = {
        "accuracy": accuracy_score(y_test, y_pred),
        "precision": precision_score(y_test, y_pred, zero_division=0),
        "recall": recall_score(y_test, y_pred, zero_division=0),
        "f1_score": f1_score(y_test, y_pred, zero_division=0),
        "confusion_matrix": confusion_matrix(y_test, y_pred).tolist(),
    }

    if y_test.nunique() > 1:
        metrics["roc_auc"] = roc_auc_score(y_test, y_prob)
    else:
        metrics["roc_auc"] = None

    report = classification_report(
        y_test,
        y_pred,
        zero_division=0,
        output_dict=True,
    )

    metrics["classification_report"] = report

    return metrics, y_pred, y_prob


def save_outputs(model, metrics, test_predictions):
    """
    Save model, metrics, and test predictions.

    Why:
    In industrial model development, we save artifacts so the work is
    reproducible and reviewable.
    """

    OUTPUTS_DIR.mkdir(exist_ok=True)

    joblib.dump(model, MODEL_PATH)

    with open(METRICS_PATH, "w", encoding="utf-8") as file:
        json.dump(metrics, file, indent=4)

    test_predictions.to_csv(PREDICTIONS_PATH, index=False)


def main():
    print("Extracting customer AML features from SQL Server...")
    raw_df = extract_customer_aml_features()

    print("Cleaning feature data...")
    clean_df = clean_customer_aml_features(raw_df)

    print("Validating cleaned feature data...")
    validation_results = validate_customer_aml_features(clean_df)
    validation_df = pd.DataFrame(validation_results)

    failed_checks = validation_df[validation_df["check_status"] == "FAIL"]

    if not failed_checks.empty:
        print(validation_df)
        raise ValueError("Feature validation failed. Cannot train model.")

    print("Creating model training dataset...")
    X, y, metadata, model_dataset = create_model_training_dataset(clean_df)

    print("Splitting data into training and test sets...")
    X_train, X_test, y_train, y_test, meta_train, meta_test = train_test_split_data(
        X,
        y,
        metadata,
    )

    print("Building Logistic Regression model...")
    model = build_model()

    print("Training model...")
    model.fit(X_train, y_train)

    print("Evaluating model...")
    metrics, y_pred, y_prob = evaluate_model(model, X_test, y_test)

    test_predictions = meta_test.copy()
    test_predictions["actual_confirmed_suspicious"] = y_test.values
    test_predictions["predicted_confirmed_suspicious"] = y_pred
    test_predictions["predicted_suspicious_probability"] = y_prob

    print("\nModel evaluation metrics:")
    for key, value in metrics.items():
        if key != "classification_report":
            print(f"{key}: {value}")

    print("\nTest predictions:")
    print(test_predictions)

    save_outputs(model, metrics, test_predictions)

    print("\nModel training completed successfully.")
    print(f"Model saved to: {MODEL_PATH}")
    print(f"Metrics saved to: {METRICS_PATH}")
    print(f"Test predictions saved to: {PREDICTIONS_PATH}")

    print("\nTraining data shape:")
    print(f"X_train: {X_train.shape}")
    print(f"X_test: {X_test.shape}")
    print(f"y_train: {y_train.shape}")
    print(f"y_test: {y_test.shape}")


if __name__ == "__main__":
    main()