import pandas as pd

from src.db_connection import get_sql_server_engine


def main():
    engine = get_sql_server_engine()

    query = """
    SELECT TOP 5
        customer_id,
        full_name,
        customer_segment,
        kyc_risk_rating,
        total_transactions,
        total_transaction_amount,
        confirmed_suspicious
    FROM analytics.customer_aml_features
    ORDER BY customer_id;
    """

    df = pd.read_sql(query, engine)

    print("Connection successful.")
    print("Preview of AML feature table:")
    print(df)


if __name__ == "__main__":
    main()