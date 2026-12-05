# ===========================================================================
# NEON Plant Phenology Explorer — sampling_notes.R
# One source of truth for how NEON sampled each site: the "How this site was
# sampled" view, the marks on charts with years on an axis, the PDF report and
# the sampling_notes.csv in every download zip all read SAMPLING_NOTES.
#
# Every row is measured in the committed bundles or documented by NEON (the
# product's change log and user guide vG, both linked from the data product
# page). A row from memory does not go in. Columns:
#   site          a site code, or "all"
#   start, end    dates; end NA for a change that persists
#   kind          design | gap | site | method
#   label         at most 40 characters (chart marks)
#   text          one sentence, at most 30 words
#   source_label  where it comes from
#   source_url    a public link ("" for a value measured only in this app's data)
# The roster rows were measured from the RELEASE-2026 bundles on 2026-12-04:
# roster_change_year() gives the year (first year with more than 5 species
# watched), and scripts/test_helpers.R checks every one against the bundle.
# ===========================================================================

NEON_PRODUCT_URL <- "https://data.neonscience.org/data-products/DP1.10055.001"
SRC_LOG <- "NEON change log, DP1.10055.001"
SRC_UG <- "NEON user guide vG, section 3.2 and Table 1"
SRC_MEASURED <- "Measured in this app's data"

# Measured roster change per site: the change year and species that year; the
# first-roster year with the most plants (base) with its plants and species; the
# last year with its plants and species; plants watched in both base and last.
.roster <- data.frame(matrix(c(
  "ABBY", 2021, 20, 2017, 99, 3, 2024, 110, 21, 15,
  "BARR", 2022, 12, 2021, 100, 3, 2024, 110, 12, 39,
  "BART", 2021, 19, 2016, 123, 4, 2024, 108, 19, 15,
  "BLAN", 2021, 20, 2019, 111, 3, 2024, 124, 20, 19,
  "BONA", 2022, 20, 2020, 102, 5, 2024, 110, 20, 24,
  "CLBJ", 2022, 20, 2018, 112, 4, 2024, 118, 20, 12,
  "CPER", 2021, 21, 2017, 106, 3, 2024, 114, 20, 10,
  "DEJU", 2021, 23, 2020, 99, 4, 2024, 109, 20, 22,
  "DELA", 2019, 7, 2016, 90, 3, 2024, 113, 20, 13,
  "DSNY", 2021, 20, 2017, 129, 3, 2024, 119, 20, 5,
  "GRSM", 2021, 20, 2017, 112, 3, 2024, 108, 21, 20,
  "GUAN", 2021, 20, 2020, 97, 4, 2024, 106, 20, 21,
  "HARV", 2021, 20, 2020, 100, 3, 2024, 112, 20, 18,
  "HEAL", 2021, 20, 2020, 99, 3, 2024, 112, 20, 24,
  "JERC", 2021, 21, 2019, 101, 3, 2024, 108, 20, 16,
  "JORN", 2022, 15, 2016, 120, 3, 2024, 109, 15, 21,
  "KONZ", 2021, 20, 2019, 101, 3, 2024, 109, 20, 23,
  "LAJA", 2021, 16, 2020, 102, 3, 2024, 115, 15, 16,
  "LENO", 2021, 20, 2019, 99, 3, 2024, 107, 20, 21,
  "MLBS", 2022, 20, 2019, 92, 3, 2024, 100, 20, 14,
  "MOAB", 2022, 12, 2021, 113, 3, 2024, 105, 11, 48,
  "NIWO", 2021, 22, 2017, 105, 3, 2024, 109, 20, 23,
  "NOGP", 2022, 20, 2017, 105, 3, 2024, 109, 20, 21,
  "OAES", 2022, 20, 2021, 114, 3, 2024, 130, 20, 20,
  "ONAQ", 2022, 11, 2019, 104, 3, 2024, 93, 8, 49,
  "ORNL", 2021, 20, 2018, 97, 5, 2024, 107, 20, 20,
  "OSBS", 2021, 21, 2019, 118, 3, 2024, 114, 20, 15,
  "RMNP", 2022, 20, 2019, 99, 4, 2024, 109, 20, 23,
  "SCBI", 2021, 21, 2017, 108, 3, 2024, 117, 20, 15,
  "SERC", 2021, 20, 2019, 100, 3, 2024, 119, 20, 19,
  "SJER", 2022, 20, 2017, 102, 4, 2024, 103, 20, 15,
  "SOAP", 2023, 20, 2019, 127, 4, 2024, 107, 20, 5,
  "SRER", 2021, 20, 2017, 109, 3, 2024, 112, 20, 21,
  "TALL", 2021, 20, 2019, 95, 4, 2024, 105, 20, 19,
  "TOOL", 2022, 20, 2018, 93, 3, 2024, 110, 20, 12,
  "TREE", 2023, 20, 2019, 96, 3, 2024, 106, 20, 20,
  "UKFS", 2021, 22, 2018, 101, 3, 2024, 111, 20, 17,
  "UNDE", 2022, 20, 2019, 76, 3, 2024, 106, 20, 18,
  "WOOD", 2022, 20, 2020, 119, 3, 2024, 109, 20, 23,
  "WREF", 2023, 19, 2022, 97, 3, 2024, 106, 20, 21,
  "YELL", 2023, 17, 2020, 106, 3, 2024, 117, 21, 22),
  ncol = 10, byrow = TRUE), stringsAsFactors = FALSE)
names(.roster) <- c("site", "change", "sp_change", "base", "p0", "s0", "last", "p1", "s1", "kept")
for (.c in names(.roster)[-1]) .roster[[.c]] <- as.integer(.roster[[.c]])
rm(.c)

.roster_rows <- data.frame(
  site = .roster$site,
  start = as.Date(sprintf("%d-01-01", .roster$change)), end = as.Date(NA),
  kind = "design",
  label = sprintf("%d species from %d", .roster$sp_change, .roster$change),
  text = ifelse(.roster$site == "DELA",
    "NEON widened the roster here from 3 species with about 30 plants each to 7 species in 2019 and 20 in 2021; 13 of 90 plants from 2016 remain.",
    sprintf("From %d NEON watched %d species with about %d plants each, instead of %d with about %d; %d of the %d plants watched in %d were still watched in %d.",
            .roster$change, .roster$s1, as.integer(round(.roster$p1 / .roster$s1)), .roster$s0,
            as.integer(round(.roster$p0 / .roster$s0)), .roster$kept, .roster$p0, .roster$base, .roster$last)),
  source_label = paste0(SRC_UG, "; year and counts measured here"),
  source_url = NEON_PRODUCT_URL, stringsAsFactors = FALSE)

# 2023: spring and fall visits cut to once a week (change log issued Aug 2024).
# Spring gap = median days between a plant's consecutive visits in March to June,
# before 2023 (2020 left out) and from 2023, measured here.
.weekly <- data.frame(site = c("BART", "TREE", "NOGP", "RMNP", "TEAK", "BARR", "DEJU", "HEAL", "GRSM", "MLBS"),
                      before = c(4, 3.5, 3, 3, 6, 2, 2.5, 2.8, 4, 4.5), after = c(7, 5.5, 7, 7, 7.5, 7, 7, 7, 7, 6.8),
                      logged = c(rep(TRUE, 8), FALSE, FALSE), stringsAsFactors = FALSE)
.weekly_rows <- data.frame(
  site = .weekly$site, start = as.Date("2023-01-01"), end = as.Date(NA), kind = "design",
  label = "Weekly spring visits from 2023",
  text = ifelse(.weekly$logged,
    sprintf("NEON cut spring and fall visits here to once a week from 2023; the usual gap between spring visits went from %s to %s days.",
            as.character(.weekly$before), as.character(.weekly$after)),
    sprintf("Spring visits here moved to about weekly in 2023 (usual gap %s to %s days, measured); NEON's 2024 log of this change does not list this site.",
            as.character(.weekly$before), as.character(.weekly$after))),
  source_label = ifelse(.weekly$logged, paste0(SRC_LOG, ", issued Aug 2024"), SRC_MEASURED),
  source_url = ifelse(.weekly$logged, NEON_PRODUCT_URL, ""), stringsAsFactors = FALSE)

# Year-round visits (user guide Table 1, Phase II schedule), where the bundle
# shows it: visit dates in December to February per year, median before and after.
.yr <- data.frame(site = c("ABBY", "BLAN", "SCBI", "SERC", "UKFS", "LENO", "WREF"),
                  year = c(2021L, 2021L, 2021L, 2021L, 2021L, 2021L, 2023L),
                  before = c(2, 5, 0, 1, 1, 4, 0), after = c(10.5, 12, 12, 11.5, 10, 7.5, 6), stringsAsFactors = FALSE)
.yr_rows <- data.frame(
  site = .yr$site, start = as.Date(sprintf("%d-01-01", .yr$year)), end = as.Date(NA), kind = "design",
  label = sprintf("Year-round visits from %d", .yr$year),
  text = sprintf("NEON moved this site to year-round visits in %d: December to February visit dates went from %s to %s a year, so earlier winters were mostly unwatched.",
                 .yr$year, as.character(round(.yr$before)), as.character(round(.yr$after))),
  source_label = paste0("NEON user guide vG, Table 1; visits measured here"),
  source_url = NEON_PRODUCT_URL, stringsAsFactors = FALSE)

# Sites NEON began before 2016 (user guide Table 1); the fetch starts in 2016.
.early <- data.frame(site = c("HARV", "DSNY", "OSBS", "CPER", "BART", "SCBI", "JERC", "UNDE", "ORNL", "TALL",
                              "WOOD", "ONAQ", "BLAN", "SERC", "GUAN", "TREE", "KONZ", "UKFS", "GRSM", "DELA",
                              "OAES", "MOAB", "NIWO", "JORN", "HEAL"),
                     first = c(2013L, 2013L, 2013L, 2013L, 2014L, 2014L, 2014L, 2014L, 2014L, 2014L,
                               2014L, 2014L, 2015L, 2015L, 2015L, 2015L, 2015L, 2015L, 2015L, 2015L,
                               2015L, 2015L, 2015L, 2015L, 2015L), stringsAsFactors = FALSE)
.early_rows <- data.frame(
  site = .early$site, start = as.Date(sprintf("%d-01-01", .early$first)), end = as.Date("2015-12-31"),
  kind = "method", label = "Records before 2016 not loaded",
  text = sprintf("NEON began phenology here in %d; this app loads records from 2016 on, so %s not shown.",
                 .early$first, ifelse(.early$first == 2015L, "2015 is", sprintf("%d to 2015 are", .early$first))),
  source_label = "NEON user guide vG, Table 1; this app's fetch starts in 2016",
  source_url = NEON_PRODUCT_URL, stringsAsFactors = FALSE)

.one <- function(site, start, end, kind, label, text, source_label, source_url = NEON_PRODUCT_URL)
  data.frame(site = site, start = as.Date(start), end = as.Date(end), kind = kind, label = label, text = text,
             source_label = source_label, source_url = source_url, stringsAsFactors = FALSE)

.other_rows <- rbind(
  .one("all", "2020-03-23", "2021-12-31", "gap", "COVID: fewer visits",
       "COVID-19 safety measures reduced or cancelled NEON field visits from March 2020 through 2021; most sites had few spring visits in 2020.",
       paste0(SRC_LOG, ", issued Nov 2020")),
  .one("TOOL", "2020-03-23", "2022-12-31", "gap", "Quarantine: fewer visits",
       "A COVID-19 quarantine at Toolik Field Station kept NEON from completing its planned visits in 2020 to 2022.",
       paste0(SRC_LOG, ", issued Sep 2022")),
  .one("YELL", "2022-06-12", "2022-10-31", "gap", "Flood: no visits Jun to Oct",
       "Flooding closed the roads into Yellowstone in June 2022; NEON made no visits until the roads reopened at the end of October.",
       paste0(SRC_LOG, ", issued Sep 2022")),
  .one("SOAP", "2024-01-01", "2024-12-31", "gap", "Phenocam plot not observed",
       "NEON could not observe the phenocam plot here in 2024; new plants were tagged for 2025.",
       paste0(SRC_LOG, ", issued Feb 2025")),
  do.call(rbind, lapply(c("TOOL", "BONA", "DEJU", "HEAL"), function(s)
    .one(s, "2022-01-01", NA, "method", "Berry fruits scored from 2022",
         "Alaska sites began scoring Fruits and Ripe fruits on berry species in 2022; earlier years have no berry fruit records.",
         paste0(SRC_LOG, ", issued Nov 2022")))),
  .one("all", "2024-01-01", NA, "method", "Fruits optional from 2024",
       "From 2024 scoring Fruits and Ripe fruits is optional at every site, at the field staff's discretion, so fruit records before and after are not comparable.",
       "NEON user guide vG, section 3.3.3"),
  do.call(rbind, lapply(c("STEI", "KONA", "DCFS", "STER"), function(s)
    .one(s, "2018-01-01", NA, "site", "Discontinued after 2017",
         if (s %in% c("KONA", "STER"))
           "NEON stopped phenology here after 2017: this is an active farm whose crops changed between years. With under three seasons the app shows no green-up."
         else "NEON stopped phenology here after 2017 because a similar NEON site is nearby. With under three seasons the app shows no green-up or trend.",
         paste0(SRC_LOG, ", issued Aug 2024")))),
  .one("all", "2026-01-01", NA, "site", "Core sites only from 2026",
       "From 2026 NEON observes plant phenology only at its core sites, so gradient sites add no years after 2025.",
       paste0(SRC_LOG, ", issued Jan 2026")),
  .one("DELA", "2025-12-31", NA, "site", "Observations ended Dec 2025",
       "NEON ended field observations at Dead Lake on December 31, 2025, at the site host's request.",
       paste0(SRC_LOG, ", issued Jan 2026")))

SAMPLING_NOTES <- rbind(.roster_rows, .weekly_rows, .yr_rows, .early_rows, .other_rows)
SAMPLING_NOTES <- SAMPLING_NOTES[order(SAMPLING_NOTES$site, SAMPLING_NOTES$start, SAMPLING_NOTES$label,
                                       method = "radix"), , drop = FALSE]
rownames(SAMPLING_NOTES) <- NULL
rm(.roster, .roster_rows, .weekly, .weekly_rows, .yr, .yr_rows, .early, .early_rows, .one, .other_rows)

SAMPLING_NOTE_KINDS <- c("design", "gap", "site", "method")
# the four sites NEON dropped after 2017; left out of every cross-site fit and ranking
DISCONTINUED_SITES <- sort(SAMPLING_NOTES$site[SAMPLING_NOTES$label == "Discontinued after 2017"], method = "radix")

# This site's notes and the network-wide ones, in date order.
sampling_notes_for <- function(site) {
  site <- as.character(site %||% "")
  n <- SAMPLING_NOTES[SAMPLING_NOTES$site %in% c(site, "all"), , drop = FALSE]
  n[order(n$start, n$site == "all", n$label, method = "radix"), , drop = FALSE]
}
# The roster-change year from the notes (NA where the site has none).
roster_note_year <- function(site) {
  n <- SAMPLING_NOTES[SAMPLING_NOTES$site %in% site & SAMPLING_NOTES$kind == "design" &
                        grepl(" species from ", SAMPLING_NOTES$label, fixed = TRUE), , drop = FALSE]
  if (nrow(n)) as.integer(format(min(n$start), "%Y")) else NA_integer_
}
# The year spring visits moved to weekly (NA where they did not).
weekly_note_year <- function(site) {
  n <- SAMPLING_NOTES[SAMPLING_NOTES$site %in% site & SAMPLING_NOTES$label == "Weekly spring visits from 2023", , drop = FALSE]
  if (nrow(n)) as.integer(format(min(n$start), "%Y")) else NA_integer_
}
# When a note applies, in words: "May 2017", "2020 to 2021", "from 2023".
note_when <- function(start, end) {
  s <- as.Date(start); e <- as.Date(end)
  fmt <- function(d) if (format(d, "%m-%d") == "01-01") format(d, "%Y") else format(d, "%b %Y")
  fmt_end <- function(d) if (format(d, "%m-%d") == "12-31") format(d, "%Y") else format(d, "%b %Y")
  vapply(seq_along(s), function(i) {
    if (is.na(e[i])) return(sprintf("from %s", fmt(s[i])))
    a <- fmt(s[i]); b <- fmt_end(e[i])
    if (identical(a, b)) a else sprintf("%s to %s", a, b)
  }, character(1))
}

# Marks for a chart with years on its axis. lines: the roster change, drawn
# between the last first-roster year and the change year. bands: the years a gap
# note covers that this site's own visits show as reduced (PR 14's support gate
# marks them low_effort for green-up or leaf metrics). Each carries the note's
# one sentence for the hover.
sampling_marks <- function(site, years = NULL, support = NULL) {
  n <- sampling_notes_for(site)
  rc <- n[n$kind == "design" & grepl(" species from ", n$label, fixed = TRUE), , drop = FALSE]
  lines <- data.frame(x = as.integer(format(rc$start, "%Y")) - 0.5, label = rc$label, text = rc$text,
                      stringsAsFactors = FALSE)
  low <- if (!is.null(support) && nrow(support) && all(c("year", "greenup_reason", "leaf_reason") %in% names(support)))
    support$year[support$greenup_reason %in% "low_effort" | support$leaf_reason %in% "low_effort"] else integer(0)
  gp <- n[n$kind == "gap", , drop = FALSE]
  bands <- do.call(rbind, lapply(seq_len(nrow(gp)), function(i) {
    ys <- seq(as.integer(format(gp$start[i], "%Y")), as.integer(format(gp$end[i], "%Y")))
    ys <- intersect(ys, low)
    if (!length(ys)) return(NULL)
    data.frame(year = ys, label = sprintf("%d: %s", ys, gp$label[i]), text = gp$text[i], stringsAsFactors = FALSE)
  }))
  if (is.null(bands)) bands <- data.frame(year = integer(), label = character(), text = character())
  bands <- bands[!duplicated(bands$year), , drop = FALSE]
  if (!is.null(years) && length(years)) {
    r <- range(years)
    lines <- lines[lines$x > r[1] & lines$x < r[2], , drop = FALSE]
    bands <- bands[bands$year >= r[1] & bands$year <= r[2], , drop = FALSE]
  }
  list(lines = lines, bands = bands)
}
# plotly shapes and annotations for sampling_marks(): a thin dashed line with its
# label at the top, a light band with its label at the bottom; the hover on each
# label gives the note's sentence.
sampling_plotly_marks <- function(marks, muted = "#7d8a82", dark = FALSE) {
  band_fill <- if (dark) "rgba(200,210,220,0.10)" else "rgba(120,130,125,0.12)"
  shapes <- c(
    lapply(seq_len(nrow(marks$bands)), function(i) list(type = "rect", xref = "x", yref = "paper",
      x0 = marks$bands$year[i] - 0.5, x1 = marks$bands$year[i] + 0.5, y0 = 0, y1 = 1,
      fillcolor = band_fill, line = list(width = 0), layer = "below")),
    lapply(seq_len(nrow(marks$lines)), function(i) list(type = "line", xref = "x", yref = "paper",
      x0 = marks$lines$x[i], x1 = marks$lines$x[i], y0 = 0, y1 = 1,
      line = list(color = muted, width = 1, dash = "dash"))))
  anns <- c(
    lapply(seq_len(nrow(marks$lines)), function(i) list(text = marks$lines$label[i], hovertext = marks$lines$text[i],
      x = marks$lines$x[i], y = 1, xref = "x", yref = "paper", xanchor = "left", yanchor = "top", xshift = 3,
      showarrow = FALSE, font = list(size = 10, color = muted))),
    lapply(seq_len(nrow(marks$bands)), function(i) list(text = marks$bands$label[i], hovertext = marks$bands$text[i],
      x = marks$bands$year[i], y = 0, xref = "x", yref = "paper", xanchor = "center", yanchor = "bottom",
      showarrow = FALSE, textangle = -90, font = list(size = 9.5, color = muted))))
  list(shapes = shapes, annotations = anns)
}

# The notes for one site as a CSV-ready table (every download zip ships it).
sampling_notes_csv <- function(site) {
  n <- sampling_notes_for(site)
  data.frame(site = n$site, start = format(n$start), end = ifelse(is.na(n$end), "", format(n$end)),
             kind = n$kind, label = n$label, text = n$text, source_label = n$source_label,
             source_url = n$source_url, stringsAsFactors = FALSE)
}
