# Roadmap: Nyeri Climate Early-Warning Pipeline

This roadmap tracks how `nyeri-climate-early-warning` moves from a 43-year (1982–2025) static CHIRPS/R/StoryMap baseline toward a low-maintenance, multi-area early-warning workflow.

## Current Baseline (v0.1 — Archived in This Repo)
- 43-year Nyeri County CHIRPS analysis, annual isohyetal and choropleth maps, and 2026–2030 forecast plots.
- R scripts for trend testing, spatial joins, validation (93.3% seasonal volume accuracy), and SARIMA projections.
- StoryMap narrative and large-asset notes pointing to Google Drive for >100 MB files.

## Phase 1: Parameterized Ingestion & PostGIS Storage
- Parameterize GEE extraction (JS/Python) by AOI boundary and date window instead of hardcoding single runs.
- Store boundaries, zonal summaries, and risk classifications in PostgreSQL/PostGIS (`EPSG:32737`) so scaling up (counties) or down (wards/cooperatives) is a query/config change.
- Clean up stray notebook checkpoints and standardize script naming.

## Phase 2: Low-Touch Modeling & Validation
- Automate recurring R (`sf`, `terra`, trend/SARIMA) runs with basic logging and data-quality checks.
- Add ground-station calibration notes (e.g., KMD gauges where available) and test multivariate/ML baselines only where they beat SARIMA.

## Phase 3: Decision & Alert Layer (Farmer-Facing)
- Translate raw forecasts into ward/sub-county thresholds (onset windows, dry-spell flags, flash-flood/runoff warnings).
- Deliver lightweight summaries, map exports, or pilot alert digests before investing in heavy web frontends.

## Repo Boundary Rule
- Keep Nyeri-specific automation in this repository during Phase 1–3.
- Only split out a separate service/package repo if the ingestion and alert core becomes a standalone product shared across counties or teams.
