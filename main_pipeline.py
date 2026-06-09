from pathlib import Path
import logging
import traceback
from datetime import datetime

import pandas as pd
from sqlalchemy import text

from src.db_connection import get_sql_server_engine
from src.extract_features import extract_customer_aml_features
from src.clean_validate_features import (
    clean_customer_aml_features,
    validate_customer_aml_features,
    save_validation_report,
)
from src.prepare_model_dataset import (
    create_model_training_dataset,
    validate_model_training_dataset,
    save_model_outputs,
)
from src.train_aml_model import (
    train_test_split_data,
    build_model,
    evaluate_model,
    save_outputs,
)
from src.score_customers import (
    score_all_customers,
    save_scores_to_sql,
    save_scores_to_csv,
)


PROJECT_ROOT = Path(__file__).resolve().parent
LOGS_DIR = PROJECT_ROOT / "logs"
LOG_FILE_PATH = LOGS_DIR / "main_pipeline.log"

PIPELINE_NAME = "aml_compliance_model_pipeline"


def setup_logging():
    """
    Set up logging for the pipeline.

    Why:
    In industrial projects, we need logs so we can understand what happened
    when a scheduled job runs successfully or fails.
    """

    LOGS_DIR.mkdir(exist_ok=True)

    logging.basicConfig(
        filename=LOG_FILE_PATH,
        level=logging.INFO,
        format="%(asctime)s | %(levelname)s | %(message)s",
    )

    console_handler = logging.StreamHandler()
    console_handler.setLevel(logging.INFO)
    console_format = logging.Formatter("%(asctime)s | %(levelname)s | %(message)s")
    console_handler.setFormatter(console_format)

    logging.getLogger().addHandler(console_handler)


def start_pipeline_log():
    """
    Insert a new pipeline run into audit.pipeline_run_log.

    Why:
    This gives us a database audit trail showing when the pipeline started.
    """

    engine = get_sql_server_engine()

    with engine.begin() as conn:
        run_id = conn.execute(
            text(
                """
                INSERT INTO audit.pipeline_run_log (
                    pipeline_name,
                    run_start_time,
                    run_status,
                    rows_processed,
                    error_message
                )
                OUTPUT INSERTED.run_id
                VALUES (
                    :pipeline_name,
                    :run_start_time,
                    :run_status,
                    :rows_processed,
                    :error_message
                );
                """
            ),
            {
                "pipeline_name": PIPELINE_NAME,
                "run_start_time": datetime.now(),
                "run_status": "RUNNING",
                "rows_processed": None,
                "error_message": None,
            },
        ).scalar()

    return run_id


def finish_pipeline_log(run_id, status, rows_processed=None, error_message=None):
    """
    Update the pipeline run record after success or failure.
    """

    engine = get_sql_server_engine()

    with engine.begin() as conn:
        conn.execute(
            text(
                """
                UPDATE audit.pipeline_run_log
                SET
                    run_end_time = :run_end_time,
                    run_status = :run_status,
                    rows_processed = :rows_processed,
                    error_message = :error_message
                WHERE run_id = :run_id;
                """
            ),
            {
                "run_end_time": datetime.now(),
                "run_status": status,
                "rows_processed": rows_processed,
                "error_message": error_message,
                "run_id": run_id,
            },
        )


def run_pipeline():
    """
    Run the full AML compliance model pipeline from extraction to scoring.
    """

    setup_logging()

    logging.info("Starting AML compliance model pipeline.")
    run_id = start_pipeline_log()

    rows_processed = 0

    try:
        # 1. Extract data
        logging.info("Extracting customer AML features from SQL Server.")
        raw_df = extract_customer_aml_features()
        logging.info(f"Raw feature data extracted. Shape: {raw_df.shape}")

        # 2. Clean data
        logging.info("Cleaning customer AML feature data.")
        clean_df = clean_customer_aml_features(raw_df)
        logging.info(f"Cleaned feature data shape: {clean_df.shape}")

        # 3. Validate feature data
        logging.info("Validating cleaned feature data.")
        validation_results = validate_customer_aml_features(clean_df)
        validation_df = pd.DataFrame(validation_results)

        logging.info("Saving validation report.")
        save_validation_report(validation_results)

        failed_feature_checks = validation_df[
            validation_df["check_status"] == "FAIL"
        ]

        if not failed_feature_checks.empty:
            logging.error("Feature validation failed.")
            logging.error(failed_feature_checks.to_string())
            raise ValueError("Feature validation failed. Pipeline stopped.")

        logging.info("Feature validation passed.")

        # 4. Create model training dataset
        logging.info("Creating model training dataset.")
        X, y, metadata, model_dataset = create_model_training_dataset(clean_df)
        logging.info(f"X shape: {X.shape}")
        logging.info(f"y shape: {y.shape}")
        logging.info(f"metadata shape: {metadata.shape}")

        # 5. Validate model dataset
        logging.info("Validating model training dataset.")
        model_validation_results = validate_model_training_dataset(X, y, metadata)
        model_validation_df = pd.DataFrame(model_validation_results)

        failed_model_checks = model_validation_df[
            model_validation_df["check_status"] == "FAIL"
        ]

        if not failed_model_checks.empty:
            logging.error("Model dataset validation failed.")
            logging.error(failed_model_checks.to_string())
            raise ValueError("Model dataset validation failed. Pipeline stopped.")

        logging.info("Model dataset validation passed.")

        # 6. Save model dataset and feature columns
        logging.info("Saving model training dataset and feature columns.")
        save_model_outputs(model_dataset, list(X.columns))

        # 7. Split data
        logging.info("Splitting data into train and test sets.")
        X_train, X_test, y_train, y_test, meta_train, meta_test = train_test_split_data(
            X,
            y,
            metadata,
        )

        logging.info(f"X_train shape: {X_train.shape}")
        logging.info(f"X_test shape: {X_test.shape}")

        # 8. Train model
        logging.info("Building Logistic Regression model.")
        model = build_model()

        logging.info("Training model.")
        model.fit(X_train, y_train)

        # 9. Evaluate model
        logging.info("Evaluating model.")
        metrics, y_pred, y_prob = evaluate_model(model, X_test, y_test)

        test_predictions = meta_test.copy()
        test_predictions["actual_confirmed_suspicious"] = y_test.values
        test_predictions["predicted_confirmed_suspicious"] = y_pred
        test_predictions["predicted_suspicious_probability"] = y_prob

        logging.info(f"Model metrics: {metrics}")

        # 10. Save model, metrics, and test predictions
        logging.info("Saving model artifacts, metrics, and test predictions.")
        save_outputs(model, metrics, test_predictions)

        # 11. Score all customers using saved model
        logging.info("Scoring all customers.")
        scores_df = score_all_customers()

        # 12. Save scores to SQL Server and CSV
        logging.info("Saving customer risk scores to SQL Server.")
        save_scores_to_sql(scores_df)

        logging.info("Saving customer risk scores to CSV.")
        save_scores_to_csv(scores_df)

        rows_processed = scores_df.shape[0]

        # 13. Finish pipeline log
        finish_pipeline_log(
            run_id=run_id,
            status="SUCCESS",
            rows_processed=rows_processed,
            error_message=None,
        )

        logging.info("AML compliance model pipeline completed successfully.")
        logging.info(f"Rows scored: {rows_processed}")

        print("\nPipeline completed successfully.")
        print(f"Rows scored: {rows_processed}")
        print("SQL output table: analytics.customer_aml_risk_scores")
        print(f"Log file: {LOG_FILE_PATH}")

    except Exception as error:
        error_details = traceback.format_exc()

        logging.error("Pipeline failed.")
        logging.error(error_details)

        finish_pipeline_log(
            run_id=run_id,
            status="FAILED",
            rows_processed=rows_processed,
            error_message=str(error),
        )

        print("\nPipeline failed.")
        print(str(error))
        print(f"Check log file: {LOG_FILE_PATH}")

        raise


if __name__ == "__main__":
    run_pipeline()