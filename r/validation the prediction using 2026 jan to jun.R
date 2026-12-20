library(dplyr)
library(ggplot2)

# Set the path to your outputs folder where Nyeri_2026_Observed.csv is located
output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"
file_path <- file.path(output_dir, "Nyeri_2026_Observed.csv")

# 1. Load the observed 2026 data
observed_2026_raw <- read.csv("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/Nyeri_2026_Observed.csv")

# 2. Prepare the observed data (Mean rainfall per month for the County)
observed_2026_clean <- observed_2026_raw %>%
  group_by(Month) %>%
  summarise(Actual_Rain = mean(Precip_mm))

# 3. Get the Forecast for the same period (County-Wide)
# Ensure all_forecasts is loaded in your environment
forecast_2026_county <- all_forecasts %>%
  filter(Constituency == "County_Wide", 
         Date >= as.Date("2026-01-01"), 
         Date <= as.Date("2026-06-01")) %>%
  mutate(Month = 1:6)

# 4. Combine into a validation table
validation_table <- data.frame(
  Month = 1:6,
  Forecasted = forecast_2026_county$Expected_Rainfall_mm,
  Actual = observed_2026_clean$Actual_Rain
)

# 5. Calculate the Error (Residuals)
validation_table$Difference <- validation_table$Forecasted - validation_table$Actual
validation_table$Abs_Percentage_Error <- abs(validation_table$Difference / validation_table$Actual) * 100

# 6. Print the results
print(validation_table)

# 7. Visualization of Forecast vs Actual
p_val <- ggplot(validation_table, aes(x = Month)) +
  geom_line(aes(y = Forecasted, color = "Forecasted"), linewidth = 1) +
  geom_line(aes(y = Actual, color = "Actual"), linewidth = 1) +
  scale_color_manual(values = c("Forecasted" = "blue", "Actual" = "red")) +
  labs(title = "Validation: SARIMA Forecast vs. Observed Rainfall (2026)",
       y = "Rainfall (mm)", x = "Month (2026)", color = "Legend") +
  theme_minimal()


# Plot only months where Actual data is not NA
p_val <- ggplot(validation_table %>% filter(!is.na(Actual)), aes(x = Month)) +
  geom_line(aes(y = Forecasted, color = "Forecasted"), linewidth = 1) +
  geom_line(aes(y = Actual, color = "Actual"), linewidth = 1) +
  scale_color_manual(values = c("Forecasted" = "blue", "Actual" = "red")) +
  labs(title = "Validation: SARIMA Forecast vs. Observed Rainfall (Jan-May 2026)",
       y = "Rainfall (mm)", x = "Month (2026)", color = "Legend") +
  theme_minimal()



# Define the path to your outputs folder
output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"

# Export the table
write.csv(validation_table, file.path(output_dir, "Nyeri_Validation_2026_Forecast_vs_Actual.csv"), row.names = FALSE)

cat("Validation table exported successfully to the outputs folder.\n")


print(p_val)
ggsave(file.path(output_dir, "Validation_Forecast_vs_Observed_2026.png"), plot = p_val, width = 8, height = 5, dpi = 300)