import os
from pathlib import Path
from urllib.parse import quote_plus

from dotenv import load_dotenv
from sqlalchemy import create_engine


PROJECT_ROOT = Path(__file__).resolve().parents[1]
ENV_PATH = PROJECT_ROOT / ".env"

load_dotenv(ENV_PATH)

DB_SERVER = os.getenv("DB_SERVER")
DB_NAME = os.getenv("DB_NAME")
DB_DRIVER = os.getenv("DB_DRIVER")


def get_sql_server_engine():
    """
    Create a SQL Server connection engine using Windows Authentication.

    This version loads the .env file from the project root so it works
    even when the script is executed by Windows Task Scheduler.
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