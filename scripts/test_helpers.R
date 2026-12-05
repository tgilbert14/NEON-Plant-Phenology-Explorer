#!/usr/bin/env Rscript

# Fail-closed fixtures for the Plant Phenology scientific contracts. These tests
# use no network. Run from the repository root with the pinned app runtime:
#   Rscript scripts/test_helpers.R

args <- commandArgs(trailingOnly = FALSE)
file_arg <- sub("^--file=", "", args[grepl("^--file=", args)])
root <- if (length(file_arg)) normalizePath(file.path(dirname(file_arg), "..")) else
  normalizePath(".")

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(tibble)
  library(RColorBrewer)
})
source(file.path(root, "R", "phe_helpers.R"), chdir = TRUE)

passed <- 0L
check <- function(ok, label) {
  if (!isTRUE(ok)) stop(sprintf("FAIL: %s", label), call. = FALSE)
  passed <<- passed + 1L
  cat(sprintf("PASS %02d: %s\n", passed, label))
}

obs_row <- function(individualID, year, dayOfYear, status,
                    phenophaseName = "Breaking leaf buds",
                    scientificName = "Species alpha",
                    growthForm = "deciduous broadleaf",
                    is_species = TRUE) {
  tibble(
    individualID = individualID,
    scientificName = scientificName,
    growthForm = growthForm,
    phenophaseName = phenophaseName,
    year = as.integer(year),
    dayOfYear = as.numeric(dayOfYear),
    status = status,
    is_species = is_species
  )
}

# One yes and one no visit for A in 2020 collapse to one yes opportunity. A in
# 2021 remains a separate no opportunity. B/C/D supply three more no
# opportunities, making yes=1, n=5, rate=20. An uncertain E is excluded.
clock_fixture <- bind_rows(
  obs_row("A", 2020, 1, "no"),
  obs_row("A", 2020, 2, "yes"),
  obs_row("A", 2021, 1, "no"),
  obs_row("B", 2020, 1, "no"),
  obs_row("C", 2020, 1, "no"),
  obs_row("D", 2020, 1, "no"),
  obs_row("E", 2020, 1, "uncertain")
)
clock <- weekly_yesrate(clock_fixture)
check(nrow(clock) == 1L && clock$week[[1L]] == 1L &&
        clock$yes[[1L]] == 1L && clock$n[[1L]] == 5L &&
        identical(clock$rate[[1L]], 20),
      "clock collapses visits within plant-year-week but preserves year opportunities")

clock_sparse <- bind_rows(
  obs_row("A", 2020, 8, "yes"), obs_row("B", 2020, 8, "yes"),
  obs_row("C", 2020, 8, "yes"), obs_row("D", 2020, 8, "yes")
)
check(is.null(weekly_yesrate(clock_sparse)) || nrow(weekly_yesrate(clock_sparse)) == 0L,
      "clock suppresses weeks with fewer than five scored plant-year opportunities")

onset_fixture <- bind_rows(
  obs_row("I1", 2020, 100, "no"),
  obs_row("I1", 2020, 106, "yes"),
  obs_row("I2", 2020, 110, "yes")
)
on <- onset(onset_fixture)
i1 <- on[on$individualID == "I1", ]
i2 <- on[on$individualID == "I2", ]
check(nrow(on) == 2L && i1$onset_doy[[1L]] == 103 &&
        identical(i1$left_censored[[1L]], FALSE) &&
        i2$onset_doy[[1L]] == 110 && identical(i2$left_censored[[1L]], TRUE),
      "onset uses the no-to-yes midpoint and preserves left censoring")

# Two green-up phenophases per plant must first collapse to the earliest onset for
# that plant-year; the species-year support remains three plants, never six rows.
trend_year <- function(y) bind_rows(
  obs_row("T1", y, 100, "no", "Breaking leaf buds"),
  obs_row("T1", 2020, 104, "yes", "Breaking leaf buds"),
  obs_row("T1", 2020, 101, "no", "Initial growth"),
  obs_row("T1", 2020, 107, "yes", "Initial growth"),
  obs_row("T2", 2020, 102, "no", "Breaking leaf buds"),
  obs_row("T2", 2020, 108, "yes", "Breaking leaf buds"),
  obs_row("T2", 2020, 103, "no", "Initial growth"),
  obs_row("T2", 2020, 109, "yes", "Initial growth"),
  obs_row("T3", 2020, 104, "no", "Breaking leaf buds"),
  obs_row("T3", 2020, 110, "yes", "Breaking leaf buds"),
  obs_row("T3", 2020, 105, "no", "Initial growth"),
  obs_row("T3", 2020, 111, "yes", "Initial growth")
)
trend_fixture <- bind_rows(lapply(2019:2021, function(y) { d <- trend_year(y); d$year <- as.integer(y); d }))
tr <- onset_trend(trend_fixture)
check(nrow(tr) == 3L && all(tr$n == 3L) && all(tr$onset == 105),
      "onset trend de-pseudoreplicates phenophases to one value per plant-year")

# Green-up observations from only two individuals create candidate onsets, but no
# supported species-year. The public contract is an unavailable trend (NULL), not
# an empty data-frame container that can look like a valid derived table.
trend_sparse_fixture <- bind_rows(
  obs_row("S1", 2020, 100, "no"),
  obs_row("S1", 2020, 104, "yes"),
  obs_row("S2", 2020, 102, "no"),
  obs_row("S2", 2020, 108, "yes")
)
check(is.null(onset_trend(trend_sparse_fixture)),
      "onset trend normalizes an all-suppressed result to unavailable NULL")

# Two flushes in one year: leaves on days 1 and 8 (no on 15), off until day 50,
# then on days 57 and 64 (no on 71). Each run spans midpoint to midpoint, so the
# span is (11.5 - 1) + (67.5 - 53.5) = 24.5 days; leaf_weeks keeps the old
# weeks-with-yes x 7 (4 weeks = 28) as a QC column.
leaf_fixture <- bind_rows(
  obs_row("L1", 2020, 1, "yes", "Leaves"), obs_row("L1", 2020, 8, "yes", "Leaves"),
  obs_row("L1", 2020, 15, "no", "Leaves"), obs_row("L1", 2020, 50, "no", "Leaves"),
  obs_row("L1", 2020, 57, "yes", "Leaves"), obs_row("L1", 2020, 64, "yes", "Leaves"),
  obs_row("L1", 2020, 71, "no", "Leaves")
)
ko <- key_onsets(leaf_fixture)
check(nrow(ko) == 1L && ko$leaf_active[[1L]] == 24.5 && ko$leaf_weeks[[1L]] == 28L && ko$leaf_off[[1L]] == 64,
      "leaf-active is the interval-censored span of each leaf run and supports multiple flushes")

# A missed mid-season visit does not shorten the season (weeks x 7 did): the
# same plant seen every week or every other week spans the same run.
leaf_dense <- bind_rows(obs_row("L2", 2020, 0, "no", "Leaves"),
  obs_row("L2", 2020, seq(7, 98, by = 7), "yes", "Leaves"), obs_row("L2", 2020, 105, "no", "Leaves"))
leaf_sparse <- bind_rows(obs_row("L2", 2020, 0, "no", "Leaves"),
  obs_row("L2", 2020, seq(7, 98, by = 14), "yes", "Leaves"), obs_row("L2", 2020, 98, "yes", "Leaves"),
  obs_row("L2", 2020, 105, "no", "Leaves"))
check(identical(leaf_spans(leaf_dense)$leaf_active, leaf_spans(leaf_sparse)$leaf_active) &&
        leaf_spans(leaf_dense)$leaf_weeks > leaf_spans(leaf_sparse)$leaf_weeks,
      "leaf-active span is robust to missed mid-season visits while leaf_weeks is not")

coverage <- greenup_coverage(tibble(
  individualID = c("G1", "G2", "G3", "G4"),
  greenup = c(100, NA, 120, NA)
))
check(identical(coverage, 0.5),
      "green-up coverage uses the full tagged-plant denominator and retains structural NA")

gradient_fixture <- tibble(
  scientificName = c(rep("Species alpha", 4), rep("Species beta", 2)),
  greenup = c(100, 103, 103, 107, 130, 132),
  lat = c(30, 31, 32, 33, 30, 31),
  n_years = 3L
)
gradient <- within_species_gradient(gradient_fixture, min_sites = 4)
check(!is.null(gradient) && gradient$species == "Species alpha" &&
        gradient$n_sites == 4L && abs(gradient$slope - 2.1) < 1e-12 &&
        is.finite(gradient$lo) && is.finite(gradient$hi),
      "within-species gradient holds taxonomy constant and carries support plus CI")

# --- audit 2026-10-18 item 12 fixtures ------------------------------------
# n_years must count contributing years, not collapse to 0/1 (summarise
# reassignment gotcha): two plants watched three years each.
ny_fixture <- bind_rows(lapply(2019:2021, function(y) bind_rows(
  obs_row("N1", y, 100, "no"), obs_row("N1", y, 110, "yes"),
  obs_row("N1", y, 150, "yes", "Leaves"), obs_row("N1", y, 157, "yes", "Leaves"),
  obs_row("N2", y, 100, "no"), obs_row("N2", y, 114, "yes"))))
ny_inds <- tibble(individualID = c("N1", "N2"), scientificName = "Species alpha",
                  growthForm = "deciduous broadleaf", plotID = "P1", is_species = TRUE)
ny <- individual_summary(ny_fixture, ny_inds)
check(all(ny$greenup_n_years == 3L) && ny$leaf_active_n_years[ny$individualID == "N1"] == 3L &&
        ny$leaf_active_n_years[ny$individualID == "N2"] == 0L && all(ny$n_years == 3L),
      "per-metric n_years count every contributing year (no summarise reassignment cap)")

# A valid date with a blank dayOfYear is repaired from the date, not dropped.
doy_fixture <- tibble(individualID = "D1", date = as.Date(c("2017-02-14", "2017-03-01")),
                      dayOfYear = c(NA_integer_, 60L))
check(identical(normalize_doy(doy_fixture)$dayOfYear, c(45L, 60L)),
      "normalize_doy fills a blank dayOfYear from its valid date")

# Young leaves is green-up only for the fallback forms, only when no bud-break
# onset exists that plant-year, and the source is recorded.
yl_fixture <- bind_rows(
  obs_row("Y1", 2020, 60, "no", "Young leaves", growthForm = "Drought deciduous broadleaf"),
  obs_row("Y1", 2020, 70, "yes", "Young leaves", growthForm = "Drought deciduous broadleaf"),
  obs_row("Y2", 2020, 60, "no", "Young leaves", growthForm = "Deciduous broadleaf"),
  obs_row("Y2", 2020, 70, "yes", "Young leaves", growthForm = "Deciduous broadleaf"),
  obs_row("Y3", 2020, 80, "no", "Initial growth", growthForm = "Drought deciduous broadleaf"),
  obs_row("Y3", 2020, 90, "yes", "Initial growth", growthForm = "Drought deciduous broadleaf"),
  obs_row("Y3", 2020, 60, "no", "Young leaves", growthForm = "Drought deciduous broadleaf"),
  obs_row("Y3", 2020, 70, "yes", "Young leaves", growthForm = "Drought deciduous broadleaf"),
  obs_row("Y4", 2020, 60, "no", "Young leaves", growthForm = "Evergreen broadleaf - no leaf buds"),
  obs_row("Y4", 2020, 70, "yes", "Young leaves", growthForm = "Evergreen broadleaf - no leaf buds"))
yg <- greenup_onsets(yl_fixture)
check(identical(yg$greenup[yg$individualID == "Y1"], 65) &&
        identical(yg$greenup_source[yg$individualID == "Y1"], "young-leaves") &&
        !"Y2" %in% yg$individualID && !"Y4" %in% yg$individualID &&
        identical(yg$greenup[yg$individualID == "Y3"], 85) &&
        identical(yg$greenup_source[yg$individualID == "Y3"], "bud-break"),
      "Young-leaves green-up fallback is form-scoped, per plant-year, and bud-break wins")

# The species-year onset trend stays bud-break-only: three drought-deciduous
# plants with only a Young-leaves first flush give a per-plant green-up but no
# trend point (rain-driven flushes are not a single-cycle annual onset).
yl_trend <- bind_rows(lapply(c("Z1", "Z2", "Z3"), function(id) bind_rows(lapply(2019:2021, function(y) bind_rows(
  obs_row(id, y, 60, "no", "Young leaves", growthForm = "Drought deciduous broadleaf"),
  obs_row(id, y, 70, "yes", "Young leaves", growthForm = "Drought deciduous broadleaf"))))))
check(nrow(greenup_onsets(yl_trend)) == 9L && all(site_year_support(yl_trend)$greenup_supported) &&
        is.null(onset_trend(yl_trend)),
      "onset trend excludes Young-leaves first flushes while per-plant green-up keeps them")

# Site-year support: a year visited at half the usual weekly effort is excluded
# from leaf-active and green-up medians but kept in key_onsets with a flag.
sup_fixture <- bind_rows(lapply(c("S1", "S2", "S3"), function(id) bind_rows(
  bind_rows(lapply(2018:2020, function(y) {
    wk <- if (y == 2019) seq(1, 361, by = 14) else seq(1, 361, by = 7)
    obs_row(id, y, wk, "yes", "Leaves") })))))
sup <- site_year_support(sup_fixture)
ko_sup <- key_onsets(sup_fixture)
las <- leaf_active_trend(sup_fixture)
check(identical(sup$leaf_reason, c("supported", "low_effort", "supported")) &&
        identical(sup$greenup_reason, sup$leaf_reason) &&
        identical(sup$leaf_supported, c(TRUE, FALSE, TRUE)) &&
        all(!ko_sup$leaf_supported[ko_sup$year == 2019]) && !2019 %in% las$year,
      "site-year support gate excludes a half-effort year from leaf-active medians and trends")

# Partial-year (carry-over) rule. C1: 'yes' at the last December visit and at
# the first January visit, then no and a new yes: the onset is that later
# transition, not a censored January day. C2: 'no' in late December, 'yes' in
# early January: bounded by the new-year gap (clamped midpoint), not censored.
# C3: the previous visit is months earlier: genuinely left-censored.
carry_fixture <- bind_rows(
  obs_row("C1", 2019, 360, "yes", "Initial growth"), obs_row("C1", 2020, 4, "yes", "Initial growth"),
  obs_row("C1", 2020, 60, "no", "Initial growth"), obs_row("C1", 2020, 74, "yes", "Initial growth"),
  obs_row("C2", 2019, 358, "no", "Initial growth"), obs_row("C2", 2020, 10, "yes", "Initial growth"),
  obs_row("C3", 2019, 250, "no", "Initial growth"), obs_row("C3", 2020, 100, "yes", "Initial growth"))
cg <- greenup_onsets(carry_fixture); cg <- cg[cg$year == 2020, ]
c1 <- cg[cg$individualID == "C1", ]; c2 <- cg[cg$individualID == "C2", ]; c3 <- cg[cg$individualID == "C3", ]
check(identical(c1$greenup, 67) && isTRUE(c1$carryover) && identical(c1$left_censored, FALSE) &&
        identical(c2$greenup, 1.5) && identical(c2$left_censored, FALSE) &&
        identical(c3$greenup, 100) && isTRUE(c3$left_censored),
      "carry-over rule separates December leaves, bridged new-year onsets and true left-censoring")

# Autumn-germinating forms: a form with >= 10 plant-years and >= 35% of onsets
# on or after Oct 1 is dropped from green-up; a spring form at the same site stays.
autumn_fixture <- bind_rows(
  bind_rows(lapply(1:10, function(i) bind_rows(
    obs_row(paste0("A", i), 2020, 280, "no", "Initial growth", growthForm = "Graminoid"),
    obs_row(paste0("A", i), 2020, 300, "yes", "Initial growth", growthForm = "Graminoid")))),
  obs_row("B1", 2020, 80, "no", "Initial growth", growthForm = "Forb"),
  obs_row("B1", 2020, 90, "yes", "Initial growth", growthForm = "Forb"))
ag <- greenup_onsets(autumn_fixture)
check(identical(attr(ag, "autumn_forms"), "Graminoid") && identical(ag$individualID, "B1"),
      "autumn-germinating forms are dropped from calendar-year green-up")

# Carry-over-dominated forms: a form whose plant-years are mostly green across
# the new year (>= 35% of >= 10 carried over) has no calendar-year green-up; its
# "next flush" (here day 170) is a different event. A deciduous tree stays.
carry_form <- bind_rows(
  bind_rows(lapply(1:10, function(i) { id <- paste0("G", i); bind_rows(
    obs_row(id, 2019, c(5, 360), "yes", "Initial growth", growthForm = "Graminoid"),
    obs_row(id, 2020, 4, "yes", "Initial growth", growthForm = "Graminoid"),
    obs_row(id, 2020, 60, "no", "Initial growth", growthForm = "Graminoid"),
    obs_row(id, 2020, 280, "yes", "Initial growth", growthForm = "Graminoid")) })),
  obs_row("D1", 2020, 80, "no", "Breaking leaf buds", growthForm = "Deciduous broadleaf"),
  obs_row("D1", 2020, 90, "yes", "Breaking leaf buds", growthForm = "Deciduous broadleaf"))
cf <- greenup_onsets(carry_form)
check(identical(attr(cf, "carry_forms"), "Graminoid") && identical(attr(cf, "autumn_forms"), character(0)) &&
        identical(unique(cf$individualID), "D1"),
      "carry-over-dominated forms are dropped from calendar-year green-up")

# Late start: a first visit 40 days late is late_start only when most of that
# year's onsets were already underway; a late but uncensored year stays.
late_obs <- function(id, y, days, yes_from) bind_rows(
  obs_row(id, y, days[days < yes_from], "no", "Initial growth"),
  obs_row(id, y, days[days >= yes_from], "yes", "Initial growth"))
normal_days <- seq(10, 200, by = 7); late_days <- seq(50, 225, by = 7)
late_fixture <- bind_rows(lapply(c("P1", "P2", "P3"), function(id) bind_rows(
  bind_rows(lapply(2016:2019, function(y) late_obs(id, y, normal_days, 101))),
  late_obs(id, 2020, late_days, 101),
  late_obs(id, 2021, late_days, 0))))
ls_sup <- site_year_support(late_fixture)
check(identical(ls_sup$greenup_reason, c(rep("supported", 5), "late_start")) &&
        identical(ls_sup$lc_share, c(0, 0, 0, 0, 0, 1)) &&
        identical(ls_sup$leaf_reason, c(rep("supported", 4), "late_start", "late_start")),
      "late start counts per metric, only when that metric was already underway at the first visit")

# Coverage guard: a late year whose few onsets are uncensored but whose green-up
# coverage collapsed (bud-break ended before the first visit) is still late_start.
cov_fixture <- bind_rows(
  bind_rows(lapply(c("P1", "P2", "P3"), function(id)
    bind_rows(lapply(2016:2019, function(y) late_obs(id, y, normal_days, 101))))),
  late_obs("P1", 2020, late_days, 101),
  obs_row("P2", 2020, late_days, "no", "Leaves"), obs_row("P3", 2020, late_days, "no", "Leaves"))
cv_sup <- site_year_support(cov_fixture)
check(identical(cv_sup$greenup_reason, c(rep("supported", 4), "late_start")) &&
        identical(cv_sup$lc_share[5], 0) && cv_sup$greenup_coverage_ratio[5] < LATE_START_COVERAGE,
      "a late year with collapsed green-up coverage is late_start even when uncensored")

# Leaf metrics: a late year where most plants were already in leaf at the first
# visit is unsupported for leaf-active (the span is truncated) even when its
# green-up was observed; a late year that starts before leaf-out stays.
leaf_late <- function(id, y, days, leaf_from) bind_rows(
  obs_row(id, y, days[days < leaf_from], "no", "Leaves"),
  obs_row(id, y, days[days >= leaf_from], "yes", "Leaves"))
leaf_fixture <- bind_rows(lapply(c("Q1", "Q2", "Q3"), function(id) bind_rows(
  bind_rows(lapply(2016:2019, function(y) leaf_late(id, y, normal_days, 101))),
  leaf_late(id, 2020, late_days, 101),
  leaf_late(id, 2021, late_days, 0))))
lf_sup <- site_year_support(leaf_fixture)
check(identical(lf_sup$leaf_reason, c(rep("supported", 5), "late_start")) &&
        identical(lf_sup$leaf_first_share, c(0, 0, 0, 0, 0, 1)),
      "a late year already in leaf at the first visit is unsupported for leaf-active only")

# Two-stage bounds on plant-year visit brackets: tight brackets -> point; one
# censored plant-year among four -> range; most plants censored -> upper bound
# with the numeric value withheld. Brackets are the midpoint -/+ 3 days, and a
# censored plant-year has no lo and hi equal to its first 'yes' (the value).
bk <- function(g, lc) tibble(individualID = paste0("P", seq_along(g)), greenup = g,
                             greenup_lo = ifelse(lc, NA_real_, g - 3), greenup_hi = ifelse(lc, g, g + 3),
                             left_censored = lc)
b_point <- greenup_bounds(bk(c(100, 104, 110), c(FALSE, FALSE, FALSE)))
b_range <- greenup_bounds(bk(c(40, 60, 100, 120), c(FALSE, TRUE, FALSE, FALSE)))
b_upper <- greenup_bounds(bk(c(60, 70, 100), c(TRUE, TRUE, FALSE)))
check(b_point$status == "point" && b_point$value == 104 && b_point$lo == 101 && b_point$hi == 107 &&
        b_range$status == "range" && b_range$lo == 67 && b_range$hi == 82 && b_range$value == 80 &&
        identical(greenup_label(b_range$value, b_range$lo, b_range$hi, b_range$status), "day 67 to 82") &&
        identical(greenup_label(b_point$value, b_point$lo, b_point$hi, b_point$status), "day 104"),
      "two-stage bounds label a range when censoring moves the lower bound")
check(b_upper$status == "upper_bound" && is.na(b_upper$value) && is.na(b_upper$lo) &&
        b_upper$hi == 70 && identical(greenup_label(NA, NA, 70, "upper_bound"), "day 70 or earlier") &&
        identical(greenup_label(NA, NA, NA, "short_record", 2L),
                  "unavailable: 2 seasons monitored, too few to check the schedule") &&
        is.na(greenup_label(NA, NA, NA, "none")),
      "an upper-bound green-up withholds the number and reads 'or earlier'")

# --- estimand sign-off 2026-10-21 fixtures (iris; scripts/headline_rules.md sections 2 to 9) ---
# 1. Per-plant-year brackets. C1 carried over: the later no-to-yes pair [60, 74];
# C2 bridged: [1, 10] (the December 'no' clamps to day 1); C3 left-censored: no
# lo, hi = the first 'yes'; C4 standard: [100, 107].
br_fixture <- bind_rows(carry_fixture,
  obs_row("C4", 2020, 100, "no", "Initial growth"), obs_row("C4", 2020, 107, "yes", "Initial growth"))
bg <- greenup_onsets(br_fixture); bg <- bg[bg$year == 2020, ]
bgi <- function(id) bg[bg$individualID == id, ]
check(identical(bgi("C1")$greenup, 67) && identical(bgi("C1")$greenup_lo, 60) && identical(bgi("C1")$greenup_hi, 74) &&
        isTRUE(bgi("C1")$carryover) &&
        identical(bgi("C2")$greenup, 1.5) && identical(bgi("C2")$greenup_lo, 1) && identical(bgi("C2")$greenup_hi, 10) &&
        identical(bgi("C3")$greenup, 100) && is.na(bgi("C3")$greenup_lo) && identical(bgi("C3")$greenup_hi, 100) &&
        isTRUE(bgi("C3")$left_censored) &&
        identical(bgi("C4")$greenup, 103.5) && identical(bgi("C4")$greenup_lo, 100) && identical(bgi("C4")$greenup_hi, 107),
      "green-up brackets follow the standard, bridged, carried-over and censored rules")

# 2. Site bounds from three plants per case, through greenup_onsets().
site_case <- function(no, yes) bind_rows(lapply(seq_along(yes), function(i) bind_rows(
  if (!is.na(no[i])) obs_row(paste0("B", i), 2020, no[i], "no"), obs_row(paste0("B", i), 2020, yes[i], "yes"))))
case_bounds <- function(no, yes) { b <- greenup_bounds(greenup_onsets(site_case(no, yes)))
  b$label <- greenup_label(b$value, b$lo, b$hi, b$status); b }
cb1 <- case_bounds(c(60, 60, 60), c(120, 120, 120))
cb2 <- case_bounds(c(100, 100, 100), c(113, 113, 113))
cb3 <- case_bounds(c(100, 100, 100), c(114, 114, 114))
cb4 <- case_bounds(c(NA, NA, 60), c(72, 74, 80))
check(cb1$status == "range" && cb1$value == 90 && identical(cb1$label, "day 60 to 120") &&
        cb2$status == "point" && cb2$value == 106 && identical(cb2$label, "day 106") &&
        cb3$status == "range" && identical(cb3$label, "day 100 to 114") &&
        cb4$status == "upper_bound" && is.na(cb4$value) && cb4$hi == 74 && identical(cb4$label, "day 74 or earlier"),
      "a 13-day bracket is a point, a 14-day bracket a range, an open bracket an upper bound")

# 3. lc_share per species-year: three censored plant-years of seven in 2020.
lc_fixture <- bind_rows(lapply(2018:2020, function(y) bind_rows(
  lapply(c("P1", "P2", "P3", "P4"), function(id)
    if (y == 2020 && id %in% c("P1", "P2")) obs_row(id, y, 100, "yes") else
      bind_rows(obs_row(id, y, 93, "no"), obs_row(id, y, 100, "yes"))),
  lapply(c("Q1", "Q2", "Q3"), function(id)
    if (y == 2020 && id == "Q1") obs_row(id, y, 100, "yes", scientificName = "Species beta") else
      bind_rows(obs_row(id, y, 93, "no", scientificName = "Species beta"),
                obs_row(id, y, 100, "yes", scientificName = "Species beta"))))))
lt_tr <- onset_trend(lc_fixture)
lt_a <- lt_tr[lt_tr$scientificName == "Species alpha" & lt_tr$year == 2020, ]
lt_b <- lt_tr[lt_tr$scientificName == "Species beta" & lt_tr$year == 2020, ]
lt_o <- lt_tr[lt_tr$year != 2020, ]
check(nrow(lt_tr) == 6L && identical(names(lt_tr)[ncol(lt_tr)], "lc_share") &&
        lt_a$onset == 98 && lt_a$lc_share == 0.5 &&
        lt_b$onset == 96 && lt_b$lc_share == 0.333 &&
        all(lt_o$onset == 96) && all(lt_o$lc_share == 0) &&
        identical(trend_hollow(lt_tr), lt_tr$scientificName == "Species alpha" & lt_tr$year == 2020),
      "onset trend carries lc_share and a half-censored species-year is hollow")

# 4. Trend verdict, fit W (scripts/headline_rules.md section 9): a year effect and
# a species effect on every solid point, a line through the year effects, and a
# one-year-out check. One species point per year 2017-2022 first.
tv_base <- tibble(scientificName = "Species alpha", year = 2017:2022,
                  onset = c(100, 102, 101, 104, 103, 106), n = 3L, lc_share = 0)
tv_low <- bind_rows(tv_base, tibble(scientificName = "Species alpha", year = 2023L, onset = 60, n = 3L, lc_share = 0.5))
tv_high <- tv_low; tv_high$onset[tv_high$year == 2023] <- 108
tv_short <- tv_base; tv_short$lc_share[tv_short$year %in% c(2018, 2020)] <- 0.5
v_base <- trend_verdict(tv_base); v_low <- trend_verdict(tv_low); v_high <- trend_verdict(tv_high)
v_short <- trend_verdict(tv_short)
r2 <- function(x) round(x, 2); r3 <- function(x) round(x, 3)
one_year <- function(v) v$verdict == "depends" && identical(v$reason, "one_year") && r3(v$slope) == 1.029 &&
  r3(v$lo) == 0.300 && r3(v$hi) == 1.757 && v$loyo_same == 4L && v$loyo_n == 6L
check(one_year(v_base) && one_year(v_high) && v_high$n_left_out == 1L &&
        v_low$verdict == "depends" && identical(v_low$reason, "left_out") && r3(v_low$slope) == 1.029 &&
        r2(v_low$slope_all) == -3.93 && r2(v_low$lo_all) == -11.30 && r2(v_low$hi_all) == 3.44 &&
        v_low$ny == 6L && v_low$n_points == 6L && v_low$n_left_out == 1L &&
        v_short$verdict == "too_short" && v_short$ny == 4L && v_short$loyo_n == 0L && v_short$loyo_same == 0L &&
        all(is.na(unlist(v_short[c("slope", "lo", "hi", "slope_all", "lo_all", "hi_all")]))) &&
        trend_verdict(NULL)$verdict == "too_short" && trend_verdict(NULL)$n_points == 0L &&
        trend_verdict(NULL)$n_left_out == 0L && is.na(trend_verdict(NULL)$species_min),
      "trend verdict: a direction that one year or the left-out points can undo is not claimed")
# A direction made only by a changing species list: no species moved, so W sees none.
tv_mix <- bind_rows(tibble(scientificName = "Species late", year = 2017:2019, onset = c(150, 151, 150), n = 3L, lc_share = 0),
                    tibble(scientificName = "Species early", year = 2019:2022, onset = c(100, 101, 100, 101), n = 3L, lc_share = 0))
v_mix <- trend_verdict(tv_mix)
# the same two species moving together: W keeps fit A's slope, the one-year check holds it back
tv_both <- bind_rows(tibble(scientificName = "Species late", year = 2017:2022, onset = 150 + c(0, 2, 1, 4, 3, 6), n = 3L, lc_share = 0),
                     tibble(scientificName = "Species early", year = 2017:2022, onset = 100 + c(0, 2, 1, 4, 3, 6), n = 3L, lc_share = 0))
v_both <- trend_verdict(tv_both)
check(v_mix$verdict == "none" && is.na(v_mix$reason) && r3(v_mix$slope) == 0.086 && r3(v_mix$lo) == -0.303 &&
        r3(v_mix$hi) == 0.474 && v_mix$ny == 6L && v_mix$species_min == 1L && v_mix$species_max == 2L &&
        v_mix$loyo_same == 0L && v_mix$loyo_n == 6L && one_year(v_both),
      "trend verdict claims no direction when only the species list changed")
# Two species over 2015 to 2022, each moving 2 days a year with its own scatter:
# a direction that holds with every year left out. With the species swapped part
# way (linked through 2018 and 2019) the same slope has a wide interval; with no
# shared year the larger linked group has 4 years.
k8 <- 0:7; e8 <- c(0, 1, -1, 0, 1, -1, 0, 1)
w_a <- tibble(scientificName = "Species a", year = 2015L + k8, onset = 150 + 2 * k8 + e8, n = 3L, lc_share = 0)
w_b <- tibble(scientificName = "Species b", year = 2015L + k8, onset = 100 + 2 * k8 + rev(e8), n = 3L, lc_share = 0)
v_up <- trend_verdict(bind_rows(w_a, w_b))
v_swap <- trend_verdict(bind_rows(w_a[w_a$year <= 2019, ], w_b[w_b$year >= 2018, ]))
v_apart <- trend_verdict(bind_rows(w_a[w_a$year <= 2018, ], w_b[w_b$year >= 2019, ]))
check(v_up$verdict == "up" && r3(v_up$slope) == 2 && r3(v_up$lo) == 1.717 && r3(v_up$hi) == 2.283 &&
        v_up$loyo_same == 8L && v_up$loyo_n == 8L && v_up$n_species == 2L && v_up$n_points == 16L &&
        v_swap$verdict == "none" && r3(v_swap$slope) == 2 && r3(v_swap$lo) == -0.995 && r3(v_swap$hi) == 4.995 &&
        v_apart$verdict == "too_short" && v_apart$ny == 4L && is.na(v_apart$slope),
      "fit W recovers a shared 2-day shift, widens when the species swap, and needs linked years")
check(identical(trend_sentence(v_mix, "green-up"),
                paste("Across 6 years (1 to 2 species a year), with each species compared with itself, this record cannot show",
                      "whether green-up shifted: the fitted change is 0.1 days/yr, and anything from -0.3 to 0.5 fits (95% interval).")) &&
        identical(trend_sentence(v_up, "green-up", "later"),
                  paste("Across 8 years (2 to 2 species a year), with each species compared with itself, green-up",
                        "changed 2.0 days/yr later (95% interval 1.7 to 2.3).")) &&
        grepl("reaches zero in 2 of 6 refits", trend_sentence(v_base, "green-up"), fixed = TRUE) &&
        identical(trend_sentence(v_short, "green-up"), "Only 4 years here can be compared within species; no line is fitted below 6.") &&
        identical(trend_sentence(list(verdict = "none", slope = -0.04, lo = -0.5, hi = 0.4, ny = 6L, species_min = 1L,
                                      species_max = 2L), "green-up") ,
                  paste("Across 6 years (1 to 2 species a year), with each species compared with itself, this record cannot show",
                        "whether green-up shifted: the fitted change is 0.0 days/yr, and anything from -0.5 to 0.4 fits (95% interval).")),
      "trend sentences print W's numbers to 0.1 and never -0.0")

# 5. Leaf spans with the year-boundary bridge.
lf_full <- bind_rows(lapply(2019:2021, function(y) obs_row("F1", y, seq(5, 362, 14), "yes", "Leaves")))
lsf <- leaf_spans(lf_full)
check(identical(lsf$leaf_active, c(361, 366, 354)) &&
        identical(lsf$leaf_edge_start, c(TRUE, FALSE, FALSE)) && identical(lsf$leaf_edge_end, c(FALSE, FALSE, TRUE)) &&
        identical(lsf$leaf_active_hi, c(365, 366, 365)),
      "a plant in leaf all year is bridged across the new year, with edges only at the record's ends")
lf_clamp <- bind_rows(
  obs_row("K1", 2019, 358, "no", "Leaves"), obs_row("K1", 2020, c(10, 100), "yes", "Leaves"), obs_row("K1", 2020, 107, "no", "Leaves"),
  obs_row("K2", 2019, 350, "no", "Leaves"), obs_row("K2", 2020, c(10, 100), "yes", "Leaves"), obs_row("K2", 2020, 107, "no", "Leaves"),
  obs_row("K3", 2019, 340, "no", "Leaves"), obs_row("K3", 2020, c(10, 100), "yes", "Leaves"), obs_row("K3", 2020, 107, "no", "Leaves"),
  obs_row("K4", 2020, 200, "no", "Leaves"), obs_row("K4", 2020, c(207, 360), "yes", "Leaves"), obs_row("K4", 2021, 20, "no", "Leaves"),
  obs_row("K5", 2020, 200, "no", "Leaves"), obs_row("K5", 2020, c(207, 360), "yes", "Leaves"), obs_row("K5", 2021, 30, "no", "Leaves"))
lsc <- leaf_spans(lf_clamp)
lsc <- lsc[order(lsc$individualID, method = "radix"), ]
check(identical(lsc$individualID, paste0("K", 1:5)) && all(lsc$year == 2020L) &&
        identical(lsc$leaf_active, c(102, 102.5, 93.5, 163.5, 156.5)) &&
        identical(lsc$leaf_edge_start, c(FALSE, FALSE, TRUE, FALSE, FALSE)) &&
        identical(lsc$leaf_edge_end, c(FALSE, FALSE, FALSE, FALSE, TRUE)) &&
        lsc$leaf_active_hi[3] == 102.5 && lsc$leaf_active_hi[5] == 163.5,
      "a 'no' across the new year bridges to the clamped midpoint; beyond 31 days the edge is flagged")

# 6. Support plus bridge: the leaf trend reads spans built on every year, so the
# low-effort 2019 still closes the 2018 and 2020 edges.
lt_sup <- bind_rows(lapply(c("S1", "S2", "S3"), function(id) bind_rows(lapply(2018:2021, function(y)
  obs_row(id, y, if (y == 2019) seq(5, 362, 28) else seq(5, 362, 7), "yes", "Leaves")))))
lat <- leaf_active_trend(lt_sup); ko_lt <- key_onsets(lt_sup)
ko_s1 <- ko_lt[ko_lt$individualID == "S1" & ko_lt$year %in% lat$year, ]
check(identical(lat$year, c(2018L, 2020L, 2021L)) && identical(lat$onset, c(361, 366, 361)) &&
        identical(ko_s1$leaf_active[order(ko_s1$year)], lat$onset) &&
        identical(lat$onset_hi, c(365, 366, 365)) && !any(trend_hollow(lat)),
      "leaf-active trend builds spans on all years before keeping supported ones")

# 7. Leaf lower bound: E1 and E2 are still in leaf at their last visit every year,
# with no visit across the new year.
lb_obs <- function(last) bind_rows(lapply(2020:2021, function(y) bind_rows(
  obs_row("E1", y, 100, "no", "Leaves"), obs_row("E1", y, c(107, last), "yes", "Leaves"),
  obs_row("E2", y, 100, "no", "Leaves"), obs_row("E2", y, c(107, last), "yes", "Leaves"),
  obs_row("E3", y, 100, "no", "Leaves"), obs_row("E3", y, 107, "yes", "Leaves"), obs_row("E3", y, last, "no", "Leaves"))))
lb1 <- leaf_bounds(leaf_spans(lb_obs(300))); lb2 <- leaf_bounds(leaf_spans(lb_obs(355)))
# The "at least" label prints the proven span (E1 and E2 107 to 300: 193 days;
# E3 0), not the midpoint value 196 (section 8, amended 2026-12-05).
check(lb1$status == "lower_bound" && lb1$value == 196 && lb1$hi == 263 && lb1$min == 193 &&
        identical(leaf_label(lb1$value, lb1$status, lb1$min), "at least 193 days") &&
        is.na(leaf_label(lb1$value, lb1$status)) && lb1$edge_share == round(4 / 6, 3) &&
        lb2$status == "point" && lb2$value == 252 && identical(leaf_label(lb2$value, lb2$status), "252 days") &&
        leaf_bounds(NULL)$status == "none" && is.na(leaf_label(NA, "none")),
      "an unbridged leaf edge makes the site span a lower bound read 'at least'")

# individual_summary carries the leaf bound columns and counts edge years before
# any reassignment: three seasons so every year is supported.
ie_obs <- bind_rows(lapply(2019:2021, function(y) bind_rows(
  obs_row("E1", y, 100, "no", "Leaves"), obs_row("E1", y, c(107, 300), "yes", "Leaves"),
  obs_row("E3", y, 100, "no", "Leaves"), obs_row("E3", y, 107, "yes", "Leaves"), obs_row("E3", y, 300, "no", "Leaves"))))
ie_inds <- tibble(individualID = c("E1", "E3"), scientificName = "Species alpha",
                  growthForm = "deciduous broadleaf", plotID = "P1", is_species = TRUE)
ie <- individual_summary(ie_obs, ie_inds)
e1 <- ie[ie$individualID == "E1", ]; e3 <- ie[ie$individualID == "E3", ]
check(identical(names(ie), c(names(ie_inds), "greenup", "flower", "leaf_off", "leaf_active", "leaf_active_hi",
                             "leaf_active_min", "greenup_source", "greenup_n_years", "flower_n_years",
                             "leaf_active_n_years", "greenup_lc_years", "greenup_upper_bound", "flower_lc_years",
                             "flower_upper_bound", "leaf_edge_years", "leaf_active_lower_bound", "n_years",
                             "n_years_watched")) &&
        e1$leaf_edge_years == 3L && e3$leaf_edge_years == 0L &&
        e1$leaf_active == 196 && e1$leaf_active_hi == 262 && isTRUE(e1$leaf_active_lower_bound) &&
        e3$leaf_active == 100 && e3$leaf_active_hi == 100 && identical(e3$leaf_active_lower_bound, FALSE),
      "individual summary carries leaf_active_hi, leaf_edge_years and the lower-bound flag")

# --- within-species gradient amendments (hk, scripts/headline_rules.md section 10) -------------
gr_rows <- function(sp, sites, lat, value, n_years, leaf_n_years = n_years)
  tibble(scientificName = sp, site = sites, lat = lat, greenup = value, leaf_active = value,
         n_years = n_years, leaf_n_years = leaf_n_years)
# The year floor runs before the species is chosen: A has 6 sites but 3 rest on
# 2 seasons; B keeps 5 (3 seasons is enough), and its 2-season and NA rows are
# the exact exclusions.
gf <- bind_rows(
  gr_rows("Species A", sprintf("S%02d", 1:6), 30:35, c(100, 102, 104, 106, 108, 110), c(5L, 5L, 5L, 2L, 2L, 2L)),
  gr_rows("Species B", sprintf("S%02d", c(1:5, 7, 8)), c(30:34, 36, 37), c(90, 93, 92, 96, 97, 99, 101),
          c(3L, 3L, 3L, 3L, 3L, 2L, NA)))
g_floor <- within_species_gradient(gf, min_sites = 4)
check(!is.null(g_floor) && g_floor$species == "Species B" && g_floor$n_sites == 5L &&
        g_floor$n_excluded_short == 2L && identical(g_floor$excluded_sites, c("S07", "S08")) &&
        is.null(within_species_gradient(gf[, names(gf) != "n_years"], min_sites = 4)),
      "gradient year floor runs before the species choice and names the excluded sites")
# Spearman rho with the Fisher z (Bonett-Wright) interval; perfect ranks give NA.
gr <- gr_rows("Species A", sprintf("S%02d", 1:6), 30:35, c(100, 101, 102, 104, 103, 105), 4L)
g_rho <- within_species_gradient(gr)
rho0 <- 33 / 35; zse <- sqrt((1 + rho0^2 / 2) / 3)
g_perf <- within_species_gradient(gr_rows("Species A", sprintf("S%02d", 1:7), 30:36, 100:106, 4L))
check(!is.null(g_rho) && abs(g_rho$rho - 33 / 35) < 1e-12 &&
        abs(g_rho$rho_lo - tanh(atanh(rho0) - qnorm(0.975) * zse)) < 1e-12 &&
        abs(g_rho$rho_hi - tanh(atanh(rho0) + qnorm(0.975) * zse)) < 1e-12 &&
        identical(g_rho$n_excluded_short, 0L) && identical(g_rho$excluded_sites, character(0)) &&
        !is.null(g_perf) && is.na(g_perf$rho_lo) && is.na(g_perf$rho_hi) &&
        is.null(within_species_gradient(gr[1:5, ])),
      "gradient carries Spearman rho with a Fisher z interval, NA at perfect ranks, and needs six sites")
# Radix tie-break, the per-metric year column, and a duplicated site.
g_tie <- within_species_gradient(bind_rows(
  gr_rows("Species b", sprintf("S%02d", 1:6), 30:35, 100:105, 3L),
  gr_rows("Species a", sprintf("S%02d", 1:6), 30:35, 110:115, 3L)))
gl <- gr_rows("Species A", sprintf("S%02d", 1:6), 30:35, c(100, 102, 101, 104, 106, 105), 5L,
              c(5L, 5L, 5L, 5L, 5L, 1L))
g_gu <- within_species_gradient(gl)
g_lf <- within_species_gradient(gl, value = "leaf_active", years = "leaf_n_years", min_sites = 5)
gdup <- gr; gdup$site[2] <- "S01"
check(!is.null(g_tie) && g_tie$species == "Species a" &&
        g_gu$n_sites == 6L && g_gu$n_excluded_short == 0L &&
        g_lf$n_sites == 5L && identical(g_lf$excluded_sites, "S06") &&
        is.null(within_species_gradient(gl, value = "leaf_active", years = "leaf_n_years")) &&
        is.null(within_species_gradient(gdup)),
      "gradient ties go to radix order, years are per metric, and a duplicated site gives NULL")
# A lower-bound value cannot anchor a slope: flagged rows are dropped before the species is chosen.
gb <- gr_rows("Species A", sprintf("S%02d", 1:8), 30:37, c(250, 240, 236, 225, 221, 210, 150, 140), 5L)
gb$leaf_active_lower_bound <- gb$site %in% c("S07", "S08")
g_b0 <- within_species_gradient(gb, value = "leaf_active", years = "leaf_n_years")
g_b1 <- within_species_gradient(gb, value = "leaf_active", years = "leaf_n_years", bound = "leaf_active_lower_bound")
check(g_b0$n_sites == 8L && g_b0$n_excluded_bound == 0L &&
        g_b1$n_sites == 6L && g_b1$n_excluded_bound == 2L && identical(g_b1$excluded_bound_sites, c("S07", "S08")) &&
        identical(g_b1$excluded_sites, character(0)) && g_b1$slope > g_b0$slope &&
        is.null(within_species_gradient(gb, value = "leaf_active", years = "leaf_n_years", bound = "leaf_active_lower_bound", min_sites = 7)) &&
        # a bound column that is named but absent gives no fit, never a fit through the bounds
        is.null(within_species_gradient(gb, value = "leaf_active", years = "leaf_n_years", bound = "no_such_column")),
      "gradient leaves lower-bound sites out of the leaf-active fit, names them, and fails closed without the flag")
# national_onsets rows carry the years behind each value: 2019 is fully visited
# but has no leaf row (Leaves scored 'no'), so leaf_n_years is 2 of 3.
yo <- bind_rows(lapply(2019:2021, function(y) bind_rows(lapply(c("W1", "W2", "W3"), function(id) bind_rows(
  obs_row(id, y, 100, "no"), obs_row(id, y, 107, "yes"),
  obs_row(id, y, c(150, 157), if (y == 2019) "no" else "yes", "Leaves"))))))
yo_inds <- tibble(individualID = c("W1", "W2", "W3"), scientificName = "Species alpha",
                  growthForm = "deciduous broadleaf", is_species = TRUE)
yso <- site_species_onsets(yo, yo_inds, list(site = "XXXX", lat = 40, lng = -100))
check(nrow(yso) == 1L && identical(yso$n_years, 3L) && identical(yso$leaf_n_years, 2L) &&
        identical(names(yso)[match("leaf_active_lower_bound", names(yso)) + 1:2], c("n_years", "leaf_n_years")),
      "species x site rows count supported green-up years and leaf years separately")

# The site leaf value is built on the inds roster: a plant in obs but not in
# inds (DSNY 00653 in the committed data) must not move median_leaf_active, its
# hi or the edge share. Three seasons so every year is supported.
ri_obs <- bind_rows(lapply(2019:2021, function(y) bind_rows(
  obs_row("R1", y, 100, "no", "Leaves"), obs_row("R1", y, 107, "yes", "Leaves"), obs_row("R1", y, 200, "no", "Leaves"),
  obs_row("R2", y, 100, "no", "Leaves"), obs_row("R2", y, 107, "yes", "Leaves"), obs_row("R2", y, 220, "no", "Leaves"),
  obs_row("RX", y, 100, "no", "Leaves"), obs_row("RX", y, c(107, 300), "yes", "Leaves"))))
ri_obs$date <- obs_dates(ri_obs)
ri_inds <- tibble(individualID = c("R1", "R2"), scientificName = "Species alpha",
                  growthForm = "deciduous broadleaf", plotID = "P1", is_species = TRUE)
ri_meta <- list(site = "XXXX", lat = 40, lng = -100)
ri_all <- site_phe_summary(ri_obs, ri_inds, ri_meta)
ri_own <- site_phe_summary(ri_obs[ri_obs$individualID != "RX", ], ri_inds, ri_meta)
# R1 spans 50 days and R2 60 (median 55); RX's 196.5-day span with an end edge
# would move the value to 60, the hi up and the edge share above 0
check(identical(ri_all$median_leaf_active, 55) &&
        identical(ri_all$median_leaf_active, ri_own$median_leaf_active) &&
        identical(ri_all$leaf_active_hi, ri_own$leaf_active_hi) &&
        identical(ri_all$leaf_edge_share, 0) && identical(ri_all$leaf_active_status, "point"),
      "a plant in obs but not in inds does not move the site leaf-active summary")

# --- QC flags and uncertain share (iris sign-off 2026-10-21) ------------------
# qc_grid(): one plant's history from a phase x visit grid, one letter per visit
# day: Y yes, n no, u uncertain, . not scored.
qc_grid <- function(days, spec, year = 2020L) {
  code <- c(Y = "yes", n = "no", u = "uncertain")
  h <- bind_rows(lapply(names(spec), function(p) {
    s <- strsplit(spec[[p]], "")[[1]]; stopifnot(length(s) == length(days)); k <- s != "."
    tibble(year = as.integer(year), dayOfYear = as.numeric(days[k]), phenophaseName = p,
           status = unname(code[s[k]]), intensity = NA_character_) }))
  h$date <- as.Date(sprintf("%d-01-01", as.integer(year))) + h$dayOfYear - 1
  h[order(h$date, method = "radix"), ]
}
qc_flag <- function(h, gf, key) {
  f <- Filter(function(x) x$key == key, pheno_qc_flags(h, gf)$flags)
  if (length(f)) paste0(f[[1]]$level, ":", f[[1]]$n) else NA_character_
}
DB <- "Deciduous broadleaf"
d4 <- c(100, 107, 114, 121)
oo <- c(
  # OO-1: Colored leaves and Leaves first 'yes' at the same visit (a tie passes)
  oo1 = qc_flag(qc_grid(d4, list("Breaking leaf buds" = "nYYn", "Leaves" = "nnYY", "Colored leaves" = "nnYY")), DB, "outoforder"),
  # OO-2: the year is entered in leaf (first Leaves record 'yes'), so it is skipped
  oo2 = qc_flag(qc_grid(c(5, 12, 80, 87), list("Leaves" = "YYYY", "Colored leaves" = "YnnY",
                                                "Falling leaves" = "YYnn", "Breaking leaf buds" = "nnYn")), DB, "outoforder"),
  # OO-3: last year's leaves fall in February before bud-break: not this season's
  oo3 = qc_flag(qc_grid(c(5, 40, 47, 80, 87, 280, 287), list("Leaves" = "nnnnYYY", "Falling leaves" = "nYYnnnY",
                                                              "Breaking leaf buds" = "nnnYnnn", "Colored leaves" = "nnnnnYY")), DB, "outoforder"),
  # OO-4: Leaves at 104, bud-break at the very next visit (107): one-visit slack
  oo4 = qc_flag(qc_grid(c(100, 104, 107, 111), list("Breaking leaf buds" = "nnYY", "Leaves" = "nYYY")), DB, "outoforder"),
  # OO-6: a 'yes' more than 31 days after the 'no' is not an observed transition
  oo6 = qc_flag(qc_grid(c(2, 240, 247), list("Leaves" = "nYY", "Breaking leaf buds" = "nnY")), DB, "outoforder"),
  # OO-7: a forb is never checked
  oo7 = qc_flag(qc_grid(c(85, 88, 92, 99, 106, 113, 116), list("Initial growth" = "nnnnnYY", "Leaves" = "nYnnnnY")),
                "Forb", "outoforder"),
  # OO-8: Falling leaves before Colored leaves after leaf-out (same rank)
  oo8 = qc_flag(qc_grid(c(100, 110, 250, 260, 263), list("Breaking leaf buds" = "nYnnn", "Leaves" = "nYYYY",
                                                          "Falling leaves" = "nnnYY", "Colored leaves" = "nnnnY")), DB, "outoforder"))
check(all(is.na(oo)), "out-of-sequence check passes ties, in-leaf years, old-leaf fall, one-visit slack, long gaps, forbs and senescence order")
# OO-5: an isolated Leaves 'yes' 25 days before bud-break fires, warn, 3 rows
oo5_h <- qc_grid(c(85, 88, 92, 99, 106, 113, 116), list("Breaking leaf buds" = "nnnnnYY", "Leaves" = "nYnnnnY"))
oo5 <- Filter(function(x) x$key == "outoforder", pheno_qc_flags(oo5_h, DB)$flags)
# OO-9: Colored leaves during leaf-out, before Leaves by two visits, fires
oo9 <- qc_flag(qc_grid(c(100, 107, 114, 121, 128), list("Breaking leaf buds" = "nYYnn", "Colored leaves" = "nYYnn",
                                                         "Leaves" = "nnnYY")), DB, "outoforder")
check(length(oo5) == 1L && oo5[[1]]$level == "warn" && oo5[[1]]$n == 3L &&
        identical(oo5[[1]]$text, paste0("A later leaf stage was first recorded before an earlier one: Leaves on day 88 ",
                                        "before Breaking leaf buds on day 113 (2020). Check whether the earlier stage was ",
                                        "missed at those visits or the later record is a mistake.")) &&
        identical(oo9, "warn:3"),
      "a real leaf-stage inversion fires as warn with the stages, days and year in the text")
# Green-up outlier: single-cycle forms, uncensored and not carried-over years only.
qc_gu <- function(yrs, first_days, lc_year = NA) bind_rows(lapply(seq_along(yrs), function(i) {
  f <- first_days[i]
  if (identical(yrs[i], lc_year)) qc_grid(c(f, f + 7), list("Breaking leaf buds" = "YY"), yrs[i])
  else qc_grid(c(f - 7, f, f + 7), list("Breaking leaf buds" = "nYY"), yrs[i]) }))
out1 <- qc_flag(qc_gu(2016:2019, c(100, 102, 98, 40), lc_year = 2019L), DB, "outlier")
out2 <- qc_flag(qc_gu(2016:2018, c(60, 65, 150)), "Graminoid", "outlier")
out3 <- qc_flag(qc_gu(2016:2019, c(100, 104, 98, 160)), DB, "outlier")
check(is.na(out1) && is.na(out2) && identical(substr(out3, 1, 5), "warn:"),
      "green-up outlier skips censored years and multi-cycle forms and fires on a real outlier")
# Same-visit conflicts: a yes and a no on one day list both rows (warn when the
# day is the phase-year's first 'yes'); an exact duplicate is not a conflict.
cf_h <- qc_grid(c(100, 107), list("Breaking leaf buds" = "nY"))
cf1 <- bind_rows(cf_h, transform(cf_h[cf_h$dayOfYear == 107, ], status = "no"))
cf2 <- bind_rows(cf_h, cf_h[cf_h$dayOfYear == 107, ])
cf3_h <- qc_grid(c(100, 107, 114), list("Breaking leaf buds" = "nYY"))
cf3 <- bind_rows(cf3_h, transform(cf3_h[cf3_h$dayOfYear == 114, ], status = "no"))
cf1_flag <- Filter(function(x) x$key == "conflict", pheno_qc_flags(cf1, DB)$flags)
cf1_rep <- phe_qc_report(cf1, DB)
check(identical(qc_flag(cf1, DB, "conflict"), "warn:2") && is.na(qc_flag(cf2, DB, "conflict")) &&
        identical(qc_flag(cf3, DB, "conflict"), "info:2") &&
        grepl("^On 1 visit, two records", cf1_flag[[1]]$text) &&
        sum(cf1_rep$flag == "Same visit recorded both yes and no") == 2L,
      "a same-visit yes/no conflict lists both rows, warn only when it sets an onset, and reaches the QC report")
# uncertain_share: 2 of 7 scored rows are 'uncertain' (unrounded).
un_obs <- bind_rows(obs_row("U1", 2020, c(100, 107, 114), c("no", "yes", "uncertain"), "Leaves"),
                    obs_row("U2", 2020, c(100, 107, 114, 121), c("no", "uncertain", "yes", "yes"), "Leaves"))
un_obs$date <- obs_dates(un_obs)
un_site <- site_phe_summary(un_obs, tibble(individualID = c("U1", "U2"), scientificName = "Species alpha",
                                           growthForm = "deciduous broadleaf", plotID = "P1", is_species = TRUE),
                            list(site = "XXXX", lat = 40, lng = -100))
check(identical(un_site$uncertain_share, 2 / 7) &&
        identical(names(un_site)[match("greenup_fallback_share", names(un_site)) + 1L], "uncertain_share"),
      "uncertain_share is the unrounded share of scored rows recorded uncertain")

# A site watched for fewer than three seasons cannot be checked against itself.
short_fixture <- bind_rows(obs_row("S1", 2016, c(150, 157), "yes", "Leaves"),
                           obs_row("S1", 2017, c(150, 157), "yes", "Leaves"))
ss <- site_year_support(short_fixture)
check(!any(ss$greenup_supported) && !any(ss$leaf_supported) &&
        all(ss$greenup_reason == "short_record") && all(ss$leaf_reason == "short_record"),
      "fewer than three watched seasons marks every year short_record")

# Production-bundle smoke: the pure helpers must also execute against a committed
# site bundle. Exact science is covered above; this catches schema drift.
harv_path <- file.path(root, "data", "sites", "HARV.rds")
check(file.exists(harv_path), "committed HARV bundle exists")
b <- readRDS(harv_path)
check(is.list(b) && all(c("obs", "inds", "meta") %in% names(b)) &&
        nrow(b$obs) > 0L && nrow(b$inds) > 0L,
      "committed HARV bundle exposes non-empty obs/inds and metadata")
production_clock <- weekly_yesrate(b$obs)
production_summary <- individual_summary(b$obs, b$inds)
check(!is.null(production_clock) && nrow(production_clock) > 0L &&
        all(production_clock$n >= 5L) && !is.null(production_summary) &&
        nrow(production_summary) > 0L,
      "corrected clock and individual summary execute on the production schema")
production_site <- site_phe_summary(b$obs, b$inds, b$meta, production_summary)
production_med <- { v <- stats::median(production_summary$leaf_active, na.rm = TRUE); if (is.finite(v)) round(v) else NA_real_ }
check(nrow(production_site) == 1L &&
        all(c("leaf_active_hi", "leaf_active_status", "leaf_edge_share", "greenup_hi", "greenup_lo") %in% names(production_site)) &&
        identical(production_site$median_leaf_active, production_med),
      "site summary leaf value equals the median of the per-plant leaf-active medians")

# The per-plant export on a committed bundle. individual_summary.csv in the
# analysis zip is the bundle's stored ind_summary, and each *_n_years column is
# the n behind its median: the supported years in which that plant has a value.
# The expected counts come from the plant-year table with tapply(), not from the
# helper's summarise(). On master every one of these was 0 or 1 (at ABBY 205
# plants at 1 and 24 at 0) because summarise() had already replaced the yearly
# values with their median.
abby <- readRDS(file.path(root, "data", "sites", "ABBY.rds"))
abby_ko <- key_onsets(abby$obs)
abby_fresh <- individual_summary(abby$obs, abby$inds)
# green-up years leave out phase-gap plant-years (section 3b); flower and leaf keep them
years_with <- function(value, supported) {
  gap <- if (value == "greenup") abby_ko$greenup_phase_gap %in% TRUE else FALSE
  n <- tapply(is.finite(abby_ko[[value]]) & abby_ko[[supported]] %in% TRUE & !gap, abby_ko$individualID, sum)
  as.integer(unname(n[as.character(abby$inds$individualID)]))
}
abby_want <- list(greenup_n_years = years_with("greenup", "greenup_supported"),
                  flower_n_years = years_with("flower", "greenup_supported"),
                  leaf_active_n_years = years_with("leaf_active", "leaf_supported"))
same_n <- function(got, want) length(got) == length(want) && identical(is.na(got), is.na(want)) &&
  all(got == want, na.rm = TRUE)
check(identical(as.character(abby_fresh$individualID), as.character(abby$inds$individualID)) &&
        identical(as.character(abby$ind_summary$individualID), as.character(abby$inds$individualID)) &&
        all(vapply(names(abby_want), function(cc) same_n(abby_fresh[[cc]], abby_want[[cc]]) &&
                     same_n(abby$ind_summary[[cc]], abby_want[[cc]]), logical(1))),
      "ABBY bundle: the exported *_n_years equal the supported years counted from the plant-year table")
check(max(abby$ind_summary$greenup_n_years, na.rm = TRUE) >= SUPPORT_MIN_YEARS &&
        sum(abby$ind_summary$greenup_n_years > 1L, na.rm = TRUE) >= 100L &&
        max(abby$ind_summary$leaf_active_n_years, na.rm = TRUE) >= SUPPORT_MIN_YEARS &&
        all(abby$ind_summary$greenup_n_years <= abby$ind_summary$n_years_watched, na.rm = TRUE) &&
        all(abby$ind_summary$greenup_lc_years <= abby$ind_summary$greenup_n_years, na.rm = TRUE),
      "ABBY bundle: the exported *_n_years count years, not 0 or 1")

# --- rule sheet amendments of 2026-12-05 (scripts/headline_rules.md 3b, 6 to 12) ---
# Real-bundle checks read the committed obs and recompute with the helpers.
site_obs <- local({ cache <- list(); function(code) {
  if (is.null(cache[[code]])) {
    b <- readRDS(file.path(root, "data", "sites", paste0(code, ".rds")))
    o <- b$obs
    for (cc in c("phenophaseName", "status", "intensity", "growthForm"))
      if (cc %in% names(o)) o[[cc]] <- as.character(o[[cc]])
    b$obs <- normalize_doy(o)
    cache[[code]] <<- b
  }
  cache[[code]] } })
site_row <- function(code) { b <- site_obs(code); site_phe_summary(b$obs, b$inds, b$meta) }

# Section 6. A species votes with 3 plants over 2 or more calendar years: three
# plants each seen in a different year vote; five plants all seen in one year do not.
vote_k <- bind_rows(
  tibble(individualID = c("V1", "V2", "V3"), year = 2018:2020, greenup = 100, greenup_lo = 97, greenup_hi = 103,
         left_censored = FALSE),
  tibble(individualID = paste0("W", 1:5), year = 2019L, greenup = 200, greenup_lo = 197, greenup_hi = 203,
         left_censored = FALSE))
vote_taxa <- tibble(individualID = c("V1", "V2", "V3", paste0("W", 1:5)),
                    scientificName = c(rep("Species three years", 3), rep("Species one year", 5)))
vb <- greenup_bounds_species(vote_k, vote_taxa)
check(vb$n_species == 1L && identical(vb$voters, "Species three years") && vb$status == "point" && vb$value == 100 &&
        vb$n_plants == 3L && vb$n_species_short == 0L,
      "a species votes with three plants over two or more years, not with five plants in one year")
# Species spread: exactly half the voters within 30 days is spread (two clusters put
# the median in the gap between them); a voter exactly 30 days from the site's day
# counts as near.
spread_k <- function(mids) bind_rows(lapply(seq_along(mids), function(i) tibble(
  individualID = paste0("S", i, "P", 1:3), year = rep(2018:2019, length.out = 3), greenup = mids[i],
  greenup_lo = mids[i] - 3, greenup_hi = mids[i] + 3, left_censored = FALSE)))
spread_taxa <- function(n) tibble(individualID = paste0("S", rep(seq_len(n), each = 3), "P", 1:3),
                                  scientificName = paste("Species", rep(seq_len(n), each = 3)))
sp_half <- greenup_bounds_species(spread_k(c(100, 110, 160, 170)), spread_taxa(4))
sp_30 <- greenup_bounds_species(spread_k(c(100, 130, 200)), spread_taxa(3))
sp_31 <- greenup_bounds_species(spread_k(c(99, 130, 200)), spread_taxa(3))
check(sp_half$status == "species_spread" && is.na(sp_half$value) && sp_half$value_raw == 135 && sp_half$near == 2L &&
        sp_30$status == "point" && sp_30$near == 2L &&
        sp_31$status == "species_spread" && sp_31$near == 1L && is.na(sp_31$value) && is.na(sp_31$lo) &&
        is.na(sp_31$hi) && sp_31$value_raw == 130 && sp_31$sp_min == 99 && sp_31$sp_max == 200 &&
        identical(greenup_label(NA, NA, NA, "species_spread", q1 = sp_31$q1, q3 = sp_31$q3,
                                n_species = sp_31$n_species, sp_min = sp_31$sp_min, sp_max = sp_31$sp_max),
                  "no single day; the 3 species between day 99 and day 200") &&
        identical(greenup_label(NA, NA, NA, "species_spread", q1 = 22, q3 = 90, n_species = 12L, sp_min = 5, sp_max = 300),
                  "no single day; half the species between day 22 and day 90") &&
        is.na(greenup_label(NA, NA, NA, "species_spread")),
      "species spread: exactly half the voters near is spread, 30 days counts as near, and the label names the spread")
moab <- site_row("MOAB"); moab_b <- site_obs("MOAB")
moab_ko <- key_onsets(moab_b$obs)
moab_sp <- greenup_species_table(moab_ko[moab_ko$greenup_supported %in% TRUE, , drop = FALSE], plant_taxa(moab_b$obs))
ephedra <- moab_sp[grepl("^Ephedra viridis", moab_sp$sp), ]
check(nrow(ephedra) == 1L && ephedra$n == 29L && ephedra$years == 1L &&
        moab$greenup_n_species == 8L && moab$median_greenup == 78 && moab$greenup_status == "point" &&
        moab$greenup_species_near == 6L,
      "MOAB: Ephedra viridis (29 plants, one year) does not vote; 8 species give day 78, 6 of them near")
tree <- site_row("TREE"); nogp <- site_row("NOGP"); srer <- site_row("SRER")
check(tree$median_greenup == 113 && tree$greenup_n_species == 19L && tree$greenup_n_species_short == 16L &&
        nogp$median_greenup == 116 && nogp$greenup_status == "point" && nogp$greenup_n_species == 20L &&
        nogp$greenup_species_near == 15L,
      "TREE keeps day 113 over 19 voters (16 on two seasons); NOGP keeps day 116 with 15 of 20 near")
check(srer$greenup_status == "species_spread" && srer$greenup_n_species == 12L && srer$greenup_species_near == 5L &&
        srer$greenup_species_q1 == 22 && srer$greenup_species_q3 == 90 &&
        is.na(srer$median_greenup) && is.na(srer$greenup_lo) && is.na(srer$greenup_hi) &&
        identical(greenup_label(srer$median_greenup, srer$greenup_lo, srer$greenup_hi, srer$greenup_status,
                                q1 = srer$greenup_species_q1, q3 = srer$greenup_species_q3,
                                n_species = srer$greenup_n_species),
                  "no single day; half the species between day 22 and day 90"),
      "SRER is species_spread: 5 of 12 voters near, half the species between day 22 and day 90")
# a tie is spread: SRER's later roster has exactly 5 of 10 species within 30 days of
# day 42, a day no species starts near (none between day 26 and day 59)
check(identical(srer$greenup_later_roster, "no single day; half the species between day 20 and day 81"),
      "SRER later roster reads no single day on its 5 of 10 tie")

# Section 3b. The green-up phase went unrecorded before its first 'yes'. A hole of
# exactly 31 days is not flagged, 32 days is; a hole after the first 'yes' is not.
gap_obs <- function(id, yes_day, hole, after = FALSE) bind_rows(
  obs_row(id, 2020, c(100, hole, yes_day), "yes", "Leaves"),
  obs_row(id, 2020, 100, "no", "Breaking leaf buds"),
  if (after) obs_row(id, 2020, c(107, 200), "yes", "Breaking leaf buds") else obs_row(id, 2020, yes_day, "yes", "Breaking leaf buds"))
gap_fixture <- bind_rows(gap_obs("H31", 131, 115), gap_obs("H32", 132, 115), gap_obs("HA", 200, 150, after = TRUE))
gg <- greenup_onsets(gap_fixture)
gp <- function(id) gg$greenup_phase_gap[gg$individualID == id]
check(identical(gp("H31"), FALSE) && identical(gp("H32"), TRUE) && identical(gp("HA"), FALSE) &&
        identical(gg$greenup[gg$individualID == "H32"], 116),
      "a phase hole of 31 days is not flagged, 32 days is, and a hole after the first 'yes' is not")
jorn <- site_obs("JORN"); jorn_ko <- key_onsets(jorn$obs)
jorn_sp <- plant_taxa(jorn$obs)$scientificName[match(jorn_ko$individualID, plant_taxa(jorn$obs)$individualID)]
pros21 <- is.finite(jorn_ko$greenup) & jorn_ko$year == 2021 & grepl("^Prosopis glandulosa", jorn_sp)
moab_ig23 <- moab_ko[moab_ko$year == 2023 & is.finite(moab_ko$greenup), ]
check(sum(pros21) == 24L && all(jorn_ko$greenup_phase_gap[pros21]) &&
        all(is.na(jorn_ko$greenup_phase_gap[!is.finite(jorn_ko$greenup)])) &&
        nrow(moab_ig23) > 0L && !any(moab_ig23$greenup_phase_gap),
      "JORN Prosopis glandulosa 2021: 24 plant-years flagged; MOAB 2023 Initial growth: none")

# Sections 7 and 8. One run (no 100, yes 107, yes 114, no 121): the visits prove
# 7 days, the midpoint span is 14, and so is hi. A plant bridged in leaf all year
# proves the whole year.
lm_one <- leaf_spans(obs_row("M1", 2020, c(100, 107, 114, 121), c("no", "yes", "yes", "no"), "Leaves"))
check(identical(lm_one$leaf_active_min, 7) && identical(lm_one$leaf_active, 14) && identical(lm_one$leaf_active_hi, 14) &&
        identical(lsf$leaf_active_min[2], 366) &&
        identical(lsc$leaf_active_min, c(90, 90, 90, 153, 153)),
      "leaf_active_min is the span the visits prove; a 'yes' across the new year moves the edge, a 'no' does not")
leaf_site <- function(code) { r <- site_row(code); c(r$leaf_active_min, r$median_leaf_active, r$leaf_active_hi) }
harv <- site_row("HARV")
check(identical(leaf_site("ONAQ"), c(81, 100, 160)) && identical(leaf_site("LAJA"), c(322, 336, 358)) &&
        identical(leaf_site("TOOL"), c(90, 92, 200)) &&
        identical(leaf_label(harv$median_leaf_active, harv$leaf_active_status, harv$leaf_active_min), "174 days") &&
        harv$leaf_active_min == 170,
      "site leaf min / value / hi: ONAQ 81/100/160, LAJA 322/336/358, TOOL 90/92/200; HARV still reads 174 days")
bad_order <- 0L; n_py <- 0L
for (f in list.files(file.path(root, "data", "sites"), pattern = "[.]rds$", full.names = TRUE)) {
  o <- readRDS(f)$obs
  for (cc in c("phenophaseName", "status")) o[[cc]] <- as.character(o[[cc]])
  ls_all <- leaf_spans(normalize_doy(o))
  n_py <- n_py + nrow(ls_all)
  bad_order <- bad_order + sum(!(ls_all$leaf_active_min <= ls_all$leaf_active & ls_all$leaf_active <= ls_all$leaf_active_hi))
}
check(n_py > 0L && bad_order == 0L, sprintf("leaf_active_min <= leaf_active <= leaf_active_hi on all %d plant-years", n_py))

# Section 12. Export flags. ONAQ 06011 and 06003 lose their 2021 green-up to the
# phase gap of section 3b (06011: 2 years and 1 censored before, now 1 and 0;
# 06003: 5 and 2 before, now 4 and 2), so the flags follow the sheet's rows.
onaq <- site_obs("ONAQ"); onaq_is <- individual_summary(onaq$obs, onaq$inds)
pl <- function(id) onaq_is[onaq_is$individualID == id, ]
guan <- site_obs("GUAN"); guan_ko <- key_onsets(guan$obs)
harv_b <- site_obs("HARV"); harv_ko <- key_onsets(harv_b$obs)
fl <- function(ko, id, y) ko[ko$individualID == id & ko$year == y, c("flower", "flower_left_censored")]
check(pl("NEON.PLA.D15.ONAQ.06011")$greenup_n_years == 1L && identical(pl("NEON.PLA.D15.ONAQ.06011")$greenup_upper_bound, FALSE) &&
        pl("NEON.PLA.D15.ONAQ.06003")$greenup_n_years == 4L && pl("NEON.PLA.D15.ONAQ.06003")$greenup_lc_years == 2L &&
        identical(pl("NEON.PLA.D15.ONAQ.06003")$greenup_upper_bound, TRUE) &&
        identical(unlist(fl(guan_ko, "NEON.PLA.D04.GUAN.06449", 2023), use.names = FALSE), c(3, 1)) &&
        identical(unlist(fl(harv_ko, "NEON.PLA.D01.HARV.06013", 2016), use.names = FALSE), c(71, 1)) &&
        all(is.na(onaq_is$greenup_upper_bound) == is.na(onaq_is$greenup)) &&
        all(is.na(onaq_is$flower_upper_bound) == is.na(onaq_is$flower)),
      "export flags: greenup_upper_bound, flower_left_censored and flower_upper_bound follow section 12")

# Section 9 on real bundles: green-up from the bundle's points, leaf-active from
# leaf_active_trend(). Values to the third decimal; counts exact.
gtrend <- function(code) trend_verdict(onset_trend(site_obs(code)$obs))
ltrend <- function(code) { b <- site_obs(code); trend_verdict(leaf_active_trend(b$obs, support = site_year_support(b$obs))) }
ornl <- gtrend("ORNL"); serc <- gtrend("SERC"); cper <- ltrend("CPER"); onaq_l <- ltrend("ONAQ")
check(ornl$verdict == "depends" && identical(ornl$reason, "one_year") && r2(ornl$slope) == -1.42 &&
        r2(ornl$lo) == -2.79 && r2(ornl$hi) == -0.04 && ornl$ny == 8L && ornl$n_species == 20L &&
        ornl$n_points == 90L && ornl$loyo_same == 0L && ornl$loyo_n == 8L &&
        serc$verdict == "none" && r2(serc$slope) == -1.54 && r2(serc$lo) == -7.72 && r2(serc$hi) == 4.65 &&
        cper$verdict == "none" && r2(cper$slope) == -9.47 && r2(cper$lo) == -37.34 && r2(cper$hi) == 18.40 &&
        onaq_l$verdict == "too_short" && onaq_l$ny == 3L,
      "real trends: ORNL green-up depends on one year, SERC and CPER leaf-active none, ONAQ leaf-active too short")
abby_tr <- onset_trend(site_obs("ABBY")$obs)
abby_v <- trend_verdict(abby_tr)
abby_shift <- abby_tr; abby_shift$onset <- abby_shift$onset + 2 * (abby_shift$year - 2000)
abby_v2 <- trend_verdict(abby_shift)
check(abs(abby_v$slope - 1.662988) < 1e-6 && abs(abby_v2$slope - 3.662988) < 1e-6 &&
        abs((abby_v$hi - abby_v$lo) - 7.577553) < 1e-6 && abs((abby_v2$hi - abby_v2$lo) - 7.577553) < 1e-6,
      "adding 2 days a year to every ABBY point moves W's slope by exactly 2 and leaves its interval width")

# ---- words on screen (scripts/headline_rules.md sections 6, 7, 8c, 9, 11, 12) ----
# The hero tile, the line under it, the leave-one-out sentences, the "at least"
# labels, the trend banner, the latitude view and the export lists are pure
# functions, so every screen, the PDF and the CSV print one wording.
tile <- function(r) greenup_tile(r$greenup_status, r$median_greenup, r$greenup_lo, r$greenup_hi, r$greenup_n_species,
                                 r$greenup_species_q1, r$greenup_species_q3, r$greenup_species_min, r$greenup_species_max)
note <- function(r) greenup_note(r$greenup_status, r$greenup_lo, r$greenup_hi, r$greenup_n_species, r$greenup_n_plants,
                                 r$greenup_n_species_short, r$greenup_species_q1, r$greenup_species_q3,
                                 r$greenup_species_min, r$greenup_species_max)
gloo <- function(r) greenup_loo_sentence(r$greenup_status, r$greenup_species_raw, r$greenup_hi, r$greenup_loyo_lo,
                                         r$greenup_loyo_hi, r$greenup_loso_lo, r$greenup_loso_hi)
lloo <- function(r) leaf_loo_sentence(r$median_leaf_active, r$leaf_loyo_lo, r$leaf_loyo_hi)
llab <- function(r) leaf_label(r$median_leaf_active, r$leaf_active_status, r$leaf_active_min)
vl <- function(x) x[c("value", "label")]
check(identical(greenup_tile("point", 116, 114, 118), list(value = "116", label = "median green-up (day-of-year)", number = 116L)) &&
        identical(vl(greenup_tile("range", 82, 66, 86)), list(value = "66 to 86", label = "median green-up (day-of-year range)")) &&
        is.na(greenup_tile("range", 82, 66, 86)$number) &&
        identical(vl(greenup_tile("upper_bound", NA, NA, 74)), list(value = "74 or earlier", label = "median green-up (day-of-year, upper bound)")) &&
        identical(vl(greenup_tile("species_spread", n_species = 12L, q1 = 22, q3 = 90, sp_min = 6, sp_max = 216)),
                  list(value = "Day 22 to 90", label = "green-up, half the species")) &&
        identical(vl(greenup_tile("species_spread", n_species = 8L, q1 = 40, q3 = 60, sp_min = 10, sp_max = 200)),
                  list(value = "Day 40 to 60", label = "green-up, half the species")) &&
        identical(vl(greenup_tile("species_spread", n_species = 7L, q1 = 40, q3 = 60, sp_min = 10, sp_max = 200)),
                  list(value = "Day 10 to 200", label = "green-up, the 7 species")) &&
        identical(greenup_tile("short_record")$value, "n/a") && identical(greenup_tile("species_spread")$value, "n/a") &&
        identical(greenup_tile("point", NA)$value, "n/a"),
      "green-up tile: a day, a range, an upper bound, or where the species lie (all of them under 8 voters)")
check(identical(greenup_voters_txt(19L, 199L, 0L), "19 species (199 plants)") &&
        identical(greenup_voters_txt(20L, 220L, 17L), "20 species, 17 of them with only two seasons (220 plants)") &&
        identical(greenup_voters_txt(3L, 9L, 3L), "3 species, all with only two seasons (9 plants)") &&
        identical(greenup_voters_txt(1L, 1L, NA), "1 species (1 plant)") &&
        identical(greenup_voters_txt(12L), "12 species") && identical(greenup_voters_txt(NA), "") &&
        identical(greenup_spread_txt(19L, 106, 120, 60, 150), "Half the species: day 106 to 120.") &&
        identical(greenup_spread_txt(4L, 40, 70, 36, 72), "The 4 species: day 36 to 72.") &&
        identical(greenup_spread_txt(9L, 100, 100, 90, 140), "Half the species: day 100.") &&
        identical(greenup_spread_txt(1L, 100, 100, 100, 100), "") && identical(greenup_spread_txt(12L), "") &&
        identical(and_list(c("JORN", "LAJA", "SRER")), "JORN, LAJA and SRER") && identical(and_list("SRER"), "SRER"),
      "the votes behind a green-up day: species, plants, how many species rest on two seasons, and where the species lie")
check(identical(greenup_note("point", 114, 118, 19L, 199L, 0L, 106, 120, 60, 150),
                "Median over 19 species (199 plants). Half the species: day 106 to 120.") &&
        identical(greenup_note("point", 50, 60, 4L, 46L, 0L, 40, 70, 36, 72),
                  "Median over 4 species (46 plants). The 4 species: day 36 to 72.") &&
        identical(greenup_note("range", 62, 108, 5L, 115L, 2L, 90, 120, 86, 155),
                  "Median over 5 species, 2 of them with only two seasons (115 plants). It lies between day 62 and day 108.") &&
        identical(greenup_note("upper_bound", NA, 74, 8L, 139L, 2L, 40, 80, 30, 90),
                  "Most plants were already greening at the first visit. Median over 8 species, 2 of them with only two seasons (139 plants).") &&
        identical(greenup_note("species_spread", NA, NA, 12L, 140L, 1L, 22, 90, 6, 216),
                  "No single green-up day: the 12 species start from day 6 to day 216. 1 of them has only two seasons.") &&
        identical(greenup_note("species_spread", NA, NA, 9L, 57L, 0L, 149, 196, 100, 234),
                  "No single green-up day: the 9 species start from day 100 to day 234.") &&
        identical(greenup_note("species_spread", NA, NA, 5L, 40L, 5L, 50, 90, 20, 200),
                  "No single green-up day for the 5 species. All of them have only two seasons.") &&
        identical(greenup_note("species_spread", NA, NA, 7L, 60L, 2L, 50, 90, 20, 200),
                  "No single green-up day for the 7 species. 2 of them have only two seasons.") &&
        identical(greenup_note("point"), "Each species counts once in the median.") &&
        is.null(greenup_note("short_record")) && is.null(greenup_note("none")),
      "the line under the tile: votes and spread beside a point, the bounds beside a range, no spread beside a bound, and no day for a spread site")
check(identical(loo_days(100, c(98, 103, NA)), 3L) && is.na(loo_days(NA, c(1, 2))) && is.na(loo_days(100, c(NA, NA))) &&
        identical(greenup_loo_days("point", 116, 118, 115, 117, 114, 118), 2L) &&
        identical(greenup_loo_days("upper_bound", 60, 74, 70, 94, 72, 80), 20L) &&
        is.na(greenup_loo_days("species_spread", 68, NA, 60, 84, 52, 70)) && is.na(greenup_loo_days("short_record")) &&
        identical(greenup_loo_sentence("point", 116, 118, 115, 117, 114, 118),
                  "Leaving out any one year or any one species moves this day by up to 2 days. This checks single years and species; it is not a margin of error.") &&
        identical(greenup_loo_sentence("range", 82, 86, 80, 88, 79, 83),
                  "Leaving out any one year or any one species moves the median by up to 6 days. This checks single years and species; it is not a margin of error.") &&
        identical(greenup_loo_sentence("upper_bound", 60, 74, 70, 94, 72, 80),
                  "Leaving out any one year or any one species moves this bound by up to 20 days. This checks single years and species; it is not a margin of error.") &&
        identical(greenup_loo_sentence("upper_bound", 60, 74, 74, 74, NA, NA), "Leaving out any one year does not move this bound. This checks single years and species; it is not a margin of error.") &&
        identical(greenup_loo_sentence("point", 100, 101, 99, 101, NA, NA), "Leaving out any one year moves this day by up to 1 day. This checks single years and species; it is not a margin of error.") &&
        identical(greenup_loo_sentence("point", 100, 101, NA, NA, 100, 100), "Leaving out any one species does not move this day. This checks single years and species; it is not a margin of error.") &&
        is.na(greenup_loo_sentence("species_spread", 68, NA, 60, 84, 52, 70)) && is.na(greenup_loo_sentence("point", 100, 101)) &&
        identical(leaf_loo_sentence(358, 306, 361), "Leaving out any one year moves the leaf-active median by up to 52 days. This checks single years and species; it is not a margin of error.") &&
        identical(leaf_loo_sentence(200, 200, 200), "Leaving out any one year does not move the leaf-active median. This checks single years and species; it is not a margin of error.") &&
        is.na(leaf_loo_sentence(NA, 1, 2)) && is.na(leaf_loo_sentence(200)),
      "leave-one-out sentences: the largest move from the anchor (hi for an upper bound, named 'this bound'), only the refits that exist, none where no day is shown")
check(identical(leaf_label_vec(c(100, 336, NA, 200), c(TRUE, TRUE, FALSE, FALSE), c(81, 322, NA, 190)),
                c("at least 81 days", "at least 322 days", "n/a", "200 days")) &&
        identical(leaf_label_vec(120, TRUE, NA), "n/a") && identical(leaf_label_vec(120.4, NA, 100), "120 days") &&
        identical(leaf_label_vec(c(90, 300), c(TRUE, FALSE), c(60, 280), unit = "d", sep = ""), c("at least 60d", "300d")) &&
        identical(leaf_label_vec(NA, TRUE, 5, none = "not yet recorded"), "not yet recorded") &&
        identical(leaf_label_vec(numeric(0), logical(0), numeric(0)), character(0)),
      "an 'at least' leaf label prints leaf_active_min for a column of plants, plots or species, and no number without one")
onaq_lab <- leaf_label_vec(onaq_is$leaf_active, onaq_is$leaf_active_lower_bound, onaq_is$leaf_active_min)
onaq_lb <- which(onaq_is$leaf_active_lower_bound %in% TRUE)
check(length(onaq_lb) > 0L && !any(onaq_lab[onaq_lb] == "n/a") &&
        identical(onaq_lab[onaq_lb], sprintf("at least %d days", as.integer(round(onaq_is$leaf_active_min[onaq_lb])))) &&
        any(onaq_is$leaf_active_min[onaq_lb] < onaq_is$leaf_active[onaq_lb]),
      sprintf("ONAQ plants: all %d 'at least' labels print the span the visits prove, below the midpoint value", length(onaq_lb)))
v_zero <- utils::modifyList(v_short, list(ny = 0L)); v_one <- utils::modifyList(v_short, list(ny = 1L))
check(identical(trend_sentence(ornl, "green-up"),
                paste("Across 8 years (2 to 20 species a year), with each species compared with itself, the fitted change in",
                      "green-up is -1.4 days/yr (95% interval -2.8 to just below 0). Leaving out one year at a time, the",
                      "interval reaches zero in 8 of 8 refits, so no direction is claimed.")) &&
        grepl("whether leaf-active days shifted: the fitted change is -9.5 days/yr, and anything from -37.3 to 18.4 fits (95% interval).",
              trend_sentence(cper, "leaf-active days"), fixed = TRUE) &&
        grepl("is -1.6 days/yr, and anything from -3.1 to just above 0 fits", trend_sentence(list(verdict = "none", slope = -1.6, lo = -3.1,
              hi = 0.03, ny = 8L, species_min = 3L, species_max = 20L), "green-up"), fixed = TRUE) &&
        grepl("is 1.0 days/yr, and anything from 0.0 to 2.0 fits", trend_sentence(list(verdict = "none", slope = 1, lo = 0, hi = 2, ny = 8L,
              species_min = 3L, species_max = 20L), "green-up"), fixed = TRUE) &&
        identical(trend_sentence(v_zero, "leaf-active days"), "No year here can be compared within species; no line is fitted below 6.") &&
        identical(trend_sentence(v_one, "green-up"), "Only 1 year here can be compared within species; no line is fitted below 6."),
      "trend banner: past tense, an interval bound that rounds to zero keeps its side (ORNL), and 0 or 1 year reads as a sentence")
onaq_row <- site_row("ONAQ"); laja_row <- site_row("LAJA"); blan_row <- site_row("BLAN")
check(identical(vl(tile(srer)), list(value = "Day 22 to 90", label = "green-up, half the species")) &&
        identical(note(srer), "No single green-up day: the 12 species start from day 6 to day 216. 1 of them has only two seasons.") &&
        is.na(gloo(srer)) && identical(llab(srer), "358 days") &&
        identical(lloo(srer), "Leaving out any one year moves the leaf-active median by up to 52 days. This checks single years and species; it is not a margin of error.") &&
        identical(vl(tile(laja_row)), list(value = "Day 149 to 196", label = "green-up, half the species")) &&
        identical(note(laja_row), "No single green-up day: the 9 species start from day 100 to day 234.") &&
        identical(llab(laja_row), "at least 322 days"),
      "SRER and LAJA show where their species lie and no single day; LAJA's leaf label prints the 322 days the visits prove")
check(identical(tile(harv)$value, "116") &&
        identical(note(harv), "Median over 19 species (199 plants). Half the species: day 106 to 120.") &&
        identical(gloo(harv), "Leaving out any one year or any one species moves this day by up to 2 days. This checks single years and species; it is not a margin of error.") &&
        identical(note(tree), "Median over 19 species, 16 of them with only two seasons (178 plants). Half the species: day 94 to 126.") &&
        identical(tile(onaq_row)$value, "74 or earlier") &&
        identical(note(onaq_row), "Most plants were already greening at the first visit. Median over 8 species, 2 of them with only two seasons (139 plants).") &&
        identical(gloo(onaq_row), "Leaving out any one year or any one species moves this bound by up to 20 days. This checks single years and species; it is not a margin of error.") &&
        identical(llab(onaq_row), "at least 81 days") &&
        identical(tile(blan_row)$value, "66 to 86") &&
        identical(note(blan_row), "Median over 19 species, 2 of them with only two seasons (179 plants). It lies between day 66 and day 86.") &&
        identical(gloo(blan_row), "Leaving out any one year or any one species moves the median by up to 6 days. This checks single years and species; it is not a margin of error."),
      "HARV, TREE, ONAQ and BLAN: the line under the tile and the leave-one-out sentence print the sheet's numbers")
# Every site of the committed index: a tile, a line and a label that are whole
# sentences with their numbers (no "n/a", "NA" or dash where a number belongs).
idx <- as.data.frame(readRDS(file.path(root, "data", "site_index.rds")))
shown <- unlist(lapply(seq_len(nrow(idx)), function(i) {
  r <- idx[i, ]; has_day <- r$greenup_status %in% c("point", "range", "upper_bound")
  c(if (has_day || r$greenup_status %in% "species_spread") c(tile(r)$value, tile(r)$label, note(r)),
    if (has_day && any(is.finite(c(r$greenup_loyo_lo, r$greenup_loyo_hi, r$greenup_loso_lo, r$greenup_loso_hi)))) gloo(r),
    if (is.finite(r$median_leaf_active)) llab(r),
    if (is.finite(r$median_leaf_active) && any(is.finite(c(r$leaf_loyo_lo, r$leaf_loyo_hi)))) lloo(r))
}))
check(length(shown) >= 4L * sum(idx$greenup_status %in% c("point", "range", "upper_bound")) && !anyNA(shown) &&
        !any(grepl("\\bNA\\b|n/a|NaN|Inf|—", shown)) &&
        all(vapply(which(idx$greenup_status %in% "species_spread"), function(i) grepl("^Day [0-9]+ to [0-9]+$", tile(idx[i, ])$value), logical(1))),
      sprintf("site index: all %d tiles, lines, labels and leave-one-out sentences carry their numbers", length(shown)))
# Section 11. The latitude view: a range site keeps its marker at the median,
# carries a bar from lo to hi and stays in the fit; a site with no single day is
# not drawn and is counted by reason.
lat_fx <- tibble(site = c("AAA", "BBB", "CCC", "DDD", "EEE", "FFF", "GGG", "HHH"), lat = c(30, 35, 40, 45, 50, 33, 38, 42),
  median_greenup = c(60, 82, 100, 120, 140, NA, NA, NA), greenup_lo = c(58, 66, 98, 118, 139, NA, NA, NA),
  greenup_hi = c(62, 86, 102, 122, 141, NA, 74, NA),
  greenup_status = c("point", "range", "point", "point", "point", "species_spread", "upper_bound", "short_record"),
  gu_share = c(0.9, 0.9, 0.3, 0.9, 0.9, 0.6, 0.9, NA), median_visit_interval = c(7, 7, 7, 14, 7, 7, 7, 7),
  greenup_n_species = c(20, 19, 5, 20, 20, 12, 8, NA), n_species = 25L)
lv <- latitude_greenup_view(lat_fx, discontinued = "HHH", cadence_coarse = 10)
check(identical(lv$sites$site, c("AAA", "BBB", "CCC", "DDD", "EEE")) &&
        identical(lv$sites$rng, c(FALSE, TRUE, FALSE, FALSE, FALSE)) && lv$sites$glo[2] == 66 && lv$sites$ghi[2] == 86 &&
        lv$sites$median_greenup[2] == 82 && identical(lv$sites$well, c(TRUE, TRUE, FALSE, FALSE, TRUE)) &&
        identical(lv$sites$day_txt[1:2], c("green-up day 60 (20 species)", "green-up day 66 to 86, median day 82 (19 species)")) &&
        lv$n_bar == 1L && lv$n_grey == 2L && lv$n_spread == 1L && lv$n_upper == 1L && lv$n_short == 1L && lv$n_not_plotted == 3L &&
        identical(lv$notes[2], "bar: the days the median lies between (1 site, kept in the fit)") &&
        identical(lv$notes[3], paste("not plotted: 3 sites with no single green-up day (1 whose species do not share a season;",
                                     "1 where most plants were already greening at the first visit; 1 with fewer than three seasons)")),
      "latitude view: a range site carries a bar from lo to hi and stays in the fit; sites with no single day are counted by reason")
source(file.path(root, "R", "sampling_notes.R"))
lvr <- latitude_greenup_view(idx, DISCONTINUED_SITES, 10)
no_day <- idx$site[idx$greenup_status %in% c("species_spread", "upper_bound", "short_record", "none")]
check(nrow(lvr$sites) + lvr$n_not_plotted == nrow(idx) && !any(no_day %in% lvr$sites$site) &&
        setequal(lvr$sites$site[lvr$sites$rng], idx$site[idx$greenup_status %in% "range"]) && lvr$n_bar > 0L &&
        all(lvr$sites$well[lvr$sites$rng]) && all(lvr$sites$glo[lvr$sites$rng] <= lvr$sites$median_greenup[lvr$sites$rng]) &&
        all(lvr$sites$median_greenup[lvr$sites$rng] <= lvr$sites$ghi[lvr$sites$rng]) &&
        all(c("SRER", "JORN", "LAJA") %in% idx$site[idx$greenup_status %in% "species_spread"]),
      sprintf("latitude view on the site index: %d sites drawn, %d with a bar and in the fit, %d not plotted",
              nrow(lvr$sites), lvr$n_bar, lvr$n_not_plotted))
# Section 12 and the zip: the three export columns, the backfill list, the README
# and a codebook row for every column of the onsets file.
source(file.path(root, "R", "codebook.R"))
cb <- phe_codebook_csv("HARV", "test")
flags3 <- c("greenup_phase_gap", "flower_left_censored", "leaf_active_min")
readme <- phe_bundle_readme("SRER", "test", spread = c("JORN", "LAJA", "SRER"), generated = as.Date("2026-12-05"))
check(all(flags3 %in% ONSET_EXPORT_COLS) && all(flags3 %in% names(harv_ko)) &&
        setequal(ONSET_EXPORT_COLS, cb$column[cb$table == "onsets"]) && !anyDuplicated(ONSET_EXPORT_COLS) &&
        !length(setdiff(ONSET_EXPORT_COLS, c(names(harv_ko), "scientificName", "growthForm", "roster",
                                             "greenup_last_no_date", "greenup_interval_days"))) &&
        all(c("leaf_active_min", "greenup_upper_bound", "flower_lc_years", "flower_upper_bound") %in% IND_SUMMARY_EXPORT_COLS) &&
        all(IND_SUMMARY_EXPORT_COLS %in% names(onaq_is)) &&
        all(IND_SUMMARY_EXPORT_COLS %in% cb$column[cb$table == "individual_summary"]) &&
        all(vapply(c("greenup_phase_gap = TRUE", "flower_left_censored = already flowering", "leaf_active_min = the span the visits prove"),
                   function(x) any(grepl(x, readme, fixed = TRUE)), logical(1))) &&
        any(grepl("(JORN, LAJA and SRER) the app shows no single day", readme, fixed = TRUE)),
      "exports: the onsets file, the backfill list and the zip README carry greenup_phase_gap, flower_left_censored and leaf_active_min, each with a codebook row")

# ---- the site's stated climate driver (R/climate.R) --------------------------
source("R/climate.R")
clim_b <- climate_load("data/climate.rds")
clim_feed <- readRDS("data/annual_signals.rds")
clim_feed <- clim_feed[clim_feed$signal == "greenup_doy", ]
clim_card <- function(s) {
  f <- clim_feed[clim_feed$site == s & !clim_feed$thin & is.finite(clim_feed$value), c("year", "value")]
  t <- climate_driver_test(clim_b, s, "greenup_doy", f, explore = c(temp_spring = 0L), nperm = 300L)
  list(test = t, lines = climate_card_lines(t, "Green-up", "plants", up = "came later", down = "came earlier"))
}
ch <- clim_card("HARV"); cs <- clim_card("SRER")
check(identical(ch$test$links$driver[ch$test$links$role == "lead"], "temp_preseason") &&
        identical(ch$test$links$expected[ch$test$links$role == "lead"], "-"),
      "a temperate forest's green-up card states pre-season temperature, earlier when warmer")
check(identical(cs$lines$tier, "none") && grepl("No weather driver is stated", cs$lines$driver, fixed = TRUE) &&
        grepl("Two green-ups a year", cs$lines$driver, fixed = TRUE),
      "Santa Rita's green-up card states no single weather driver and says why")
check(!grepl("drives|causes|explains", paste(unlist(ch$lines), collapse = " ")),
      "the card never says drives, causes or explains")
lp <- label_positions(c(248, 258, 24, 455), c(-3.9, -4.2, -4.2, 23.8))
check(lp[1] != lp[2] && identical(label_positions(10, 3), "top center"),
      "label_positions puts the years of close points on different sides")

cat(sprintf("\nAll %d Plant Phenology helper contract tests passed.\n", passed))
