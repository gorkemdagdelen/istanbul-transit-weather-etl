CREATE TABLE IF NOT EXISTS dwh.dim_weather_hourly (
    weather_timestamp TIMESTAMP PRIMARY KEY,
    temperature_c     NUMERIC(5, 2),
    precipitation_mm  NUMERIC(6, 2),
    rain_mm           NUMERIC(6, 2),
    wind_speed_kmh    NUMERIC(6, 2),
    weather_code      INTEGER,
    rain_category     TEXT
);

CREATE TABLE IF NOT EXISTS dwh.fact_transit_hourly (
    transit_timestamp     TIMESTAMP NOT NULL,
    transport_type_id     INTEGER,
    road_type             TEXT,
    line                  TEXT,
    line_name             TEXT,
    transfer_type         TEXT,
    number_of_passage     INTEGER NOT NULL,
    number_of_passenger   INTEGER NOT NULL,
    product_kind          TEXT,
    transaction_type_desc TEXT,
    town                  TEXT,
    station_poi_desc_cd   TEXT
);

TRUNCATE TABLE dwh.dim_weather_hourly;

INSERT INTO dwh.dim_weather_hourly (
    weather_timestamp,
    temperature_c,
    precipitation_mm,
    rain_mm,
    wind_speed_kmh,
    weather_code,
    rain_category
)
SELECT
    TRIM(time)::TIMESTAMP AS weather_timestamp,
    NULLIF(TRIM(temperature_2m), '')::NUMERIC(5, 2) AS temperature_c,
    NULLIF(TRIM(precipitation), '')::NUMERIC(6, 2) AS precipitation_mm,
    NULLIF(TRIM(rain), '')::NUMERIC(6, 2) AS rain_mm,
    NULLIF(TRIM(wind_speed_10m), '')::NUMERIC(6, 2) AS wind_speed_kmh,
    NULLIF(TRIM(weather_code), '')::INTEGER AS weather_code,
    CASE
        WHEN NULLIF(TRIM(precipitation), '') IS NULL THEN 'Unknown'
        WHEN NULLIF(TRIM(precipitation), '')::NUMERIC = 0 THEN 'No Rain'
        WHEN NULLIF(TRIM(precipitation), '')::NUMERIC < 2.5 THEN 'Light Rain'
        ELSE 'Moderate/Heavy Rain'
    END AS rain_category
FROM raw.weather_hourly_raw
WHERE
    time IS NOT NULL
    AND TRIM(time) <> ''
ON CONFLICT (weather_timestamp) DO NOTHING;

TRUNCATE TABLE raw.transit_quarantine;

INSERT INTO raw.transit_quarantine (raw_payload, reject_reason)
SELECT
    to_jsonb(r) AS raw_payload,
    COALESCE(
        NULLIF(
            CONCAT_WS(
                ', ',
                CASE WHEN r.transition_date IS NULL OR r.transition_date !~ '^\d{4}-\d{2}-\d{2}$' THEN 'INVALID_DATE' END,
                CASE WHEN r.transition_hour IS NULL OR r.transition_hour !~ '^(0?[0-9]|1[0-9]|2[0-3])$' THEN 'INVALID_HOUR' END,
                CASE WHEN r.number_of_passage IS NULL OR r.number_of_passage !~ '^\d+$' THEN 'INVALID_PASSAGE_COUNT' END,
                CASE WHEN r.number_of_passenger IS NULL OR r.number_of_passenger !~ '^\d+$' THEN 'INVALID_PASSENGER_COUNT' END
            ),
            ''
        ),
        'UNKNOWN_ERROR'
    ) AS reject_reason
FROM raw.ibb_transit_raw AS r
WHERE
    r.transition_date IS NULL OR r.transition_date !~ '^\d{4}-\d{2}-\d{2}$'
    OR r.transition_hour IS NULL OR r.transition_hour !~ '^(0?[0-9]|1[0-9]|2[0-3])$'
    OR r.number_of_passage IS NULL OR r.number_of_passage !~ '^\d+$'
    OR r.number_of_passenger IS NULL OR r.number_of_passenger !~ '^\d+$';

TRUNCATE TABLE dwh.fact_transit_hourly;

INSERT INTO dwh.fact_transit_hourly (
    transit_timestamp,
    transport_type_id,
    road_type,
    line,
    line_name,
    transfer_type,
    number_of_passage,
    number_of_passenger,
    product_kind,
    transaction_type_desc,
    town,
    station_poi_desc_cd
)
SELECT
    (transition_date || ' ' || LPAD(transition_hour, 2, '0') || ':00:00')::TIMESTAMP AS transit_timestamp,
    CASE
        WHEN transport_type_id ~ '^\d+$' THEN transport_type_id::INTEGER
        ELSE NULL
    END AS transport_type_id,
    TRIM(road_type) AS road_type,
    TRIM(line) AS line,
    TRIM(line_name) AS line_name,
    TRIM(transfer_type) AS transfer_type,
    number_of_passage::INTEGER AS number_of_passage,
    number_of_passenger::INTEGER AS number_of_passenger,
    TRIM(product_kind) AS product_kind,
    TRIM(transaction_type_desc) AS transaction_type_desc,
    TRIM(town) AS town,
    TRIM(station_poi_desc_cd) AS station_poi_desc_cd
FROM raw.ibb_transit_raw
WHERE
    transition_date IS NOT NULL AND transition_date ~ '^\d{4}-\d{2}-\d{2}$'
    AND transition_hour IS NOT NULL AND transition_hour ~ '^(0?[0-9]|1[0-9]|2[0-3])$'
    AND number_of_passage IS NOT NULL AND number_of_passage ~ '^\d+$'
    AND number_of_passenger IS NOT NULL AND number_of_passenger ~ '^\d+$';

CREATE INDEX IF NOT EXISTS idx_fact_transit_timestamp
    ON dwh.fact_transit_hourly (transit_timestamp);