# --- PART 1: CLEAR AND LOAD ---
# Clear everything to remove the 'function' error
rm(list = ls()) 

# Load libraries
library(terra)
library(tidyterra)
library(ggplot2)
library(ggspatial)

# 1. Load your spatial datasets
# ADD THIS LINE AND UPDATE THE FILE NAME:
ndvi_stack <- rast("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/Nyeri_MODIS_NDVI_Stack.tif")

# 2. Calculate Anomalies
baseline <- mean(ndvi_stack)
ndvi_anomalies <- ndvi_stack - baseline

# 3. Load the new Constituency Shapefile
constituencies <- vect("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs/nyeri constituencies.shp")


# --- PART 2: SPATIAL CROP ---
# Isolate Nyeri Town using the correct column attribute
nyeri_town <- subset(constituencies, constituencies$ADM2_EN == "Nyeri Town")

# Ensure projections match perfectly (This will now find ndvi_anomalies successfully)
nyeri_town <- project(nyeri_town, crs(ndvi_anomalies))

# Force-crop using 'snap="out"' to ensure clean pixel boundaries
town_ext <- ext(nyeri_town)
town_anomaly <- mask(crop(ndvi_anomalies, town_ext, snap="out"), nyeri_town)

# Verify extraction dimensions
print(dim(town_anomaly))


# --- PART 3: CARTOGRAPHIC PLOT ---
ggplot() +
  geom_spatraster(data = town_anomaly) +
  facet_wrap(~lyr) +
  scale_fill_distiller(
    palette = "RdBu", 
    direction = 1, 
    limits = c(-0.15, 0.15), 
    na.value = "transparent"
  ) +
  # Add the Nyeri Town border outline
  geom_spatvector(data = nyeri_town, fill = NA, color = "black", linewidth = 1) +
  
  # Cartographic Elements (North Arrow and Scale Bar)
  annotation_north_arrow(
    location = "tr", which_north = "true", 
    style = north_arrow_fancy_orienteering(text_size = 8)
  ) +
  annotation_scale(location = "bl", width_hint = 0.4) +
  
  # Layout Styling
  theme_minimal() +
  theme(
    strip.text = element_text(size = 12, face = "bold"),
    plot.title = element_text(size = 14, face = "bold"),
    panel.grid = element_blank(), 
    legend.position = "right"
  ) +
  labs(
    title = "Spatio-Temporal NDVI Anomalies: Nyeri Town Constituency",
    subtitle = "Highlighting urban-driven vegetation stress",
    fill = "NDVI Deviation"
  )