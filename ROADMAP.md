# Roadmap: Kenya-Portable Climate Early-Warning Pipeline

This roadmap tracks how `nyeri-climate-early-warning` evolves from a 43-year (1982–2025) static CHIRPS/R/StoryMap baseline into an automated, multivariate, and Kenya-portable climate early-warning system built collaboratively by **Collins** and **Jayson**.

## Architecture Strategy: Core + Eco-Zone Factor Packs
Different regions in Kenya are driven by different climate mechanisms. Instead of forcing one giant equation everywhere, the pipeline uses:
1. **A Fixed Core:** Standardized boundary/CRS handling (`PostGIS`), base rainfall extraction (`CHIRPS v3`), trend/anomaly baselines, and a unified alert output format.
2. **Swappable Eco-Zone Factor Packs:** Regional covariates added only when they beat the univariate baseline in out-of-sample validation:
   - *Highlands / Catchments (e.g., Nyeri):* Elevation/slope (`SRTM` spatial context), `NDVI`, `ERA5-Land` temperature & soil moisture, `ENSO (ONI)`, `IOD (DMI)`.
   - *ASALs / Pastoral Corridors:* Drought indices, vegetation/forage anomalies, evapotranspiration stress.
   - *Coastal / Lake Zones:* Oceanic teleconnections and localized convective/storm risk.

## Team Ownership & Git Workflow
- **Collins (Geospatial / Data / Modeling):** GEE extraction, PostGIS schema & CRS (`EPSG:32737`), R spatial processing, and statistical validation (`SARIMA` / `SARIMAX`).
- **Jayson (Automation / Integration / Output Layer):** Python orchestration, scheduling, ML experimentation (optional comparison vs. `SARIMAX`), and API/dashboard/alert delivery.
- **Branching Rule:** Keep `main` as the stable baseline. Do active v2.0 work on feature branches (e.g., `v2-multivariate`, `feat/postgis-core`, `feat/alerts-api`) and merge via Pull Requests.

## Current Baseline (v0.1 — Archived on `main`)
- 43-year Nyeri County CHIRPS analysis (1982–2025), 44 annual isohyetal maps, 44 choropleths, and 7 forecast plots (2026–2030).
- 13 R scripts covering spatial joins, continuous rainfall surfaces, Mann-Kendall/Sen's Slope tests, NDVI anomalies, SARIMA forecasting (93.3% seasonal volume accuracy), and 2026 validation.
- StoryMap narrative and `data/LARGE_ASSETS_README.md` pointing to Google Drive for >100 MB assets.

## Phase 1: Repo Hygiene & Multivariate Baseline Test (Target: Beat 93.3%)
- Remove stray notebook artifacts (`Untitled.ipynb`, `.ipynb_checkpoints/`) and standardize `r/` script filenames.
- Download free monthly **NOAA ONI (ENSO)** and **DMI (IOD)** index tables and merge them with Nyeri's monthly rainfall series.
- Run a controlled benchmark in R comparing **SARIMA** (baseline) vs. **SARIMAX** (rainfall + ENSO + IOD). Only keep covariates that improve out-of-sample accuracy.

## Phase 2: Parameterized Ingestion & PostGIS Core
- Parameterize GEE extraction (JS/Python) by boundary geometry and date window (preparing migration from CHIRPS v2 to **CHIRPS v3**).
- Add **ERA5-Land** (2 m air temp, skin/ground temp, soil moisture) and **NDVI** pulls for Nyeri.
- Stand up a PostgreSQL/PostGIS schema (`EPSG:32737` for central Kenya) storing canonical boundaries, static terrain (`SRTM` elevation/slope), dynamic time-series summaries, and risk flags.

## Phase 3: Automated Runs & Regional Validation
- Automate recurring GEE -> PostGIS -> R/Python runs with basic logging and missing-data checks.
- Validate against local station/gauge records (e.g., KMD gauges where available) and document accuracy by sub-county.
- Test alternative ML models (e.g., Random Forest / XGBoost / LSTM) against the validated `SARIMAX` benchmark.

## Phase 4: Actionable Decision & Alert Layer
- Translate forecasts into ward/sub-county risk flags:
  - *Flash-flood / runoff risk* (e.g., Mathira April spikes on dry soil).
  - *Dry-spell / drought onset* (e.g., Mukurwe-ini seasonal dips).
  - *Probabilistic planting windows* for agricultural cooperatives and county planners.
- Output lightweight JSON/CSV digests and pilot SMS/WhatsApp or dashboard views before investing in a heavy frontend.

## Repo Boundary Rule
- Keep Nyeri development and the v2.0 modular prototype in this repository during Phases 1–4.
- Only split out a separate core engine/service repo once the pipeline is actively deployed across multiple Kenyan counties.
