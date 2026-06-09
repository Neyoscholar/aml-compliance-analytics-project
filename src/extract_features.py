from pathlib import Path

import pandas as pd

from src.db_connection import get_sql_server_engine


PROJECT_ROOT = Path(__file__).resolve().parents[1]
SQL_FILE_PATH = PROJECT_ROOT / "sql" / "05_select_customer_aml_features_for_modeling.sql"


def read_sql_file(file_path: Path) -> str:
    """
    Read a SQL file and return the SQL query as text.

    Why:
    In industrial projects, SQL logic is often stored in .sql files
    instead of being hard-coded inside Python scripts.
    """
    if not file_path.exists():
        raise FileNotFoundError(f"SQL file not found: {file_path}")

    query = file_path.read_text(encoding="utf-8")

    # Remove SQL Server batch separator because pandas/SQLAlchemy does not need GO
    #query = query.replace("GO", "")
    query = query.replace("\nGO", "")
    query = query.replace("GO\n", "")
    query = query.replace("GO", "")

    return query


def extract_customer_aml_features() -> pd.DataFrame:
    """
    Extract the customer-level AML feature table from SQL Server.

    Returns:
        pandas DataFrame containing one row per customer.
    """
    engine = get_sql_server_engine()
    query = read_sql_file(SQL_FILE_PATH)

    df = pd.read_sql(query, engine)

    if df.empty:
        raise ValueError("The extracted AML feature table is empty.")

    return df


def main():
    """
    Run a quick extraction test from the command line.
    """
    df = extract_customer_aml_features()

    print("Customer AML feature extraction successful.")
    print(f"Rows extracted: {df.shape[0]}")
    print(f"Columns extracted: {df.shape[1]}")
    print("\nColumn names:")
    print(list(df.columns))

    print("\nPreview:")
    print(df.head())


if __name__ == "__main__":
    main()