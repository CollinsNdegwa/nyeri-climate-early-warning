# Load required libraries
library(dplyr)
library(sf)
library(trend)

# ==========================================
# 1. SETUP DIRECTORIES & LOAD DATA
# ==========================================
base_output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"
data_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data"

# Load and clean shapefile boundaries
cat("Loading and preparing constituency boundaries...\n")
nyeri_shp <- st_read(file.path(base_output_dir, "nyeri constituencies.shp"), quiet = TRUE)
nyeri_wgs84 <- st_transform(nyeri_shp, 4326) %>%
  filter(grepl("Kieni|Mathira|Mukurwe|Nyeri|Othaya|Tetu", ADM2_EN, ignore.case = TRUE)) %>%
  select(Constituency = ADM2_EN)

# Load Master CSV data
cat("Loading historical database...\n")
csv_path <- file.path(data_dir, "Nyeri_Master_Time_Series_1982_2025.csv")
climate_df <- read.csv(csv_path)

# Clean and convert columns to numeric values
climate_df <- climate_df %>%
  mutate(
    Longitude = as.numeric(Longitude),
    Latitude = as.numeric(Latitude),
    Precip_MAM_mm = as.numeric(Precip_MAM_mm),
    Year = as.numeric(Year)
  ) %>%
  filter(!is.na(Precip_MAM_mm))

# ==========================================
# 2. SPATIAL JOIN (Assigning Pixels to Constituencies)
# ==========================================
# ==========================================
# 2. SPATIAL JOIN (The Planar Fix)
# ==========================================
cat("Transforming to UTM Zone 37S and performing spatial join...\n")

# Transform both the shapefile and the points to UTM Zone 37S (EPSG: 32737)
nyeri_utm <- st_transform(nyeri_wgs84, 32737)

pixels_sf <- st_as_sf(climate_df, coords = c("Longitude", "Latitude"), crs = 4326, remove = FALSE)
pixels_utm <- st_transform(pixels_sf, 32737)

# Now R does the intersection math on a perfectly flat metric grid (no warnings)
joined_df <- st_join(pixels_utm, nyeri_utm, join = st_intersects) %>%
  st_drop_geometry() %>%
  filter(!is.na(Constituency))
# ==========================================
# 3. COMPUTE STATISTICAL METRICS
# ==========================================
cat("Processing advanced geostatistical metrics...\n\n")

# Function to compute metrics for a given dataframe
calculate_metrics <- function(df) {
  # Group data by year to get regional seasonal totals
  yearly_series <- df %>%
    group_by(Year) %>%
    summarise(Mean_Rainfall = mean(Precip_MAM_mm), .groups = 'drop') %>%
    arrange(Year)
  
  # Baseline Stats
  mean_rain <- mean(yearly_series$Mean_Rainfall)
  sd_rain <- sd(yearly_series$Mean_Rainfall)
  
  # Consistency: Coefficient of Variation (CV)
  cv_percent <- (sd_rain / mean_rain) * 100
  
  # Trend Analysis: Sen's Slope (mm/year)
  sens_res <- sens.slope(yearly_series$Mean_Rainfall)
  slope_val <- sens_res$estimates
  p_value <- sens_res$p.value
  
  # Total change over 44 years
  total_change_mm <- slope_val * 44
  percent_change <- (total_change_mm / mean_rain) * 100
  
  # Anomaly Tracking (+/- 1 Standard Deviation from the historical mean)
  yearly_series <- yearly_series %>%
    mutate(
      Z_Score = (Mean_Rainfall - mean_rain) / sd_rain,
      Anomaly_Type = case_when(
        Z_Score > 1  ~ "Positive (Flood)",
        Z_Score < -1 ~ "Negative (Drought)",
        TRUE         ~ "Normal"
      )
    )
  
  neg_anomalies <- sum(yearly_series$Anomaly_Type == "Negative (Drought)")
  pos_anomalies <- sum(yearly_series$Anomaly_Type == "Positive (Flood)")
  
  return(data.frame(
    Mean_Baseline_mm = round(mean_rain, 2),
    Sens_Slope_mm_yr = round(slope_val, 3),
    Total_44Yr_Change_mm = round(total_change_mm, 2),
    Percent_Change = round(percent_change, 2),
    CV_Consistency_Pct = round(cv_percent, 2),
    Drought_Anomalies = neg_anomalies,
    Flood_Anomalies = pos_anomalies,
    P_Value = round(p_value, 4)
  ))
}

# 1. Compute County-Wide General Totals
county_summary <- calculate_metrics(joined_df)

# 2. Compute Breakdown by Each Individual Constituency
constituency_summary <- joined_df %>%
  group_split(Constituency) %>%
  purrr::map_df(~cbind(Constituency = unique(.x$Constituency), calculate_metrics(.x)))

# ==========================================
# 4. PRINT THE PRODUCTION REPORT TO CONSOLE
# ==========================================
cat("========================================================================\n")
cat("            NYERI COUNTY CLIMATE TREND REPORT (1982 - 2025)            \n")
cat("========================================================================\n\n")

cat("--- OVERALL GENERAL COUNTY METRICS ---\n")
cat("Historical Mean Seasonal Rainfall (MAM):", county_summary$Mean_Baseline_mm, "mm\n")
cat("Rate of Annual Change (Sen's Slope):   ", county_summary$Sens_Slope_mm_yr, "mm/year\n")
cat("Net Cumulative Rainfall Volatility:    ", county_summary$Total_44Yr_Change_mm, "mm over 44 years\n")
cat("Overall Percentage Trend Direction:    ", county_summary$Percent_Change, "%\n")
cat("Rainfall Consistency (Volatility CV%): ", county_summary$CV_Consistency_Pct, "%\n")
cat("Total Historical Drought Anomalies:    ", county_summary$Drought_Anomalies, "years\n")
cat("Total Historical Flood Anomalies:      ", county_summary$Flood_Anomalies, "years\n")
cat("Statistical Significance (P-Value):    ", county_summary$P_Value, "\n\n")

cat("--- CONSTITUENCY BREAKDOWN METRICS ---\n")
print(as.data.frame(constituency_summary), row.names = FALSE)
cat("========================================================================\n")