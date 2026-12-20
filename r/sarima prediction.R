library(forecast)
library(dplyr)
library(ggplot2)

# Verify we have the necessary columns for the loop
# We only need: Constituency, Year, Month, Precip_mm
cat("Columns available:", colnames(monthly_climate), "\n")

# 1. Define the constituencies 
constituencies <- c("Kieni", "Mathira", "Mukurweni", "Nyeri Town", "Othaya", "Tetu")

# Initialize an empty list to store results
all_forecasts <- data.frame()

# 2. Define Output Directory
output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"

# 3. Loop through each constituency
for (c_name in constituencies) {
  cat("Processing:", c_name, "...\n")
  
  region_data <- monthly_climate %>%
    filter(Constituency == c_name) %>%
    group_by(Year, Month) %>%
    summarise(Mean_Monthly_Rain = mean(Precip_mm), .groups = 'drop')
  
  # Run SARIMA
  ts_data <- ts(region_data$Mean_Monthly_Rain, start = c(1982, 1), frequency = 12)
  fit <- auto.arima(ts_data, seasonal = TRUE)
  forecast_obj <- forecast(fit, h = 60)
  
  # Save forecast
  temp_df <- data.frame(
    Constituency = c_name,
    Date = seq(as.Date("2026-01-01"), by = "month", length.out = 60),
    Expected_Rainfall_mm = as.numeric(forecast_obj$mean)
  )
  all_forecasts <- rbind(all_forecasts, temp_df)
  
  # Generate Plot
  p <- ggplot(temp_df, aes(x = Date, y = Expected_Rainfall_mm)) +
    geom_line(color = "darkblue", linewidth = 1) +
    geom_point(color = "darkblue", size = 1) +
    theme_minimal() +
    labs(title = paste("Projected Rainfall:", c_name), x = "Year", y = "Rainfall (mm)")
  
  ggsave(file.path(output_dir, paste0(c_name, "_Forecast_2026_2030.png")), plot = p, width = 8, height = 5, dpi = 300)
}

# 4. Handle County_Wide separately
cat("Processing: County_Wide...\n")
county_data <- monthly_climate %>%
  group_by(Year, Month) %>%
  summarise(Mean_Monthly_Rain = mean(Precip_mm), .groups = 'drop')

ts_county <- ts(county_data$Mean_Monthly_Rain, start = c(1982, 1), frequency = 12)
fit_county <- auto.arima(ts_county, seasonal = TRUE)
forecast_county <- forecast(fit_county, h = 60)

county_df <- data.frame(
  Constituency = "County_Wide",
  Date = seq(as.Date("2026-01-01"), by = "month", length.out = 60),
  Expected_Rainfall_mm = as.numeric(forecast_county$mean)
)

all_forecasts <- rbind(all_forecasts, county_df)

# Save Final Master CSV
write.csv(all_forecasts, file.path(output_dir, "Nyeri_Master_Forecast_2026_2030.csv"), row.names = FALSE)
cat("All forecasts and plots saved to:", output_dir, "\n")