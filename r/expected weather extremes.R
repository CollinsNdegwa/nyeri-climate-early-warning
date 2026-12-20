library(dplyr)

# 1. Define your output directory
output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"

# 2. Read the master forecast CSV back into R
all_forecasts <- read.csv(file.path(output_dir, "Nyeri_Master_Forecast_2026_2030.csv"))

# 3. Find the top 5 highest projected rainfall months (Flood Risks)
flood_warnings <- all_forecasts %>%
  arrange(desc(Expected_Rainfall_mm)) %>%
  head(5)

# 4. Find the top 5 lowest projected rainfall months (Drought Risks)
drought_warnings <- all_forecasts %>%
  arrange(Expected_Rainfall_mm) %>%
  head(5)

# 5. Print the results to the console
cat("\n--- CRITICAL FLOOD RISKS (Top 5 Highest Months) ---\n")
print(flood_warnings)

cat("\n--- CRITICAL DROUGHT RISKS (Top 5 Lowest Months) ---\n")
print(drought_warnings)