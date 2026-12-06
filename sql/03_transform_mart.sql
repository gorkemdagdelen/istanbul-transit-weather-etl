CREATE SCHEMA IF NOT EXISTS mart;

DROP TABLE IF EXISTS mart.daily_weather_transit_summary;

CREATE TABLE mart.daily_weather_transit_summary AS
WITH hourly_transit AS (
    SELECT
        transit_timestamp,
        road_type,
        SUM(number_of_passage) AS hourly_passages,
        SUM(number_of_passenger) AS hourly_passengers
    FROM dwh.fact_transit_hourly
    GROUP BY
        transit_timestamp,
        road_type
)
SELECT
    DATE(h.transit_timestamp) AS transit_date,
    h.road_type,
    COALESCE(w.rain_category, 'Unknown') AS rain_category,
    SUM(h.hourly_passages) AS total_passages,
    SUM(h.hourly_passengers) AS total_passengers,
    ROUND(AVG(w.temperature_c), 2) AS avg_temperature_c,
    ROUND(AVG(w.precipitation_mm), 2) AS avg_precipitation_mm,
    ROUND(AVG(w.wind_speed_kmh), 2) AS avg_wind_speed_kmh
FROM hourly_transit h
LEFT JOIN dwh.dim_weather_hourly w
    ON h.transit_timestamp = w.weather_timestamp
GROUP BY
    DATE(h.transit_timestamp),
    h.road_type,
    COALESCE(w.rain_category, 'Unknown');

DROP TABLE IF EXISTS mart.line_weather_impact;

CREATE TABLE mart.line_weather_impact AS
SELECT
    f.line,
    f.line_name,
    f.road_type,
    COALESCE(w.rain_category, 'Unknown') AS rain_category,
    COUNT(DISTINCT f.transit_timestamp) AS active_hours,
    SUM(f.number_of_passenger) AS total_passengers,
    ROUND(
        SUM(f.number_of_passenger)::numeric / NULLIF(COUNT(DISTINCT f.transit_timestamp), 0),
        2
    ) AS avg_passengers_per_hour
FROM dwh.fact_transit_hourly f
LEFT JOIN dwh.dim_weather_hourly w
    ON f.transit_timestamp = w.weather_timestamp
GROUP BY
    f.line,
    f.line_name,
    f.road_type,
    COALESCE(w.rain_category, 'Unknown');