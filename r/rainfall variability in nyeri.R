# Load necessary libraries
library(dplyr)
library(ggplot2)

# 1. Calculate Mean, SD, and CV for every spatial pixel across all 44 years
spatial_variability <- monthly_climate %>%
  group_by(Longitude, Latitude) %>%
  summarise(
    Mean_Rain = mean(Precip_mm, na.rm = TRUE),
    SD_Rain = sd(Precip_mm, na.rm = TRUE),
    CV_Percent = (SD_Rain / Mean_Rain) * 100,
    .groups = 'drop'
  )

# 2. Generate the Coefficient of Variation (CV) Map
cv_map <- ggplot(spatial_variability, aes(x = Longitude, y = Latitude, color = CV_Percent)) +
  geom_point(size = 2, shape = 15) + # Uses square points to mimic a raster grid
  scale_color_viridis_c(option = "magma", direction = -1, name = "CV (%)") +
  theme_minimal() +
  labs(
    title = "Rainfall Variability in Nyeri County (1982-2025)",
    subtitle = "Coefficient of Variation: Higher Percentage = Highly Unreliable Rainfall",
    x = "Longitude",
    y = "Latitude"
  ) +
  theme(
    plot.title = element_text(face = "bold", size = 14),
    legend.position = "right"
  )

# 3. Print the Map
print(cv_map)

# 4. Export the Map for your Report
# Make sure your output directory path is correct
ggsave("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs/Rainfall_CV_Map.png", plot = cv_map, width = 8, height = 6, dpi = 300)