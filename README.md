# Nyeri County Spatiotemporal Climate Early-Warning Pipeline (1982–2025)

A 43-year cloud-to-R geospatial workflow analyzing historical CHIRPS precipitation data for Nyeri County, Kenya (WGS 84 / UTM Zone 37S, `EPSG:32737`), evaluating sub-county trends with Mann-Kendall and Sen's Slope, and forecasting seasonal rainfall for 2026–2030 using SARIMA.

## Key Highlights
- **43-Year Baseline (1982–2025):** County-wide MAM seasonal baseline sits at **505.22 mm** (+3.04%), with a high Coefficient of Variation (**33.89%**) indicating erratic seasonal rhythms.
- **Model Validation (93.3% Accuracy):** SARIMA(2,0,2)(1,1,2)[12] residuals passed the Ljung-Box test (`p = 0.472`). Ground-truthing against observed Jan–May 2026 CHIRPS data showed **682.1 mm predicted vs. 730.8 mm observed** (**93.3% seasonal volume accuracy**).
- **The "Mathira Paradox":** Mathira exhibits an overall declining rainfall baseline (~2.7% historical deficit, highest drought anomaly count at 9 years) paired with intense April convective storm spikes (projected up to 467.3 mm)—creating both aridification and acute flash-flood risks.
- **Volatile Wet Zones (Othaya & Tetu):** Higher rainfall accumulation combined with steep slopes (2%–90%) increases runoff, erosion, and infrastructure washout risks.

## Repository Structure
- `data/boundaries/` — Nyeri constituency shapefiles (`nyeri constituencies.*`).
- `data/tabular/` — Processed CSV datasets under GitHub's 100 MB limit.
- `data/LARGE_ASSETS_README.md` — Links and documentation for >100 MB CSVs and GeoTIFF stacks hosted on Google Drive.
- `r/` — 13 R scripts covering spatial joins, continuous rainfall surfaces, Mann-Kendall/Sen's Slope tests, NDVI anomalies, SARIMA forecasting, and 2026 validation.
- `outputs/forecasts_2026_2030/` — 7 sub-county and county-wide 2026–2030 forecast plots.
- `outputs/maps/isohyets/` — 44 annual isohyetal rainfall maps (1982–2025).
- `outputs/maps/choropleths/` — 44 annual sub-county choropleth maps (1982–2025).

## Links
- **Interactive ArcGIS StoryMap:** https://arcg.is/1LDvvD0
- **Large Data Assets (Google Drive):** https://drive.google.com/drive/folders/1qkhgd8A1CA83ad44MJD7S1FlWnjvsyB9

## Author
**Collins Ndegwa Githaiga**  
BSc. Geomatic Engineering & Geospatial Information Systems (GEGIS), JKUAT
