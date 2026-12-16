# =============================================================================
# overview_plots.R
# Island Time, Interrupted: Tourism Dependence and the COVID Cliff
# Public-facing overview figures.
# Depends on: 01_data_acquisition.R and 02_data_quality.R (and 05_recovery_analysis.R
#             for recovery_index.csv). Run from the repository root.
# =============================================================================

library(here)
library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(scales)
library(ggrepel)

source(here("R", "theme_utils.R"))

processed <- here("data", "processed")
fig_dir <- here("output", "figures")
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

required_files <- c(
  "baseline_shock_recovery.csv",
  "analytical_panel.csv",
  "recovery_index.csv"
)
missing_files <- required_files[
  !file.exists(file.path(processed, required_files))
]
if (length(missing_files) > 0) {
  stop(
    "Missing processed data: ",
    paste(missing_files, collapse = ", "),
    ". Run 01_data_acquisition.R, 02_data_quality.R, and 05_recovery_analysis.R first."
  )
}

baseline <- read_csv(
  file.path(processed, "baseline_shock_recovery.csv"),
  show_col_types = FALSE
)
analytical <- read_csv(
  file.path(processed, "analytical_panel.csv"),
  show_col_types = FALSE
)
recovery_idx <- read_csv(
  file.path(processed, "recovery_index.csv"),
  show_col_types = FALSE
)

required_columns <- list(
  baseline = c(
    "iso3", "country", "sids_region", "vspend_mean_1519",
    "vspend_n_1519", "vspend_thin_1519", "gdp_growth_pct_2020",
    "in_primary_shock_sample"
  ),
  analytical = c("iso3", "year", "gdp_real_const2015usd"),
  recovery = c(
    "iso3", "year", "gdp_index", "gdppc_index",
    "vspend_mean_1519", "sids_region"
  )
)

for (dataset_name in names(required_columns)) {
  data_obj <- switch(
    dataset_name,
    baseline = baseline,
    analytical = analytical,
    recovery = recovery_idx
  )
  absent <- setdiff(required_columns[[dataset_name]], names(data_obj))
  if (length(absent) > 0) {
    stop(
      "Missing required columns in ",
      dataset_name,
      ": ",
      paste(absent, collapse = ", ")
    )
  }
}

short_labels <- c(
  ATG = "Antigua", ABW = "Aruba", BHS = "Bahamas", BMU = "Bermuda",
  BRB = "Barbados", COM = "Comoros", CPV = "Cabo Verde", CUB = "Cuba",
  CUW = "Curacao", CYM = "Cayman Is.", DMA = "Dominica", DOM = "Dom. Rep.",
  FJI = "Fiji", GNB = "Guinea-Bissau", GRD = "Grenada", HTI = "Haiti",
  KIR = "Kiribati", KNA = "St. Kitts", LCA = "St. Lucia", MDV = "Maldives",
  MHL = "Marshall Is.", MUS = "Mauritius", NRU = "Nauru", PLW = "Palau",
  PNG = "Papua New Guinea", PRI = "Puerto Rico", SLB = "Solomon Is.",
  SGP = "Singapore", STP = "São Tomé", SUR = "Suriname", SXM = "Sint Maarten",
  SYC = "Seychelles", TLS = "Timor-Leste", TON = "Tonga", TTO = "Trinidad",
  TUV = "Tuvalu", VCT = "St. Vincent", VIR = "US Virgin Is.",
  VUT = "Vanuatu", WSM = "Samoa"
)

clean_label <- function(iso3) {
  unname(ifelse(iso3 %in% names(short_labels), short_labels[iso3], iso3))
}

region_palette <- function(pal) {
  c(
    Caribbean = pal$series1,
    Pacific = pal$series2,
    AIMS = pal$series3
  )
}

overview_theme <- function(pal) {
  make_fn_theme(pal) +
    theme(
      panel.grid.major = element_blank(),
      panel.grid.minor = element_blank(),
      axis.ticks = element_blank(),
      legend.position = "bottom",
      legend.direction = "horizontal"
    )
}

# =============================================================================
# Figure 1: ranked tourism exposure
# =============================================================================

fig1_data <- baseline |>
  filter(
    in_primary_shock_sample,
    !is.na(vspend_mean_1519)
  ) |>
  mutate(
    label = clean_label(iso3),
    thin = vspend_thin_1519
  ) |>
  arrange(vspend_mean_1519) |>
  mutate(label = factor(label, levels = label))

if (nrow(fig1_data) < 5) {
  stop("Insufficient primary-shock observations for Figure 1.")
}

thin_count <- sum(fig1_data$thin)

caption_fig1 <- paste0(
  "Source: OWID / UN Tourism. ",
  "Gross international visitor spending relative to GDP; 2015–2019 mean. ",
  "Primary shock sample (N = ", nrow(fig1_data), "). ",
  "\nOpen point: one annual baseline observation. ",
  if (thin_count == 1) "Kiribati baseline is thin." else ""
)

build_fig1 <- function(pal) {
  pal_reg <- region_palette(pal)

  ggplot(
    fig1_data,
    aes(x = vspend_mean_1519, y = label)
  ) +
    geom_segment(
      aes(
        x = 0,
        xend = vspend_mean_1519,
        color = sids_region
      ),
      linewidth = 0.65,
      alpha = 0.85
    ) +
    geom_point(
      aes(
        color = sids_region,
        shape = thin
      ),
      size = 2.8,
      stroke = 0.9
    ) +
    geom_text(
      aes(
        label = paste0(" ", number(vspend_mean_1519, accuracy = 0.1), "%")
      ),
      hjust = -0.15,
      size = 2.7,
      color = pal$text
    ) +
    scale_color_manual(
      values = pal_reg,
      name = NULL,
      drop = FALSE
    ) +
    scale_shape_manual(
      values = c(`FALSE` = 16, `TRUE` = 21),
      guide = "none"
    ) +
    scale_x_continuous(
      labels = label_number(suffix = "%"),
      expand = expansion(mult = c(0, 0.16))
    ) +
    labs(
      title = "Tourism exposure varied sharply across island economies",
      subtitle = "International visitor spending as a share of GDP, 2015–2019 average",
      x = NULL,
      y = NULL,
      caption = caption_fig1
    ) +
    overview_theme(pal) +
    theme(
      axis.text.y = element_text(size = 7.3),
      axis.text.x = element_text(size = 8),
      plot.title = element_text(size = 12.5),
      legend.position = "bottom",
      legend.direction = "horizontal",
      legend.text = element_text(size = 8),
      legend.key.width = unit(0.9, "cm")
    )
}

save_fig_dual(
  build_fig1(pal_archipelago_light),
  build_fig1(pal_archipelago_dark),
  "overview_01_tourism_exposure",
  fig_dir,
  w = 8.5,
  h = 10
)

# =============================================================================
# Figure 2: tourism exposure and the initial shock
# =============================================================================

fig2_data <- baseline |>
  filter(
    in_primary_shock_sample,
    !is.na(vspend_mean_1519),
    !is.na(gdp_growth_pct_2020)
  ) |>
  mutate(
    label = clean_label(iso3),
    thin = vspend_thin_1519
  )

if (nrow(fig2_data) < 6) {
  stop("Insufficient observations for Figure 2.")
}

fit2 <- lm(gdp_growth_pct_2020 ~ vspend_mean_1519, data = fig2_data)
slope2 <- coef(fit2)[["vspend_mean_1519"]]
r2_2 <- summary(fit2)$r.squared
r2_corr <- cor(
  fig2_data$vspend_mean_1519,
  fig2_data$gdp_growth_pct_2020
)

p2 <- coef(summary(fit2))[2, 4]

p_label <- if (p2 < 0.001) {
  "<0.001"
} else {
  formatC(p2, format = "f", digits = 3)
}

fig2_stats <- paste0(
  "Slope = ", number(slope2, accuracy = 0.01),
  "\nr = ", number(r2_corr, accuracy = 0.01),
  "  |  p = ", p_label
)

caption_fig2 <- paste0(
  "Sources: OWID / UN Tourism and World Bank WDI. ",
  "Primary shock sample (N = ", nrow(fig2_data),
  "); 2015–2019 baseline. ",
  "Association only; not a causal effect."
)

build_fig2 <- function(pal) {
  pal_reg <- region_palette(pal)

  ggplot(
    fig2_data,
    aes(x = vspend_mean_1519, y = gdp_growth_pct_2020)
  ) +
    geom_hline(yintercept = 0, color = pal$reference, linewidth = 0.5) +
    geom_smooth(
      method = "lm",
      formula = y ~ x,
      se = TRUE,
      color = pal$muted,
      fill = paste0(pal$muted, "35"),
      linewidth = 0.7,
      alpha = 0.25
    ) +
    geom_point(
      aes(color = sids_region, shape = thin),
      size = 3,
      alpha = 0.9
    ) +
    geom_text_repel(
      data = fig2_data,
      aes(label = label),
      color = pal$text,
      size = 2.7,
      box.padding = 0.35,
      point.padding = 0.25,
      min.segment.length = 0,
      segment.color = pal$muted,
      segment.alpha = 0.6,
      segment.linewidth = 0.3,
      max.overlaps = Inf,
      seed = 42,
      show.legend = FALSE
    ) +
    annotate(
      "text",
      x = Inf,
      y = Inf,
      label = fig2_stats,
      hjust = 1,
      vjust = 1,
      size = 2.9,
      lineheight = 1.1,
      color = pal$muted
    ) +
    scale_color_manual(values = pal_reg, name = NULL) +
    scale_shape_manual(
      values = c(`FALSE` = 16, `TRUE` = 1),
      guide = "none"
    ) +
    scale_x_continuous(
      labels = label_number(suffix = "%"),
      limits = c(0, 65),
      breaks = seq(0, 60, 10),
      expand = expansion(mult = c(0.02, 0.04))
    ) +
    scale_y_continuous(
      labels = label_number(suffix = "%"),
      expand = expansion(mult = c(0.06, 0.06))
    ) +
    labs(
      title = "Greater tourism exposure, deeper 2020 contractions",
      subtitle = "Pre-pandemic visitor spending (% of GDP) and 2020 real GDP growth",
      x = "International visitor spending (% of GDP)",
      y = "Real GDP growth, 2020",
      caption = caption_fig2
    ) +
    overview_theme(pal) +
    theme(
      legend.position = "bottom",
      panel.grid.major.y = element_line(color = pal$grid, linewidth = 0.35)
    )
}

save_fig_dual(
  build_fig2(pal_archipelago_light),
  build_fig2(pal_archipelago_dark),
  "overview_02_initial_shock",
  fig_dir,
  w = 8.5,
  h = 6.5
)

cat(
  "Figure 2 calculated OLS slope:",
  round(slope2, 3),
  "percentage points per exposure point; R-squared:",
  round(r2_2, 3),
  "\n"
)

# =============================================================================
# Figure 3: uneven recovery paths
# =============================================================================

fig3_data <- recovery_idx |>
  filter(!is.na(gdp_index), year %in% 2015:2025)

fig3_median <- fig3_data |>
  group_by(sids_region, year) |>
  summarise(
    median_gdp_index = median(gdp_index, na.rm = TRUE),
    n = n(),
    .groups = "drop"
  )

annual_gdp_n <- fig3_data |>
  distinct(iso3, year) |>
  count(year, name = "n")

n_2020 <- annual_gdp_n$n[annual_gdp_n$year == 2020]
n_2024 <- annual_gdp_n$n[annual_gdp_n$year == 2024]
n_2025 <- annual_gdp_n$n[annual_gdp_n$year == 2025]

caption_fig3 <- paste0(
  "Source: World Bank WDI, real GDP in constant 2015 USD. ",
  "Primary shock sample. 2019 = 100. ",
  "Annual coverage varies; 2025 is preliminary."
)

build_fig3 <- function(pal) {
  pal_reg <- region_palette(pal)

  ggplot(
    fig3_data,
    aes(x = year, y = gdp_index, group = iso3)
  ) +
    geom_hline(
      yintercept = 100,
      color = pal$reference,
      linewidth = 0.7
    ) +
    # Individual economies: deliberately subdued
    geom_line(
      aes(color = sids_region),
      linewidth = 0.45,
      alpha = 0.22
    ) +
    # Regional median: the visual anchor
    geom_line(
      data = fig3_median,
      aes(
        x = year,
        y = median_gdp_index,
        color = sids_region,
        group = sids_region
      ),
      inherit.aes = FALSE,
      linewidth = 1.25,
      alpha = 1
    ) +
    facet_wrap(~sids_region, ncol = 1) +
    scale_color_manual(values = pal_reg, guide = "none") +
    scale_x_continuous(
      breaks = c(2015, 2019, 2023, 2025),
      labels = c("2015", "2019", "2023", "2025")
    ) +
    scale_y_continuous(
      breaks = seq(60, 160, 20),
      limits = c(55, 165)
    ) +
    labs(
      title = "The road back was uneven",
      subtitle = paste0(
        "Real GDP trajectories, 2015–2025 (2019 = 100). ",
        "Bold line: regional median."
      ),
      x = NULL,
      y = "Real GDP index",
      caption = caption_fig3
    ) +
    overview_theme(pal) +
    theme(
      strip.background = element_blank(),
      strip.text = element_text(face = "bold", size = 9),
      panel.spacing = unit(1.1, "lines"),
      legend.position = "none",
      panel.grid.major.y = element_line(
        color = pal$grid,
        linewidth = 0.35
      )
    )
}

save_fig_dual(
  build_fig3(pal_archipelago_light),
  build_fig3(pal_archipelago_dark),
  "overview_03_recovery_paths",
  fig_dir,
  w = 9,
  h = 10
)

# =============================================================================
# Figure 4: common-sample aggregate vs per-capita recovery
# =============================================================================

common_recovery <- recovery_idx |>
  filter(
    year == 2024,
    !is.na(vspend_mean_1519),
    !is.na(gdp_index),
    !is.na(gdppc_index)
  ) |>
  mutate(label = clean_label(iso3))

if (nrow(common_recovery) < 6) {
  stop("Insufficient common complete cases for Figure 4.")
}

if (nrow(common_recovery) != n_distinct(common_recovery$iso3)) {
  stop("Figure 4 common sample contains duplicate economies.")
}

fit_gdp <- lm(gdp_index ~ vspend_mean_1519, data = common_recovery)
fit_gdppc <- lm(gdppc_index ~ vspend_mean_1519, data = common_recovery)

gdp_slope <- coef(fit_gdp)[["vspend_mean_1519"]]
gdppc_slope <- coef(fit_gdppc)[["vspend_mean_1519"]]
gdp_p <- coef(summary(fit_gdp))[2, 4]
gdppc_p <- coef(summary(fit_gdppc))[2, 4]
gdp_r <- cor(
  common_recovery$vspend_mean_1519,
  common_recovery$gdp_index,
  use = "complete.obs"
)
gdppc_r <- cor(
  common_recovery$vspend_mean_1519,
  common_recovery$gdppc_index,
  use = "complete.obs"
)

fig4_long <- common_recovery |>
  select(
    iso3, label, sids_region, vspend_mean_1519,
    gdp_index, gdppc_index
  ) |>
  pivot_longer(
    cols = c(gdp_index, gdppc_index),
    names_to = "measure",
    values_to = "recovery_index"
  ) |>
  mutate(
    measure = recode(
      measure,
      gdp_index = "Aggregate real GDP",
      gdppc_index = "Real GDP per capita"
    ),
    measure = factor(
      measure,
      levels = c("Aggregate real GDP", "Real GDP per capita")
    )
  )

fig4_stats <- tibble(
  measure = factor(
    c("Aggregate real GDP", "Real GDP per capita"),
    levels = c("Aggregate real GDP", "Real GDP per capita")
  ),
  x = rep(63, 2),
  y = rep(126, 2),
  label = c(
    paste0(
      "Slope = ", number(gdp_slope, accuracy = 0.01),
      "\nr = ", number(gdp_r, accuracy = 0.01),
      "  |  p = ", number(gdp_p, accuracy = 0.001)
    ),
    paste0(
      "Slope = ", number(gdppc_slope, accuracy = 0.01),
      "\nr = ", number(gdppc_r, accuracy = 0.01),
      "  |  p = ", number(gdppc_p, accuracy = 0.001)
    )
  )
)

caption_fig4 <- paste0(
  "Sources: OWID / UN Tourism; World Bank WDI. ",
  "Common complete-case sample (N = ", nrow(common_recovery),
  "); 2019 = 100 in 2024."
)

build_fig4 <- function(pal) {
  pal_reg <- region_palette(pal)

  ggplot(
    fig4_long,
    aes(x = vspend_mean_1519, y = recovery_index)
  ) +
    geom_hline(
      yintercept = 100,
      color = pal$reference,
      linewidth = 0.7,
      linetype = "dashed"
    ) +
    geom_smooth(
      aes(group = measure),
      method = "lm",
      formula = y ~ x,
      se = TRUE,
      color = pal$muted,
      linewidth = 0.6
    ) +
    geom_point(
      aes(color = sids_region),
      size = 2.8,
      alpha = 0.9
    ) +
    geom_text_repel(
      data = fig4_long,
      aes(label = label),
      color = pal$text,
      size = 2.5,
      box.padding = 0.35,
      point.padding = 0.25,
      min.segment.length = 0,
      segment.color = pal$muted,
      segment.alpha = 0.6,
      segment.linewidth = 0.3,
      max.overlaps = Inf,
      seed = 42,
      show.legend = FALSE
    ) +
    geom_text(
      data = fig4_stats,
      aes(x = x, y = y, label = label),
      inherit.aes = FALSE,
      hjust = 1,
      vjust = 1,
      size = 2.9,
      lineheight = 1.1,
      color = pal$muted
    ) +
    facet_wrap(~measure, ncol = 2) +
    scale_color_manual(values = pal_reg, name = NULL) +
    scale_x_continuous(
      labels = label_number(suffix = "%"),
      limits = c(0, 65),
      breaks = seq(0, 60, 20),
      expand = expansion(mult = c(0.02, 0.04))
    ) +
    scale_y_continuous(
      limits = c(80, 130),
      breaks = seq(80, 130, 10),
      expand = expansion(mult = c(0.02, 0.02))
    ) +
    labs(
      title = "No clear relationship between tourism exposure and 2024 recovery",
      subtitle = "Pre-pandemic visitor spending and 2024 GDP indices (2019 = 100)",
      x = "International visitor spending (% of GDP)",
      y = "Recovery index (2019 = 100)",
      caption = caption_fig4
    ) +
    overview_theme(pal) +
    theme(
      strip.background = element_blank(),
      strip.text = element_text(face = "bold", size = 9.5),
      panel.spacing = unit(1.2, "lines"),
      panel.grid.major.y = element_line(color = pal$grid, linewidth = 0.35)
    )
}

save_fig_dual(
  build_fig4(pal_archipelago_light),
  build_fig4(pal_archipelago_dark),
  "overview_04_recovery_comparison",
  fig_dir,
  w = 10.5,
  h = 6.2
)

common_iso <- sort(common_recovery$iso3)
cat("\nFigure 4 common sample N =", nrow(common_recovery), "\n")
cat("ISO3:", paste(common_iso, collapse = ", "), "\n")
cat(
  "Aggregate GDP: Pearson r =", round(gdp_r, 3),
  "; p =", format(gdp_p, digits = 4), "\n"
)
cat(
  "GDP per capita: Pearson r =", round(gdppc_r, 3),
  "; p =", format(gdppc_p, digits = 4), "\n"
)

message("Done: overview_plots.R")
