# Build data/annual_signals.rds, the Atlas feed (contract "neon-annual-signals-v1"):
# one row per site, year with any phenology record, and signal, built from the
# committed site bundles and data/site_index.rds with this app's own functions
# (effort audit, 2026-12-04). Columns, in order:
#   site (character), year (integer), signal, value (double), unit, effort
#   (double), effort_unit, thin (logical), note ("" when empty)
# Signal greenup_doy: a within-species green-up index (annual_greenup_index() in
# R/phe_helpers.R), so a change in which species were watched cannot move it.
# effort is the year's visit dates from January to June. A year PR 14's visit
# gate leaves out keeps its value and is thin with the reason; a year with too
# few comparable plants has value NA and is thin. The attributes carry no build
# time, so the same bundles give an identical object.
#   PHE_OUTPUT_ROOT         tree holding data/sites and data/site_index.rds (default ".")
#   PHE_ANNUAL_SIGNALS_OUT  output file (default <root>/data/annual_signals.rds)
# value and effort are rounded to 6 decimals. ci/test.sh rebuilds the feed in a
# scratch copy and compares it by content (scripts/check_annual_signals.R):
# value and effort within 1e-6, everything else identical.

suppressPackageStartupMessages({ library(dplyr); library(tibble) })
source("R/site_metadata.R")
source("R/phe_helpers.R")
source("scripts/bundle_identity.R") # write_rds_if_changed

ROOT <- Sys.getenv("PHE_OUTPUT_ROOT", ".")
OUT <- Sys.getenv("PHE_ANNUAL_SIGNALS_OUT", file.path(ROOT, "data", "annual_signals.rds"))
COLUMNS <- c("site", "year", "signal", "value", "unit", "effort", "effort_unit", "thin", "note")
CONTRACT <- "neon-annual-signals-v1"

files <- list.files(file.path(ROOT, "data", "sites"), pattern = "^[A-Z]{4}[.]rds$", full.names = TRUE)
files <- files[order(basename(files), method = "radix")]
codes <- sub("[.]rds$", "", basename(files))
si <- readRDS(file.path(ROOT, "data", "site_index.rds"))
if (!"greenup_species_raw" %in% names(si))
  stop("data/site_index.rds lacks greenup_species_raw: run scripts/rebuild_indexes.R first.", call. = FALSE)
if (!identical(sort(as.character(si$site), method = "radix"), codes))
  stop("site_index and data/sites disagree on the site set.", call. = FALSE)

last_date <- character(0)
annual <- do.call(rbind, lapply(seq_along(files), function(i) {
  b <- readRDS(files[i])
  d <- obs_dates(b$obs); d <- d[!is.na(d)]
  if (length(d)) last_date[i] <<- format(max(d))
  typical <- suppressWarnings(as.numeric(si$greenup_species_raw[si$site == codes[i]]))
  annual_greenup_index(codes[i], b$obs, if (length(typical)) typical[1] else NA_real_)
}))
annual <- annual[order(annual$site, annual$year, annual$signal, method = "radix"), COLUMNS, drop = FALSE]
annual$value <- round(as.numeric(annual$value), 6)
annual$effort <- round(as.numeric(annual$effort), 6)
rownames(annual) <- NULL
data_through <- max(last_date, na.rm = TRUE)
attr(annual, "contract") <- CONTRACT
attr(annual, "product") <- PHE_RELEASE$product
attr(annual, "release") <- PHE_RELEASE$tag
attr(annual, "data_through") <- data_through
attr(annual, "thin_rule") <- paste(
  "A site-year is thin when the app's visit gate leaves it out of green-up (visited weeks under 75% of the site's",
  "typical, a late start after green-up began, or fewer than three seasons) or when fewer than 6 plants across 2",
  "species have a green-up comparable with their species' own other years.")
attr(annual, "signals") <- c(greenup_doy = paste(
  "Within-species green-up day: for each species with 3 or more usable years (3 or more plants with a bud-break onset",
  "not already underway at the first visit), its yearly median minus its own median, the median of those differences",
  "over species, plus the site's typical green-up day with each species counted once."))

# The contract, checked before anything is written.
key <- paste(annual$site, annual$year, annual$signal, sep = "|")
if (!identical(names(annual), COLUMNS) || !is.data.frame(annual) || inherits(annual, "tbl_df") ||
    !is.character(annual$site) || !is.integer(annual$year) || !is.character(annual$signal) ||
    !is.double(annual$value) || !is.character(annual$unit) || !is.double(annual$effort) ||
    !is.character(annual$effort_unit) || !is.logical(annual$thin) || !is.character(annual$note) ||
    anyNA(annual[c("site", "year", "signal", "unit", "effort_unit", "thin", "note")]) ||
    anyDuplicated(key) || !setequal(unique(annual$site), codes) ||
    !all(annual$signal %in% names(attr(annual, "signals"))) ||
    any(!is.finite(annual$effort)) || any(annual$effort < 0) ||
    any(annual$thin & !nzchar(annual$note)) || any(!annual$thin & !is.finite(annual$value)) ||
    !grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", data_through))
  stop("Annual signals failed the neon-annual-signals-v1 contract.", call. = FALSE)
dir.create(dirname(OUT), recursive = TRUE, showWarnings = FALSE)
write_rds_if_changed(annual, OUT)
cat(sprintf("OK: wrote %s: %d rows at %d sites, %d thin, %d with a value, data through %s.\n", OUT,
            nrow(annual), length(unique(annual$site)), sum(annual$thin), sum(is.finite(annual$value)), data_through))
