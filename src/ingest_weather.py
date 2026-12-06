import json
from urllib.parse import urlencode
from urllib.request import urlopen
from src.db import get_db_connection


def ingest_weather_data():
    base_url = "https://archive-api.open-meteo.com/v1/archive"
    params = {
        "latitude": 41.0082,
        "longitude": 28.9784,
        "start_date": "2024-09-01",
        "end_date": "2024-10-31",
        "hourly": "temperature_2m,precipitation,rain,wind_speed_10m,weather_code",
        "timezone": "Europe/Istanbul",
    }
    url = f"{base_url}?{urlencode(params)}"

    print("Fetching hourly weather data from Open-Meteo API...")
    with urlopen(url, timeout=30) as response:
        payload = json.loads(response.read().decode("utf-8"))

    hourly = payload["hourly"]
    rows = [
        (
            hourly["time"][i],
            str(hourly["temperature_2m"][i]) if hourly["temperature_2m"][i] is not None else None,
            str(hourly["precipitation"][i]) if hourly["precipitation"][i] is not None else None,
            str(hourly["rain"][i]) if hourly["rain"][i] is not None else None,
            str(hourly["wind_speed_10m"][i]) if hourly["wind_speed_10m"][i] is not None else None,
            str(hourly["weather_code"][i]) if hourly["weather_code"][i] is not None else None,
        )
        for i in range(len(hourly["time"]))
    ]

    insert_sql = """
        INSERT INTO raw.weather_hourly_raw (
            time,
            temperature_2m,
            precipitation,
            rain,
            wind_speed_10m,
            weather_code
        )
        VALUES (%s, %s, %s, %s, %s, %s);
    """

    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("TRUNCATE TABLE raw.weather_hourly_raw;")
            cur.executemany(insert_sql, rows)
            cur.execute("SELECT COUNT(*) FROM raw.weather_hourly_raw;")
            total_rows = cur.fetchone()[0]

    print(f"Weather data ingestion completed. Total rows loaded: {total_rows:,}")


if __name__ == "__main__":
    ingest_weather_data()