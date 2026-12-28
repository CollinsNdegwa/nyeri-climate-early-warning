library(dplyr)
library(lubridate)
library(forecast)

repo_dir <- "E:/github/nyeri-climate-early-warning"
setwd(repo_dir)

chirps_path <- file.path(repo_dir, "data", "tabular", "Nyeri_Monthly_CHIRPS_1982_2026.csv")
oni_path    <- file.path(repo_dir, "data", "external", "oni.ascii.txt")
dmi_path    <- file.path(repo_dir, "data", "external", "dmi.had.long.csv")

# 1. Load CHIRPS monthly series
chirps_raw <- read.csv(chirps_path)
names(chirps_raw) <- tolower(names(chirps_raw))

rain_monthly <- chirps_raw %>%
  transmute(
    year      = as.integer(year),
    month     = as.integer(month),
    date      = make_date(year, month, 1),
    precip_mm = as.numeric(precip_mm)
  ) %>%
  arrange(date) %>%
  filter(!is.na(precip_mm))

# 2. Load ONI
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

# 3. Load DMI (filtering -9999 to NA)
dmi_raw <- read.csv(dmi_path, skip = 1, header = FALSE)
names(dmi_raw) <- c("date", "dmi")
dmi <- dmi_raw %>%
  mutate(
    date = as.Date(date),
    dmi  = ifelse(dmi == -9999, NA_real_, as.numeric(dmi))
  ) %>%
  select(date, dmi)

# 4. Merge & build 1-month lagged covariates (avoids missing late-2026 DMI in direct forecast)
df <- rain_monthly %>%
  left_join(oni, by = "date") %>%
  left_join(dmi, by = "date") %>%
  arrange(date) %>%
  mutate(
    oni_lag1 = lag(oni, 1),
    dmi_lag1 = lag(dmi, 1)
  )

train <- df %>% filter(date < as.Date("2026-01-01"))
test  <- df %>% filter(year(date) == 2026) %>% arrange(date)

cat("Train months:", nrow(train), "| Test months in 2026:", nrow(test), "\n")
print(test %>% select(date, precip_mm, oni, dmi, oni_lag1, dmi_lag1))

# 5. Fit baseline SARIMA vs. lagged SARIMAX
y_train <- ts(train$precip_mm, start = c(year(min(train$date)), month(min(train$date))), frequency = 12)
fit_sarima <- auto.arima(y_train, seasonal = TRUE, stepwise = FALSE, approximation = FALSE)

train_x <- train %>% filter(!is.na(oni_lag1), !is.na(dmi_lag1))
y_train_x <- ts(train_x$precip_mm, start = c(year(min(train_x$date)), month(min(train_x$date))), frequency = 12)
x_train <- as.matrix(train_x[, c("oni_lag1", "dmi_lag1")])
fit_sarimax <- auto.arima(y_train_x, xreg = x_train, seasonal = TRUE, stepwise = FALSE, approximation = FALSE)

h_test <- nrow(test)
fc_sarima <- as.numeric(forecast(fit_sarima, h = h_test)$mean)

x_test <- as.matrix(test[, c("oni_lag1", "dmi_lag1")])
if (any(is.na(x_test))) {
  cat("Note: some 2026 lagged xreg values are NA; using SARIMA fallback for those rows.\n")
  fc_sarimax <- fc_sarima
  ok_idx <- which(complete.cases(x_test))
  if (length(ok_idx) > 0) {
    fc_x_all <- as.numeric(forecast(fit_sarimax, h = h_test, xreg = x_test)$mean)
    fc_sarimax[ok_idx] <- fc_x_all[ok_idx]
  }
} else {
  fc_sarimax <- as.numeric(forecast(fit_sarimax, h = h_test, xreg = x_test)$mean)
}

# 6. Build 3-way monthly audit (Actual vs. SARIMA vs. SARIMAX)
audit_2026 <- test %>%
  mutate(
    month_label   = month(date, label = TRUE, abbr = TRUE),
    actual_mm     = precip_mm,
    sarima_mm     = fc_sarima,
    sarimax_mm    = fc_sarimax,
    sarima_err_mm = sarima_mm - actual_mm,
    sarimax_err_mm = sarimax_mm - actual_mm,
    sarima_pct_err  = ifelse(actual_mm > 0, 100 * (sarima_mm - actual_mm) / actual_mm, NA_real_),
    sarimax_pct_err = ifelse(actual_mm > 0, 100 * (sarimax_mm - actual_mm) / actual_mm, NA_real_)
  ) %>%
  select(date, month_label, actual_mm, sarima_mm, sarimax_mm, sarima_err_mm, sarimax_err_mm, sarima_pct_err, sarimax_pct_err)

print(audit_2026, n = 12)

# 7. Compounded windows (MAM, OND if present, and all available 2026 months)
vol_acc <- function(pred, obs) 100 * (1 - abs(pred - obs) / obs)

summ_win <- function(d, label) {
  obs_s <- sum(d$actual_mm, na.rm = TRUE)
  p1_s  <- sum(d$sarima_mm, na.rm = TRUE)
  p2_s  <- sum(d$sarimax_mm, na.rm = TRUE)
  data.frame(
    window = label,
    n_months = nrow(d),
    actual_mm = obs_s,
    sarima_mm = p1_s,
    sarimax_mm = p2_s,
    sarima_acc_pct = vol_acc(p1_s, obs_s),
    sarimax_acc_pct = vol_acc(p2_s, obs_s),
    sarima_mae_mm = mean(abs(d$actual_mm - d$sarima_mm), na.rm = TRUE),
    sarimax_mae_mm = mean(abs(d$actual_mm - d$sarimax_mm), na.rm = TRUE)
  )
}

compounded <- bind_rows(
  summ_win(audit_2026 %>% filter(month(date) %in% 3:5), "MAM (Mar-May)"),
  summ_win(audit_2026 %>% filter(month(date) %in% 10:12), "OND (Oct-Dec)"),
  summ_win(audit_2026, "All Available 2026")
)
print(compounded)

out_dir <- file.path(repo_dir, "outputs")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(audit_2026, file.path(out_dir, "2026_monthly_sarimax_audit.csv"), row.names = FALSE)
write.csv(compounded, file.path(out_dir, "2026_compounded_sarimax_audit.csv"), row.names = FALSE)




# 1. Print cleanly as a data.frame / tibble (no `n = 12` on plain data.frame)
print(as.data.frame(audit_2026), row.names = FALSE, digits = 1)

# 2. Compounded windows (MAM, OND partial Oct-Nov, and Jan-Nov)
vol_acc <- function(pred, obs) 100 * (1 - abs(pred - obs) / obs)

summ_win <- function(d, label) {
  obs_s <- sum(d$actual_mm, na.rm = TRUE)
  p1_s  <- sum(d$sarima_mm, na.rm = TRUE)
  p2_s  <- sum(d$sarimax_mm, na.rm = TRUE)
  data.frame(
    window          = label,
    n_months        = nrow(d),
    actual_mm       = round(obs_s, 1),
    sarima_mm       = round(p1_s, 1),
    sarimax_mm      = round(p2_s, 1),
    sarima_acc_pct  = round(vol_acc(p1_s, obs_s), 2),
    sarimax_acc_pct = round(vol_acc(p2_s, obs_s), 2),
    sarima_mae_mm   = round(mean(abs(d$actual_mm - d$sarima_mm), na.rm = TRUE), 1),
    sarimax_mae_mm  = round(mean(abs(d$actual_mm - d$sarimax_mm), na.rm = TRUE), 1)
  )
}

compounded <- bind_rows(
  summ_win(audit_2026 %>% filter(month(date) %in% 3:5),   "MAM (Mar-May)"),
  summ_win(audit_2026 %>% filter(month(date) %in% 10:12), "OND avail (Oct-Nov)"),
  summ_win(audit_2026,                                     "All avail 2026 (Jan-Nov)")
)
print(compounded, row.names = FALSE)

# 3. Save outputs
out_dir <- file.path(repo_dir, "outputs")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(audit_2026, file.path(out_dir, "2026_monthly_sarimax_audit.csv"), row.names = FALSE)
write.csv(compounded, file.path(out_dir, "2026_compounded_sarimax_audit.csv"), row.names = FALSE)
