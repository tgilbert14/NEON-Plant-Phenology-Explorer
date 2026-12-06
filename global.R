# ===========================================================================
# NEON Plant Phenology Explorer — global.R
# A NEONize sibling (Desert Data Labs) for Plant phenology observations
# (DP1.10055.001). Chrome + bundling spine + pin-card interaction ported from
# the prior siblings; the analysis layer is phenology-native (onset timing,
# the year-clock of phenophases, per-individual phenophase careers).
# ===========================================================================
suppressPackageStartupMessages({
  library(shiny); library(bslib); library(bsicons)
  library(dplyr); library(tidyr); library(stringr); library(tibble)
  library(plotly); library(leaflet); library(DT)
  library(shinyjs); library(shinycssloaders); library(RColorBrewer); library(htmltools)
})
# ---- basemap --------------------------------------------------------------
# CARTO watermarks unauthenticated basemaps.cartocdn.com raster tiles ("API KEY
# REQUIRED", since 2026-08-26; suite record: NEON-Driver-Cascade
# docs/SUITE-BASEMAP-INCIDENT-2026-08.md). The key rides in the tile URL, so it
# is a public rate-limited identifier, not a credential; Sys.getenv keeps it out
# of git and makes rotation a Connect Cloud setting. addProviderTiles() cannot
# carry it (the bundled CartoDB template has no {apikey} slot), hence addTiles().
# Accepts either a leaflet provider name or a CARTO variant, so ui.R basemap
# choices stay exactly as they are and any non-CARTO provider passes straight
# through. Without the key it falls back to Esri's keyless grey canvas — clean,
# but content-free past z16 at rural sites, so the cap keeps the zoom honest.
add_suite_basemap <- function(map, basemap = "light_all", noWrap = FALSE) {
  variant <- switch(basemap,
    "light_all" = ,
    "CartoDB.Positron" = "light_all",
    "dark_all" = ,
    "CartoDB.DarkMatter" = "dark_all",
    NULL)
  if (is.null(variant))
    return(leaflet::addProviderTiles(map, basemap,
      options = leaflet::providerTileOptions(noWrap = noWrap)))
  key <- Sys.getenv("CARTO_BASEMAP_KEY", "")
  if (nzchar(key)) {
    leaflet::addTiles(map,
      urlTemplate = sprintf(
        "https://{s}.basemaps.cartocdn.com/%s/{z}/{x}/{y}{r}.png?key=%s", variant, key),
      attribution = paste(
        '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
        '&copy; <a href="https://carto.com/attributions">CARTO</a>'),
      options = leaflet::tileOptions(subdomains = "abcd", maxZoom = 20, noWrap = noWrap))
  } else {
    leaflet::addTiles(map,
      urlTemplate = sprintf(
        "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_%s_Gray_Base/MapServer/tile/{z}/{y}/{x}",
        if (identical(variant, "dark_all")) "Dark" else "Light"),
      attribution = 'Tiles &copy; Esri; sources: Esri, HERE, Garmin, &copy; OpenStreetMap contributors',
      options = leaflet::tileOptions(maxNativeZoom = 16, maxZoom = 19, noWrap = noWrap))
  }
}

source("R/site_metadata.R", local = FALSE)
source("R/phe_helpers.R", local = FALSE)
source("R/sampling_notes.R", local = FALSE)
# Each site's stated climate driver (R/climate.R, the same file in every app of
# the suite): Daymet seasons, the site's climate setting, and the driver stated
# for that setting before any test. CLIM_FEED is this app's yearly within-species
# green-up day per site with its thin years marked (scripts/build_annual_signals.R).
source("R/climate.R", local = FALSE)
CLIM <- tryCatch(climate_load("data/climate.rds"), error = function(e) NULL)
CLIM_FEED <- tryCatch({
  f <- readRDS("data/annual_signals.rds")
  f[f$signal == "greenup_doy", c("site", "year", "value", "effort", "thin", "note"), drop = FALSE]
}, error = function(e) NULL)
# The other seasons shown one click away, never on the main card.
CLIM_EXPLORE <- c(temp_spring = 0L, precip_winter = 0L)
source("R/codebook.R", local = FALSE)

NEON_DPID <- "DP1.10055.001"   # Plant phenology observations
.NEON_PKG <- paste0("neon", "Utilities")
LIVE_FETCH <- (Sys.getenv("PHE_LIVE", "0") != "0") && requireNamespace(.NEON_PKG, quietly = TRUE)

SITE_DIR  <- "data/sites"
DEMO_PATH <- "data-sample/demo.rds"
DEMO_META <- list(site = "SRER", label = "SRER · Santa Rita Experimental Range · demo")

read_bundle <- function(f) {
  if (!file.exists(f)) return(NULL)
  out <- tryCatch(readRDS(f), error = function(e) { warning(sprintf("read_bundle('%s'): %s", f, conditionMessage(e))); NULL })
  if (is.null(out)) return(NULL)
  if (is.data.frame(out)) return(out)
  if (is.null(out$obs) || !nrow(out$obs)) NULL else out
}
# Allowlist before the path is built: the site code can arrive from the client
# (pickSite, siteSearch, searchGo, the ?site= query string), so only a 4-letter
# NEON site code from neon_sites may reach file.path()/readRDS().
load_site_bundle <- function(site) {
  if (!is.character(site) || length(site) != 1L || is.na(site) || !grepl("^[A-Z]{4}$", site) ||
      !(site %in% neon_sites$site)) return(NULL)
  read_bundle(file.path(SITE_DIR, paste0(site, ".rds")))
}
load_demo <- function() { b <- load_site_bundle(DEMO_META$site); if (!is.null(b)) b else read_bundle(DEMO_PATH) }

SITE_INDEX <- tryCatch(readRDS("data/site_index.rds"), error = function(e) NULL)
NATIONAL_ONSETS <- tryCatch(readRDS("data/national_onsets.rds"), error = function(e) NULL)
# "Search the network" index: one small .rds, loaded ONCE here (like site_index),
# searched in-memory so the network search is instant and never live-fetches.
# $taxa = species×site occurrence rows (measure = median green-up DOY);
# $sites = site-level table for the threshold query. Built by
# scripts/build_search_index.R from the committed bundles.
SEARCH_INDEX <- tryCatch(readRDS("data/search_index.rds"), error = function(e) NULL)
SEARCH_TAXA  <- if (!is.null(SEARCH_INDEX)) SEARCH_INDEX$taxa  else NULL
SEARCH_SITES <- if (!is.null(SEARCH_INDEX)) SEARCH_INDEX$sites else NULL
# distinct species roster for the autocomplete (sorted; only species the network monitors)
SEARCH_SPECIES <- if (!is.null(SEARCH_TAXA)) sort(unique(SEARCH_TAXA$scientificName)) else character(0)
APP_VERSION <- "2.0 (Field Notebook)"

# Build identity, shown as <meta name="neon-app-revision"> in ui.R. ci/live.sh (after a merge)
# and the suite's weekly probe compare it with the md5 of the commit's manifest.json.
APP_REVISION <- if (file.exists("manifest.json")) unname(tools::md5sum("manifest.json")) else "unknown"
BUNDLED <- if (!is.null(SITE_INDEX)) SITE_INDEX$site else character(0)
site_table <- if (length(BUNDLED)) {
  m <- neon_sites[match(BUNDLED, neon_sites$site), ]
  want <- intersect(c("n_individuals","n_species","n_obs","dominant_form","median_greenup","median_leaf_active","n_plots","gu_share","median_visit_interval",
                      "greenup_lc_share","greenup_fallback_share","n_supported_years","n_years_watched",
                      "greenup_hi","greenup_lo","greenup_status","greenup_autumn_forms",
                      "greenup_carry_forms","greenup_carry_share","greenup_n_species","roster_change_year","plants_watched_median",
                      "greenup_first_roster","greenup_first_n_species","greenup_later_roster","greenup_later_n_species",
                      "leaf_active_hi","leaf_active_status","leaf_edge_share","uncertain_share",
                      "leaf_active_min","greenup_species_q1","greenup_species_q3","greenup_species_min",
                      "greenup_species_max","greenup_species_near",
                      # the votes behind the day and how far it moves with one year or
                      # one species left out (scripts/headline_rules.md sections 6, 8, 8c)
                      "greenup_species_raw","greenup_n_plants","greenup_n_species_short",
                      "greenup_loyo_lo","greenup_loyo_hi","greenup_loso_lo","greenup_loso_hi",
                      "leaf_n_plants","leaf_loyo_lo","leaf_loyo_hi"), names(SITE_INDEX))
  cbind(m, SITE_INDEX[match(m$site, SITE_INDEX$site), want, drop = FALSE])
} else neon_sites[0, ]

# Within-species latitude fits, computed ONCE at boot from national_onsets (hk):
# green-up over n_years, leaf-active over leaf_n_years. Each is NULL when no
# species spans enough sites with three or more seasons; the server guards that.
# the four sites NEON dropped after 2017 (R/sampling_notes.R) never enter a fit
NO_FIT <- if (!is.null(NATIONAL_ONSETS) && "site" %in% names(NATIONAL_ONSETS))
  NATIONAL_ONSETS[!(NATIONAL_ONSETS$site %in% DISCONTINUED_SITES), , drop = FALSE] else NATIONAL_ONSETS
WS_GREENUP <- tryCatch(within_species_gradient(NO_FIT), error = function(e) NULL)
# leaf-active: a site value that is only a lower bound is left out of the fit
WS_LEAF <- tryCatch(within_species_gradient(NO_FIT, value = "leaf_active", years = "leaf_n_years",
                                            bound = "leaf_active_lower_bound"),
                    error = function(e) NULL)
# Disclose a site's share of 'uncertain' status records at or above this (iris).
# phe_helpers.R defines no constant for it, so it lives here.
UNCERTAIN_DISCLOSE <- 0.10

# The picker opens on this site (and its state) when it is bundled; server.R
# falls back to the first bundled state/site otherwise.
DEFAULT_SITE <- "SRER"

# The Phenology Clock's "All species" entry, built in ui.R and refilled in
# server.R. It has a value of its own: selectize leaves an entry whose value is
# "" out of its list unless allowEmptyOption is on, and Shiny's
# selectize-plugin-a11y.js neither labels nor announces such an entry.
# Backspace still sends "", so clock_species() reads both as all species (NULL).
CLOCK_ALL_SPECIES <- c("All species" = "(all)")
clock_species <- function(x) {
  if (length(x) != 1L || is.na(x) || x %in% c("", CLOCK_ALL_SPECIES)) NULL else x
}

# picker offers only the sites we actually bundled (honest UX)
phe_state_choices <- function() {
  st <- sort(unique(site_table$state)); if (!length(st)) return(NULL)
  setNames(st, sprintf("%s (%d)", state_names[st] %||% st, as.integer(table(site_table$state)[st])))
}
phe_sites_in_state <- function(stt) {
  rows <- site_table[site_table$state == stt, ]; rows <- rows[order(rows$name), ]
  if (!nrow(rows)) return(character(0))
  setNames(rows$site, sprintf("%s · %s", rows$site, rows$name))
}

# --- "Field Notebook" palette (Desert Data Labs) -------------------------
# A naturalist's seasonal journal: deep forest-canopy primary, terracotta
# secondary, senescence-amber accent/warning, on warm parchment. The brand
# accents ARE the phenophase ramp (see pheno_palette / styles.css :root), so
# chrome and charts speak ONE color language. Mirrors www/styles.css :root —
# keep the two in sync. Red is reserved for destructive only. Deliberately
# distinct from the Small Mammal Tracker's navy/cardinal/gold.
DDL <- list(
  primary = "#1f6f3e", primary2 = "#14532a",       # forest canopy
  terra   = "#b5481f", teal = "#2f8f87",           # secondary / info
  amber   = "#d98014", amber2 = "#9a5b0e",         # senescence accent + warning
  # phenophase ramp (mirror of pheno_palette / CSS tokens)
  greenup = "#9ccf6a", leaf = "#1f7a3f", bloom = "#c8417a", fruit = "#6a3fa0", senesce = "#d98014",
  ink = "#24302a", muted = "#5f6f64", bg = "#f6f3ea", paper = "#fffdf7", line = "#e2ddcd",
  # legacy aliases so older references keep resolving to the new palette
  navy = "#1f6f3e", navy2 = "#14532a", cardinal = "#AB0520",   # cardinal = destructive only
  gold = "#d98014", gold2 = "#9a5b0e", sky = "#2f8f87", green = "#1f7a3f", green2 = "#14532a")
# Local/system stacks only. Neither the server nor the browser needs a font CDN to
# render the first view, so a cold/offline worker preserves the complete UI.
rubik_stack <- bslib::font_collection(
  "system-ui", "-apple-system", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "sans-serif"
)

# PDF site report (base grid + cairo_pdf); sourced after DDL so it uses the app palette
source("R/report_pdf.R", local = FALSE)
fraunces_stack <- bslib::font_collection(
  "Georgia", "Cambria", "Times New Roman", "serif"
)
app_theme <- bs_theme(version = 5, bg = "#f6f3ea", fg = DDL$ink,
  primary = DDL$primary, secondary = DDL$terra, success = DDL$leaf, info = DDL$teal,
  warning = DDL$amber, danger = DDL$cardinal,
  base_font = rubik_stack, heading_font = fraunces_stack, "border-radius" = "10px")

asset_url <- function(path) { f <- file.path("www", path)
  v <- if (file.exists(f)) as.integer(as.numeric(file.mtime(f))) else 0L; sprintf("%s?v=%s", path, v) }
spin <- function(x, img = NULL) shinycssloaders::withSpinner(x, color = DDL$green, type = 6)
info_pop <- function(title, ..., placement = "auto") {
  lab <- if (is.character(title) && length(title) == 1L && nzchar(title)) paste("More about", title) else "More information"
  bslib::popover(tags$span(class = "info-dot", role = "button", tabindex = "0", `aria-label` = lab,
                           bsicons::bs_icon("info-circle")), ..., title = title, placement = placement)
}
insight_banner <- function(icon, ..., tone = "navy")
  div(class = paste("chart-insight", paste0("ci-", tone)), bsicons::bs_icon(icon), div(class = "ci-text", ...))
glow_badge <- function(label, color = DDL$primary, glow = color)
  span(class = "glow-badge", style = sprintf("color:#fff; background:%s; border-color:%s;", color, color), label)
card_head <- function(icon, title, ...)
  bslib::card_header(class = "with-info", bsicons::bs_icon(icon), tags$span(class = "ch-title", " ", title), ...)
fmt_int <- function(x) format(round(as.numeric(x)), big.mark = ",", trim = TRUE)
doy_to_month <- function(d) format(as.Date(d - 1, origin = "2021-01-01"), "%b %d")

# The app mascot — a flat (no-gradient, no-id so it's safely reusable) cute
# leafy sprout in the Field Notebook canopy-green + senescence-amber. Used as
# the loading spinner, the splash guide, and the celebration hop. Parts are
# classed so the CSS can wiggle leaves / blink eyes.
# --- the suite registry (in-app "Explore the NEON series" block) ----------
# Mirrors the constellation in docs/index.html: the hub (the Cross-Product
# Response Atlas, repo NEON-Driver-Cascade) plus all nine product explorers,
# this one included. Each URL was checked to return 200 on 2026-10-21. Each sibling links to its live
# github.io landing (which fronts the Connect Cloud app). Kept here so the About
# modal + sidebar footer cross-promote the WHOLE suite (suite-cohesion standard).
SIBLINGS <- list(
  list(name = "NEON Cross-Product Response Atlas", icon = "diagram-3-fill", url = "https://tgilbert14.github.io/NEON-Driver-Cascade/"),
  list(name = "Small Mammals",    icon = "bug-fill",          url = "https://tgilbert14.github.io/NEON-Small-Mammal-Tracker-App/"),
  list(name = "Breeding Birds",   icon = "feather",           url = "https://tgilbert14.github.io/NEON-Breeding-Birds/"),
  list(name = "Ground Beetles",   icon = "bug",               url = "https://tgilbert14.github.io/NEON-Ground-Beetle-Tracker/"),
  list(name = "Plant Diversity",  icon = "flower2",           url = "https://tgilbert14.github.io/NEON-Plant-Diversity/"),
  list(name = "Plant Phenology",  icon = "flower3",           url = "https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/"),
  list(name = "Veg Structure",    icon = "tree-fill",         url = "https://tgilbert14.github.io/NEON-Vegetation-Structure-Explorer/"),
  list(name = "Water Chemistry",  icon = "droplet-fill",      url = "https://tgilbert14.github.io/NEON-WaterChemistry-Analyte-Viewer-App/"),
  list(name = "Mosquito Pulse",   icon = "bug-fill",          url = "https://tgilbert14.github.io/NEON-Mosquito-Pulse/"),
  list(name = "Little Inverts",   icon = "water",             url = "https://tgilbert14.github.io/NEON-My-Little-Inverts/")
)
series_block <- function(footer = TRUE) {
  div(class = "series-block",
    div(class = "series-h", bsicons::bs_icon("grid-3x3-gap-fill"), "Explore the NEON series"),
    div(class = "series-grid",
      lapply(SIBLINGS, function(s) tags$a(class = "series-link", href = s$url, target = "_blank", rel = "noopener",
        bsicons::bs_icon(s$icon), tags$span(s$name)))),
    if (footer) div(class = "series-foot",
      "Sibling explorers by Desert Data Labs, each on a different NEON data product."))
}

MASCOT_CRITTER <- htmltools::HTML(paste0(
  '<svg class="mascot" viewBox="0 0 120 120" aria-hidden="true">',
  '<path d="M60,98 L60,64" stroke="#5a9a3a" stroke-width="4" stroke-linecap="round"/>',
  '<g class="mascot-ear-l"><path d="M52,40 C34,30 22,40 26,54 C42,54 52,48 52,40 Z" fill="#e6a92e"/></g>',
  '<g class="mascot-ear-r"><path d="M68,40 C86,30 98,40 94,54 C78,54 68,48 68,40 Z" fill="#e6a92e"/></g>',
  '<path d="M60,30 C48,30 44,46 52,58 L68,58 C76,46 72,30 60,30 Z" fill="#9bd24a"/>',
  '<ellipse cx="60" cy="68" rx="26" ry="26" fill="#8cbf52"/>',
  '<g class="mascot-eyes"><circle cx="51" cy="66" r="6" fill="#243a16"/><circle cx="69" cy="66" r="6" fill="#243a16"/>',
  '<circle cx="49" cy="63.5" r="2.2" fill="#ffffff"/><circle cx="67" cy="63.5" r="2.2" fill="#ffffff"/></g>',
  '</svg>'))
