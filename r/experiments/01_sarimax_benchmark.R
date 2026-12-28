library(here)
library(dplyr)
library(lubridate)
library(forecast)

setwd("E:/github/nyeri-climate-early-warning")
getwd()  # verify it prints E:/github/nyeri-climate-early-warning

repo_dir <- getwd()
oni_path <- file.path(repo_dir, "data", "external", "oni.ascii.txt")
dmi_path <- file.path(repo_dir, "data", "external", "dmi.had.long.csv")

oni_raw <- read.table(oni_path, header = TRUE)


season_map <- c(
  DJF = 1, JFM = 2, FMA = 3, MAM = 4, AMJ = 5, MJJ = 6,
  JJA = 7, JAS = 8, ASO = 9, SON = 10, OND = 11, NDJ = 12
)

oni <- oni_raw %>%
  mutate(
    month = unname(season_map[SEAS]),
    date  = make_date(YR, month, 1),
    oni   = ANOM
  ) %>%
  select(date, oni)

# 2. Load & normalize DMI (1870-present, filtering out -9999)
dmi_raw <- read.csv("data/external/dmi.had.long.csv", header = TRUE)
names(dmi_raw) <- c("date", "dmi")

dmi <- dmi_raw %>%
  mutate(
    date = as.Date(date),
    dmi  = ifelse(dmi == -9999, NA, dmi)
  ) %>%
  select(date, dmi)

# 3. Quick check on your 1982-2026 overlap
indices <- oni %>%
  inner_join(dmi, by = "date") %>%
  filter(date >= as.Date("1982-01-01")) %>%
  arrange(date)

cat("Matched index rows (1982-present):", nrow(indices), "\n")
print(head(indices))
print(tail(indices))
