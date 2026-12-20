# Load all required libraries
library(sf)
library(terra)
library(ggplot2)
library(tidyterra)
library(geomtextpath) 
library(ggspatial) 
library(gstat) 
library(dplyr) 

# ==========================================
# 0. THE S2 ENGINE KILL-SWITCH
# ==========================================
sf_use_s2(FALSE) 

# ==========================================
# 1. SETUP DIRECTORIES & BULLETPROOF CRS
# ==========================================
base_output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"
export_folder <- file.path(base_output_dir, "Annual_Isohyetal_Maps")
dir.create(export_folder, showWarnings = FALSE)

# Load and repair shapefile natively in terra
nyeri_raw <- vect(file.path(base_output_dir, "nyeri constituencies.shp"))
nyeri_raw <- makeValid(nyeri_raw)

# Explicitly project to both required coordinate systems
nyeri_vect_wgs84 <- project(nyeri_raw, "EPSG:4326") 
nyeri_vect_utm <- project(nyeri_raw, "EPSG:32737")

# Create sf version purely for ggplot drawing later
nyeri_wgs84 <- st_as_sf(nyeri_vect_wgs84)

# Filter out external neighbors and dissolve internal shattered geometry
nyeri_wgs84 <- nyeri_wgs84 %>%
  filter(grepl("Kieni|Mathira|Mukurwe|Nyeri|Othaya|Tetu", ADM2_EN, ignore.case = TRUE)) %>%
  group_by(ADM2_EN) %>%
  summarise(geometry = st_union(geometry))

# THE CORRUPTED ATTRIBUTE FIX: Hardcode exact coordinates to bypass the bad shapefile
constituency_labels <- data.frame(
  name = c("Kieni", "Mathira", "Mukurwe-ini", "Nyeri Town", "Othaya", "Tetu"),
  x = c(36.95, 37.12, 37.05, 36.95, 36.85, 36.78),
  y = c(-0.15, -0.38, -0.56, -0.43, -0.54, -0.42)
)

# ==========================================
# 2. THE MASTER PROJECTION 
# ==========================================
nyeri_rain_wgs <- rast("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/Nyeri_Continuous_Rainfall_1982_2025.tif")

cat("Projecting the entire 44-year satellite raster to meters (UTM 37S). This takes a few seconds...\n")
nyeri_rain_utm <- project(nyeri_rain_wgs, "EPSG:32737") 

# Build a clean 1km grid template using the pure mathematical extent
grid_template_utm <- rast(ext(nyeri_vect_utm), resolution = 1000, crs = "EPSG:32737")

# Extract the METRIC grid coordinates as a PURE dataframe
grid_df_utm <- crds(grid_template_utm, df = TRUE, na.rm = FALSE)
colnames(grid_df_utm) <- c("x", "y")
grid_df_utm <- na.omit(grid_df_utm) 

# ==========================================
# 3. THE PRODUCTION LOOP
# ==========================================
for (current_year in 1982:2025) {
  
  cat("Processing curved isohyets for year:", current_year, "...\n")
  
  band_index <- current_year - 1981
  current_year_raster <- nyeri_rain_utm[[band_index]]
  
  rain_df_metric <- as.data.frame(current_year_raster, xy = TRUE, na.rm = TRUE)
  colnames(rain_df_metric) <- c("x", "y", "rainfall") 
  rain_df_metric <- na.omit(rain_df_metric) 
  
  idw_model <- gstat(formula = rainfall ~ 1, locations = ~x+y, data = rain_df_metric)
  preds <- predict(idw_model, newdata = grid_df_utm, debug.level = 0)
  
  smooth_rain_full_utm <- grid_template_utm
  values(smooth_rain_full_utm) <- preds$var1.pred
  
  smooth_rain_full_wgs84 <- project(smooth_rain_full_utm, "EPSG:4326")
  smooth_rain_masked_wgs84 <- mask(smooth_rain_full_wgs84, nyeri_vect_wgs84)
  
  # ==========================================
  # E. DYNAMIC ISOHYETS
  # ==========================================
  v_min <- minmax(smooth_rain_masked_wgs84)[1, 1]
  v_max <- minmax(smooth_rain_masked_wgs84)[2, 1]
  
  if (!is.na(v_min) && !is.na(v_max)) {
    dynamic_levels <- pretty(c(v_min, v_max), n = 10)
    
    isohyets_spat <- as.contour(smooth_rain_full_wgs84, levels = dynamic_levels)
    isohyets_sf <- st_as_sf(isohyets_spat)
    
    if (nrow(isohyets_sf) > 0) {
      suppressWarnings({
        isohyets_sf <- st_intersection(isohyets_sf, nyeri_wgs84)
        isohyets_sf <- st_collection_extract(isohyets_sf, "LINE")
      })
      
      # Safely convert Factor -> Character -> Numeric
      isohyets_sf$level <- as.numeric(as.character(isohyets_sf$level))
      
      label_levels <- dynamic_levels[seq(1, length(dynamic_levels), by = 3)]
      
      isohyets_sf$label_text <- ifelse(isohyets_sf$level %in% label_levels, 
                                       as.character(isohyets_sf$level), "")
    } else {
      isohyets_sf$label_text <- character(0)
    }
  } else {
    isohyets_sf <- st_sf(level = numeric(), label_text = character(), geometry = st_sfc())
  }
  
  # ==========================================
  # F. Plot
  # ==========================================
  p <- ggplot() +
    geom_spatraster(data = smooth_rain_masked_wgs84) +
    scale_fill_whitebox_c(palette = "muted", direction = -1, name = "Rainfall (mm)") +
    
    # 1. Draw ALL the contour lines cleanly
    geom_sf(data = isohyets_sf, color = "black", linewidth = 0.4, alpha = 0.7) +
    
    # 2. Add text directly on top for the contours
    geom_sf_text(data = isohyets_sf[isohyets_sf$label_text != "", ], 
                 aes(label = label_text), size = 2.5, color = "black", fontface = "bold", 
                 check_overlap = TRUE, bg.color = "white", bg.r = 0.1) +
    
    # 3. Draw the clean constituency boundaries
    geom_sf(data = nyeri_wgs84, fill = NA, color = "black", linewidth = 1.2) +
    
    # 4. Map the Labels using strictly manual coordinates, ignoring ADM2_EN
    geom_text(data = constituency_labels, aes(x = x, y = y, label = name), 
              size = 3, fontface = "bold", color = "gray10", alpha = 0.8) +
    
    annotation_scale(location = "bl", width_hint = 0.3, text_cex = 0.7) +
    annotation_north_arrow(location = "tl", which_north = "true", style = north_arrow_fancy_orienteering()) +
    theme_minimal() +
    theme(panel.grid.major = element_blank(), panel.grid.minor = element_blank(),
          panel.border = element_rect(color = "black", fill = NA, linewidth = 1),
          axis.text = element_text(size = 7, color = "black"), axis.title = element_blank()) +
    scale_x_continuous(breaks = seq(36.6, 37.2, by = 0.2)) +
    scale_y_continuous(breaks = seq(-0.6, 0.0, by = 0.2)) +
    labs(title = paste("Nyeri County Isohyetal Rainfall Map (", current_year, ")", sep = ""),
         subtitle = "Continuous spatial interpolation from CHIRPS data")
  
  # G. Export
  ggsave(filename = file.path(export_folder, paste0("Isohyetal_Rainfall_", current_year, ".png")), 
         plot = p, width = 8, height = 6, dpi = 300, bg = "white")
}

cat("\nAll 44 maps have been successfully exported to:", export_folder, "\n")