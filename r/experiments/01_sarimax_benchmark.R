library(dplyr)
library(lubridate)
library(forecast)

repo_dir <- "E:/github/nyeri-climate-early-warning"
setwd(repo_dir)

# Reuse your loaded `obs_2026_monthly`, `train_df`, `fit_arima`, `fit_arimax`, `clim_mam`
# (or source 01_sarimax_benchmark.R first if running in a fresh session)

obs_clean <- obs_2026_monthly %>%
  filter(!is.nan(precip_mm), Month %in% 1:12) %>%
  arrange(Month)

# Previous model (annual baseline) & current model (ONI/DMI ARIMAX) MAM point forecasts
prev_mam_pred <- as.numeric(forecast(fit_arima, h = 1)$mean)[1]
clim_2026_jf  <- clim_mam %>% filter(Year == 2026)
curr_mam_pred <- as.numeric(forecast(fit_arimax, h = 1, xreg = as.matrix(clim_2026_jf[, c("oni_jf", "dmi_jf")]))$mean)[1]

# Allocate MAM forecast across Mar-May using historical 1982-2025 MAM share weights (placeholder if no monthly prev model is saved)
mam_weights <- c(0.30, 0.45, 0.25) # replace with your v0.1 monthly shares if available

audit_monthly <- tibble::tibble(
  Month = 1:12,
  Month_Label = month(make_date(2026, 1:12, 1), label = TRUE, abbr = TRUE)
) %>%
  left_join(obs_clean %>% select(Month, actual_mm = precip_mm), by = "Month") %>%
  mutate(
    prev_model_mm = case_when(
      Month == 3 ~ prev_mam_pred * mam_weights[1],
      Month == 4 ~ prev_mam_pred * mam_weights[2],
      Month == 5 ~ prev_mam_pred * mam_weights[3],
      TRUE ~ NA_real_
    ),
    curr_model_mm = case_when(
      Month == 3 ~ curr_mam_pred * mam_weights[1],
      Month == 4 ~ curr_mam_pred * mam_weights[2],
      Month == 5 ~ curr_mam_pred * mam_weights[3],
      TRUE ~ NA_real_
    ),
    prev_err_pct = ifelse(!is.na(actual_mm) & actual_mm > 0 & !is.na(prev_model_mm),
                          100 * (prev_model_mm - actual_mm) / actual_mm, NA_real_),
    curr_err_pct = ifelse(!is.na(actual_mm) & actual_mm > 0 & !is.na(curr_model_mm),
                          100 * (curr_model_mm - actual_mm) / actual_mm, NA_real_)
  )

print(audit_monthly, n = 12)

compounded_mam <- audit_monthly %>%
  filter(Month %in% 3:5) %>%
  summarise(
    actual_mam = sum(actual_mm, na.rm = TRUE),
    prev_mam   = sum(prev_model_mm, na.rm = TRUE),
    curr_mam   = sum(curr_model_mm, na.rm = TRUE),
    prev_acc   = 100 * (1 - abs(prev_mam - actual_mam) / actual_mam),
    curr_acc   = 100 * (1 - abs(curr_mam - actual_mam) / actual_mam)
  )

print(compounded_mam)

out_dir <- file.path(repo_dir, "outputs")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(audit_monthly, file.path(out_dir, "2026_monthly_audit_partial.csv"), row.names = FALSE)
