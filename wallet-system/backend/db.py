# db.py — Database connection helper using mysql-connector-python

import mysql.connector
from config import DB_HOST, DB_USER, DB_PASSWORD, DB_NAME, DB_PORT


def get_connection():
    """
    Returns a new MySQL connection using credentials from config.py.
    Raises mysql.connector.Error on failure.
    """
    conn = mysql.connector.connect(
        host=DB_HOST,
        user=DB_USER,
        password=DB_PASSWORD,
        database=DB_NAME,
        port=DB_PORT,
        autocommit=False,          # explicit transaction control
        charset="utf8mb4",
        collation="utf8mb4_unicode_ci",
    )
    return conn
