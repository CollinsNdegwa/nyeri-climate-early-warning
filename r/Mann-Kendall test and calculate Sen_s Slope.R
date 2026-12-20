# Load required libraries
library(dplyr)
library(ggplot2)
library(sf)
library(trend)
library(ggspatial)

# ==========================================
# 1. SETUP DIRECTORIES & LOAD VECTOR DATA
# ==========================================
base_output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"
data_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data"
trend_folder <- file.path(base_output_dir, "Trend_Analysis")

# Load and clean the Constituency Boundaries
cat("Loading vector boundaries...\n")
nyeri_raw <- st_read(file.path(base_output_dir, "nyeri constituencies.shp"), quiet = TRUE)
nyeri_wgs84 <- st_transform(nyeri_raw, 4326) %>%
  filter(grepl("Kieni|Mathira|Mukurwe|Nyeri|Othaya|Tetu", ADM2_EN, ignore.case = TRUE)) %>%
  group_by(ADM2_EN) %>%
  summarise(geometry = st_union(geometry))

# ==========================================
# 2. LOAD AND CLEAN THE MASTER CSV
# ==========================================
cat("Loading 44-year Master CSV database...\n")
csv_path <- file.path(data_dir, "Nyeri_Master_Time_Series_1982_2025.csv")
climate_data <- read.csv(csv_path)

# The Fix: Force R to treat the data as numeric to override the WPS Office "text" formatting
climate_data <- climate_data %>%
  mutate(
    Longitude = as.numeric(Longitude),
    Latitude = as.numeric(Latitude),
    Precip_MAM_mm = as.numeric(Precip_MAM_mm),
    Year = as.numeric(Year)
  ) %>%
  filter(!is.na(Precip_MAM_mm)) # Drop any empty edge-pixels

# ==========================================
# 3. MANN-KENDALL & SEN'S SLOPE CALCULATIONS
# ==========================================
cat("Running Mann-Kendall and Sen's Slope on every 1km pixel...\n")

trend_results <- climate_data %>%
  group_by(Longitude, Latitude) %>%
  arrange(Year) %>% # Ensure chronological order before testing
  summarise(
    # Sen's Slope calculates the true median rate of change (mm per year)
    Slope = sens.slope(Precip_MAM_mm)$estimates,
    # P-Value checks statistical significance
    P_Value = sens.slope(Precip_MAM_mm)$p.value,
    .groups = 'drop'
  )

# ==========================================
# 4. CARTOGRAPHY: MAPPING THE TRUE DROUGHT
# ==========================================
cat("Generating the final Seasonal Trend map...\n")

# Constituency Labels
constituency_labels <- data.frame(
  name = c("Kieni", "Mathira", "Mukurwe-ini", "Nyeri Town", "Othaya", "Tetu"),
  x = c(36.95, 37.12, 37.05, 36.95, 36.85, 36.78),
  y = c(-0.15, -0.38, -0.56, -0.43, -0.54, -0.42)
)

p_true_trend <- ggplot() +
  # Using geom_tile flawlessly maps CSV coordinates back into a solid raster-like image
  geom_tile(data = trend_results, aes(x = Longitude, y = Latitude, fill = Slope)) +
  
  # The Diverging Palette: Red for drying, Blue for wetting
  scale_fill_gradient2(
    low = "darkred", mid = "white", high = "darkblue", midpoint = 0, 
    name = "MAM Rainfall Trend\n(mm / year)", na.value = "transparent"
  ) +
  
  # Overlay the borders
  geom_sf(data = nyeri_wgs84, fill = NA, color = "black", linewidth = 1.2) +
  geom_text(data = constituency_labels, aes(x = x, y = y, label = name), 
            size = 3.5, fontface = "bold", color = "black", alpha = 0.8) +
  
  annotation_scale(location = "bl", width_hint = 0.3, text_cex = 0.7) +
  annotation_north_arrow(location = "tl", which_north = "true", style = north_arrow_fancy_orienteering()) +
  theme_minimal() +
  theme(
    panel.grid.major = element_blank(), 
    panel.grid.minor = element_blank(),
    panel.border = element_rect(color = "black", fill = NA, linewidth = 1),
    axis.text = element_text(size = 7, color = "black"), 
    axis.title = element_blank()
  ) +
  labs(
    title = "Nyeri County Long Rains (MAM) Spatio-Temporal Trend",
    subtitle = "Mann-Kendall & Sen's Slope Analysis of CHIRPS data (1982-2025)"
  )

# Export
ggsave(filename = file.path(trend_folder, "True_MAM_Drought_Trend.png"), 
       plot = p_true_trend, width = 8, height = 6, dpi = 300, bg = "white")

cat("\nSuccess! The true seasonal trend map has been saved to:\n", trend_folder, "\n")