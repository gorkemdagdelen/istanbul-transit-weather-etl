from pathlib import Path
from src.db import get_db_connection


def create_tables():
    sql_path = Path("sql/01_init_schemas.sql")
    sql_script = sql_path.read_text(encoding="utf-8")

    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(sql_script)

    print("Schemas and tables created successfully.")


if __name__ == "__main__":
    create_tables()