# Load necessary libraries
library(dplyr)
library(ggplot2)

# 0. LOAD THE DATA FIRST
# Ensure this points to your original GEE export file
monthly_climate <- read.csv("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/Nyeri_Monthly_Time_Series_1982_2025.csv")

# 1. Aggregate the data: Calculate average historical rainfall for each elevation level
elevation_rainfall <- monthly_climate %>%
  group_by(Elevation_m) %>%
  summarise(Mean_Rainfall = mean(Precip_mm, na.rm = TRUE))

# 2. Generate the 2D Scatterplot with a Regression Line
p_2d <- ggplot(elevation_rainfall, aes(x = Elevation_m, y = Mean_Rainfall)) +
  geom_point(color = "darkblue", alpha = 0.5) +
  geom_smooth(method = "lm", color = "red", linewidth = 1.2) + # Linear regression line
  theme_minimal() +
  labs(title = "Orographic Effect: Elevation vs. Mean Rainfall in Nyeri",
       subtitle = "Mathematical Proof of Spatial Variance",
       x = "Elevation (meters)",
       y = "Mean Monthly Rainfall (mm)") +
  theme(plot.title = element_text(face = "bold"))

# 3. Print and Save
print(p_2d)
ggsave("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs/Elevation_vs_Rainfall_2D.png", plot = p_2d, width = 8, height = 5, dpi = 300)










# Summarize Elevation and Rainfall by Constituency
constituency_summary <- monthly_climate %>%
  group_by(Constituency) %>%
  summarise(
    Mean_Elevation = mean(Elevation_m, na.rm = TRUE),
    Mean_Monthly_Rainfall = mean(Precip_mm, na.rm = TRUE)
  ) %>%
  arrange(desc(Mean_Monthly_Rainfall)) # Sorts from wettest to driest

# Print the table
print(constituency_summary)


names(monthly_climate)








# Load libraries
library(sf)
library(dplyr)

# 1. Load your Nyeri Constituency Shapefile
# UPDATE THIS PATH to point to your actual .shp file
nyeri_shp <- st_read("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/nyeri constituencies.shp")

# 2. Convert your CSV dataframe into a Spatial Object
# We tell R that Longitude and Latitude are coordinates, and EPSG:4326 is the standard WGS84 datum
climate_sf <- st_as_sf(monthly_climate, 
                       coords = c("Longitude", "Latitude"), 
                       crs = 4326) 

# Ensure your shapefile is also in the same CRS (WGS84) before joining
nyeri_shp <- st_transform(nyeri_shp, crs = 4326)

# 3. Perform the Spatial Join (Overlay)
# This command automatically assigns the shapefile attributes to the points that fall inside them
climate_joined <- st_join(climate_sf, nyeri_shp)

# 4. Check the column names to see what your shapefile calls the constituency
# (It might be named something like 'ADM2_EN', 'NAME_2', or 'Constituency')
print(names(climate_joined))




# 1. Turn off the strict s2 spherical geometry engine
sf_use_s2(FALSE)

# 2. Repair the shapefile's geometry just to be safe
nyeri_shp_clean <- st_make_valid(nyeri_shp)

# 3. Perform the Spatial Join again
climate_joined <- st_join(climate_sf, nyeri_shp_clean)

# 4. Check the column names to find your constituency column
print(names(climate_joined))

# (Optional) Turn s2 back on for future operations
sf_use_s2(TRUE)




# Summarize Elevation and Rainfall by Constituency
constituency_summary <- climate_joined %>%
  st_drop_geometry() %>%  # Drop geometry to make calculations lightning fast
  group_by(ADM2_EN) %>%   # Group by the constituency name column
  summarise(
    Mean_Elevation = mean(Elevation_m, na.rm = TRUE),
    Mean_Monthly_Rainfall = mean(Precip_mm, na.rm = TRUE)
  ) %>%
  arrange(desc(Mean_Monthly_Rainfall)) # Sort from wettest to driest

# Print the table to the console
print(constituency_summary)

# Optional: Export it to your outputs folder for the final report
write.csv(constituency_summary, "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs/Constituency_Elevation_Rainfall_Summary.csv", row.names = FALSE)