import pandas as pd

from src.score_customers import assign_risk_band, align_scoring_features


def test_assign_risk_band_high():
    assert assign_risk_band(0.80) == "High"


def test_assign_risk_band_medium():
    assert assign_risk_band(0.50) == "Medium"


def test_assign_risk_band_low():
    assert assign_risk_band(0.20) == "Low"


def test_align_scoring_features_adds_missing_training_columns():
    X_scoring = pd.DataFrame(
        {
            "total_transactions": [3, 5],
            "cash_transaction_count": [1, 2],
        }
    )

    training_columns = [
        "total_transactions",
        "cash_transaction_count",
        "international_transaction_count",
    ]

    X_aligned = align_scoring_features(X_scoring, training_columns)

    assert list(X_aligned.columns) == training_columns
    assert "international_transaction_count" in X_aligned.columns
    assert X_aligned["international_transaction_count"].sum() == 0


def test_align_scoring_features_removes_extra_columns():
    X_scoring = pd.DataFrame(
        {
            "total_transactions": [3, 5],
            "cash_transaction_count": [1, 2],
            "extra_column_not_used_in_training": [99, 100],
        }
    )

    training_columns = [
        "total_transactions",
        "cash_transaction_count",
    ]

    X_aligned = align_scoring_features(X_scoring, training_columns)

    assert list(X_aligned.columns) == training_columns
    assert "extra_column_not_used_in_training" not in X_aligned.columns