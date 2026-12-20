# Ensure the necessary packages are loaded
library(forecast)
library(dplyr)

# 1. Define your output directory
output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"

# --- THE FIX: Recreate the 'fit_county' model ---
# (Make sure your 'monthly_climate' dataset is loaded into your environment first!)

cat("Building the SARIMA model...\n")
county_data <- monthly_climate %>%
  group_by(Year, Month) %>%
  summarise(Mean_Monthly_Rain = mean(Precip_mm), .groups = 'drop')

ts_county <- ts(county_data$Mean_Monthly_Rain, start = c(1982, 1), frequency = 12)
fit_county <- auto.arima(ts_county, seasonal = TRUE)
# ------------------------------------------------

# 2. Open a PNG graphics device to save the image
png(file.path(output_dir, "SARIMA_County_Diagnostics.png"), width = 800, height = 600, res = 120)

# 3. Generate the 3-panel SARIMA residual diagnostics
checkresiduals(fit_county)

# 4. Turn off the graphics device to finalize the save
dev.off()

cat("Diagnostic plot saved successfully to your outputs folder!\n")