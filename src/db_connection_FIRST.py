import os
from urllib.parse import quote_plus

from dotenv import load_dotenv
from sqlalchemy import create_engine


load_dotenv()

DB_SERVER = os.getenv("DB_SERVER")
DB_NAME = os.getenv("DB_NAME")
DB_DRIVER = os.getenv("DB_DRIVER")


def get_sql_server_engine():
    """
    Create a SQL Server connection engine using Windows Authentication.

    This engine will be reused by other Python scripts to read from and
    write to SQL Server.
    """

    if not DB_SERVER or not DB_NAME or not DB_DRIVER:
        raise ValueError(
            "Missing database connection settings. Check DB_SERVER, DB_NAME, and DB_DRIVER in .env"
        )

    odbc_connection = (
        f"DRIVER={{{DB_DRIVER}}};"
        f"SERVER={DB_SERVER};"
        f"DATABASE={DB_NAME};"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;"
    )

    connection_url = quote_plus(odbc_connection)

    engine = create_engine(f"mssql+pyodbc:///?odbc_connect={connection_url}")

    return engine