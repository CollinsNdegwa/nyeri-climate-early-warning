-- Nyeri Climate Early-Warning System
-- Reproducible PostgreSQL / PostGIS schema for monthly climate features.
-- Load data via psql from repo root:
--   \copy monthly_features(year, month, date, precip_mm, sm_l1, oni, dmi, rain_lag1, sm_lag1, oni_lag1, dmi_lag1, regime) FROM 'data/processed/nyeri_monthly_features_1982_2026.csv' WITH (FORMAT csv, HEADER true, NULL 'NA');

CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE IF NOT EXISTS public.monthly_features (
    year       INT NOT NULL,
    month      INT NOT NULL,
    date       DATE PRIMARY KEY,
    precip_mm  DOUBLE PRECISION,
    sm_l1      DOUBLE PRECISION,
    oni        DOUBLE PRECISION,
    dmi        DOUBLE PRECISION,
    rain_lag1  DOUBLE PRECISION,
    sm_lag1    DOUBLE PRECISION,
    oni_lag1   DOUBLE PRECISION,
    dmi_lag1   DOUBLE PRECISION,
    regime     VARCHAR(20)
);

-- Verification check (expected: total_rows = 539, rows_2026 = 11, null_dmi_lag1_2026 = 3)
SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE year = 2026) AS rows_2026,
    COUNT(*) FILTER (WHERE dmi_lag1 IS NULL AND year = 2026) AS null_dmi_lag1_2026
FROM public.monthly_features;
