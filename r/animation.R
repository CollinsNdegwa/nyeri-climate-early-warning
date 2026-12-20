# Load the image processing library
library(magick)

# ==========================================
# 1. SETUP DIRECTORIES
# ==========================================
# Point directly to the folder where your loop just saved the 44 maps
base_output_dir <- "D:/Spatio_Temporal Trend Analysis and Predictive Modeling of Rainfall Variability in Nyeri County A Geostatistical Approach (1990_2026)/outputs"
map_folder <- file.path(base_output_dir, "Annual_Isohyetal_Maps")

# ==========================================
# 2. IMPORT AND SORT IMAGES
# ==========================================
cat("Scanning directory for Isohyetal maps...\n")

# List all PNG files in the folder. 
# Because your loop named them sequentially (1982, 1983, etc.), R will naturally sort them in perfect chronological order.
map_files <- list.files(path = map_folder, pattern = "Isohyetal_Rainfall_.*\\.png$", full.names = TRUE)

# Double-check that all 44 maps were found
if(length(map_files) == 0) {
  stop("No maps found! Double-check the folder path.")
} else {
  cat("Successfully found", length(map_files), "maps. Stitching them together now...\n")
}

# Read all the images into a single magick image stack
image_stack <- image_read(map_files)

# ==========================================
# 3. ANIMATE AND EXPORT
# ==========================================
cat("Generating the time-lapse animation. This might take a minute depending on RAM...\n")

# Animate the stack. 
# fps = 2 means it will show 2 years per second (a 22-second GIF). You can increase this if you want it to move faster.
rainfall_gif <- image_animate(image_stack, fps = 2, dispose = "previous")

# Define the final export path for the video
output_gif_path <- file.path(base_output_dir, "Nyeri_Rainfall_Timelapse_1982_2025.gif")

# Save it to your outputs folder
image_write(rainfall_gif, path = output_gif_path)

cat("\nSuccess! Your time-lapse GIF has been saved to:\n", output_gif_path, "\n")









