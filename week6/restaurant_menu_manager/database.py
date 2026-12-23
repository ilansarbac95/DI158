"""Connection to PostgreSQL. The settings come from environment variables, so that no
password is written in the code: DB_NAME, DB_USER, DB_PASSWORD, DB_HOST and DB_PORT."""

import os
from contextlib import contextmanager

import psycopg2


@contextmanager
def get_cursor():
    """Give a cursor, save the changes if all goes well, and always close the connection."""
    connection = psycopg2.connect(
        dbname=os.getenv("DB_NAME", "restaurant"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD", ""),
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5432"),
    )
    try:
        with connection, connection.cursor() as cursor:
            yield cursor
    finally:
        connection.close()
