library(sf)
library(tidyverse)
















# --- PART 1: CLEAR AND LOAD ---
# Clear everything to remove the 'function' error
rm(list = ls()) 

# Load libraries
library(sf)
library(tidyverse)
library(ggspatial)

# Load your spatial and tabular data
nyeri_geo <- st_read("D:/Desktop/OneDrive/Documents/NYERI SUCOUNTY.geojson")
rainfall_clean <- read.csv("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/data/Nyeri_SubCounty_Rainfall_Final.csv") 

# --- PART 2: DATA PREPARATION ---
# Clean names
nyeri_geo <- nyeri_geo %>% 
  rename(sub_county = subcounty) %>%
  mutate(sub_county = str_to_lower(str_trim(sub_county)))

rainfall_clean <- rainfall_clean %>%
  mutate(sub_county = str_to_lower(str_trim(sub_county)))

# Standardize names
nyeri_geo <- nyeri_geo %>%
  mutate(sub_county = case_when(
    sub_county %in% c("kieni east sub county", "kieni west sub county") ~ "kieni",
    sub_county %in% c("mathira east sub county", "mathira west sub county") ~ "mathira",
    sub_county == "mukurweini sub county" ~ "mukurweni",
    sub_county == "nyeri central sub county" ~ "nyeri town",
    sub_county == "nyeri south sub county" ~ "othaya",
    sub_county == "tetu sub county" ~ "tetu",
    TRUE ~ sub_county
  ))

# FIX: Aggregate rainfall to annual means to prevent the "many-to-many" warning
rainfall_annual <- rainfall_clean %>%
  group_by(sub_county, year) %>%
  summarise(mean_rainfall = mean(mean_rainfall, na.rm = TRUE), .groups = "drop")

# Join the aggregated data
map_data <- nyeri_geo %>% inner_join(rainfall_annual, by = "sub_county")


# --- PART 3: AUTOMATION LOOP ---
unique_years <- unique(map_data$year)

for (yr in unique_years) {
  p <- map_data %>%
    filter(year == yr) %>%
    ggplot() +
    geom_sf(aes(fill = mean_rainfall), color = "white", linewidth = 0.3) +
    
    # 1. Coordinate system handles the labels outside the frame
    coord_sf(
      datum = st_crs(4326), 
      xlim = c(36.5, 37.4), 
      ylim = c(-0.7, 0.1),
      expand = FALSE # Keeps the labels tightly aligned with the frame
    ) +
    
    # 2. Setup the colors and text
    scale_fill_viridis_c(option = "mako", direction = -1, limits = c(600, 2200), name = "Rainfall (mm)") +
    labs(
      title = paste("Nyeri County Rainfall Distribution -", yr),
      caption = "Source: CHIRPS | CRS: WGS 84"
    ) +
    
    # 3. Add Spatial Map elements
    ggspatial::annotation_north_arrow(
      location = "tr", which_north = "true", 
      style = north_arrow_fancy_orienteering(text_size = 8)
    ) +
    ggspatial::annotation_scale(location = "bl", width_hint = 0.3) +
    
    # 4. Master Styling (Title and Legend INSIDE the frame)
    theme_minimal() +
    theme(
      # Place Legend inside the frame (bottom right area)
      legend.position = c(0.90, 0.16), 
      legend.background = element_rect(fill = "white", color = "black"), 
      
      # Force Title inside the frame (pulled down by vjust)
      plot.title = element_text(hjust = 0.5, vjust = -10, face = "bold", size = 12),
      
      # Clean up the grid and add the sharp border
      panel.grid.major = element_blank(), 
      panel.grid.minor = element_blank(),
      panel.border = element_rect(color = "black", fill = NA, linewidth = 1), 
      axis.title = element_blank() 
    )
  
  # Save the map
  ggsave(
    filename = paste0("D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs/Rainfall_Map_", yr, ".png"),
    plot = p, width = 7, height = 6, dpi = 300
  )
}