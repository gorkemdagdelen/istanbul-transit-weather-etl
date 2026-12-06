import subprocess
import sys
from pathlib import Path
from src.db import get_db_connection

BASE_DIR = Path(__file__).resolve().parent


def run_module(module_name: str) -> None:
    print(f"Running {module_name}...")
    subprocess.run([sys.executable, "-m", module_name], cwd=BASE_DIR, check=True)


def run_sql_file(sql_path: str) -> None:
    full_path = BASE_DIR / sql_path
    print(f"Executing {sql_path}...")
    sql_content = full_path.read_text(encoding="utf-8")

    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(sql_content)


def main() -> None:
    run_module("src.create_tables")
    run_module("src.ingest_ibb")
    run_module("src.ingest_weather")
    run_sql_file("sql/02_transform_dwh.sql")
    run_sql_file("sql/03_transform_mart.sql")
    print("Pipeline completed successfully.")


if __name__ == "__main__":
    main()