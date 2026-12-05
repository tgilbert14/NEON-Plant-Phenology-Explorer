# ===========================================================================
# NEON Plant Phenology Explorer — phe_helpers.R
# The unit is a TAGGED plant individual with a weekly-resolution, multi-year
# phenophase career (a near-twin of the veg-structure tree career). Onset is
# interval-censored (weekly obs) -> midpoint between last 'no' and first 'yes'.
# The Phenology Clock pools years by design; onset trends must NOT pool (the
# never-pool rule). See docs/neonize-playbook.md.
# ===========================================================================
`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a
# most common value; ties break by C-locale (radix) order so bytes match across platforms
mode_chr <- function(x){ x<-as.character(x[!is.na(x)]); if(!length(x)) return(NA_character_)
  tb <- table(factor(x, levels = sort(unique(x), method = "radix"))); names(tb)[which.max(tb)] }
short_ind <- function(id) sub("^NEON\\.PLA\\.D[0-9]{2}\\.", "", as.character(id))
short_plot <- function(p) sub("^[A-Z]{4}_", "", as.character(p))

species_level_only <- function(d){ if (is.null(d)||!nrow(d)) return(d)
  if ("is_species" %in% names(d)) return(d[d$is_species %in% TRUE, , drop=FALSE])
  ok <- is.na(d$taxonRank)|d$taxonRank %in% c("species","subspecies","variety","speciesGroup"); d[ok,,drop=FALSE] }
# A categorical palette that NEVER interpolates Dark2 past its 8 discrete hues
# (interpolating across ~20 categories produces muddy, indistinguishable olives).
# Returns up to `cap` distinct Dark2 colours; an explicit grey "Other" bucket
# catches everything past the cap. `groups` should already be ordered so the most
# important (e.g. most-monitored) categories take the distinct colours.
OTHER_GREY <- "#9aa6b2"
capped_pal <- function(groups, cap = 8L) {
  g <- groups[!is.na(groups) & nzchar(groups)]
  if (!length(g)) return(stats::setNames(character(0), character(0)))
  keep <- utils::head(g, cap)
  cols <- RColorBrewer::brewer.pal(max(3L, min(8L, length(keep))), "Dark2")[seq_along(keep)]
  pal <- stats::setNames(cols, keep)
  c(pal, stats::setNames(OTHER_GREY, "Other"))
}
# ordered category vector for a frame `d` on column `col`, most-frequent first
# (so capped_pal hands the distinct hues to the categories that matter most).
ordered_levels <- function(d, col) {
  v <- as.character(d[[col]]); v <- v[!is.na(v) & nzchar(v)]
  if (!length(v)) return(character(0))
  names(sort(table(v), decreasing = TRUE))
}
# bucket a category vector to the cap: anything past the top `cap` -> "Other".
cap_groups <- function(x, levels_ordered, cap = 8L) {
  keep <- utils::head(levels_ordered, cap)
  x <- as.character(x); x[is.na(x) | !nzchar(x)] <- "Other"
  ifelse(x %in% keep, x, "Other")
}
make_species_pal <- function(d){ capped_pal(ordered_levels(d, "scientificName"), cap = 8L) }

# ordered phenophase sequence (for the clock rings + out-of-order QC). Higher rank
# = later in the season. Growth-form-specific phenophases share this ordering.
PHENO_RANK <- c("Breaking leaf buds"=1, "Emerging needles"=1, "Breaking needle buds"=1,
                "Initial growth"=1, "Young needles"=2, "Increasing leaf size"=2, "Young leaves"=2,
                "Leaves"=3, "Open flowers"=4, "Open pollen cones"=4, "Colored leaves"=5,
                "Falling leaves"=6, "Fruits"=4)
GREENUP <- c("Breaking leaf buds","Initial growth","Emerging needles","Breaking needle buds")
SENESCE <- c("Colored leaves","Falling leaves")
# ---------------------------------------------------------------------------
# Green-up and leaf-active estimand (audit 2026-10-18 item 12; rules set by the
# iris phenology review, 2026-10-21). Every threshold is a named constant here.
# ---------------------------------------------------------------------------
# Drought-deciduous shrubs: NEON never scores a bud-break phenophase for this form
# (issue log 2022-11-15); its green-up is the year's first new "Young leaves".
# Per plant-year, and only when no bud-break onset exists; greenup_source records
# which phase set the value. "Evergreen broadleaf - no leaf buds" (Larrea) is NOT a
# fallback form: its Young leaves are a rain flush on a plant that already carries
# leaves (79% already 'yes' at the first January visit), so like cacti it has no
# calendar-year green-up, but it stays in the coverage denominator.
GREENUP_FALLBACK_FORMS <- c("Drought deciduous broadleaf")
GREENUP_FALLBACK_PHASE <- "Young leaves"
# Partial-year (carry-over) rule. A phase already 'yes' at a plant's first visit of
# the year is checked against the plant's LAST visit of the previous year, when
# that visit was at most CARRYOVER_GAP days earlier: previous 'yes' means the
# leaves carried over from December, so the onset is the first later no-to-yes
# transition (else no green-up that year); previous 'no' bounds the onset to the
# new-year gap (midpoint, clamped to day 1), so it is not censored. Longer gaps
# (the usual winter break at seasonal sites) stay left-censored.
CARRYOVER_GAP <- 31
# Autumn-germinating forms. A growth form whose onsets mostly fall in autumn has
# its season split across two calendar years (SJER and SOAP annual grasses and
# forbs sprout with autumn rain), so a calendar-year green-up is not meaningful:
# a form with at least AUTUMN_MIN_N plant-years and at least AUTUMN_SHARE of its
# onsets on or after AUTUMN_DOY (Oct 1) is dropped from green-up at that site and
# read by leaf-active instead. Only SJER and SOAP forbs and graminoids qualify.
AUTUMN_DOY <- 274
AUTUMN_SHARE <- 0.35
AUTUMN_MIN_N <- 10
# Carry-over-dominated forms (hk review, iris sign-off). A carried-over plant-year
# takes the year's next flush, which for a form that is green across the new year
# most years is a different event from green-up (LAJA grasses: 56% of plant-years
# carry over). A form with at least CARRY_FORM_MIN_N plant-years and at least
# CARRY_FORM_SHARE of them carried over has no calendar-year green-up at that site.
CARRY_FORM_SHARE <- 0.35
CARRY_FORM_MIN_N <- 10
# Site-year support gate. A plant-year is only comparable with the site's other
# years when the site was visited on its usual schedule that year: the 2020-2021
# COVID reduction (NEON issue log 2020-11-19) halves visited weeks at most sites,
# which reads as a shorter leaf season and a later onset although nothing about
# the plants changed. A site-year is SUPPORTED when the median per-plant count of
# distinct visited weeks is at least SUPPORT_WEEK_RATIO of the site's typical
# (median across its years) AND scoring started no more than SUPPORT_LATE_START
# days after the site's typical first visit (a late start truncates the onsets it
# can see). A site with fewer than SUPPORT_MIN_YEARS watched years cannot be
# checked against itself, so every year is unsupported (reason short_record).
# Unsupported plant-years stay in the per-plant-year export (greenup_supported,
# leaf_supported FALSE) and are excluded from medians, trends and the site index.
SUPPORT_WEEK_RATIO <- 0.75
SUPPORT_LATE_START <- 30
SUPPORT_MIN_YEARS <- 3
# A late first visit only matters when it truncated what that metric could see,
# so the late-start test is per metric (hk review, iris sign-off). A late but
# untruncated year (a snowy spring at TEAK) is real, and dropping it biased site
# medians early. Green-up: the late year is unsupported when at least
# LATE_START_LC of its green-up onsets were already underway at the first visit,
# or its green-up coverage is below LATE_START_COVERAGE of the site's typical
# (bud-break ended before the first visit: NOGP 2016). Leaf metrics: the late
# year is unsupported when at least LATE_START_LC of its plant-years were already
# in leaf at the first visit (the leaf span is truncated: SRER 2021 read 212 days
# against a site median of 357).
LATE_START_LC <- 0.5
LATE_START_COVERAGE <- 0.5
# Visit-interval bounds (iris sign-off 2026-10-21, scripts/headline_rules.md sections 6 to 9). A
# green-up is bracketed by the last 'no' (lo) and the first 'yes' (hi) around it;
# the site value is a two-stage median of the midpoints and lies between the
# two-stage medians of lo and hi. BOUND_POINT_TOL is one weekly visit interval for
# the bracket itself plus one week of censoring, so a weekly-visited, uncensored
# site still reads as one day. It is used three ways: a green-up is a point when
# hi - lo < BOUND_POINT_TOL; a leaf-active value is a lower bound when
# hi - value >= BOUND_POINT_TOL; a leaf trend point is hollow when
# onset_hi - onset >= BOUND_POINT_TOL. A left-censored lo is -Inf, and a site lo
# of -Inf reads "day hi or earlier" with the numeric value withheld (NA) from the
# map, gradient and indexes.
BOUND_POINT_TOL <- 14
# A median of n values with k censored on one side has no bound on that side
# exactly when 2k >= n (R's median), that is when the censored share is at least
# BOUND_SHARE: a green-up trend point with lc_share >= BOUND_SHARE is hollow.
BOUND_SHARE <- 0.5
# Years with a solid (not hollow) trend point needed before any trend verdict; a
# shorter series reads "too short". One constant so a later review can move it.
TREND_MIN_YEARS <- 6

# NEON leaves dayOfYear blank on some valid-date rows (Oct 2016 to Mar 2017 at
# eight sites, ~15k rows); every onset filters on dayOfYear, so derive it from
# the date instead of dropping the visit. Idempotent and cheap; the bundler does
# this at build time and rebuild_indexes repairs older committed bundles.
normalize_doy <- function(obs) {
  if (is.null(obs) || !nrow(obs) || !all(c("dayOfYear", "date") %in% names(obs))) return(obs)
  miss <- is.na(obs$dayOfYear) & !is.na(obs$date)
  if (!any(miss)) return(obs)
  d <- suppressWarnings(as.Date(as.character(obs$date[miss])))
  obs$dayOfYear[miss] <- as.integer(format(d, "%j"))
  obs
}

# visit date of each row: the recorded date, else rebuilt from year + dayOfYear
# (fixtures and older tables may carry no date column)
obs_dates <- function(obs) {
  d <- if ("date" %in% names(obs)) {
    if (inherits(obs$date, "Date")) obs$date else suppressWarnings(as.Date(as.character(obs$date)))
  } else rep(as.Date(NA), nrow(obs))
  miss <- is.na(d) & is.finite(obs$year) & is.finite(obs$dayOfYear)
  if (any(miss))
    d[miss] <- as.Date(sprintf("%d-01-01", as.integer(obs$year[miss]))) + (as.integer(obs$dayOfYear[miss]) - 1L)
  d
}

# visit week of a day-of-year (1..53): the unit of the clock, the support gate and
# the leaf_weeks QC column, shared so every surface bins the same way.
doy_week <- function(doy) (as.integer(doy) - 1L) %/% 7L + 1L

site_year_support <- function(obs, week_ratio = SUPPORT_WEEK_RATIO, late_start = SUPPORT_LATE_START,
                              min_years = SUPPORT_MIN_YEARS, gu = NULL) {
  d <- obs[is.finite(obs$dayOfYear) & is.finite(obs$year), c("individualID", "year", "dayOfYear"), drop = FALSE]
  if (!nrow(d)) return(tibble::tibble(year = integer(), med_weeks = numeric(), typical_weeks = numeric(),
                                      week_ratio = numeric(), first_doy = numeric(), typical_first = numeric(),
                                      lc_share = numeric(), greenup_coverage_ratio = numeric(),
                                      leaf_first_share = numeric(),
                                      greenup_supported = logical(), leaf_supported = logical(),
                                      greenup_reason = character(), leaf_reason = character()))
  d$wk <- doy_week(d$dayOfYear)
  per_plant <- d %>% dplyr::distinct(.data$individualID, .data$year, .data$wk) %>%
    dplyr::count(.data$individualID, .data$year, name = "weeks")
  yr <- per_plant %>% dplyr::group_by(.data$year) %>%
    dplyr::summarise(med_weeks = stats::median(.data$weeks), n_plants = dplyr::n(), .groups = "drop")
  first <- d %>% dplyr::group_by(.data$year) %>% dplyr::summarise(first_doy = min(.data$dayOfYear), .groups = "drop")
  yr <- dplyr::left_join(yr, first, by = "year")
  yr$typical_weeks <- stats::median(yr$med_weeks)
  yr$typical_first <- stats::median(yr$first_doy)
  yr$week_ratio <- yr$med_weeks / yr$typical_weeks
  low <- !(is.finite(yr$week_ratio) & yr$week_ratio >= week_ratio)
  late_date <- (yr$first_doy - yr$typical_first) > late_start
  short <- nrow(yr) < min_years
  key <- as.character(yr$year)
  # green-up truncation: censored share and coverage of that year's onsets
  # (gu = the site's green-up onsets, from greenup_onsets() or key_onsets())
  if (is.null(gu)) gu <- greenup_onsets(obs)
  k <- if (!is.null(gu) && nrow(gu) && all(c("year", "greenup", "left_censored") %in% names(gu)))
    gu[is.finite(gu$greenup), , drop = FALSE] else NULL
  lc_y <- if (!is.null(k) && nrow(k)) unname(tapply(k$left_censored %in% TRUE, k$year, mean)[key]) else rep(NA_real_, nrow(yr))
  n_gu <- if (!is.null(k) && nrow(k)) unname(tapply(k$individualID, k$year, function(x) length(unique(x)))[key]) else rep(NA_real_, nrow(yr))
  n_gu[is.na(n_gu)] <- 0
  cov_y <- n_gu / yr$n_plants
  typical_cov <- stats::median(cov_y)
  cov_ratio <- if (is.finite(typical_cov) && typical_cov > 0) cov_y / typical_cov else rep(NA_real_, nrow(yr))
  # leaf truncation: share of plant-years already in leaf at their first visit
  lv <- obs[obs$phenophaseName == "Leaves" & obs$status %in% c("yes", "no") & is.finite(obs$dayOfYear),
            c("individualID", "year", "dayOfYear", "status"), drop = FALSE]
  leaf_first <- if (nrow(lv)) {
    f <- lv %>% dplyr::group_by(.data$individualID, .data$year) %>%
      dplyr::summarise(first_yes = { m <- min(.data$dayOfYear); any(.data$status[.data$dayOfYear == m] == "yes") },
                       .groups = "drop")
    unname(tapply(f$first_yes, f$year, mean)[key])
  } else rep(NA_real_, nrow(yr))
  yr$lc_share <- round(as.numeric(lc_y), 3)
  yr$greenup_coverage_ratio <- round(as.numeric(cov_ratio), 3)
  yr$leaf_first_share <- round(as.numeric(leaf_first), 3)
  late_gu <- late_date & (is.na(lc_y) | lc_y >= LATE_START_LC |
                            (is.finite(cov_ratio) & cov_ratio < LATE_START_COVERAGE))
  late_la <- late_date & (is.na(leaf_first) | leaf_first >= LATE_START_LC)
  # one reason per year and metric (precedence short_record > low_effort >
  # late_start); built by assignment, never ifelse() on the scalar `short`,
  # which would recycle the first year's reason over every year
  label <- function(late) { r <- rep("supported", nrow(yr)); r[late] <- "late_start"; r[low] <- "low_effort"
    if (short) r[] <- "short_record"; r }
  yr$greenup_reason <- label(late_gu)
  yr$leaf_reason <- label(late_la)
  yr$greenup_supported <- yr$greenup_reason == "supported"
  yr$leaf_supported <- yr$leaf_reason == "supported"
  yr$n_plants <- NULL
  yr[order(yr$year), , drop = FALSE]
}
# Each phenophase gets a DISTINCT colour (no duplicate hexes — overlapping petals
# must stay separable). The leaf stages ramp green but shift HUE as well as
# lightness (yellow-green onset -> blue-green full leaves) so they don't collapse
# into one band under colour-vision deficiency; the reproductive + senescence
# phenophases escape the green band entirely onto CVD-safe distinct hues —
# flowers magenta, pollen cones steel-blue, fruits violet, colored leaves warm
# orange, falling leaves rust — so the senescence/reproductive phenophases never
# read as leaf-green under protan/deutan (the failure the prior ramp had). Every
# pair clears dE>=14 under deutan AND protan (CVD-tuned + verified, chart review).
pheno_palette <- c(
  "Breaking leaf buds"  = "#cfe8a0", "Initial growth"      = "#b3db7a",
  "Breaking needle buds"= "#c2e08c", "Emerging needles"    = "#97cf6a",
  "Increasing leaf size"= "#69b33f", "Young leaves"        = "#7abf4a",
  "Young needles"       = "#52a23a", "Leaves"              = "#147a4a",
  "Open flowers"        = "#c8417a", "Open pollen cones"   = "#3f7faf",
  "Fruits"              = "#6a3fa0", "Colored leaves"      = "#d9701a",
  "Falling leaves"      = "#a83c14")

COL_OF_PHENO <- function(p) unname(ifelse(p %in% names(pheno_palette), pheno_palette[p], "#9aa6b2"))

# ---------------------------------------------------------------------------
# onset(): first 'yes' day-of-year per individual x phenophase x year, interval-
# censored to the midpoint between the last preceding 'no' and the first 'yes'.
# Returns one row per (individualID, phenophaseName, year).
# ---------------------------------------------------------------------------
onset <- function(obs, phenophases = NULL) {
  d <- obs[obs$status %in% c("yes","no") & !is.na(obs$dayOfYear), , drop=FALSE]
  if (!is.null(phenophases)) d <- d[d$phenophaseName %in% phenophases, , drop=FALSE]
  if (!nrow(d)) return(NULL)
  d %>% dplyr::group_by(.data$individualID, .data$scientificName, .data$growthForm, .data$phenophaseName, .data$year) %>%
    dplyr::summarise(onset_doy = {
        yes <- .data$dayOfYear[.data$status == "yes"]; no <- .data$dayOfYear[.data$status == "no"]
        if (!length(yes)) NA_real_ else { f <- min(yes); pno <- no[no < f]
          if (length(pno)) (max(pno) + f) / 2 else f } },   # midpoint of the interval (or left-censored = first yes)
      # left-censored = a 'yes' with NO preceding 'no', so true onset is earlier
      # than recorded (the first visit already caught the phenophase active).
      left_censored = {
        yes <- .data$dayOfYear[.data$status == "yes"]; no <- .data$dayOfYear[.data$status == "no"]
        if (!length(yes)) NA else !length(no[no < min(yes)]) },
      first_yes = if (any(.data$status=="yes")) min(.data$dayOfYear[.data$status=="yes"]) else NA_real_,
      .groups = "drop") %>%
    dplyr::filter(is.finite(.data$onset_doy))
}

# green-up / flowering / leaf-off / leaf-active per individual per year.
# leaf_off = last day "Leaves" was recorded 'yes'. We do NOT use first 'Colored
# leaves' as senescence: NEON records it for a few early-stressed leaves (e.g.
# day 163 in June), which makes first-coloration a wildly early marker.
# leaf_active = distinct weeks with leaves present x 7 ≈ days the plant actually
# carries leaves. This is the honest growing-extent metric for EVERY growth form:
# greenup→leaf_off would span ~300 days for a drought-deciduous desert plant that
# flushes and drops several times a year, whereas leaf_active sums only the weeks
# leaves are really present (~110 days). So the Onset Lab uses leaf_active, not a
# green-up-to-leaf-off span.
# Defensive at the 46-site scale: a site may lack green-up, flowering, or leaf
# records entirely — each branch falls back to an empty keyed tibble so a missing
# phenophase never crashes the join (it just yields NA columns).
# Interval-censored onset per plant x phase x year with the carry-over rule (see
# CARRYOVER_GAP). Same midpoint rule as onset(), plus: when the phase is already
# 'yes' at the first visit, the plant's last visit of the previous year decides
# whether that 'yes' is carried-over leaves (previous 'yes': onset is the first
# later no-to-yes transition, else NA), a bridged new-year onset (previous 'no':
# clamped midpoint, not censored) or a genuinely left-censored onset (no visit
# within CARRYOVER_GAP days). One record per visit day; 'yes' wins a same-day
# conflict, exactly as in onset().
# onset_lo and onset_hi bracket the onset (scripts/headline_rules.md section 2): standard, the last
# 'no' before the first 'yes' (NA when left-censored) and that first 'yes';
# bridged, day 1 (the December 'no' expressed as a day of this year, clamped to 1)
# and the first January 'yes'; carried over, the later no-to-yes pair (both NA when
# there is no later transition, like onset_doy).
onset_carry <- function(obs, phenophases, max_gap = CARRYOVER_GAP) {
  d <- obs[obs$status %in% c("yes", "no") & is.finite(obs$dayOfYear) &
             obs$phenophaseName %in% phenophases, , drop = FALSE]
  if (!nrow(d)) return(NULL)
  d$visit_date <- obs_dates(d)
  d <- d[!is.na(d$visit_date), , drop = FALSE]
  if (!nrow(d)) return(NULL)
  v <- d %>%
    dplyr::group_by(.data$individualID, .data$phenophaseName, .data$year, .data$visit_date) %>%
    dplyr::summarise(doy = min(.data$dayOfYear), yes = any(.data$status == "yes"), .groups = "drop") %>%
    dplyr::arrange(.data$individualID, .data$phenophaseName, .data$visit_date)
  yr <- v %>% dplyr::group_by(.data$individualID, .data$phenophaseName, .data$year) %>%
    dplyr::summarise(
      first_date = dplyr::first(.data$visit_date), first_yes = dplyr::first(.data$yes),
      last_date = dplyr::last(.data$visit_date), last_yes = dplyr::last(.data$yes),
      onset_std = { y <- .data$doy[.data$yes]; n <- .data$doy[!.data$yes]
        if (!length(y)) NA_real_ else { f <- min(y); p <- n[n < f]; if (length(p)) (max(p) + f) / 2 else f } },
      lc_std = { y <- .data$doy[.data$yes]; n <- .data$doy[!.data$yes]
        if (!length(y)) NA else !any(n < min(y)) },
      lo_std = { y <- .data$doy[.data$yes]; n <- .data$doy[!.data$yes]
        if (!length(y)) NA_real_ else { p <- n[n < min(y)]; if (length(p)) as.numeric(max(p)) else NA_real_ } },
      hi_std = { y <- .data$doy[.data$yes]; if (!length(y)) NA_real_ else as.numeric(min(y)) },
      onset_later = { y <- .data$doy[.data$yes]; n <- .data$doy[!.data$yes]; f <- .data$doy[1]
        n1 <- n[n > f]
        if (!length(n1)) NA_real_ else { y2 <- y[y > min(n1)]
          if (!length(y2)) NA_real_ else { y2 <- min(y2); (max(n[n < y2]) + y2) / 2 } } },
      lo_later = { y <- .data$doy[.data$yes]; n <- .data$doy[!.data$yes]; f <- .data$doy[1]
        n1 <- n[n > f]
        if (!length(n1)) NA_real_ else { y2 <- y[y > min(n1)]
          if (!length(y2)) NA_real_ else as.numeric(max(n[n < min(y2)])) } },
      hi_later = { y <- .data$doy[.data$yes]; n <- .data$doy[!.data$yes]; f <- .data$doy[1]
        n1 <- n[n > f]
        if (!length(n1)) NA_real_ else { y2 <- y[y > min(n1)]
          if (!length(y2)) NA_real_ else as.numeric(min(y2)) } },
      .groups = "drop")
  prev <- yr %>% dplyr::transmute(.data$individualID, .data$phenophaseName, year = .data$year + 1L,
                                  prev_date = .data$last_date, prev_yes = .data$last_yes)
  yr <- dplyr::left_join(yr, prev, by = c("individualID", "phenophaseName", "year"))
  near <- !is.na(yr$prev_date) & as.numeric(yr$first_date - yr$prev_date) <= max_gap
  carry <- near & yr$first_yes %in% TRUE & yr$prev_yes %in% TRUE
  bridged <- near & yr$first_yes %in% TRUE & yr$prev_yes %in% FALSE
  onset_doy <- yr$onset_std; lc <- yr$lc_std; lo <- yr$lo_std; hi <- yr$hi_std
  if (any(bridged)) {
    jan1 <- as.Date(sprintf("%d-01-01", as.integer(yr$year[bridged])))
    prev_doy <- as.numeric(yr$prev_date[bridged] - jan1) + 1   # <= 0: days before Jan 1
    onset_doy[bridged] <- pmax(1, (prev_doy + yr$onset_std[bridged]) / 2)
    lo[bridged] <- pmax(1, prev_doy)
    lc[bridged] <- FALSE
  }
  onset_doy[carry] <- yr$onset_later[carry]; lc[carry] <- FALSE
  lo[carry] <- yr$lo_later[carry]; hi[carry] <- yr$hi_later[carry]
  tibble::tibble(individualID = yr$individualID, phenophaseName = yr$phenophaseName, year = yr$year,
                 onset_doy = onset_doy, onset_lo = lo, onset_hi = hi, left_censored = lc, carryover = carry)
}

# green-up per plant-year: earliest bud-break onset, else (drought-deciduous
# shrubs only) the first Young-leaves onset, both under the carry-over rule; then
# growth forms whose onsets mostly fall in autumn are dropped (AUTUMN_*). One row
# per plant-year with greenup, its visit bracket (greenup_lo, greenup_hi, from
# the same phase row), left_censored, carryover and greenup_source; the
# dropped forms ride along as attr(, "autumn_forms"). Shared by key_onsets(),
# onset_trend() and site_species_onsets() so every green-up surface agrees.
greenup_onsets <- function(obs) {
  ek <- tibble::tibble(individualID = character(), year = integer(), greenup = numeric(),
                       greenup_lo = numeric(), greenup_hi = numeric(),
                       left_censored = logical(), carryover = logical(), greenup_source = character())
  ph <- onset_carry(obs, c(GREENUP, GREENUP_FALLBACK_PHASE))
  if (is.null(ph) || !nrow(ph)) return(NULL)
  forms <- obs[!duplicated(obs$individualID), c("individualID", "growthForm"), drop = FALSE]
  ph$growthForm <- as.character(forms$growthForm[match(ph$individualID, forms$individualID)])
  # carry-over share per growth form over EVERY plant-year with a scored green-up
  # phase (a carried-over year with no later flush counts too), all years
  rel <- ph[ph$phenophaseName %in% GREENUP |
              (ph$phenophaseName %in% GREENUP_FALLBACK_PHASE & ph$growthForm %in% GREENUP_FALLBACK_FORMS), , drop = FALSE]
  carry_tab <- if (nrow(rel)) rel %>%
      dplyr::group_by(.data$individualID, .data$year, .data$growthForm) %>%
      dplyr::summarise(c = any(.data$carryover), .groups = "drop") %>%
      dplyr::group_by(.data$growthForm) %>%
      dplyr::summarise(n = dplyr::n(), carry = mean(.data$c), .groups = "drop")
    else tibble::tibble(growthForm = character(), n = integer(), carry = numeric())
  ph <- ph[is.finite(ph$onset_doy), , drop = FALSE]
  collapse <- function(o, src) {
    if (!nrow(o)) return(dplyr::mutate(ek, greenup_phase = character()))
    o %>% dplyr::group_by(.data$individualID, .data$year) %>%
      dplyr::summarise(greenup = min(.data$onset_doy),
                       # the bracket comes from the same phase row as the value
                       greenup_lo = .data$onset_lo[which.min(.data$onset_doy)],
                       greenup_hi = .data$onset_hi[which.min(.data$onset_doy)],
                       left_censored = .data$left_censored[which.min(.data$onset_doy)],
                       carryover = .data$carryover[which.min(.data$onset_doy)],
                       greenup_phase = .data$phenophaseName[which.min(.data$onset_doy)], .groups = "drop") %>%
      dplyr::mutate(greenup_source = src)
  }
  bud <- collapse(ph[ph$phenophaseName %in% GREENUP, , drop = FALSE], "bud-break")
  yl <- collapse(ph[ph$phenophaseName %in% GREENUP_FALLBACK_PHASE &
                      ph$growthForm %in% GREENUP_FALLBACK_FORMS, , drop = FALSE], "young-leaves")
  if (nrow(yl)) yl <- dplyr::anti_join(yl, bud, by = c("individualID", "year"))
  out <- dplyr::bind_rows(bud, yl)
  if (!nrow(out)) return(NULL)
  out$growthForm <- as.character(forms$growthForm[match(out$individualID, forms$individualID)])
  tab <- out %>% dplyr::group_by(.data$growthForm) %>%
    dplyr::summarise(n = dplyr::n(), autumn = mean(.data$greenup >= AUTUMN_DOY), .groups = "drop")
  autumn_forms <- sort(tab$growthForm[!is.na(tab$growthForm) & tab$n >= AUTUMN_MIN_N & tab$autumn >= AUTUMN_SHARE],
                       method = "radix")
  carry_forms <- sort(setdiff(carry_tab$growthForm[!is.na(carry_tab$growthForm) & carry_tab$n >= CARRY_FORM_MIN_N &
                                                     carry_tab$carry >= CARRY_FORM_SHARE], autumn_forms), method = "radix")
  out <- out[!out$growthForm %in% c(autumn_forms, carry_forms), setdiff(names(out), "growthForm"), drop = FALSE]
  out <- out[order(out$individualID, out$year, method = "radix"), , drop = FALSE]
  # section 3b: the phase that set the value went unrecorded before its first 'yes'
  out$greenup_phase_gap <- greenup_phase_gap(obs, out$individualID, out$year, out$greenup_phase, out$greenup_hi)
  out$greenup_phase <- NULL
  attr(out, "autumn_forms") <- autumn_forms
  attr(out, "carry_forms") <- carry_forms
  if (!nrow(out)) return(structure(dplyr::mutate(ek, greenup_phase_gap = logical()),
                                   autumn_forms = autumn_forms, carry_forms = carry_forms))
  out
}

# Phase not recorded before the onset (scripts/headline_rules.md section 3b). Some
# visits scored a plant for other phenophases but carry no row at all for its
# green-up phase; when that hole falls before the phase's first 'yes', the spring
# flush can sit inside it and a later flush is read as the first (JORN 2021). Per
# plant-year with a green-up from phase P and bracket top hi: A = the plant's
# 'yes'/'no' row days that year (any phenophase), R = its row days for P (any
# status: 'uncertain' or no status counts as recorded). For each u in A before hi and not in R,
# the R days around it (the earlier one, else min(A); the later one) are more than
# PHASE_GAP_DAYS apart -> TRUE. Day numbers are the rows' dayOfYear. The flagged
# plant-year keeps its values but is left out of every summary (individual,
# site, species x site, trend); sections 4 and 5 still read it.
PHASE_GAP_DAYS <- 31
# the phase-gap flag of a plant-year table, FALSE where the table has no such column
gap_flag <- function(k) if ("greenup_phase_gap" %in% names(k)) k$greenup_phase_gap %in% TRUE else rep(FALSE, nrow(k))
greenup_phase_gap <- function(obs, ids, years, phases, his, max_gap = PHASE_GAP_DAYS) {
  out <- rep(NA, length(ids))
  if (!length(ids)) return(logical(0))
  py <- paste(ids, years, sep = "\r")
  d <- obs[is.finite(obs$dayOfYear) & is.finite(obs$year) &
             paste(obs$individualID, obs$year, sep = "\r") %in% py, , drop = FALSE]
  if (!nrow(d)) return(out)
  key <- paste(d$individualID, d$year, sep = "\r")
  sc <- d$status %in% c("yes", "no")
  a_by <- split(d$dayOfYear[sc], key[sc])
  r_by <- split(d$dayOfYear, paste(key, as.character(d$phenophaseName), sep = "\r"))
  for (i in seq_along(ids)) {
    hi <- his[i]
    if (!is.finite(hi) || is.na(phases[i])) next
    a <- unique(a_by[[py[i]]]); r <- sort(unique(r_by[[paste(py[i], phases[i], sep = "\r")]]))
    u <- a[a < hi & !(a %in% r)]
    if (!length(u)) { out[i] <- FALSE; next }
    j <- findInterval(u, r)
    prev <- ifelse(j > 0L, r[pmax(j, 1L)], min(a))
    nxt <- r[j + 1L]
    out[i] <- any(nxt - prev > max_gap, na.rm = TRUE)
  }
  out
}

# Leaf-active days per plant-year: the interval-censored span of 'Leaves' = yes.
# Each run of consecutive yes visits counts from the midpoint after the previous
# 'no' (else the first yes) to the midpoint before the next 'no' (else the last
# yes); runs are summed, so a shrub that flushes twice with the rains is credited
# two short seasons, not one 300-day season, and a missed mid-season visit does
# not shorten the season (weeks-with-yes x 7 did: it tracked visit effort, with
# a within-site correlation of 0.73 against visited weeks). leaf_weeks keeps the
# old weeks-with-yes x 7 as a QC column. leaf_off = last 'Leaves' = yes day.
leaf_run_span <- function(doy, yes) {
  if (!any(yes)) return(NA_real_)
  r <- rle(yes); ends <- cumsum(r$lengths); starts <- ends - r$lengths + 1L
  total <- 0
  for (k in which(r$values)) {
    a <- if (starts[k] > 1L) (doy[starts[k] - 1L] + doy[starts[k]]) / 2 else doy[starts[k]]
    b <- if (ends[k] < length(doy)) (doy[ends[k]] + doy[ends[k] + 1L]) / 2 else doy[ends[k]]
    total <- total + (b - a)
  }
  total
}
# The span the visits prove (scripts/headline_rules.md section 7): each run counts
# from its first to its last 'yes' day, summed; the gaps between a 'no' and a 'yes'
# add nothing. leaf_active_min <= leaf_active <= leaf_active_hi.
leaf_run_min <- function(doy, yes) {
  if (!any(yes)) return(NA_real_)
  r <- rle(yes); ends <- cumsum(r$lengths); starts <- ends - r$lengths + 1L
  k <- which(r$values)
  as.numeric(sum(doy[ends[k]] - doy[starts[k]]))
}
# Year-boundary bridge (scripts/headline_rules.md section 7). A run that touches the year's first
# or last Leaves visit is censored there unless a visit across the new year closes
# it: the plant's last Leaves visit of the previous year (or first of the next) at
# most CARRYOVER_GAP (31) days away, the same gap as the green-up carry-over rule.
# A 'yes' across the boundary moves the run's edge to the boundary itself (day 1,
# or day ylen + 1); a 'no' moves it to the midpoint, clamped to the boundary. With
# no such visit the edge is flagged (leaf_edge_start, leaf_edge_end) and
# leaf_active_hi adds the unwatched days between the edge and the boundary (gaps
# inside the year stay at their midpoints), so leaf_active is then a lower bound;
# leaf_active_min is the span the visits prove (leaf_run_min). Every year's
# visits feed the bridge (a year with no 'yes', supported or not), so callers pass
# all years and filter afterwards. Within-year runs are exactly leaf_run_span().
leaf_spans <- function(obs) {
  ek <- tibble::tibble(individualID = character(), year = integer(), leaf_active = numeric(),
                       leaf_weeks = integer(), leaf_off = numeric(), leaf_edge_start = logical(),
                       leaf_edge_end = logical(), leaf_active_hi = numeric(), leaf_active_min = numeric())
  d <- obs[obs$phenophaseName == "Leaves" & obs$status %in% c("yes", "no") & is.finite(obs$dayOfYear),
           c("individualID", "year", "dayOfYear", "status"), drop = FALSE]
  if (!nrow(d)) return(ek)
  v <- d %>% dplyr::group_by(.data$individualID, .data$year, .data$dayOfYear) %>%
    dplyr::summarise(yes = any(.data$status == "yes"), .groups = "drop") %>%
    dplyr::arrange(.data$individualID, .data$year, .data$dayOfYear)
  # every plant-year's first and last Leaves visit, 'yes' or not (the bridge ends)
  ends <- v %>% dplyr::group_by(.data$individualID, .data$year) %>%
    dplyr::summarise(first_day = dplyr::first(.data$dayOfYear), first_yes = dplyr::first(.data$yes),
                     last_day = dplyr::last(.data$dayOfYear), last_yes = dplyr::last(.data$yes),
                     .groups = "drop")
  out <- v %>% dplyr::group_by(.data$individualID, .data$year) %>%
    dplyr::summarise(leaf_active = leaf_run_span(.data$dayOfYear, .data$yes),
                     leaf_active_min = leaf_run_min(.data$dayOfYear, .data$yes),
                     leaf_weeks = dplyr::n_distinct(doy_week(.data$dayOfYear[.data$yes])) * 7L,
                     leaf_off = if (any(.data$yes)) as.numeric(max(.data$dayOfYear[.data$yes])) else NA_real_,
                     .groups = "drop")
  out <- out[out$leaf_weeks > 0L, , drop = FALSE]
  if (!nrow(out)) return(ek)
  out <- dplyr::left_join(out, ends, by = c("individualID", "year"))
  prev <- dplyr::transmute(ends, .data$individualID, year = .data$year + 1L,
                           p_day = .data$last_day, p_yes = .data$last_yes)
  nxt <- dplyr::transmute(ends, .data$individualID, year = .data$year - 1L,
                          q_day = .data$first_day, q_yes = .data$first_yes)
  out <- dplyr::left_join(out, prev, by = c("individualID", "year"))
  out <- dplyr::left_join(out, nxt, by = c("individualID", "year"))
  ylen <- function(y) ifelse((y %% 4L == 0L & y %% 100L != 0L) | y %% 400L == 0L, 366, 365)
  yl <- ylen(out$year)
  p_rel <- out$p_day - ylen(out$year - 1L)   # previous visit as a day <= 0 of this year
  q_rel <- out$q_day + yl                    # next visit as a day > ylen of this year
  near_s <- out$first_yes & !is.na(out$p_day) & (out$first_day - p_rel) <= CARRYOVER_GAP
  near_e <- out$last_yes & !is.na(out$q_day) & (q_rel - out$last_day) <= CARRYOVER_GAP
  near_s <- near_s %in% TRUE; near_e <- near_e %in% TRUE
  # a run touching the first (last) visit starts (ends) exactly there inside
  # leaf_run_span(), so the bridge only moves that one edge
  new_start <- ifelse(out$p_yes %in% TRUE, 1, pmax(1, (p_rel + out$first_day) / 2))
  new_end <- ifelse(out$q_yes %in% TRUE, yl + 1, pmin(yl + 1, (out$last_day + q_rel) / 2))
  out$leaf_active <- out$leaf_active + ifelse(near_s, out$first_day - new_start, 0) +
    ifelse(near_e, new_end - out$last_day, 0)
  out$leaf_edge_start <- out$first_yes & !near_s
  out$leaf_edge_end <- out$last_yes & !near_e
  out$leaf_active_hi <- out$leaf_active + (out$first_day - 1) * out$leaf_edge_start +
    (yl + 1 - out$last_day) * out$leaf_edge_end
  # the proven span: only a 'yes' across the boundary moves an edge (section 7)
  out$leaf_active_min <- out$leaf_active_min + ifelse(near_s & out$p_yes %in% TRUE, out$first_day - 1, 0) +
    ifelse(near_e & out$q_yes %in% TRUE, yl + 1 - out$last_day, 0)
  out[, names(ek), drop = FALSE]
}

key_onsets <- function(obs, support = NULL) {
  obs <- normalize_doy(obs)
  ek <- tibble::tibble(individualID = character(), year = integer())
  guo <- greenup_onsets(obs)
  gu <- if (!is.null(guo) && nrow(guo)) guo else
    dplyr::mutate(ek, greenup = numeric(), greenup_lo = numeric(), greenup_hi = numeric(),
                  left_censored = logical(), carryover = logical(), greenup_source = character(),
                  greenup_phase_gap = logical())
  flo <- onset(obs, "Open flowers")
  # flower_left_censored (scripts/headline_rules.md section 12): 'Open flowers' was
  # already 'yes' at the plant's first scored visit of that phase in the year; no
  # year-boundary check, so a plant in flower across the new year is TRUE
  fl <- if (!is.null(flo) && nrow(flo)) flo %>% dplyr::transmute(individualID, year, flower = .data$onset_doy,
                                                                 flower_left_censored = .data$left_censored)
        else dplyr::mutate(ek, flower = numeric(), flower_left_censored = logical())
  la <- leaf_spans(obs)
  out <- Reduce(function(a,b) dplyr::full_join(a,b,by=c("individualID","year")), list(gu, fl, la))
  if (is.null(out) || !nrow(out)) return(NULL)
  if (is.null(support)) support <- site_year_support(obs, gu = guo)
  # onset metrics (greenup, flower) follow the green-up support flag; the leaf
  # metrics (leaf_active, leaf_weeks, leaf_off) follow the leaf flag
  out$greenup_supported <- out$year %in% support$year[support$greenup_supported]
  out$leaf_supported <- out$year %in% support$year[support$leaf_supported]
  attr(out, "autumn_forms") <- attr(guo, "autumn_forms")
  attr(out, "carry_forms") <- attr(guo, "carry_forms")
  out
}

# green-up COVERAGE share: fraction of tagged plants that ever resolve a finite
# green-up onset. Coverage is low where growth forms have no calendar-year
# green-up: cacti and leafless evergreens score no leaf phenophase, evergreen
# shrubs without leaf buds (Larrea) never score bud-break, and forms that sprout
# with autumn rain or stay green across the new year are dropped per site
# (drought-deciduous shrubs count through the Young-leaves fallback). A low share
# means median_greenup rests on a small, non-random subsample while leaf_active
# survives. This is the number behind the coverage badge; computed at runtime
# from the per-plant summary so it needs no bundle rebuild.
greenup_coverage <- function(ind_s) {
  if (is.null(ind_s) || !nrow(ind_s) || !("greenup" %in% names(ind_s))) return(NA_real_)
  n <- nrow(ind_s); if (!n) return(NA_real_)
  # no plant has a supported year (a short-record site): coverage is undefined,
  # not 0%, so no "0% of plants" badge appears beside "too few seasons"
  if ("n_years" %in% names(ind_s) && !any(ind_s$n_years > 0, na.rm = TRUE)) return(NA_real_)
  sum(is.finite(ind_s$greenup)) / n
}

# one row per individual: median green-up / leaf-active etc. (Onset Lab + picker)
individual_summary <- function(obs, inds) {
  ko <- key_onsets(obs); if (is.null(ko) || !nrow(ko)) return(NULL)
  med <- function(x) { v <- suppressWarnings(stats::median(x, na.rm = TRUE)); if (is.finite(v)) round(v) else NA_real_ }
  # the green-up rows of section 6 for this plant: supported, a green-up, and no
  # phase gap (section 3b); a phase-gap year keeps its value in key_onsets only
  ko$gu_ok <- is.finite(ko$greenup) & ko$greenup_supported & !gap_flag(ko)
  ko$fl_ok <- is.finite(ko$flower) & ko$greenup_supported
  agg <- ko %>% dplyr::group_by(.data$individualID) %>%
    # COUNT columns come FIRST. Inside one summarise(), once `greenup` is reassigned
    # to its scalar median, a later `.data$greenup` is that scalar (is.finite -> 0/1),
    # so every *_n_years used to read 0 or 1 in every bundle. Keep the counts above
    # the reassignments (same rule as gu_share in plot_summary_phe). Onset metrics
    # use the green-up support flag, leaf metrics the leaf flag.
    dplyr::summarise(greenup_n_years     = sum(.data$gu_ok),
                     flower_n_years      = sum(.data$fl_ok),
                     leaf_active_n_years = sum(is.finite(.data$leaf_active) & .data$leaf_supported),
                     # supported years with ANY key metric (leaf-only evergreens are not 0)
                     n_years = dplyr::n_distinct(.data$year[
                       .data$gu_ok | .data$fl_ok |
                       (.data$leaf_supported & (is.finite(.data$leaf_off) | is.finite(.data$leaf_active)))]),
                     greenup_lc_years = sum(.data$left_censored %in% TRUE & .data$gu_ok),
                     flower_lc_years = sum(.data$flower_left_censored %in% TRUE & .data$fl_ok),
                     # supported leaf years whose span touches an unbridged edge (a count,
                     # so it stays above the leaf_active reassignment)
                     leaf_edge_years = sum(is.finite(.data$leaf_active) & .data$leaf_supported &
                                             (.data$leaf_edge_start %in% TRUE | .data$leaf_edge_end %in% TRUE)),
                     greenup_source = mode_chr(.data$greenup_source[.data$gu_ok]),
                     greenup = med(.data$greenup[.data$gu_ok]),
                     flower = med(.data$flower[.data$greenup_supported]),
                     leaf_off = med(.data$leaf_off[.data$leaf_supported]),
                     leaf_active_hi = med(.data$leaf_active_hi[.data$leaf_supported]),
                     leaf_active_min = med(.data$leaf_active_min[.data$leaf_supported]),
                     leaf_active = med(.data$leaf_active[.data$leaf_supported]),
                     .groups="drop")
  # section 12: the plant's green-up (flower) median has no lower bound when at
  # least half its years were already 'yes' at the first visit ("day N or earlier");
  # TRUE exactly when the plant's lo of section 6 is -Inf. NA without a median.
  agg$greenup_upper_bound <- ifelse(is.na(agg$greenup), NA, 2 * agg$greenup_lc_years >= agg$greenup_n_years)
  agg$flower_upper_bound <- ifelse(is.na(agg$flower), NA, 2 * agg$flower_lc_years >= agg$flower_n_years)
  # the median span is a lower bound when the visits allow a much longer one
  # (scripts/headline_rules.md section 8 applied to one plant)
  agg$leaf_active_lower_bound <- ifelse(is.na(agg$leaf_active), NA,
                                        agg$leaf_active_hi - agg$leaf_active >= BOUND_POINT_TOL)
  # years watched regardless of support, so a plant whose only years were
  # unsupported still shows as watched (with n_years 0 and NA medians)
  watched <- ko %>% dplyr::group_by(.data$individualID) %>%
    dplyr::summarise(n_years_watched = dplyr::n_distinct(.data$year), .groups = "drop")
  out <- dplyr::left_join(inds, agg, by = "individualID")
  out <- dplyr::left_join(out, watched, by = "individualID")
  for (cc in c("greenup_n_years", "flower_n_years", "leaf_active_n_years", "n_years", "greenup_lc_years",
               "flower_lc_years", "leaf_edge_years"))
    out[[cc]][is.na(out[[cc]]) & !is.na(out$n_years_watched)] <- 0L
  out[, c(names(inds), "greenup", "flower", "leaf_off", "leaf_active", "leaf_active_hi", "leaf_active_min",
          "greenup_source", "greenup_n_years", "flower_n_years", "leaf_active_n_years", "greenup_lc_years",
          "greenup_upper_bound", "flower_lc_years", "flower_upper_bound",
          "leaf_edge_years", "leaf_active_lower_bound", "n_years", "n_years_watched"), drop = FALSE]
}

# share of SUPPORTED plant-year green-up onsets that were left-censored (already
# 'yes' at a first visit with no scored visit in the CARRYOVER_GAP before it).
# Reported beside the bounds; censored onsets are never dropped (dropping them
# biases the median late: SJER would move to November). Phase-gap plant-years
# (section 3b) are left out, like every other summary.
greenup_lc_share <- function(ko) {
  if (is.null(ko) || !nrow(ko) || !all(c("greenup", "left_censored", "greenup_supported") %in% names(ko))) return(NA_real_)
  k <- ko[ko$greenup_supported %in% TRUE & is.finite(ko$greenup) & !gap_flag(ko), , drop = FALSE]
  if (!nrow(k)) return(NA_real_)
  round(mean(k$left_censored %in% TRUE), 3)
}
# share of plants whose green-up came from the Young-leaves fallback
greenup_fallback_share <- function(ind_s) {
  if (is.null(ind_s) || !nrow(ind_s) || !("greenup_source" %in% names(ind_s))) return(NA_real_)
  fin <- is.finite(ind_s$greenup); if (!any(fin)) return(NA_real_)
  round(mean(ind_s$greenup_source[fin] %in% "young-leaves"), 3)
}
# Two-stage green-up bounds over a set of plant-years (supported years with a
# finite green-up; one group = one site or one species at a site), scripts/headline_rules.md
# section 6. k needs individualID, greenup, greenup_lo, greenup_hi, left_censored.
#   per plant: mid = median green-up; lo = median last 'no' (a left-censored or
#     missing lo counts as -Inf); hi = median first 'yes'
#   site: value = median of the plants' mid; lo and hi = medians of their lo, hi
# The value lies between lo and hi. status: "upper_bound" (lo = -Inf: at least
# half the plants' brackets are open below), "point" (hi - lo < BOUND_POINT_TOL),
# "range" (finite lo), or "none". value is the number the map, gradient and
# indexes may use: NA unless point or range. lo is NA unless finite; hi is
# published whenever there are rows (it is the "or earlier" day of an upper bound).
greenup_bounds <- function(k) {
  none <- list(value = NA_real_, lo = NA_real_, hi = NA_real_, status = "none", n_plants = 0L)
  per <- greenup_plant_bounds(k)
  if (!nrow(per)) return(none)
  value <- round(stats::median(per$mid)); hi <- round(stats::median(per$hi))
  lo <- stats::median(per$lo); if (is.finite(lo)) lo <- round(lo)
  status <- greenup_bound_status(lo, hi)
  list(value = if (status %in% c("point", "range")) value else NA_real_,
       lo = if (is.finite(lo)) lo else NA_real_, hi = hi, status = status, n_plants = nrow(per))
}
# Stage one of every green-up summary: one row per plant with mid = rounded median
# green-up, lo = median last 'no' (a left-censored or missing lo counts as -Inf;
# rounded when finite) and hi = rounded median first 'yes'.
greenup_plant_bounds <- function(k) {
  empty <- tibble::tibble(individualID = character(), mid = numeric(), lo = numeric(), hi = numeric())
  if (is.null(k) || !nrow(k)) return(empty)
  k <- k[is.finite(k$greenup), , drop = FALSE]
  if (!nrow(k)) return(empty)
  k$lo_b <- ifelse(k$left_censored %in% TRUE | !is.finite(k$greenup_lo), -Inf, k$greenup_lo)
  per <- k %>% dplyr::group_by(.data$individualID) %>%
    dplyr::summarise(mid = round(stats::median(.data$greenup)),
                     lo = stats::median(.data$lo_b),
                     hi = round(stats::median(.data$greenup_hi)),
                     .groups = "drop")
  per$lo <- ifelse(is.finite(per$lo), round(per$lo), per$lo)
  per
}
greenup_bound_status <- function(lo, hi)
  if (!is.finite(lo)) "upper_bound" else if (hi - lo < BOUND_POINT_TOL) "point" else "range"

# ---------------------------------------------------------------------------
# Species-equal site green-up (effort audit 2026-12-04, scripts/headline_rules.md
# section 6). NEON replaced most of the watched plants partway through the record:
# 3 species with about 30 plants each, then about 20 species with about 5 each
# (2021 at most sites). A median over plants lets the three first-roster species
# outvote the rest and mixes the two rosters (WOOD: first roster day 80, species
# added later day 128). So each species gets one vote: a species' day is the
# median over its plants of each plant's own median (greenup_plant_bounds, the
# same supported years, brackets and censoring as before), and the site's day is
# the median over species with at least SPECIES_MIN_PLANTS plants with a value.
# lo and hi go through the same two medians, so lo <= value <= hi still holds and
# the point / range / upper-bound states keep their rules.
# Amended 2026-12-05 (iris): a species votes only when its rows span at least
# SPECIES_MIN_YEARS calendar years (one season cannot be told from that year's
# weather), and no single day is shown ("species_spread") where half or fewer
# the voting species have their day within SPECIES_NEAR_DAYS of the site's day
# (water-limited rosters mix winter grasses, spring shrubs and monsoon species).
# ---------------------------------------------------------------------------
SPECIES_MIN_PLANTS <- 3L
SPECIES_MIN_YEARS <- 2L
SPECIES_NEAR_DAYS <- 30
# below this many voting species a species_spread label names the full span
# (sp_min to sp_max) instead of the middle half (q1 to q3)
SPREAD_QUARTILE_MIN_SPECIES <- 8L
# Stage two, one row per species: n = its plants in the rows, mid / lo / hi = the
# medians of its plants' mid / lo / hi (lo rounded when finite), years = distinct
# calendar years among its rows. k = section 6 rows (individualID, year, greenup,
# greenup_lo, greenup_hi, left_censored; phase-gap plant-years are dropped here).
greenup_species_table <- function(k, taxa) {
  empty <- tibble::tibble(sp = character(), n = integer(), mid = numeric(), lo = numeric(), hi = numeric(),
                          years = integer())
  if (is.null(k) || !nrow(k)) return(empty)
  k <- k[is.finite(k$greenup) & !gap_flag(k), , drop = FALSE]
  per <- greenup_plant_bounds(k)
  if (!nrow(per)) return(empty)
  per$sp <- as.character(taxa$scientificName[match(per$individualID, taxa$individualID)])
  per <- per[!is.na(per$sp) & nzchar(per$sp), , drop = FALSE]
  if (!nrow(per)) return(empty)
  sp <- per %>% dplyr::group_by(.data$sp) %>%
    dplyr::summarise(n = dplyr::n(), mid = round(stats::median(.data$mid)),
                     lo = stats::median(.data$lo), hi = round(stats::median(.data$hi)), .groups = "drop")
  sp$lo <- ifelse(is.finite(sp$lo), round(sp$lo), sp$lo)
  k_sp <- as.character(taxa$scientificName[match(k$individualID, taxa$individualID)])
  yrs <- tapply(k$year, k_sp, function(y) length(unique(y)))
  sp$years <- as.integer(yrs[sp$sp])
  sp
}
# Stage three over the voting species: v, lo, hi as in section 6.
greenup_site_medians <- function(sp) {
  lo <- stats::median(sp$lo); if (is.finite(lo)) lo <- round(lo)
  list(v = round(stats::median(sp$mid)), lo = lo, hi = round(stats::median(sp$hi)))
}
# taxa: a data frame with individualID and scientificName (one row per plant; a
# plant with no scientificName joins no species). Returns the greenup_bounds()
# list plus n_species (voting species), n_species_short (voting species with
# fewer than SUPPORT_MIN_YEARS years), value_raw (v, the species-equal median
# before the status rule withholds it; the yearly feed's anchor), the spread of the
# species' days (q1, q3, sp_min, sp_max, near) and voters (their names).
greenup_bounds_species <- function(k, taxa, min_plants = SPECIES_MIN_PLANTS, min_years = SPECIES_MIN_YEARS) {
  none <- list(value = NA_real_, lo = NA_real_, hi = NA_real_, status = "none", n_plants = 0L,
               n_species = 0L, n_species_short = 0L, value_raw = NA_real_, q1 = NA_real_, q3 = NA_real_,
               sp_min = NA_real_, sp_max = NA_real_, near = NA_integer_, voters = character(0))
  sp <- greenup_species_table(k, taxa)
  sp <- sp[sp$n >= min_plants & !is.na(sp$years) & sp$years >= min_years, , drop = FALSE]
  if (!nrow(sp)) return(none)
  m <- greenup_site_medians(sp)
  near <- sum(abs(sp$mid - m$v) <= SPECIES_NEAR_DAYS)
  q <- round(stats::quantile(sp$mid, c(0.25, 0.75), type = 7, names = FALSE))
  status <- if (2L * near <= nrow(sp)) "species_spread" else greenup_bound_status(m$lo, m$hi)
  shown <- status %in% c("point", "range")
  list(value = if (shown) m$v else NA_real_, lo = if (shown) m$lo else NA_real_,
       hi = if (shown || status == "upper_bound") m$hi else NA_real_, status = status,
       n_plants = as.integer(sum(sp$n)), n_species = nrow(sp),
       n_species_short = as.integer(sum(sp$years < SUPPORT_MIN_YEARS)), value_raw = m$v,
       q1 = q[1], q3 = q[2], sp_min = min(sp$mid), sp_max = max(sp$mid), near = as.integer(near),
       voters = sp$sp)
}
# Leave-one-out green-up anchors (scripts/headline_rules.md section 8c). The
# voting species stay those of the full rows; in a refit a voter still needs
# min_plants plants in the remaining rows (the year floor is not re-applied), and
# a refit with no species left is skipped. The anchor is the refit's v, or its hi
# when the site's status is upper_bound. Returns loyo_lo / loyo_hi (one calendar
# year removed, over each year in which a voter has a row; NA with fewer than 2) and
# loso_lo / loso_hi (one voter removed; NA with fewer than 2 voters).
greenup_leave_one_out <- function(k, taxa, voters, upper = FALSE, min_plants = SPECIES_MIN_PLANTS) {
  na <- list(loyo_lo = NA_real_, loyo_hi = NA_real_, loso_lo = NA_real_, loso_hi = NA_real_)
  if (is.null(k) || !nrow(k) || !length(voters)) return(na)
  k <- k[is.finite(k$greenup) & !gap_flag(k), , drop = FALSE]
  anchor <- function(kk, keep) {
    sp <- greenup_species_table(kk, taxa)
    sp <- sp[sp$sp %in% keep & sp$n >= min_plants, , drop = FALSE]
    if (!nrow(sp)) return(NA_real_)
    m <- greenup_site_medians(sp)
    if (upper) m$hi else m$v
  }
  span <- function(x) { x <- x[is.finite(x)]; if (length(x)) range(x) else c(NA_real_, NA_real_) }
  # years in which a voting species has a row (rule sheet clarification e172f07)
  k_sp <- as.character(taxa$scientificName[match(k$individualID, taxa$individualID)])
  yrs <- sort(unique(k$year[k_sp %in% voters]))
  yo <- if (length(yrs) >= 2L) span(vapply(yrs, function(y) anchor(k[k$year != y, , drop = FALSE], voters), 0))
        else c(NA_real_, NA_real_)
  so <- if (length(voters) >= 2L) span(vapply(voters, function(s) anchor(k, setdiff(voters, s)), 0))
        else c(NA_real_, NA_real_)
  list(loyo_lo = yo[1], loyo_hi = yo[2], loso_lo = so[1], loso_hi = so[2])
}
# One plant per row with its scientificName, from obs (constant per plant in the
# committed bundles).
plant_taxa <- function(obs) {
  d <- obs[!duplicated(obs$individualID), c("individualID", "scientificName"), drop = FALSE]
  tibble::tibble(individualID = as.character(d$individualID), scientificName = as.character(d$scientificName))
}

# ---------------------------------------------------------------------------
# The roster change, measured. The first year a site watched more than
# ROSTER_CHANGE_MIN_SPECIES species (NEON's Phase II, user guide section 3.2 and
# Table 1). NA where the site never did (TEAK keeps 5 species; the four sites
# NEON dropped after 2017).
# ---------------------------------------------------------------------------
ROSTER_CHANGE_MIN_SPECIES <- 5L
plants_by_year <- function(obs) {
  d <- obs[is.finite(obs$year), c("year", "individualID", "scientificName"), drop = FALSE]
  if (!nrow(d)) return(tibble::tibble(year = integer(), plants = integer(), species = integer()))
  d <- d[!duplicated(d[c("year", "individualID")]), , drop = FALSE]
  d %>% dplyr::group_by(.data$year) %>%
    dplyr::summarise(plants = dplyr::n_distinct(.data$individualID),
                     species = dplyr::n_distinct(.data$scientificName[!is.na(.data$scientificName)]),
                     .groups = "drop") %>%
    dplyr::mutate(year = as.integer(.data$year), plants = as.integer(.data$plants),
                  species = as.integer(.data$species))
}
roster_change_year <- function(obs, py = plants_by_year(obs)) {
  y <- py$year[py$species > ROSTER_CHANGE_MIN_SPECIES]
  if (length(y)) as.integer(min(y)) else NA_integer_
}
# Which roster each plant belongs to: "first roster" when it was watched in any
# year before the change, else "added later"; NA at a site with no change.
plant_roster <- function(obs, change = roster_change_year(obs)) {
  ids <- sort(unique(as.character(obs$individualID)), method = "radix")
  if (is.na(change)) return(stats::setNames(rep(NA_character_, length(ids)), ids))
  early <- unique(as.character(obs$individualID[obs$year < change]))
  stats::setNames(ifelse(ids %in% early, "first roster", "added later"), ids)
}
# Species of the first roster: every species watched before the change.
first_roster_species <- function(obs, change = roster_change_year(obs)) {
  if (is.na(change)) return(character(0))
  sort(unique(as.character(obs$scientificName[obs$year < change & !is.na(obs$scientificName)])), method = "radix")
}

# Effort per year, measured from obs, for the "How this site was sampled" view:
# plants and species watched, visit dates January to June, and the usual days
# between spring visits (median gap between a plant's consecutive visit dates
# when the later one falls in March to June, gaps of 60 days or less).
sampling_effort_by_year <- function(obs) {
  py <- plants_by_year(obs)
  d <- obs[!is.na(obs$date) & is.finite(obs$year), c("individualID", "year", "date"), drop = FALSE]
  if (!nrow(d)) return(dplyr::mutate(py, visit_dates_jan_jun = integer(), spring_gap_days = numeric()))
  d$date <- as.Date(d$date)
  d <- d[!duplicated(d[c("individualID", "date")]), , drop = FALSE]
  d <- d[order(d$individualID, d$date, method = "radix"), , drop = FALSE]
  mon <- as.integer(format(d$date, "%m"))
  vd <- tapply(d$date[mon <= 6L], d$year[mon <= 6L], function(x) length(unique(x)))
  same <- c(FALSE, d$individualID[-1] == d$individualID[-nrow(d)] & d$year[-1] == d$year[-nrow(d)])
  gap <- c(NA_real_, as.numeric(diff(d$date)))
  ok <- same & is.finite(gap) & gap > 0 & gap <= 60 & mon >= 3L & mon <= 6L
  gp <- tapply(gap[ok], d$year[ok], stats::median)
  py$visit_dates_jan_jun <- as.integer(ifelse(is.na(vd[as.character(py$year)]), 0L, vd[as.character(py$year)]))
  py$spring_gap_days <- as.numeric(gp[as.character(py$year)])
  py
}

# The visit cadence badge, one value per period instead of one median over every
# year: the first-roster years, the later years, and from the year spring visits
# moved to weekly where they did (weekly_year from SAMPLING_NOTES). Each value is
# visit_interval_days() on that period's rows. Returns a data frame of
# label (for example "2016 to 2020"), from, to, days (NA when too few visits).
visit_interval_periods <- function(obs, change = roster_change_year(obs), weekly_year = NA_integer_) {
  yrs <- sort(unique(as.integer(obs$year[is.finite(obs$year)])))
  if (!length(yrs)) return(data.frame(label = character(), from = integer(), to = integer(), days = numeric()))
  cuts <- sort(unique(c(min(yrs), change[is.finite(change) & change > min(yrs)],
                        weekly_year[is.finite(weekly_year) & weekly_year > min(yrs)])))
  out <- lapply(seq_along(cuts), function(i) {
    from <- cuts[i]; to <- if (i < length(cuts)) cuts[i + 1L] - 1L else max(yrs)
    in_p <- yrs[yrs >= from & yrs <= to]
    if (!length(in_p)) return(NULL)
    from <- min(in_p); to <- max(in_p)
    data.frame(label = if (from == to) as.character(from) else sprintf("%d to %d", from, to),
               from = from, to = to,
               days = visit_interval_days(obs[obs$year >= from & obs$year <= to, , drop = FALSE]),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}
# "about every 4 days in 2016 to 2020, every 7 days from 2023" (NULL when none)
visit_interval_phrase <- function(per) {
  if (is.null(per) || !nrow(per)) return(NULL)
  per <- per[is.finite(per$days), , drop = FALSE]
  if (!nrow(per)) return(NULL)
  # periods that round to the same interval read as one
  if (nrow(per) == 1L || length(unique(round(per$days))) == 1L)
    return(sprintf("about every %s days", format(round(per$days[1]), trim = TRUE)))
  last <- nrow(per)
  parts <- vapply(seq_len(last), function(i) sprintf("%s days %s", format(round(per$days[i]), trim = TRUE),
    if (i == last) sprintf("from %d", per$from[i]) else paste("in", per$label[i])), "")
  paste0("about every ", paste(parts, collapse = ", "))
}
# plain-words headline for a green-up summary (value, lo, hi, status from
# greenup_bounds(), plus "short_record"): a point names the value, a range its
# visit bracket, an upper bound the median first 'yes'. species_spread (section 6)
# names where the voting species' days lie: the middle half (q1 to q3), or with
# fewer than SPREAD_QUARTILE_MIN_SPECIES species all of them (sp_min to sp_max);
# NA when those arguments are not given. The app adds the month and the
# explanation around it.
greenup_label <- function(value, lo, hi, status, n_seasons = NA_integer_, q1 = NA_real_, q3 = NA_real_,
                          n_species = NA_integer_, sp_min = NA_real_, sp_max = NA_real_) {
  switch(as.character(status %||% "none"),
    point = sprintf("day %d", as.integer(round(value))),
    range = sprintf("day %d to %d", as.integer(round(lo)), as.integer(round(hi))),
    upper_bound = sprintf("day %d or earlier", as.integer(round(hi))),
    species_spread = if (!is.finite(n_species)) NA_character_
      else if (n_species >= SPREAD_QUARTILE_MIN_SPECIES) {
        if (is.finite(q1) && is.finite(q3))
          sprintf("no single day; half the species between day %d and day %d", as.integer(round(q1)), as.integer(round(q3)))
        else NA_character_
      } else if (is.finite(sp_min) && is.finite(sp_max))
        sprintf("no single day; the %d species between day %d and day %d", as.integer(n_species),
                as.integer(round(sp_min)), as.integer(round(sp_max)))
      else NA_character_,
    short_record = if (is.finite(n_seasons)) sprintf("unavailable: %d season%s monitored, too few to check the schedule",
                                                     as.integer(n_seasons), if (n_seasons == 1) "" else "s")
                   else "unavailable: too few seasons monitored to check the schedule",
    NA_character_)
}

# ---------------------------------------------------------------------------
# Words for the site green-up headline (scripts/headline_rules.md sections 6 and
# 8c). Pure functions of site_index columns, so the hero tile, the picker popup,
# the site card, the sampling view, the site CSV and the PDF print the same
# words, and scripts/test_helpers.R checks them.
# ---------------------------------------------------------------------------
# Where the voting species' own days lie: the middle half (q1 to q3) with
# SPREAD_QUARTILE_MIN_SPECIES or more voters, all of them (sp_min to sp_max)
# with fewer. NULL with fewer than 2 voters or without the numbers.
greenup_spread_span <- function(n_species, q1 = NA_real_, q3 = NA_real_, sp_min = NA_real_, sp_max = NA_real_) {
  n <- suppressWarnings(as.integer(n_species))[1]
  if (is.na(n) || n < 2L) return(NULL)
  if (n >= SPREAD_QUARTILE_MIN_SPECIES) {
    if (!is.finite(q1) || !is.finite(q3)) return(NULL)
    list(lo = as.integer(round(q1)), hi = as.integer(round(q3)), who = "half the species")
  } else {
    if (!is.finite(sp_min) || !is.finite(sp_max)) return(NULL)
    list(lo = as.integer(round(sp_min)), hi = as.integer(round(sp_max)), who = sprintf("the %d species", n))
  }
}
# "Half the species: day 106 to 120." (or "The 4 species: day 36 to 72."); ""
# when greenup_spread_span() has nothing.
greenup_spread_txt <- function(n_species, q1 = NA_real_, q3 = NA_real_, sp_min = NA_real_, sp_max = NA_real_) {
  s <- greenup_spread_span(n_species, q1, q3, sp_min, sp_max)
  if (is.null(s)) return("")
  who <- paste0(toupper(substr(s$who, 1, 1)), substring(s$who, 2))
  if (s$lo == s$hi) sprintf("%s: day %d.", who, s$lo) else sprintf("%s: day %d to %d.", who, s$lo, s$hi)
}
# The headline tile: the text in large type and the label under it. number is
# the day for a point (the hero counts up to it), NA otherwise. A site with no
# single day (species_spread) shows where its species lie, never a median.
greenup_tile <- function(status, value = NA_real_, lo = NA_real_, hi = NA_real_, n_species = NA_integer_,
                         q1 = NA_real_, q3 = NA_real_, sp_min = NA_real_, sp_max = NA_real_) {
  d <- function(x) as.integer(round(x))
  status <- as.character(status %||% "none")
  if (identical(status, "point") && is.finite(value))
    return(list(value = as.character(d(value)), label = "median green-up (day-of-year)", number = d(value)))
  if (identical(status, "range") && is.finite(lo) && is.finite(hi))
    return(list(value = sprintf("%d to %d", d(lo), d(hi)), label = "median green-up (day-of-year range)", number = NA_integer_))
  if (identical(status, "upper_bound") && is.finite(hi))
    return(list(value = sprintf("%d or earlier", d(hi)), label = "median green-up (day-of-year, upper bound)", number = NA_integer_))
  if (identical(status, "species_spread")) {
    s <- greenup_spread_span(n_species, q1, q3, sp_min, sp_max)
    if (!is.null(s)) return(list(value = sprintf("Day %d to %d", s$lo, s$hi), label = paste("green-up,", s$who), number = NA_integer_))
  }
  list(value = "n/a", label = "median green-up", number = NA_integer_)
}
# "19 species (199 plants)", or "19 species, 16 of them with only two seasons
# (178 plants)": the votes behind the day, and how many rest on two seasons
# (greenup_n_species_short). "" without a species count.
greenup_voters_txt <- function(n_species, n_plants = NA_integer_, n_short = NA_integer_) {
  n <- suppressWarnings(as.integer(n_species))[1]; p <- suppressWarnings(as.integer(n_plants))[1]
  k <- suppressWarnings(as.integer(n_short))[1]
  if (is.na(n) || n < 1L) return("")
  short <- if (is.na(k) || k < 1L) "" else if (k >= n) (if (n == 1L) ", with only two seasons" else ", all with only two seasons")
           else sprintf(", %d of them with only two seasons", k)
  paste0(sprintf("%d species", n), short,
         if (!is.na(p) && p > 0L) sprintf(" (%d plant%s)", p, if (p == 1L) "" else "s") else "")
}
# The one line under the tile, for each status. NULL when there is nothing to say.
# The species' own days are printed beside a point only: beside a range or an
# upper bound they are censored in the same way as the headline (SOAP's median
# lies between day 62 and day 108 while its five species' midpoint days run from
# 86 to 155, which reads as a contradiction).
greenup_note <- function(status, lo = NA_real_, hi = NA_real_, n_species = NA_integer_, n_plants = NA_integer_,
                         n_short = NA_integer_, q1 = NA_real_, q3 = NA_real_, sp_min = NA_real_, sp_max = NA_real_) {
  d <- function(x) as.integer(round(x))
  status <- as.character(status %||% "none")
  who <- greenup_voters_txt(n_species, n_plants, n_short)
  spread <- greenup_spread_txt(n_species, q1, q3, sp_min, sp_max)
  if (nzchar(spread)) spread <- paste0(" ", spread)
  switch(status,
    point = if (nzchar(who)) paste0("Median over ", who, ".", spread) else "Each species counts once in the median.",
    range = if (is.finite(lo) && is.finite(hi)) paste0(
      if (nzchar(who)) sprintf("Median over %s.", who) else "Each species counts once in the median.",
      sprintf(" It lies between day %d and day %d.", d(lo), d(hi))),
    upper_bound = paste0("Most plants were already greening at the first visit.",
                         if (nzchar(who)) sprintf(" Median over %s.", who) else ""),
    species_spread = {
      n <- suppressWarnings(as.integer(n_species))[1]; k <- suppressWarnings(as.integer(n_short))[1]
      short <- if (is.na(k) || k < 1L || is.na(n)) "" else if (k >= n) " All of them have only two seasons."
               else sprintf(" %d of them %s only two seasons.", k, if (k == 1L) "has" else "have")
      # with fewer than SPREAD_QUARTILE_MIN_SPECIES voters the tile already shows every species' span
      if (!is.na(n) && n >= SPREAD_QUARTILE_MIN_SPECIES && is.finite(sp_min) && is.finite(sp_max))
        paste0(sprintf("No single green-up day: the %d species start from day %d to day %d.", n, d(sp_min), d(sp_max)), short)
      else if (!is.na(n) && n >= 2L) paste0(sprintf("No single green-up day for the %d species.", n), short)
      else "No single green-up day."
    },
    NULL)
}
# Section 8c, shown beside a headline as one number: the largest distance from
# the anchor to the leave-one-out bounds, in whole days. NA when the anchor or
# every bound is missing.
loo_days <- function(anchor, bounds) {
  a <- suppressWarnings(as.numeric(anchor))[1]
  b <- suppressWarnings(as.numeric(bounds)); b <- b[is.finite(b)]
  if (!is.finite(a) || !length(b)) return(NA_integer_)
  as.integer(round(max(abs(b - a))))
}
# The green-up anchor of section 8c is v (greenup_species_raw), or hi for an
# upper bound. A site with no day shown (species_spread, none, short_record)
# gets no number: there is no headline for it to stand beside.
greenup_loo_days <- function(status, raw = NA_real_, hi = NA_real_, loyo_lo = NA_real_, loyo_hi = NA_real_,
                             loso_lo = NA_real_, loso_hi = NA_real_) {
  status <- as.character(status %||% "none")
  if (!status %in% c("point", "range", "upper_bound")) return(NA_integer_)
  loo_days(if (identical(status, "upper_bound")) hi else raw, c(loyo_lo, loyo_hi, loso_lo, loso_hi))
}
LOO_NOT_A_MARGIN <- "This checks single years and species; it is not a margin of error."
# "Leaving out any one year or any one species moves this day by up to N days."
# Names only the refits that exist (one year needs 2 years, one species 2
# voters). NA when greenup_loo_days() is NA. The thing that moves is named for
# what the screen shows: "this day" beside a point, "the median" beside a range
# (the tile shows two days), "this bound" beside an upper bound (the tile shows
# "day N or earlier" and the anchor is that bound).
greenup_loo_sentence <- function(status, raw = NA_real_, hi = NA_real_, loyo_lo = NA_real_, loyo_hi = NA_real_,
                                 loso_lo = NA_real_, loso_hi = NA_real_) {
  n <- greenup_loo_days(status, raw, hi, loyo_lo, loyo_hi, loso_lo, loso_hi)
  if (is.na(n)) return(NA_character_)
  yr <- any(is.finite(c(loyo_lo, loyo_hi))); sp <- any(is.finite(c(loso_lo, loso_hi)))
  what <- paste(c(if (yr) "any one year", if (sp) "any one species"), collapse = " or ")
  day <- switch(as.character(status), range = "the median", upper_bound = "this bound", "this day")
  # a check of single years and species, not a margin of error: resampling the
  # monitored years moves the day further than this at 34 of 35 sites
  paste(if (n == 0L) sprintf("Leaving out %s does not move %s.", what, day)
        else sprintf("Leaving out %s moves %s by up to %d day%s.", what, day, n, if (n == 1L) "" else "s"),
        LOO_NOT_A_MARGIN)
}
# The same for the leaf-active median (section 8 value, one year left out).
leaf_loo_days <- function(value, loyo_lo = NA_real_, loyo_hi = NA_real_) loo_days(value, c(loyo_lo, loyo_hi))
leaf_loo_sentence <- function(value, loyo_lo = NA_real_, loyo_hi = NA_real_) {
  n <- leaf_loo_days(value, loyo_lo, loyo_hi)
  if (is.na(n)) return(NA_character_)
  paste(if (n == 0L) "Leaving out any one year does not move the leaf-active median."
        else sprintf("Leaving out any one year moves the leaf-active median by up to %d day%s.", n, if (n == 1L) "" else "s"),
        LOO_NOT_A_MARGIN)
}
# "A", "A and B", "A, B and C"
and_list <- function(x) if (length(x) < 2L) paste(x) else paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])

# The site latitude view for green-up (scripts/headline_rules.md section 11),
# from the site index: the sites drawn, which carry a bar, which enter the fit,
# what the hover says, and how many sites are not drawn and why. A point or a
# range site has a numeric median_greenup and is drawn; a range site keeps its
# filled marker at the median, carries a vertical bar from greenup_lo to
# greenup_hi and stays in the fit. species_spread, upper_bound and short_record
# sites have no single day and are not drawn. `well` is the fit's own gate
# (green-up coverage of half the plants or more, visits no further apart than
# cadence_coarse days); it does not depend on the status.
latitude_greenup_view <- function(st, discontinued = character(0), cadence_coarse = Inf) {
  st <- as.data.frame(st, stringsAsFactors = FALSE)
  num <- function(nm) if (nm %in% names(st)) suppressWarnings(as.numeric(st[[nm]])) else rep(NA_real_, nrow(st))
  gst <- if ("greenup_status" %in% names(st)) as.character(st$greenup_status) else rep(NA_character_, nrow(st))
  med <- num("median_greenup"); lat <- num("lat")
  keep <- is.finite(med) & is.finite(lat) & !(st$site %in% discontinued)
  d <- st[keep, , drop = FALSE]
  d$median_greenup <- med[keep]; d$lat <- lat[keep]
  d$gu_share <- num("gu_share")[keep]; d$mvi <- num("median_visit_interval")[keep]
  d$cov_ok <- !is.finite(d$gu_share) | d$gu_share >= 0.5
  d$cad_ok <- !is.finite(d$mvi) | d$mvi <= cadence_coarse
  d$well <- d$cov_ok & d$cad_ok
  d$glo <- num("greenup_lo")[keep]; d$ghi <- num("greenup_hi")[keep]
  d$rng <- gst[keep] %in% "range" & is.finite(d$glo) & is.finite(d$ghi)
  # the species behind the day: the voters where the index has them
  n_vote <- num("greenup_n_species")[keep]; n_all <- num("n_species")[keep]
  d$n_sp_lab <- ifelse(is.finite(n_vote) & n_vote > 0, n_vote, n_all)
  day <- function(x) as.integer(round(x))
  d$day_txt <- paste0("green-up ",
    ifelse(d$rng, sprintf("day %d to %d, median day %d", day(d$glo), day(d$ghi), day(d$median_greenup)),
           sprintf("day %d", day(d$median_greenup))),
    ifelse(is.finite(d$n_sp_lab), sprintf(" (%d species)", as.integer(d$n_sp_lab)), ""))
  n_grey <- sum(!d$well); n_bar <- sum(d$rng)
  n_spread <- sum(gst %in% "species_spread"); n_upper <- sum(gst %in% "upper_bound")
  n_short <- sum(gst %in% c("short_record", "none"))
  n_np <- n_spread + n_upper + n_short
  s <- function(n) if (n == 1L) "" else "s"
  why <- c(if (n_spread) sprintf("%d whose species do not share a season", n_spread),
           if (n_upper) sprintf("%d where most plants were already greening at the first visit", n_upper),
           if (n_short) sprintf("%d with fewer than three seasons", n_short))
  notes <- c(
    if (n_grey > 0) sprintf("grey: thin green-up coverage (under 50%% of plants)%s; %d site%s left out of the fit",
                            if (is.finite(cadence_coarse)) sprintf(" or visits more than %d days apart", as.integer(cadence_coarse)) else "",
                            n_grey, s(n_grey)),
    if (n_bar > 0) sprintf("bar: the days the median lies between (%d site%s, kept in the fit)", n_bar, s(n_bar)),
    if (n_np > 0) sprintf("not plotted: %d site%s with no single green-up day (%s)", n_np, s(n_np), paste(why, collapse = "; ")))
  list(sites = d, notes = notes, n_bar = n_bar, n_grey = n_grey,
       n_spread = n_spread, n_upper = n_upper, n_short = n_short, n_not_plotted = n_np)
}

# Two-stage leaf-active summary (scripts/headline_rules.md section 8). k = plant-year rows that are
# leaf-supported with a finite leaf_active, carrying individualID, leaf_active,
# leaf_active_hi, leaf_edge_start and leaf_edge_end. Per plant n = median span and
# m = median edge-filled span (leaf_active_hi); value and hi are their medians across plants
# (value equals the median of individual_summary's leaf_active). "lower_bound"
# when hi - value >= BOUND_POINT_TOL (unbridged edges could hide that many more
# days), else "point"; "none" with no rows. edge_share = share of the rows with an
# unbridged edge (NA with no rows).
#
# min (section 8, amended 2026-12-05): the same two medians of leaf_active_min,
# the span the visits prove; the "at least" label prints it, because the midpoint
# value is not a bound (NA when k carries no leaf_active_min).
leaf_bounds <- function(k) {
  none <- list(value = NA_real_, hi = NA_real_, min = NA_real_, status = "none", edge_share = NA_real_, n_plants = 0L)
  if (is.null(k) || !nrow(k)) return(none)
  k <- k[is.finite(k$leaf_active), , drop = FALSE]
  if (!nrow(k)) return(none)
  if (!"leaf_active_min" %in% names(k)) k$leaf_active_min <- NA_real_
  per <- k %>% dplyr::group_by(.data$individualID) %>%
    dplyr::summarise(n = round(stats::median(.data$leaf_active)),
                     m = round(stats::median(.data$leaf_active_hi)),
                     kk = round(stats::median(.data$leaf_active_min)), .groups = "drop")
  value <- round(stats::median(per$n)); hi <- round(stats::median(per$m)); mn <- round(stats::median(per$kk))
  list(value = value, hi = hi, min = mn, status = if (hi - value >= BOUND_POINT_TOL) "lower_bound" else "point",
       edge_share = round(mean(k$leaf_edge_start %in% TRUE | k$leaf_edge_end %in% TRUE), 3),
       n_plants = nrow(per))
}
# One-year-out leaf-active values (scripts/headline_rules.md section 8c): the
# section 8 value with one calendar year's rows removed, over each year with a
# row; NA with fewer than 2 such years.
leaf_leave_one_out <- function(k) {
  na <- list(loyo_lo = NA_real_, loyo_hi = NA_real_)
  if (is.null(k) || !nrow(k)) return(na)
  k <- k[is.finite(k$leaf_active), , drop = FALSE]
  yrs <- sort(unique(k$year))
  if (length(yrs) < 2L) return(na)
  v <- vapply(yrs, function(y) leaf_bounds(k[k$year != y, , drop = FALSE])$value, 0)
  v <- v[is.finite(v)]
  if (!length(v)) return(na)
  list(loyo_lo = min(v), loyo_hi = max(v))
}
# plain-words headline for a leaf-active summary: "N days" for a point; "at least
# {min} days" for a lower bound, where min is the span the visits prove at that
# level (leaf_active_min). A lower bound without a min reads NA, never the value.
leaf_label <- function(value, status, min = NA_real_) {
  switch(as.character(status %||% "none"),
    point = sprintf("%d days", as.integer(round(value))),
    lower_bound = if (is.finite(min)) sprintf("at least %d days", as.integer(round(min))) else NA_character_,
    NA_character_)
}
# The same label for a column of plants, plots or species (tables, hovers, map
# popups): "N {unit}", or "at least {min} {unit}" where lower_bound is TRUE, with
# min = leaf_active_min at that level. No value, or a lower bound without a min,
# reads `none`: the midpoint value is never printed after "at least".
leaf_label_vec <- function(value, lower_bound, min = NA_real_, unit = "days", none = "n/a", sep = " ") {
  v <- suppressWarnings(as.numeric(value)); lb <- lower_bound %in% TRUE
  if (length(lb) == 1L) lb <- rep(lb, length(v))
  mn <- suppressWarnings(as.numeric(min)); if (length(mn) == 1L) mn <- rep(mn, length(v))
  num <- ifelse(lb, mn, v)
  as.character(ifelse(is.finite(v) & is.finite(num),
                      sprintf("%s%d%s%s", ifelse(lb, "at least ", ""), as.integer(round(num)), sep, unit), none))
}

# ---------------------------------------------------------------------------
# Phenology Clock data: % of scored PLANT-YEAR opportunities 'yes' per
# phenophase/week-of-year, for one species (or all). Pools plant-year opportunities
# across years BY DESIGN (caption it), but never collapses a plant across years.
# Restricted to the phenophases that species' growth form actually records.
# ---------------------------------------------------------------------------
weekly_yesrate <- function(obs, sci = NULL) {
  d <- species_level_only(obs); d <- d[d$status %in% c("yes","no") & is.finite(d$dayOfYear), , drop=FALSE]
  if (!is.null(sci)) d <- d[d$scientificName %in% sci, , drop=FALSE]
  if (!nrow(d)) return(NULL)
  d$week <- pmin(52L, ((d$dayOfYear - 1L) %/% 7L) + 1L)
  # PLANT-YEAR-weighted, not visit-weighted or ever-yes weighted: a plant visited
  # twice in the same week/year counts ONCE, while that plant scored in the same
  # week in a second year is a second opportunity. Collapse to one row per
  # individual x phenophase x year x week; the plant-year counts 'yes' if ANY
  # visit in that cell was 'yes' (the phenophase was active that week/year).
  d <- d %>% dplyr::group_by(.data$individualID, .data$phenophaseName, .data$year, .data$week) %>%
    dplyr::summarise(plant_year_yes = any(.data$status == "yes"), .groups = "drop")
  d %>% dplyr::group_by(.data$phenophaseName, .data$week) %>%
    dplyr::summarise(yes = sum(.data$plant_year_yes), n = dplyr::n(), .groups="drop") %>%
    dplyr::mutate(rate = round(100 * .data$yes / .data$n, 1)) %>%
    dplyr::filter(.data$n >= 5)   # suppress sub-threshold weeks: a 100%-of-3 ring must not look as solid as 100%-of-1000 (n is scored plant-year opportunities/week)
}

# onset trend per species x year (the climate-shift signal — NOT pooled).
# Collapse to each individual's EARLIEST green-up per year FIRST (the same
# min-across-green-up-phenophases that key_onsets/individual_summary use), so a
# plant that records two green-up phenophases in a year (e.g. "Breaking leaf
# buds" + "Initial growth", or a conifer's needle pair) isn't pseudo-replicated
# into the species-year median and the trend matches the per-plant green-up.
onset_trend <- function(obs) {
  obs <- normalize_doy(obs)
  # Bud-break onsets only: the trend is a single-cycle onset series, and the
  # Young-leaves fallback forms flush with rain several times a year, so their
  # first flush of the calendar year is not a comparable annual onset. Those
  # sites lean on the leaf-active trend instead (audit 2026-10-18).
  g_all <- greenup_onsets(obs); if (is.null(g_all) || !nrow(g_all)) return(NULL)
  sup <- site_year_support(obs, gu = g_all)
  g <- g_all[g_all$greenup_source %in% "bud-break", , drop = FALSE]
  if (!nrow(g)) return(NULL)
  g <- g[g$year %in% sup$year[sup$greenup_supported], , drop = FALSE]   # supported site-years only
  if (!nrow(g)) return(NULL)
  # phase-gap plant-years (section 3b) are left out of the points
  g <- g[!gap_flag(g), , drop = FALSE]
  if (!nrow(g)) return(NULL)
  sci <- obs[!duplicated(obs$individualID), c("individualID", "scientificName"), drop = FALSE]
  o <- dplyr::left_join(g, sci, by = "individualID") %>%
    dplyr::transmute(individualID, scientificName, year, onset_doy = .data$greenup,
                     left_censored = .data$left_censored)
  # a plant with no scientificName joins no species (section 9)
  o <- o[!is.na(o$scientificName) & nzchar(as.character(o$scientificName)), , drop = FALSE]
  # lc_share = share of the species-year's plant-years left-censored; at
  # BOUND_SHARE or above the median has no lower bound (a hollow point)
  out <- o %>% dplyr::group_by(.data$scientificName, .data$year) %>%
    dplyr::summarise(onset = round(stats::median(.data$onset_doy)), n = dplyr::n_distinct(.data$individualID),
                     lc_share = round(mean(.data$left_censored %in% TRUE), 3), .groups="drop") %>%
    dplyr::filter(.data$n >= 3)   # >=3 individuals/species/year before a point is shown
  # A site can have green-up observations yet no species-year that clears the
  # support gate. Preserve that as an unavailable result, not a typed 0-row table:
  # bundle and UI contracts use NULL to distinguish "no supported trend" from a
  # trend table with meaningful rows.
  if (!nrow(out)) return(NULL)
  out
}

# leaf-active YEAR-trend: median days-carrying-leaves per species per year, the
# desert-safe companion to onset_trend(). leaf_active never touches the green-up
# phenophase, so this trend works at warm-desert sites (e.g. SRER: 7 years / 12
# species) where the green-up trend is too thin to fit. Same de-pseudoreplication
# as onset_trend (collapse to one leaf_active per individual-year first, then the
# species-year median); scientificName comes from obs (key_onsets drops it). The
# value column is named `onset` ON PURPOSE so trendPlot/trendInsight reuse the same
# machinery — it carries leaf-active DAYS here, not a day-of-year.
leaf_active_trend <- function(obs, support = NULL) {
  obs <- normalize_doy(obs)
  sup <- if (!is.null(support)) support else site_year_support(obs)
  # spans from ALL years first (the year-boundary bridge reads the neighbouring
  # years, supported or not), then the leaf-supported site-years only: filtering
  # first leaves a false edge (357 days instead of 361 for a plant in leaf all year)
  la <- leaf_spans(obs)
  la <- la[la$year %in% sup$year[sup$leaf_supported], , drop = FALSE]
  if (!nrow(la)) return(NULL)
  sci <- obs[!duplicated(obs$individualID), c("individualID", "scientificName"), drop = FALSE]
  la$scientificName <- sci$scientificName[match(la$individualID, sci$individualID)]
  # a plant with no scientificName joins no species (section 9)
  la <- la[!is.na(la$scientificName) & nzchar(as.character(la$scientificName)), , drop = FALSE]
  if (!nrow(la)) return(NULL)
  # onset_hi = median edge-filled span (leaf_active_hi); the point is hollow when it
  # exceeds onset by BOUND_POINT_TOL or more (trend_hollow); onset_min = median
  # proven span (leaf_active_min), the number behind an "at least" point
  out <- la %>% dplyr::group_by(.data$scientificName, .data$year) %>%
    dplyr::summarise(onset = round(stats::median(.data$leaf_active)), n = dplyr::n_distinct(.data$individualID),
                     onset_hi = round(stats::median(.data$leaf_active_hi)),
                     onset_min = round(stats::median(.data$leaf_active_min)), .groups="drop") %>%
    dplyr::filter(.data$n >= 3)
  if (!nrow(out)) return(NULL)
  out
}

# Hollow trend points (scripts/headline_rules.md section 9): a green-up point whose median has no
# lower bound (lc_share >= BOUND_SHARE), or a leaf point whose unbridged edges
# allow BOUND_POINT_TOL or more extra days (onset_hi - onset). Logical, never NA.
trend_hollow <- function(tr) {
  if (is.null(tr) || !nrow(tr)) return(logical(0))
  if ("lc_share" %in% names(tr)) return(!is.na(tr$lc_share) & tr$lc_share >= BOUND_SHARE)
  if ("onset_hi" %in% names(tr)) { w <- tr$onset_hi - tr$onset; return(!is.na(w) & w >= BOUND_POINT_TOL) }
  rep(FALSE, nrow(tr))
}
# Trend verdict (scripts/headline_rules.md section 9, fit W; replaced 2026-12-05
# by hk). The species behind a year median change from year to year, so a line
# through year medians can move when no species did. Fit W puts a year effect and
# a species effect on every solid point (least squares, unweighted), then draws a
# line through the year effects; its interval adds the noise in each year effect
# (s2 x V) to the year-to-year scatter about the line (t2). Adding d days a year to
# every point moves W's slope by exactly d.
#   W:            the solid points; species with 2 or more solid points; the
#                 largest group of linked years (two years are linked when a kept
#                 species has a point in both; tie: the group holding the latest
#                 year). Cannot be fitted with fewer than 3 years.
#   W_all:        the same fit on every point as recorded.
#   one-year-out: the same fit on the solid points without each of W's years.
# Verdict: fewer than min_years years, or W not fitted -> "too_short" (no slope).
# W's interval spans zero -> "none". W excludes zero and W_all does not on the
# same side -> "depends", reason "left_out". Otherwise any one-year-out fit that
# does not exclude zero on W's side -> "depends", reason "one_year" (a judgment:
# a direction stated from 6 to 8 years overstates a true 1 day a year shift about
# fourfold). Otherwise "up" (later green-up, or more leaf-active days) or "down".
# one_year_check = FALSE drops that last check (the gate's sensitivity table only).
trend_fit_w <- function(sp, year, onset) {
  out <- list(slope = NA_real_, lo = NA_real_, hi = NA_real_, ny = 0L, n_species = 0L, n_points = 0L,
              species_min = NA_integer_, species_max = NA_integer_, years = integer(0), year_effect = numeric(0))
  sp <- as.character(sp); year <- as.integer(year); onset <- as.numeric(onset)
  keep <- !is.na(sp) & is.finite(year) & is.finite(onset)
  sp <- sp[keep]; year <- year[keep]; onset <- onset[keep]
  keep <- stats::ave(rep(1L, length(sp)), sp, FUN = sum) >= 2L
  sp <- sp[keep]; year <- year[keep]; onset <- onset[keep]
  if (!length(sp)) return(out)
  # linked years: union every kept species' years into one group label
  yrs <- sort(unique(year)); lab <- stats::setNames(seq_along(yrs), yrs)
  repeat {
    changed <- FALSE
    for (s in unique(sp)) {
      ys <- as.character(unique(year[sp == s])); m <- min(lab[ys])
      if (any(lab[ys] != m)) { lab[lab %in% lab[ys]] <- m; changed <- TRUE }
    }
    if (!changed) break
  }
  size <- table(lab); best <- names(size)[size == max(size)]
  if (length(best) > 1L)
    best <- best[which.max(vapply(best, function(g) max(as.integer(names(lab)[lab == as.integer(g)])), 0L))]
  in_group <- year %in% as.integer(names(lab)[lab == as.integer(best)])
  sp <- sp[in_group]; year <- year[in_group]; onset <- onset[in_group]
  yrs <- sort(unique(year)); sps <- sort(unique(sp), method = "radix")
  Y <- length(yrs); S <- length(sps); N <- length(onset); spare <- N - Y - S + 1L
  per_year <- as.integer(table(year))
  out$ny <- Y; out$n_species <- S; out$n_points <- N; out$years <- yrs
  out$species_min <- min(per_year); out$species_max <- max(per_year)
  if (Y < 3L || spare < 0L) return(out)
  X <- cbind(outer(year, yrs, "==") * 1, if (S > 1L) outer(sp, sps[-1L], "==") * 1)
  XtXi <- solve(crossprod(X)); beta <- drop(XtXi %*% crossprod(X, onset))
  g <- beta[seq_len(Y)]; V <- XtXi[seq_len(Y), seq_len(Y), drop = FALSE]
  s2 <- if (spare > 0L) sum((onset - drop(X %*% beta))^2) / spare else 0
  x <- yrs - mean(yrs); Sxx <- sum(x^2); slope <- sum(x * g) / Sxx
  Q <- sum((g - mean(g) - slope * x)^2)
  C <- diag(Y) - 1 / Y - outer(x, x) / Sxx
  t2 <- max(0, (Q - s2 * sum(diag(C %*% V %*% C))) / (Y - 2))
  se <- sqrt(s2 * drop(crossprod(x, V %*% x)) / Sxx^2 + t2 / Sxx)
  tq <- stats::qt(0.975, if (spare > 0L) min(Y - 2L, spare) else Y - 2L)
  out$slope <- slope; out$lo <- slope - tq * se; out$hi <- slope + tq * se; out$year_effect <- g
  out
}
trend_verdict <- function(tr, hollow = trend_hollow(tr), min_years = TREND_MIN_YEARS, one_year_check = TRUE) {
  res <- list(verdict = "too_short", reason = NA_character_, slope = NA_real_, lo = NA_real_, hi = NA_real_,
              slope_all = NA_real_, lo_all = NA_real_, hi_all = NA_real_, ny = 0L, n_species = 0L, n_points = 0L,
              species_min = NA_integer_, species_max = NA_integer_, n_left_out = 0L, loyo_same = 0L, loyo_n = 0L)
  if (is.null(tr) || !nrow(tr)) return(res)
  hollow <- hollow %in% TRUE
  sp <- if ("scientificName" %in% names(tr)) as.character(tr$scientificName) else rep("all", nrow(tr))
  side <- function(f) if (!is.finite(f$lo) || !is.finite(f$hi)) 0L else if (f$lo > 0) 1L else if (f$hi < 0) -1L else 0L
  s <- !hollow
  w <- trend_fit_w(sp[s], tr$year[s], tr$onset[s])
  res$ny <- as.integer(w$ny); res$n_species <- as.integer(w$n_species); res$n_points <- as.integer(w$n_points)
  res$species_min <- as.integer(w$species_min); res$species_max <- as.integer(w$species_max)
  res$n_left_out <- as.integer(sum(hollow))
  if (w$ny < min_years || !is.finite(w$slope)) return(res)
  wa <- trend_fit_w(sp, tr$year, tr$onset)
  sw <- side(w); sa <- side(wa)
  one_out <- vapply(w$years, function(y) {
    k <- s & tr$year != y
    side(trend_fit_w(sp[k], tr$year[k], tr$onset[k])) }, 0L)
  res$verdict <- if (sw == 0L) "none" else if (sa != sw) "depends" else
    if (one_year_check && !all(one_out == sw)) "depends" else if (sw > 0L) "up" else "down"
  res$reason <- if (res$verdict != "depends") NA_character_ else if (sa != sw) "left_out" else "one_year"
  res$slope <- w$slope; res$lo <- w$lo; res$hi <- w$hi
  res$slope_all <- wa$slope; res$lo_all <- wa$lo; res$hi_all <- wa$hi
  # fits that exclude zero on W's side; 0 when W itself excludes zero on neither
  res$loyo_same <- if (sw == 0L) 0L else as.integer(sum(one_out == sw)); res$loyo_n <- length(one_out)
  res
}
# The trend sentence (draft wording; the reviewers sign it later). One template
# per verdict, kept here so the banner (server.R) and the PDF (R/report_pdf.R)
# print the same words; {noun} is the caller's phrase for the metric and {dir} its
# word for the direction ("earlier" or "later" for green-up). The verbs are past
# tense so a plural noun ("leaf-active days") reads as well as a singular one.
# Slopes print to 0.1 with round(x, 1) + 0, so "-0.0" never shows. An interval
# bound that rounds to 0.0 without being zero prints "just below 0" or "just
# above 0": "-2.8 to 0.0" beside a sentence about an interval that excludes zero
# (ORNL green-up, -2.79 to -0.04) read as a contradiction.
TREND_SENTENCES <- c(
  none = "Across {ny} years ({species_min} to {species_max} species a year), with each species compared with itself, this record cannot show whether {noun} shifted: the fitted change is {slope} days/yr, and anything from {lo} to {hi} fits (95% interval).",
  one_year = "Across {ny} years ({species_min} to {species_max} species a year), with each species compared with itself, the fitted change in {noun} is {slope} days/yr (95% interval {lo} to {hi}). Leaving out one year at a time, the interval reaches zero in {loyo_reach} of {loyo_n} refits, so no direction is claimed.",
  left_out = "The direction here depends on how the left-out points are treated. Without them the monitored-species {noun} summary changes {slope} days/yr (95% interval {lo} to {hi} across {ny} years); with every point as recorded the fit does not agree, so no direction is claimed.",
  direction = "Across {ny} years ({species_min} to {species_max} species a year), with each species compared with itself, {noun} changed {abs_slope} days/yr {dir} (95% interval {lo} to {hi}).",
  too_short = "Only {ny} years here can be compared within species; no line is fitted below {min_years}.",
  too_short_one = "Only 1 year here can be compared within species; no line is fitted below {min_years}.",
  too_short_zero = "No year here can be compared within species; no line is fitted below {min_years}.")
trend_sentence <- function(v, noun, dir = NULL, min_years = TREND_MIN_YEARS) {
  if (is.null(v) || is.null(v$verdict)) return(NA_character_)
  key <- switch(v$verdict, none = "none", too_short = "too_short", up = , down = "direction",
                depends = if (identical(v$reason, "left_out")) "left_out" else "one_year", NA_character_)
  if (is.na(key)) return(NA_character_)
  # "Only 0 years" and "Only 1 years" are not sentences (TEAK and YELL leaf-active have 0)
  if (identical(key, "too_short") && length(v$ny) && is.finite(v$ny) && v$ny < 2)
    key <- if (v$ny < 1) "too_short_zero" else "too_short_one"
  f1 <- function(x) if (is.finite(x)) sprintf("%.1f", round(x, 1) + 0) else "n/a"
  # an interval bound: the side of zero survives the rounding
  fb <- function(x) if (is.finite(x) && x != 0 && round(x, 1) == 0) (if (x < 0) "just below 0" else "just above 0") else f1(x)
  int <- function(x) if (length(x) && is.finite(x)) as.character(as.integer(x)) else "n/a"
  vals <- c(ny = int(v$ny), species_min = int(v$species_min), species_max = int(v$species_max),
            noun = noun, slope = f1(v$slope), abs_slope = f1(abs(v$slope)), lo = fb(v$lo), hi = fb(v$hi),
            loyo_same = int(v$loyo_same), loyo_n = int(v$loyo_n),
            loyo_reach = if (length(v$loyo_n) && length(v$loyo_same) && is.finite(v$loyo_n) && is.finite(v$loyo_same)) int(v$loyo_n - v$loyo_same) else "n/a", dir = dir %||% "",
            min_years = int(min_years))
  out <- TREND_SENTENCES[[key]]
  for (nm in names(vals)) out <- gsub(paste0("{", nm, "}"), vals[[nm]], out, fixed = TRUE)
  out
}

# one individual's full phenophase record (the career timeline + card)
indiv_history <- function(obs, id) {
  if (is.null(obs) || is.null(id)) return(NULL)
  h <- obs[obs$individualID == id & !is.na(obs$date), , drop=FALSE]; if (!nrow(h)) return(NULL)
  h[order(h$date), c("date","year","dayOfYear","phenophaseName","status","intensity")]
}

# vegetative-only sequence for the ordering check. Reproductive phenophases
# (Open flowers, Fruits, pollen cones) are EXCLUDED: many trees flower before
# leaf-out (e.g. red maple), so flower-before-leaf is not an error. Colored and
# Falling leaves share rank 4 (iris 2026-10-21): leaves often start to fall
# before most of the canopy colours, so their order is not a recording error.
VEG_SEQ <- c("Breaking leaf buds"=1, "Initial growth"=1, "Emerging needles"=1, "Breaking needle buds"=1,
             "Increasing leaf size"=2, "Young leaves"=2, "Young needles"=2,
             "Leaves"=3, "Colored leaves"=4, "Falling leaves"=4)
# Growth forms with one orderly leaf cycle per year: the only forms the ordering
# and green-up outlier checks apply to. Drought-deciduous, forb, graminoid and
# semi-evergreen plants flush and drop leaves several times a year with the rain.
SINGLE_CYCLE_FORMS <- "^Deciduous|conifer|^Pine"
# An inversion whose earlier stage was first seen at the plant's very next visit
# lies inside one visit interval, so the two onsets cannot be ordered: allow it.
OO_SLACK_VISITS <- 1L
# Green-up year-outlier: a same-season (uncensored, not carried-over) onset more
# than OUTLIER_DAYS from the plant's own median, among at least OUTLIER_MIN_YEARS
# such years.
OUTLIER_DAYS <- 45
OUTLIER_MIN_YEARS <- 3

# Per-year leaf-stage onsets used only by the ordering check (iris 2026-10-21).
# doy, phase, yes are one year's scored VEG_SEQ rows of one plant. One status per
# phase per visit day ('yes' wins). The year is skipped (NULL) when the first
# scored Leaves record is 'yes': the plant entered the year carrying leaves, so the
# year holds no single cycle to order. A leaf-out stage (rank 1 to 3) has an onset
# only when its first 'yes' directly follows a 'no' of that phase at most max_gap
# days earlier (an observed transition); a senescence stage (rank 4) takes its
# first observed no-to-yes transition on or after the year's first leaf-out 'yes',
# so last year's leaves falling in February are not read as this year's. Returns a
# named vector phase -> onset day, observed onsets only.
oo_year_onsets <- function(doy, phase, yes, max_gap = CARRYOVER_GAP) {
  v <- stats::aggregate(list(yes = yes), by = list(phase = phase, doy = doy), FUN = any)
  v <- v[order(v$phase, v$doy, method = "radix"), , drop = FALSE]
  byp <- split(v, v$phase)
  lv <- byp[["Leaves"]]
  if (!is.null(lv) && isTRUE(lv$yes[1])) return(NULL)
  rk <- VEG_SEQ[names(byp)]
  observed <- function(x) x$yes & c(FALSE, !x$yes[-nrow(x)]) & c(Inf, diff(x$doy)) <= max_gap
  lo_yes <- unlist(lapply(byp[names(byp)[rk <= 3]], function(x) x$doy[x$yes]))
  anchor <- if (length(lo_yes)) min(lo_yes) else NA_real_
  on <- vapply(names(byp), function(p) {
    x <- byp[[p]]; t <- observed(x)
    if (rk[[p]] <= 3) { f <- which(x$yes)[1]; if (!is.na(f) && t[f]) x$doy[f] else NA_real_ }
    else { if (!is.finite(anchor)) return(NA_real_)
      k <- which(t & x$doy >= anchor); if (length(k)) x$doy[k[1]] else NA_real_ } }, 0)
  on[is.finite(on)]
}

# per-individual QC flags (ported from veg tree_qc_flags). Low-noise by design:
# "verify, not wrong": only flag things a human should actually look at.
# growth_form gates the ordering and outlier checks (SINGLE_CYCLE_FORMS).
# Returns list(flags = list(level,text,key,n), sets = named list of the exact
# offending rows behind each flag). The UI lists each flag clickable -> a DT
# inspector of its `sets[[key]]` + a per-flag CSV downloadHandler, and
# phe_qc_report() rolls every set into one ranked report CSV. Flagged rows are
# always RETAINED, never dropped. (Ported to the suite QC-inspector standard;
# see docs/neonize-playbook.md, memory neonize-qc-flag-pattern.)
QC_COLS <- c("date","year","dayOfYear","phenophaseName","status","intensity")
pheno_qc_flags <- function(hist, growth_form = NULL) {
  out <- list(flags = list(), sets = list())
  if (is.null(hist) || !nrow(hist)) return(out)
  cols <- intersect(QC_COLS, names(hist))
  tidy <- function(rows, label) { rows <- rows[!is.na(rows)]; if (!length(rows)) return(NULL)
    x <- hist[rows, cols, drop=FALSE]; if (!nrow(x)) return(NULL); x$flag <- label; x[order(x$year, x$dayOfYear), , drop=FALSE] }
  # add a flag ONLY when it has offending rows (a 0-row check is a no-op, never a
  # phantom flag); allow_empty=TRUE keeps a genuine no-row note (e.g. "no yes yet").
  add <- function(level, title, key, rows, text, allow_empty = FALSE) {
    rows <- unique(rows[!is.na(rows)]); n <- length(rows)
    if (!n && !allow_empty) return(invisible())
    out$flags[[length(out$flags)+1L]] <<- list(level=level, title=title, key=key, n=n, text=text)
    if (n) out$sets[[key]] <<- tidy(rows, title) }

  ph <- as.character(hist$phenophaseName); st <- as.character(hist$status)
  yes_idx <- which(st == "yes")
  if (!length(yes_idx)) { add("info", "No phenophase recorded 'yes' yet", "noyes", integer(0),
    "No phenophase has been recorded 'yes' yet for this plant.", allow_empty = TRUE); return(out) }
  single_cycle <- is.null(growth_form) || grepl(SINGLE_CYCLE_FORMS, growth_form)

  # (1) leaf stages out of sequence, per calendar year (single-cycle forms only).
  # Fires when a higher-rank stage's observed onset is strictly earlier than a
  # lower-rank one (a same-visit tie passes), unless the lower one came at the
  # next visit (OO_SLACK_VISITS). Rows: the later stage's onset 'yes' and the
  # earlier stage's rows on both onset days.
  oo_rows <- integer(0); oo_desc <- character(0)
  if (single_cycle) for (y in sort(unique(hist$year[yes_idx]))) {
    iy <- which(hist$year == y & ph %in% names(VEG_SEQ) & st %in% c("yes", "no") & is.finite(hist$dayOfYear))
    if (!length(iy)) next
    on <- oo_year_onsets(hist$dayOfYear[iy], ph[iy], st[iy] == "yes")
    if (length(on) < 2) next
    r <- VEG_SEQ[names(on)]
    visits <- sort(unique(hist$dayOfYear[hist$year == y & is.finite(hist$dayOfYear)]))
    bad <- which(outer(on, on, "<") & outer(r, r, ">"), arr.ind = TRUE)
    bad <- bad[order(on[bad[, 1]], on[bad[, 2]]), , drop = FALSE]
    for (k in seq_len(nrow(bad))) {
      a <- bad[k, 1]; b <- bad[k, 2]
      if (sum(visits > on[[a]] & visits <= on[[b]]) <= OO_SLACK_VISITS) next
      late <- names(on)[a]; early <- names(on)[b]
      oo_rows <- c(oo_rows, iy[ph[iy] == late & hist$dayOfYear[iy] == on[[a]] & st[iy] == "yes"],
                   iy[ph[iy] == early & hist$dayOfYear[iy] %in% c(on[[a]], on[[b]])])
      oo_desc <- c(oo_desc, sprintf("%s on day %d before %s on day %d (%d)", late, as.integer(on[[a]]),
                                    early, as.integer(on[[b]]), as.integer(y)))
    }
  }
  if (length(oo_desc)) add("warn", "Leaf phenophases out of sequence", "outoforder", oo_rows,
    sprintf("A later leaf stage was first recorded before an earlier one: %s. Check whether the earlier stage was missed at those visits or the later record is a mistake.",
            paste(oo_desc, collapse = "; ")))

  # Same visit recorded both yes and no: the same phenophase on the same date has
  # a 'yes' row and a 'no' row (an exact duplicate is not a conflict). Yes-wins
  # counts the visit as 'yes'; that matters most when the visit is the phase-year's
  # first 'yes', where it sets an onset, so those conflicts are "warn", the rest
  # "info". Both rows of every conflict are listed.
  vd <- obs_dates(hist)
  sc <- st %in% c("yes", "no") & !is.na(vd)
  ck <- paste(format(vd), ph, sep = "\r")
  has_yes <- tapply(st[sc] == "yes", ck[sc], any); has_no <- tapply(st[sc] == "no", ck[sc], any)
  cf_keys <- names(has_yes)[has_yes & has_no[names(has_yes)]]
  cf_rows <- which(sc & ck %in% cf_keys)
  if (length(cf_rows)) {
    nv <- length(cf_keys)
    # first 'yes' date per phenophase x year
    yi <- which(sc & st == "yes")
    first_yes <- tapply(vd[yi], paste(ph[yi], hist$year[yi], sep = "\r"), min)
    cf_first <- any(vd[cf_rows] == as.Date(first_yes[paste(ph[cf_rows], hist$year[cf_rows], sep = "\r")]), na.rm = TRUE)
    add(if (cf_first) "warn" else "info", "Same visit recorded both yes and no", "conflict", cf_rows,
      sprintf("On %d visit%s, two records for the same phenophase on the same day disagree: one says 'yes', the other 'no' (often two observers checking each other). The app counts the phenophase as 'yes' on that visit. Check which record is right.",
              nv, if (nv == 1) "" else "s"))
  }

  # Bud-break phases only. The Young-leaves fallback forms flush with rain, so a
  # first flush in January one year and July the next is biology, not a date to
  # verify; the plant-history checks stay bud-break-only (audit 2026-10-18). Both
  # checks read the same carry-over-aware onsets as the estimand, so leaves
  # carried over from December are neither an "early year" nor a censored onset.
  gy_idx <- which(st == "yes" & ph %in% GREENUP & is.finite(hist$dayOfYear))
  oc <- if (length(gy_idx)) onset_carry(cbind(individualID = "plant", hist, stringsAsFactors = FALSE), GREENUP) else NULL
  oc <- if (!is.null(oc)) oc[is.finite(oc$onset_doy), , drop = FALSE] else NULL
  per_year <- if (!is.null(oc) && nrow(oc)) oc %>% dplyr::group_by(.data$year) %>%
      dplyr::summarise(onset = min(.data$onset_doy), lc = .data$left_censored[which.min(.data$onset_doy)],
                       carry = .data$carryover[which.min(.data$onset_doy)],
                       hi = .data$onset_hi[which.min(.data$onset_doy)],
                       phase = .data$phenophaseName[which.min(.data$onset_doy)], .groups = "drop")
    else NULL
  # a year whose green-up phase went unrecorded before its first 'yes' (section
  # 3b) is neither part of the plant's norm nor flagged as off it
  if (!is.null(per_year) && nrow(per_year))
    per_year$gap <- greenup_phase_gap(cbind(individualID = "plant", hist, stringsAsFactors = FALSE),
                                      rep("plant", nrow(per_year)), per_year$year, per_year$phase, per_year$hi)

  # (2) green-up year-outlier: a year more than OUTLIER_DAYS from this plant's own
  # median, single-cycle forms only, over observed same-season onsets (a censored
  # or carried-over year is not a comparable onset).
  py <- if (!is.null(per_year) && single_cycle)
    per_year[!(per_year$lc %in% TRUE) & !(per_year$carry %in% TRUE) & !(per_year$gap %in% TRUE), , drop = FALSE] else NULL
  if (!is.null(py) && nrow(py) >= OUTLIER_MIN_YEARS) {
    med <- stats::median(py$onset); off <- py$onset - med
    i <- which.max(abs(off))
    if (length(i) == 1 && is.finite(off[i]) && abs(off[i]) > OUTLIER_DAYS) {
      oy <- py$year[i]
      out_rows <- gy_idx[hist$year[gy_idx] == oy]
      add("warn", "Green-up year well off the plant's norm", "outlier", out_rows,
        sprintf("In %s this plant broke leaf around day %d, %d days %s than its usual day-%d. Could be a real shift, or a date to verify.",
          oy, round(py$onset[i]), round(abs(off[i])), if (off[i] < 0) "earlier" else "later", round(med)))
    }
  }

  # (3) left-censored onset: leaf-out already 'yes' at a first visit with no
  # scored visit in the weeks before it, so true onset is earlier than recorded.
  if (!is.null(per_year) && any(per_year$lc %in% TRUE)) {
    lc_rows <- integer(0)
    for (y in per_year$year[per_year$lc %in% TRUE]) {
      yy <- gy_idx[hist$year[gy_idx] == y]
      if (length(yy)) lc_rows <- c(lc_rows, yy[hist$dayOfYear[yy] == min(hist$dayOfYear[yy])])
    }
    add("info", "Leaf-out already underway at first visit", "leftcensored", lc_rows,
      "Some years' leaf-out was already underway at the first visit, so the true onset may be a little earlier than shown.")
  }

  # (4) sparse: only one year of monitoring
  if (dplyr::n_distinct(hist$year) == 1L)
    add("info", "Watched in a single year so far", "single_year", yes_idx,
      "Watched in a single year so far. Onset dates can't be compared across years yet.")
  out
}
# roll every flag's offending rows into one ranked report data.frame for CSV
# download (high -> warn -> info), or NULL if the plant is clean.
phe_qc_report <- function(hist, growth_form = NULL) {
  q <- pheno_qc_flags(hist, growth_form); if (!length(q$sets)) return(NULL)
  lvl <- vapply(q$flags, function(f) f$level, ""); names(lvl) <- vapply(q$flags, function(f) f$key, "")
  ord <- c("high"=1,"warn"=2,"info"=3)
  keys <- names(q$sets)[order(ord[lvl[names(q$sets)]])]
  do.call(rbind, c(lapply(keys, function(k) { x <- q$sets[[k]]; x$level <- lvl[[k]]; x }), list(make.row.names = FALSE)))
}

# growth-form / species composition (Overview)
comp_by <- function(inds, by = c("growthForm","scientificName")) {
  by <- match.arg(by); inds %>% dplyr::count(.data[[by]], name="n") %>% dplyr::arrange(dplyr::desc(.data$n)) }

# per-plot summary for the map (n individuals + median green-up onset). Accepts a
# precomputed individual_summary so the Map tab needn't recompute it (perf).
# Also carries gu_share (fraction of the plot's plants that resolve a green-up
# onset) so the map can flag plots where green-up rests on a thin subsample, and
# leaf_active (median days carrying leaves) for the biome-conditional metric
# switch — leaf_active survives where green-up collapses in warm deserts.
plot_summary_phe <- function(obs, inds, ind_s = NULL) {
  if (is.null(ind_s)) ind_s <- individual_summary(obs, inds)
  if (is.null(ind_s)) return(NULL)
  # a summary built before leaf_active_hi existed reads as unknown, not as a point
  if (!"leaf_active_hi" %in% names(ind_s)) ind_s$leaf_active_hi <- NA_real_
  if (!"leaf_active_min" %in% names(ind_s)) ind_s$leaf_active_min <- NA_real_
  ind_s %>% dplyr::group_by(.data$plotID) %>%
    # gu_share MUST be computed BEFORE the `greenup =` redefine below: inside one
    # summarise(), once `greenup` is reassigned to the scalar median, `.data$greenup`
    # in a later expression refers to THAT scalar (is.finite -> 0/1), not the column.
    # Order bug = every plot reading ~0% or ~1/n coverage. Keep gu_share first.
    dplyr::summarise(n_ind = dplyr::n(),
                     gu_share = sum(is.finite(.data$greenup)) / dplyr::n(),
                     greenup = round(stats::median(.data$greenup, na.rm=TRUE)),
                     # the lower-bound flag comes BEFORE the `leaf_active_hi =` and
                     # `leaf_active =` redefines and takes both medians itself from the
                     # plot's columns, so it reads no reassigned name (same gotcha as
                     # gu_share; suite lint L13)
                     leaf_active_lower_bound = {
                       hi <- round(stats::median(.data$leaf_active_hi, na.rm=TRUE))
                       la <- round(stats::median(.data$leaf_active, na.rm=TRUE))
                       if (is.finite(hi) && is.finite(la)) hi - la >= BOUND_POINT_TOL else NA },
                     leaf_active_hi = round(stats::median(.data$leaf_active_hi, na.rm=TRUE)),
                     # the proven span behind an "at least" plot value (section 7)
                     leaf_active_min = round(stats::median(.data$leaf_active_min, na.rm=TRUE)),
                     leaf_active = round(stats::median(.data$leaf_active, na.rm=TRUE)),
                     lat = stats::median(.data$lat, na.rm=TRUE), lng = stats::median(.data$lng, na.rm=TRUE), .groups="drop")
}

# ---------------------------------------------------------------------------
# Cross-site / national layer (precomputed at bundle time; the app reads the
# rolled-up tables, never every bundle). green-up DOY → colour ramp shared by
# the single-site and national maps so "earlier" reads the same on both:
# early green-up = fresh green, late = senescence amber (on-theme + intuitive).
# ---------------------------------------------------------------------------
GREENUP_RAMP <- c("#15502f","#3f8f3a","#9ccf6a","#e0b341","#d98014")
# Robust green-up colour domain: a handful of THIN-COVERAGE sites carry wild
# median_greenup values (KONA day 226 at gu_share 0.03; LAJA day 5) that, on a raw
# range(), wash every well-covered site into one flat mid-band. So clamp the colour
# domain to the 5th/95th percentile of the WELL-COVERED sites (gu_share >= floor)
# and PIN out-of-range values to the endpoints. Pass gu_share to use the coverage
# filter; omit it (legacy callers / per-plot maps) to fall back to robust quantiles
# of the values themselves. Returns a palette FUNCTION that clamps before mapping,
# so an outlier reads as "off the deep/late end", never as a fabricated NA gap.
# The robust [p5,p95] colour domain for green-up DOY, computed from well-covered
# sites only (gu_share >= floor) when a coverage vector is supplied. Returned so
# the legend, the markers, and the value-clamp all share ONE domain.
greenup_domain <- function(domain, gu_share = NULL, floor = 0.5) {
  v <- suppressWarnings(as.numeric(domain))
  base <- if (!is.null(gu_share)) {
    gs <- suppressWarnings(as.numeric(gu_share))
    well <- v[is.finite(v) & is.finite(gs) & gs >= floor]
    if (length(well) >= 3) well else v[is.finite(v)]
  } else v[is.finite(v)]
  d <- if (length(base)) stats::quantile(base, c(.05, .95), names = FALSE, na.rm = TRUE) else c(100, 200)
  if (!all(is.finite(d)) || diff(d) == 0) { m <- if (length(base)) stats::median(base, na.rm = TRUE) else 150; d <- c(m - 1, m + 1) }
  d
}
# Green-up palette on the ROBUST domain (p5/p95 of well-covered sites). A handful
# of THIN-COVERAGE sites carry wild median_greenup values (KONA day 226 at
# gu_share 0.03; LAJA day 5) that on a raw range() wash every well-covered site
# into one flat mid-band. Build the palette on the robust domain instead; callers
# clamp the values they map with gp_clamp() so an outlier pins to the deep/late
# endpoint rather than reading as a fabricated NA gap. Returns a leaflet
# colorNumeric object so addLegend() still draws a continuous legend.
greenup_pal <- function(domain, gu_share = NULL, floor = 0.5) {
  d <- greenup_domain(domain, gu_share = gu_share, floor = floor)
  pal <- leaflet::colorNumeric(GREENUP_RAMP, domain = d, na.color = "#c4c0b2")
  attr(pal, "gp_domain") <- d   # so callers can clamp values + legend ticks to it
  pal
}
# clamp a value vector to a palette's robust domain (so out-of-range outliers pin
# to the endpoint colour instead of falling outside the leaflet domain -> NA).
gp_clamp <- function(pal, x) {
  d <- attr(pal, "gp_domain"); x <- suppressWarnings(as.numeric(x))
  if (is.null(d)) return(x)
  pmin(pmax(x, d[1]), d[2])
}

# Effective VISIT CADENCE: the median gap (in days) between consecutive distinct
# visit dates within a growing season, per plant, pooled across the site. Onset is
# interval-censored to the gap between visits, so a site visited every ~7 days
# resolves onset far more tightly than one visited monthly — part of a cross-site
# onset difference can be censoring geometry, not biology (the phenology analog of
# detection probability). This is the number behind the cadence badge + the
# coarse-cadence grey on the gradient. Restricted to in-season gaps (<= 60 d) so a
# winter dormancy gap between seasons doesn't inflate it. Returns NA if a site has
# too few visits to estimate a gap.
visit_interval_days <- function(obs) {
  d <- obs[!is.na(obs$date) & is.finite(obs$year), c("individualID","year","date"), drop=FALSE]
  if (!nrow(d)) return(NA_real_)
  d <- d[!duplicated(d[c("individualID","year","date")]), , drop=FALSE]
  d <- d[order(d$individualID, d$year, d$date), , drop=FALSE]
  key <- paste(d$individualID, d$year)
  gap <- as.numeric(diff(as.Date(d$date)))
  same <- key[-1] == key[-length(key)]                 # only gaps within one plant-year
  g <- gap[same & is.finite(gap) & gap > 0 & gap <= 60] # in-season gaps only
  if (length(g) < 5) return(NA_real_)
  round(stats::median(g), 1)
}

# one row per site: the picker-map + cross-site numbers (computed in the bundler)
site_phe_summary <- function(obs, inds, meta, ind_s = NULL) {
  obs <- normalize_doy(obs)
  if (is.null(ind_s)) ind_s <- individual_summary(obs, inds)
  ko <- key_onsets(obs); sup <- site_year_support(obs, gu = ko)
  sp <- species_level_only(inds)
  # green-up bounds over supported plant-years, each species one vote
  # (greenup_bounds_species): value is the median over species of each species'
  # median per-plant green-up, hi and lo the same two medians of the first 'yes'
  # and last 'no', and value lies between them. A species votes with 3 or more
  # plants over 2 or more calendar years; "species_spread" when half or fewer
  # the voters lie within SPECIES_NEAR_DAYS of the site's day. Phase-gap plant-
  # years (section 3b) are left out. A site with too few seasons is short_record.
  taxa <- plant_taxa(obs)
  ksup <- if (!is.null(ko)) ko[ko$greenup_supported %in% TRUE & is.finite(ko$greenup) &
                                 !gap_flag(ko), , drop = FALSE] else NULL
  bnd <- greenup_bounds_species(ksup, taxa)
  short <- nrow(sup) > 0L && all(sup$greenup_reason == "short_record")
  if (short) bnd <- list(value = NA_real_, lo = NA_real_, hi = NA_real_, status = "short_record", n_plants = 0L,
                         n_species = 0L, n_species_short = 0L, value_raw = NA_real_, q1 = NA_real_, q3 = NA_real_,
                         sp_min = NA_real_, sp_max = NA_real_, near = NA_integer_, voters = character(0))
  # how far the headline moves with one year or one voting species left out
  # (section 8c; NA for none and short_record)
  gloo <- greenup_leave_one_out(ksup, taxa, bnd$voters, upper = identical(bnd$status, "upper_bound"))
  # the two rosters side by side (the same rule within each): species watched
  # before the roster change, and species added at or after it
  py <- plants_by_year(obs); change <- roster_change_year(obs, py)
  first_sp <- first_roster_species(obs, change)
  roster_lab <- function(keep) {
    if (short || is.na(change) || is.null(ksup)) return(list(label = NA_character_, n = 0L))
    b <- greenup_bounds_species(ksup[ksup$individualID %in% taxa$individualID[keep], , drop = FALSE], taxa)
    if (b$status == "none") return(list(label = NA_character_, n = 0L))
    list(label = greenup_label(b$value, b$lo, b$hi, b$status, q1 = b$q1, q3 = b$q3, n_species = b$n_species,
                               sp_min = b$sp_min, sp_max = b$sp_max), n = as.integer(b$n_species))
  }
  r1 <- roster_lab(taxa$scientificName %in% first_sp)
  r2 <- roster_lab(!is.na(taxa$scientificName) & !(taxa$scientificName %in% first_sp))
  # leaf-active summary over leaf-supported plant-years (value equals the median
  # of ind_s$leaf_active); hi is the median edge-filled span (leaf_active_hi). Only
  # plants listed in inds count (scripts/headline_rules.md section 8): the site value has always
  # come from individual_summary(), which is built on inds, and an obs plant
  # missing from inds (DSNY 00653) must not move the value, hi or edge share.
  # Green-up stays on every plant in obs (section 6).
  kleaf <- if (!is.null(ko) && "leaf_active_hi" %in% names(ko))
    ko[ko$leaf_supported %in% TRUE & is.finite(ko$leaf_active) & ko$individualID %in% inds$individualID, , drop = FALSE]
    else NULL
  lb <- leaf_bounds(kleaf)
  lloo <- leaf_leave_one_out(kleaf)
  if (short) {
    lb <- list(value = NA_real_, hi = NA_real_, min = NA_real_, status = "short_record", edge_share = NA_real_, n_plants = 0L)
    lloo <- list(loyo_lo = NA_real_, loyo_hi = NA_real_)
  }
  autumn <- attr(ko, "autumn_forms"); carry_f <- attr(ko, "carry_forms")
  tibble::tibble(
    site = meta$site, n_individuals = nrow(inds),
    n_species = dplyr::n_distinct(sp$scientificName[!is.na(sp$scientificName)]),
    n_obs = nrow(obs), n_plots = dplyr::n_distinct(inds$plotID),
    dominant_form = mode_chr(inds$growthForm),
    # NA unless the green-up summary is a point or a range (an upper bound or a
    # short record is withheld from the map, gradient and search)
    median_greenup = bnd$value,
    greenup_hi = bnd$hi, greenup_lo = bnd$lo, greenup_status = bnd$status,
    # species behind the green-up value, and the species-equal median before the
    # status rule withholds it (the yearly feed's anchor; NA for a short record)
    greenup_n_species = as.integer(bnd$n_species), greenup_species_raw = bnd$value_raw,
    # section 6 counts and the spread of the voting species' days: plants of the
    # voting species, voters resting on fewer than SUPPORT_MIN_YEARS years, the
    # quartiles, range and the number within SPECIES_NEAR_DAYS of the site's day
    greenup_n_plants = as.integer(bnd$n_plants), greenup_n_species_short = as.integer(bnd$n_species_short),
    greenup_species_q1 = bnd$q1, greenup_species_q3 = bnd$q3,
    greenup_species_min = bnd$sp_min, greenup_species_max = bnd$sp_max,
    greenup_species_near = as.integer(bnd$near),
    # section 8c: the lowest and highest anchor with one year, or one voting
    # species, left out (they gate nothing)
    greenup_loyo_lo = gloo$loyo_lo, greenup_loyo_hi = gloo$loyo_hi,
    greenup_loso_lo = gloo$loso_lo, greenup_loso_hi = gloo$loso_hi,
    # the roster change (first year with more than ROSTER_CHANGE_MIN_SPECIES
    # species watched), plants watched in a typical year (median over years), and
    # the green-up of each roster under the same species-equal rule
    roster_change_year = change,
    plants_watched_median = if (nrow(py)) as.numeric(stats::median(py$plants)) else NA_real_,
    greenup_first_roster = r1$label, greenup_first_n_species = r1$n,
    greenup_later_roster = r2$label, greenup_later_n_species = r2$n,
    median_leaf_active = lb$value,
    # leaf_active_hi: the span with unbridged edges filled to the year boundary;
    # status lower_bound when it exceeds the value by BOUND_POINT_TOL or more;
    # leaf_edge_share = share of the plant-years with an unbridged edge
    leaf_active_hi = lb$hi, leaf_active_status = lb$status, leaf_edge_share = lb$edge_share,
    # the span the visits prove (the "at least" number), the plants behind the
    # value, and the value with one year left out (sections 8 and 8c)
    leaf_active_min = lb$min, leaf_n_plants = as.integer(lb$n_plants),
    leaf_loyo_lo = lloo$loyo_lo, leaf_loyo_hi = lloo$loyo_hi,
    # green-up COVERAGE share (fraction of plants with a green-up onset in a
    # supported year). Cacti, leafless and no-leaf-bud evergreens and autumn-
    # germinating forms have none, so this flags when median_greenup rests on a
    # subset of the roster. Carried to site_index for the coverage badge.
    gu_share = if (!is.null(ind_s)) round(greenup_coverage(ind_s), 3) else NA_real_,
    # median in-season visit interval (days). Cross-site onset comparisons aren't
    # cadence-controlled, so a coarse-cadence site's onset carries wide censoring
    # uncertainty; carried to site_index for the cadence badge + gradient footnote.
    median_visit_interval = visit_interval_days(obs),
    # left-censoring share of supported plant-year green-up onsets, the Young-
    # leaves fallback share, the growth forms dropped as autumn-germinating, and
    # how many site-years passed the support gate (the n behind every median).
    greenup_lc_share = greenup_lc_share(ko),
    greenup_fallback_share = greenup_fallback_share(ind_s),
    # share of the site's scored rows (yes, no or uncertain; all years and
    # phenophases) recorded 'uncertain', which every onset and share ignores.
    # Kept unrounded (iris): the app discloses it at >= 0.10 on the raw value.
    # Computed on the obs received (the rebuild de-duplicates obs first).
    uncertain_share = { n_sc <- sum(obs$status %in% c("yes", "no", "uncertain"))
                        if (n_sc) sum(obs$status %in% "uncertain") / n_sc else NA_real_ },
    greenup_autumn_forms = if (length(autumn)) paste(autumn, collapse = "; ") else NA_character_,
    greenup_carry_forms = if (length(carry_f)) paste(carry_f, collapse = "; ") else NA_character_,
    # share of the supported green-up plant-years whose value is the next flush
    # after leaves carried over from December (see CARRYOVER_GAP)
    greenup_carry_share = if (!is.null(ksup) && nrow(ksup)) round(mean(ksup$carryover %in% TRUE), 3) else NA_real_,
    n_supported_years = sum(sup$greenup_supported),
    n_leaf_supported_years = sum(sup$leaf_supported),
    n_years_watched = nrow(sup),
    year_min = suppressWarnings(min(obs$year, na.rm=TRUE)),
    year_max = suppressWarnings(max(obs$year, na.rm=TRUE)),
    lat = meta$lat, lng = meta$lng)
}

# within-species latitude gradient: the CONFOUND-CONTROLLED read of the cross-
# site gradient. The network slope (median_greenup ~ lat) pools different species
# mixes at every site; holding ONE widespread species constant removes that
# confound. On the 2026-10-21 bundles red maple (Acer rubrum, 8 sites with at
# least 3 seasons; SCBI's single season is dropped) gives green-up +4.33 d per
# degree N (95% CI 1.91 to 6.76, R2 0.76, rho 0.87). For leaf-active its two
# northernmost sites, TREE and UNDE, are lower bounds and are left out (bound =
# "leaf_active_lower_bound"): 6 sites, -8.47 days per degree N (-15.56 to -1.37),
# rho -0.83 (-0.99 to 0.13). With them the fit read -8.25 (-11.99 to -4.51).
# Reads the precomputed national_onsets table (one row per site x species) for one
# value column (greenup, or leaf_active with years = "leaf_n_years"). Rows whose
# value or lat is not finite, or with fewer than min_years supported years behind
# the value, are dropped BEFORE the species is chosen, so a species cannot win on
# sites that rest on one or two seasons. So are rows whose `bound` column is TRUE
# (a value that is only a floor cannot anchor a slope). The species with the most remaining sites
# (at least min_sites; ties to the first in radix order) is fitted value ~ lat with
# base lm (slope, t CI, R2, p), plus Spearman's rho with a Fisher z interval using
# the Bonett-Wright variance (NA at perfect ranks, where atanh is infinite).
# n_excluded_short and excluded_sites name the chosen species' rows the year floor
# dropped; n_excluded_bound and excluded_bound_sites those the bound flag dropped. NULL when a needed column is missing, when no species qualifies, or when
# a site appears twice within the chosen species (a growth-form split that would
# double-count the site). The site column is optional; without it the duplicate
# check and excluded_sites are skipped.
within_species_gradient <- function(national_onsets, value = "greenup", years = "n_years",
                                    min_sites = 6, min_years = SUPPORT_MIN_YEARS, bound = NULL) {
  no <- national_onsets
  if (is.null(no) || !nrow(no) || !all(c("scientificName", value, years, "lat") %in% names(no))) return(NULL)
  v <- suppressWarnings(as.numeric(no[[value]])); ny <- suppressWarnings(as.numeric(no[[years]]))
  has_site <- "site" %in% names(no)
  ok_val <- is.finite(v) & is.finite(no$lat) & !is.na(no$scientificName)
  # a named bound column that is absent fails closed: no fit, not a fit through bounds
  if (!is.null(bound) && !(bound %in% names(no))) return(NULL)
  is_bound <- if (!is.null(bound)) no[[bound]] %in% TRUE else rep(FALSE, nrow(no))
  enough <- !is.na(ny) & ny >= min_years
  keep <- ok_val & enough & !is_bound
  if (!any(keep)) return(NULL)
  sp_all <- as.character(no$scientificName[keep])
  tab <- table(factor(sp_all, levels = sort(unique(sp_all), method = "radix")))
  if (max(tab) < min_sites) return(NULL)
  sp <- names(tab)[which.max(tab)]   # first maximum in radix order wins a tie
  in_sp <- no$scientificName %in% sp
  if (has_site && anyDuplicated(as.character(no$site[in_sp]))) return(NULL)
  short <- in_sp & ok_val & !enough
  bounded <- in_sp & ok_val & enough & is_bound
  excluded <- if (has_site) sort(unique(as.character(no$site[short])), method = "radix") else character(0)
  excluded_bound <- if (has_site) sort(unique(as.character(no$site[bounded])), method = "radix") else character(0)
  d <- data.frame(value = v[in_sp & keep], lat = no$lat[in_sp & keep])
  if (nrow(d) < 3 || diff(range(d$lat)) == 0) return(NULL)
  fit <- stats::lm(value ~ lat, data = d); co <- summary(fit)$coefficients
  if (nrow(co) < 2) return(NULL)
  slope <- co[2,1]; se <- co[2,2]; df <- nrow(d) - 2
  tcrit <- stats::qt(0.975, df = df)
  n <- nrow(d)
  rho <- stats::cor(d$lat, d$value, method = "spearman")
  rho_ci <- if (is.finite(rho) && abs(rho) <= 1 - 1e-9 && n > 3) {
    z <- atanh(rho); zse <- sqrt((1 + rho^2 / 2) / (n - 3)); q <- stats::qnorm(0.975)
    c(tanh(z - q * zse), tanh(z + q * zse)) } else c(NA_real_, NA_real_)
  list(species = sp, n_sites = n, slope = slope,
       lo = slope - tcrit*se, hi = slope + tcrit*se,
       r2 = summary(fit)$r.squared, p = co[2,4],
       rho = rho, rho_lo = rho_ci[1], rho_hi = rho_ci[2],
       n_excluded_short = sum(short), excluded_sites = excluded,
       n_excluded_bound = sum(bounded), excluded_bound_sites = excluded_bound)
}

# one row per (site × species-level taxon) with ≥3 individuals: feeds the
# same-species-across-sites cross-site comparison (computed in the bundler).
# greenup is the two-stage median of the plant-year midpoints (NA unless a point
# or a range); greenup_hi is the median first 'yes', greenup_lo the median last
# 'no' (NA when censoring leaves it open), and greenup lies between them.
site_species_onsets <- function(obs, inds, meta) {
  ko <- key_onsets(obs); if (is.null(ko)) return(NULL)
  ko_leaf <- ko[ko$leaf_supported %in% TRUE & is.finite(ko$leaf_active), , drop = FALSE]
  spmap <- inds[, c("individualID","scientificName","growthForm","is_species"), drop=FALSE]
  # flowering and leaf-active are two-stage too (per plant over ALL its supported
  # years, then across plants), not pooled over only the plant-years that also
  # had a green-up: the within-species leaf-active gradient reads these values
  per_plant <- ko %>% dplyr::group_by(.data$individualID) %>%
    dplyr::summarise(fl = suppressWarnings(stats::median(.data$flower[.data$greenup_supported], na.rm = TRUE)),
                     la = suppressWarnings(stats::median(.data$leaf_active[.data$leaf_supported], na.rm = TRUE)),
                     la_hi = suppressWarnings(stats::median(.data$leaf_active_hi[.data$leaf_supported], na.rm = TRUE)),
                     la_min = suppressWarnings(stats::median(.data$leaf_active_min[.data$leaf_supported], na.rm = TRUE)),
                     .groups = "drop")
  # supported site-years only; phase-gap plant-years (section 3b) are left out
  ko <- ko[ko$greenup_supported %in% TRUE & !gap_flag(ko), , drop = FALSE]
  d <- dplyr::left_join(ko, spmap, by = "individualID")
  d <- d[d$is_species %in% TRUE & !is.na(d$scientificName) & is.finite(d$greenup), , drop=FALSE]
  if (!nrow(d)) return(NULL)
  key <- paste(d$scientificName, d$growthForm, sep = "\r")
  out <- dplyr::bind_rows(lapply(split(seq_len(nrow(d)), key), function(rows) {
    g <- d[rows, , drop = FALSE]
    b <- greenup_bounds(g)   # same two-stage bounds and labels as the site summary
    tibble::tibble(scientificName = g$scientificName[1], growthForm = g$growthForm[1],
                   n_ind = dplyr::n_distinct(g$individualID),
                   greenup = b$value, greenup_hi = b$hi, greenup_lo = b$lo, greenup_status = b$status,
                   lc_share = round(mean(g$left_censored %in% TRUE), 3),
                   flower = { v <- per_plant$fl[per_plant$individualID %in% g$individualID]
                              v <- v[is.finite(v)]; if (length(v)) round(stats::median(v)) else NA_real_ },
                   leaf_active = { v <- per_plant$la[per_plant$individualID %in% g$individualID]
                                   v <- v[is.finite(v)]; if (length(v)) round(stats::median(v)) else NA_real_ },
                   # same plants as leaf_active (a finite la); the edge share is over
                   # their supported plant-years with a finite leaf_active
                   leaf_active_hi = { pp <- per_plant[per_plant$individualID %in% g$individualID & is.finite(per_plant$la), ]
                                      if (nrow(pp)) round(stats::median(pp$la_hi)) else NA_real_ },
                   # the proven span over the same plants (section 10)
                   leaf_active_min = { pp <- per_plant[per_plant$individualID %in% g$individualID & is.finite(per_plant$la), ]
                                       v <- pp$la_min[is.finite(pp$la_min)]
                                       if (length(v)) round(stats::median(v)) else NA_real_ },
                   leaf_edge_share = { r <- ko_leaf[ko_leaf$individualID %in% g$individualID, , drop = FALSE]
                                       if (nrow(r)) round(mean(r$leaf_edge_start %in% TRUE | r$leaf_edge_end %in% TRUE), 3)
                                       else NA_real_ })
  }))
  out$leaf_active_lower_bound <- ifelse(is.na(out$leaf_active), NA,
                                        out$leaf_active_hi - out$leaf_active >= BOUND_POINT_TOL)
  # years behind each value (scripts/headline_rules.md section 10), the floor the gradient applies:
  # n_years = distinct supported green-up years among the group's rows;
  # leaf_n_years = distinct leaf-supported years with a leaf row for any of its plants
  yrs <- lapply(split(seq_len(nrow(d)), key), function(rows) {
    ids <- unique(d$individualID[rows])
    c(n_years = length(unique(d$year[rows])),
      leaf_n_years = length(unique(ko_leaf$year[ko_leaf$individualID %in% ids]))) })
  # (split() orders groups exactly as for `out` above, so rows align)
  out$n_years <- as.integer(vapply(yrs, `[[`, 0, "n_years"))
  out$leaf_n_years <- as.integer(vapply(yrs, `[[`, 0, "leaf_n_years"))
  out <- out[out$n_ind >= 3, , drop = FALSE]
  if (!nrow(out)) return(NULL)
  # C-locale (radix) order, like dplyr's grouping, so bytes match across platforms
  out <- out[order(out$scientificName, out$growthForm, method = "radix"), , drop = FALSE]
  out$site <- meta$site; out$lat <- meta$lat; out$lng <- meta$lng
  out
}

# ---------------------------------------------------------------------------
# The yearly feed for the Atlas (scripts/build_annual_signals.R, contract
# "neon-annual-signals-v1"): one green-up value per site and year that a change
# in which species were watched cannot move. For each species with at least
# ANNUAL_SPECIES_MIN_YEARS usable years (supported years with at least 3 plants
# with a bud-break onset that was not already underway at the first visit), its
# yearly median minus its own median over those years; the year's value is the
# median of those differences over species, plus the site's typical day
# (greenup_bounds_species()$value_raw). A year needs at least ANNUAL_MIN_PLANTS
# plants across at least ANNUAL_MIN_SPECIES species; otherwise its value is NA
# and the row is thin. A year PR 14's visit gate leaves out keeps its value and
# is thin with the reason. effort = visit dates January to June.
# ---------------------------------------------------------------------------
ANNUAL_MIN_PLANTS <- 6L
ANNUAL_MIN_SPECIES <- 2L
ANNUAL_SPECIES_MIN_YEARS <- 3L
ANNUAL_SPECIES_YEAR_MIN_PLANTS <- 3L
annual_greenup_index <- function(site, obs, typical) {
  obs <- normalize_doy(obs)
  for (cc in c("phenophaseName", "status", "growthForm"))
    if (cc %in% names(obs)) obs[[cc]] <- as.character(obs[[cc]])
  eff <- sampling_effort_by_year(obs)
  empty <- data.frame(site = character(), year = integer(), signal = character(), value = numeric(),
                      unit = character(), effort = numeric(), effort_unit = character(), thin = logical(),
                      note = character(), stringsAsFactors = FALSE)
  if (!nrow(eff)) return(empty)
  g <- greenup_onsets(obs)
  sup <- site_year_support(obs, gu = g)
  reason_txt <- c(low_effort = "visited less than usual: the median plant's visited weeks fell under 75% of the site's typical count",
                  late_start = "scoring began more than 30 days late, after green-up was underway",
                  short_record = "fewer than three seasons monitored here, so the visit schedule cannot be checked")
  ok_years <- sup$year[sup$greenup_supported]
  per_year <- data.frame(year = eff$year, n_plants = 0L, n_species = 0L, d = NA_real_)
  if (!is.null(g) && nrow(g)) {
    taxa <- plant_taxa(obs)
    k <- g[g$greenup_source %in% "bud-break" & !(g$left_censored %in% TRUE) & is.finite(g$greenup), , drop = FALSE]
    k$sp <- taxa$scientificName[match(k$individualID, taxa$individualID)]
    k <- k[!is.na(k$sp) & nzchar(k$sp), , drop = FALSE]
    if (nrow(k)) {
      sy <- k %>% dplyr::group_by(.data$sp, .data$year) %>%
        dplyr::summarise(m = stats::median(.data$greenup), n = dplyr::n_distinct(.data$individualID), .groups = "drop")
      sy <- sy[sy$n >= ANNUAL_SPECIES_YEAR_MIN_PLANTS, , drop = FALSE]
      ref <- sy[sy$year %in% ok_years, , drop = FALSE] %>% dplyr::group_by(.data$sp) %>%
        dplyr::summarise(ny = dplyr::n(), ref = stats::median(.data$m), .groups = "drop")
      ref <- ref[ref$ny >= ANNUAL_SPECIES_MIN_YEARS, , drop = FALSE]
      sy <- dplyr::inner_join(sy, ref, by = "sp")
      if (nrow(sy)) {
        sy$diff <- sy$m - sy$ref
        yr <- sy %>% dplyr::group_by(.data$year) %>%
          dplyr::summarise(n_plants = sum(.data$n), n_species = dplyr::n(), d = stats::median(.data$diff), .groups = "drop")
        i <- match(per_year$year, yr$year)
        per_year$n_plants <- ifelse(is.na(i), 0L, yr$n_plants[i])
        per_year$n_species <- ifelse(is.na(i), 0L, yr$n_species[i])
        per_year$d <- yr$d[i]
      }
    }
  }
  enough <- per_year$n_plants >= ANNUAL_MIN_PLANTS & per_year$n_species >= ANNUAL_MIN_SPECIES & is.finite(per_year$d)
  value <- ifelse(enough & is.finite(typical), typical + per_year$d, NA_real_)
  gate <- sup$greenup_reason[match(per_year$year, sup$year)]
  gate[is.na(gate)] <- "supported"
  notes <- vapply(seq_len(nrow(per_year)), function(i) {
    parts <- c(if (gate[i] != "supported") reason_txt[[gate[i]]],
               if (!enough[i]) sprintf("fewer than %d plants across %d species with a green-up comparable with the species' own other years",
                                       ANNUAL_MIN_PLANTS, ANNUAL_MIN_SPECIES)
               else if (!is.finite(typical)) "no typical green-up day at this site to anchor the index")
    if (length(parts)) paste(parts, collapse = "; ") else ""
  }, character(1))
  data.frame(site = as.character(site), year = as.integer(per_year$year), signal = "greenup_doy",
             value = as.numeric(value), unit = "day of year", effort = as.numeric(eff$visit_dates_jan_jun),
             effort_unit = "visit dates from January to June", thin = nzchar(notes), note = notes,
             stringsAsFactors = FALSE)
}

# Where to put each point's text label so labels of close points do not sit on
# top of each other. x and y are the plotted values; a label is about `w` of the
# x range wide and `h` of the y range tall. Each point takes the first of top,
# bottom, right, left whose label box clears every label already placed and
# every other point; with no clear side it keeps the one with the least overlap.
label_positions <- function(x, y, w = 0.13, h = 0.09) {
  n <- length(x); if (!n) return(character(0))
  nx <- (x - min(x)) / max(diff(range(x)), 1e-9); ny <- (y - min(y)) / max(diff(range(y)), 1e-9)
  side <- c("top center", "bottom center", "middle right", "middle left")
  off <- list(c(0, h), c(0, -h), c(w / 2 + 0.03, 0), c(-w / 2 - 0.03, 0))
  # a label's text is a little shorter than the step that lifts it off its point
  th <- 0.8 * h
  hit <- function(cx, cy, bx, by, bw = w, bh = th) abs(cx - bx) < (w + bw) / 2 & abs(cy - by) < (th + bh) / 2
  out <- character(n); lx <- ly <- rep(NA_real_, n)
  for (i in order(-ny, nx)) {
    cost <- vapply(seq_along(side), function(k) {
      cx <- nx[i] + off[[k]][1]; cy <- ny[i] + off[[k]][2]
      placed <- which(!is.na(lx))
      sum(hit(cx, cy, lx[placed], ly[placed])) + sum(hit(cx, cy, nx[-i], ny[-i], 0.03, 0.05)) +
        (cx < -0.02 || cx > 1.02) + 0.01 * (k - 1)
    }, numeric(1))
    k <- which.min(cost); out[i] <- side[k]; lx[i] <- nx[i] + off[[k]][1]; ly[i] <- ny[i] + off[[k]][2]
  }
  out
}
