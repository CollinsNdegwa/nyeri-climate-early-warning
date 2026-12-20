# Load required libraries
library(sf)
library(terra)
library(ggplot2)
library(tidyterra)
library(ggspatial)
library(dplyr)

# ==========================================
# 1. SETUP DIRECTORIES & LOAD DATA
# ==========================================
base_output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"
trend_folder <- file.path(base_output_dir, "Trend_Analysis")
dir.create(trend_folder, showWarnings = FALSE)

# Load Boundaries
nyeri_raw <- vect(file.path(base_output_dir, "nyeri constituencies.shp"))
nyeri_raw <- makeValid(nyeri_raw)
nyeri_vect_wgs84 <- project(nyeri_raw, "EPSG:4326") 
nyeri_wgs84 <- st_as_sf(nyeri_vect_wgs84)

# Clean Boundaries
nyeri_wgs84 <- nyeri_wgs84 %>%
  filter(grepl("Kieni|Mathira|Mukurwe|Nyeri|Othaya|Tetu", ADM2_EN, ignore.case = TRUE)) %>%
  group_by(ADM2_EN) %>%
  summarise(geometry = st_union(geometry))

# Constituency Labels
constituency_labels <- data.frame(
  name = c("Kieni", "Mathira", "Mukurwe-ini", "Nyeri Town", "Othaya", "Tetu"),
  x = c(36.95, 37.12, 37.05, 36.95, 36.85, 36.78),
  y = c(-0.15, -0.38, -0.56, -0.43, -0.54, -0.42)
)

# ==========================================
# 2. PREPARE THE SATELLITE STACK (THE REAL FIX)
# ==========================================
cat("Loading and cropping the 44-year satellite stack...\n")
nyeri_rain_raw <- rast("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/Nyeri_Continuous_Rainfall_1982_2025.tif")

# The Fix: Let the raster keep its native math. Project the shapefile to match it exactly.
nyeri_vect_aligned <- project(nyeri_raw, crs(nyeri_rain_raw))

# Now the crop will perfectly execute
nyeri_rain_crop <- crop(nyeri_rain_raw, nyeri_vect_aligned)
nyeri_rain_mask <- mask(nyeri_rain_crop, nyeri_vect_aligned)

# Project the final masked raster to WGS 84 for plotting stability
nyeri_rain_wgs <- project(nyeri_rain_mask, "EPSG:4326")

# ==========================================
# 3. PIXEL-BY-PIXEL TREND MODELING
# ==========================================
cat("Running linear regression on every pixel across 44 years. This requires heavy computing...\n")

# Define the statistical function to extract the slope (trend) and p-value
calc_trend <- function(y) {
  if (all(is.na(y))) return(c(NA, NA))
  x <- 1:length(y)                     # Time variable (Years 1 to 44)
  model <- lm(y ~ x)                   # Linear model: Rainfall ~ Time
  slope <- coef(model)[2]              # Extract the rate of change
  p_val <- summary(model)$coefficients[2, 4] # Extract statistical significance
  return(c(slope, p_val))
}

# Apply the mathematical core-drill through the 44 layers
trend_raster <- app(nyeri_rain_wgs, calc_trend)

# Name the output layers
names(trend_raster) <- c("Slope", "P_Value")

# ==========================================
# 4. PLOT THE SPATIO-TEMPORAL TREND
# ==========================================
# ==========================================
# 4. PLOT THE SPATIO-TEMPORAL TREND
# ==========================================
cat("Generating the final Trend Surface Map...\n")

p_trend <- ggplot() +
  geom_spatraster(data = trend_raster[["Slope"]]) +
  
  # THE BUG FIX: Use ggplot2's native diverging gradient
  scale_fill_gradient2(low = "darkred", mid = "white", high = "darkblue", midpoint = 0, 
                       name = "Rainfall Trend\n(mm / year)", na.value = "transparent") +
  
  geom_sf(data = nyeri_wgs84, fill = NA, color = "black", linewidth = 1.2) +
  geom_text(data = constituency_labels, aes(x = x, y = y, label = name), 
            size = 3.5, fontface = "bold", color = "black", alpha = 0.8) +
  
  annotation_scale(location = "bl", width_hint = 0.3, text_cex = 0.7) +
  annotation_north_arrow(location = "tl", which_north = "true", style = north_arrow_fancy_orienteering()) +
  theme_minimal() +
  theme(panel.grid.major = element_blank(), panel.grid.minor = element_blank(),
        panel.border = element_rect(color = "black", fill = NA, linewidth = 1),
        axis.text = element_text(size = 7, color = "black"), axis.title = element_blank()) +
  labs(title = "Nyeri County 44-Year Spatio-Temporal Rainfall Trend",
       subtitle = "Pixel-level linear regression of CHIRPS data (1982-2025)")

# Export
ggsave(filename = file.path(trend_folder, "Spatio_Temporal_Rainfall_Trend.png"), 
       plot = p_trend, width = 8, height = 6, dpi = 300, bg = "white")

cat("\nSuccess! Trend analysis complete. Map saved to:", trend_folder, "\n")