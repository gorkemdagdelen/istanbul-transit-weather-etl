CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS dwh;
CREATE SCHEMA IF NOT EXISTS mart;

CREATE TABLE IF NOT EXISTS raw.ibb_transit_raw (
    transition_date       TEXT,
    transition_hour       TEXT,
    transport_type_id     TEXT,
    road_type             TEXT,
    line                  TEXT,
    transfer_type         TEXT,
    number_of_passage     TEXT,
    number_of_passenger   TEXT,
    product_kind          TEXT,
    transaction_type_desc TEXT,
    town                  TEXT,
    line_name             TEXT,
    station_poi_desc_cd   TEXT,
    loaded_at             TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS raw.weather_hourly_raw (
    time                  TEXT,
    temperature_2m        TEXT,
    precipitation         TEXT,
    rain                  TEXT,
    wind_speed_10m        TEXT,
    weather_code          TEXT,
    loaded_at             TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS raw.transit_quarantine (
    id            BIGSERIAL PRIMARY KEY,
    raw_payload   JSONB NOT NULL,
    reject_reason TEXT NOT NULL,
    loaded_at     TIMESTAMPTZ DEFAULT NOW()
);