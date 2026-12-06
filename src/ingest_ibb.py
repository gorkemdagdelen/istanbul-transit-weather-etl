from pathlib import Path
from src.db import get_db_connection


def ingest_ibb_data():
    raw_dir = Path("data/raw")
    csv_files = sorted(raw_dir.glob("ibb_*.csv"))

    if not csv_files:
        print("No IBB CSV files found in data/raw.")
        return

    copy_sql = """
        COPY raw.ibb_transit_raw (
            transition_date,
            transition_hour,
            transport_type_id,
            road_type,
            line,
            transfer_type,
            number_of_passage,
            number_of_passenger,
            product_kind,
            transaction_type_desc,
            town,
            line_name,
            station_poi_desc_cd
        )
        FROM STDIN WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
    """

    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("TRUNCATE TABLE raw.ibb_transit_raw;")
            for file_path in csv_files:
                print(f"Loading {file_path.name}...")
                with file_path.open("r", encoding="utf-8-sig") as f:
                    cur.copy_expert(copy_sql, f)

            cur.execute("SELECT COUNT(*) FROM raw.ibb_transit_raw;")
            total_rows = cur.fetchone()[0]

    print(f"IBB data ingestion completed. Total rows loaded: {total_rows:,}")


if __name__ == "__main__":
    ingest_ibb_data()