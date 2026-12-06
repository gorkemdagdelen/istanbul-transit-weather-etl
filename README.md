# istanbul-transit-weather-etl

PostgreSQL and Python ETL pipeline combining IBB hourly public transit data with Open-Meteo historical weather data (September – mid-October 2024).

## How it works

1. **Raw (`raw`)**: Loads local IBB CSV files using PostgreSQL `COPY` and fetches hourly weather data from the Open-Meteo Archive API.
2. **DWH (`dwh`)**: Validates and casts raw fields into `fact_transit_hourly` and `dim_weather_hourly`. Rows failing date/hour/count checks are written to `raw.transit_quarantine`.
3. **Mart (`mart`)**: Aggregates hourly transit and weather data into `daily_weather_transit_summary` and `line_weather_impact`.

## Requirements

- Python 3.10+
- PostgreSQL
- IBB hourly transit CSVs placed under `data/raw/` as `ibb_*.csv`

## Run

```bash
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
```

Copy `.env.example` to `.env`, set your PostgreSQL credentials, then run:

```bash
python pipeline.py
```
