# NEON Plant Phenology Explorer

A Shiny app for exploring NEON's plant phenology observations: when tagged plants
at 46 NEON field sites break leaf, flower, carry leaves and drop them, year after
year. Pick a site on a national map and the app turns its field records into a
typical seasonal calendar, a board of every tagged plant, single-plant profiles
with quality checks, and comparisons across sites.

[![Shiny](https://img.shields.io/badge/built%20with-Shiny-1f9bcf?logo=rstudio)](https://shiny.posit.co/)
[![R](https://img.shields.io/badge/R-4.5.2-276DC3?logo=r)](https://www.r-project.org/)
[![Data](https://img.shields.io/badge/data-NEON%20DP1.10055.001-1a7f37)](https://data.neonscience.org/data-products/DP1.10055.001)

**Live:** the [Posit Connect Cloud app](https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/)
and the [Pages cover](https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/).

Phenology here is a **timing** signal on tagged plants. It says
when each phenophase happens, not how abundant or productive a species is, and it
does not estimate climate effects.

![The app's first screen: the "Read the seasons." poster with the Pick a place button](assets/hero-first-screen.jpg)

---

## Use it in a minute

1. **Pick a place.** Press **Pick a place** or scroll to the national map. Bigger
   dots carry more tagged plants; colour is the site's median green-up day. Tap a
   dot, then **Explore this site**. The panel under the map picks a site by name
   instead; it opens on Arizona with the Santa Rita Experimental Range (SRER)
   selected.

   ![The national site map with the SRER popup open](assets/walkthrough-01-site-map.jpg)

2. **Read the site at a glance.** The band under the site name counts tagged
   plants, species and phenology plots, and gives the median green-up, with each
   species counted once. It is one day where the visits pin it down, a range
   where they do not (BLAN reads 66 to 86), "N or earlier" where most plants were
   already greening at the first visit, and "n/a" at the four sites with fewer
   than three monitored seasons. Where the species do not share a season (SRER,
   JORN and LAJA) there is no single day: at SRER and JORN the band shows where
   half the species lie (SRER reads "Day 22 to 90"), and at LAJA the same line
   is in the Overview. Where fewer than half the
   plants have a green-up (LAJA and SJER), the band leads with days carrying
   leaves and an amber badge gives the share. The line under the band says how
   many species and plants are behind the day and links to **How this site was
   sampled**: the plants and species watched and the spring visits in each
   year, the years left out, how far the day moves when any one year or species
   is left out, and NEON's dated notes on what changed. The Overview tab links
   to each view and says what is tagged here.

   ![SRER loaded: the hero band and the Overview tab](assets/walkthrough-02-site-overview.jpg)

3. **See the typical year.** Open **Phenology Clock**. Each coloured shape is a
   phenophase: the angle is the week of the year (January at the top) and the
   distance from the centre is the share of scored plant-year-weeks recorded
   "yes". Pick a species to compare. Beside it, the trend panel says whether
   green-up (or leaf-active days) has shifted, with each species compared with
   itself. It gives no verdict on fewer than six years, a point that is only a
   bound is drawn as an open circle and left out, and a direction is stated only
   if it also holds with those points put back and with any single year left
   out. On RELEASE-2026 no site states a direction. A dashed line
   marks the year NEON changed the species list, and a band marks a year with
   few visits.

   ![The Phenology Clock for SRER with the trend panel](assets/walkthrough-03-phenology-clock.jpg)

4. **Find one plant.** Open **Onset Lab**: every tagged plant is a dot, placed by
   its green-up day and the days it carries leaves. Where fewer than half the
   plants have a green-up, as at LAJA, it places them by days carrying leaves and
   years watched instead. Tap a dot to pin its card; **Download (with pinned cards)** saves the
   board as a PNG.

   ![The Onset Lab at SRER with one plant's card pinned](assets/walkthrough-04-onset-lab.jpg)

5. **Open its profile.** Press **Open plant profile** on the pinned card (or use
   **Open a plant's profile** above the site name). The card shows the plant's
   onset days, its phenophase calendar and its quality checks. Save the card as a
   PNG or its full history as a CSV.

   ![A Plant Profile card with its phenophase calendar](assets/walkthrough-05-plant-profile.jpg)

6. **Compare across sites.** Open **Across sites** to see median green-up (or
   leaf-active days) against latitude, and one species across the sites where
   it has 3 or more plants. A site with no single green-up day is not plotted
   (the note above the plot counts them by reason), a vertical bar marks a site
   whose median is a range, and an open marker is a leaf-active median that is a
   lower bound.

   ![Across sites: leaf-active days against latitude, and red maple across its sites](assets/walkthrough-06-across-sites.jpg)

7. **Take the data with you.** On the Overview, **Download analysis bundle (CSV +
   codebook)** saves a zip of tidy CSVs and a codebook for the site. Next to the
   site name, **report (PDF)** saves a printable site report and **site summary
   (CSV)** saves the headline numbers and growth-form roster as one CSV.

## Highlights

**Quality checks you can open.** Each plant's profile lists ranked checks, phrased
"verify, not errors": leaf stages out of sequence, one visit recorded both yes
and no, a green-up year far off the plant's own norm, leaf-out already underway
at the first visit, a single monitored year. Tap a flag, or focus it and press Enter, to list the exact records behind it
and download them as a CSV. The out-of-sequence check runs only on single-cycle
growth forms (deciduous broadleaf and conifers), so a drought-deciduous shrub that
leafs out after each rain is not flagged for it.

![A plant's quality checks: the all-clear above one info note (one visit recorded both yes and no), opened to the two records behind it](assets/highlight-qc-inspector.jpg)

**The site's plots on a map.** The Map tab draws each phenology plot, sized by
plants tagged and coloured by median green-up, leaf-active days or plant count, on
a light, terrain or satellite basemap. A plot with no green-up record is drawn
grey under a "no green-up scored" key rather than given an estimated value.

![The Map tab: SRER's two phenology plots on the satellite basemap](assets/highlight-site-map.jpg)

**Search the network.** Find the sites that monitor a species, with its green-up
day and days carrying leaves where it has them, or list the sites whose median
green-up falls before or after a day you choose. Each row can jump straight to
that site.

![Search the network: the 11 sites that monitor red maple, with a green-up day at 9 of them](assets/highlight-search.jpg)

It also has a light and dark theme, a "How it works" guide in the top bar, and an
About tab with the method notes, the data licence and the rest of the suite.

![The first screen on a 375 px phone](assets/phone-first-screen.jpg)

## How the numbers work

### This site's climate driver

The Onset Lab opens with three lines: the site's climate setting (set by rule from 30-year normals), the driver stated for that setting in `data/driver_priors.csv` before any test, and what this site's yearly within-species green-up day shows against it, with the years the visit gate leaves out removed. In most settings the stated driver is temperature in the months before green-up, earlier when warmer. In the monsoon desert no single driver is stated, because there are two green-ups a year and one yearly date cannot carry both. Weather is Daymet v4 R1, 1991 to 2025. Under 6 years no correlation is shown.

These definitions are taken from the app's code, codebook and in-app notes.

| Metric | Definition and caveat |
| --- | --- |
| Tagged plants | Every plant tagged at the site since 2016. At most sites NEON replaced most of them partway through the record, so fewer are watched in any one year (the Overview gives both counts). Plants are chosen along transects, so the count is not a census of abundance. |
| Species | Distinct species-level taxa among the tagged plants (genus-only records are not counted). |
| Phenology plots | Distinct NEON plots holding tagged plants. |
| Green-up onset (per plant and year) | The year's earliest bud-break onset: the midpoint between the last "no" visit and the first "yes". Drought-deciduous shrubs have no bud-break stage in NEON's protocol, so their first new "Young leaves" of the year counts instead. A January "yes" that was already "yes" at the plant's last visit, 31 days or less before, is leaves carried over and not a new green-up. If the year's first visit is already "yes" with no visit that close before it, the true day is earlier than shown. A plant-year whose green-up phase went unrecorded for more than 31 days before its first "yes" keeps its values in the export, flagged `greenup_phase_gap`, and is left out of every summary: the spring flush can sit inside the hole (JORN 2021). Growth forms that mostly sprout with autumn rain or stay green across the new year at a site have no calendar-year green-up there. |
| Site-year support | A year counts for a site only when it was visited on the site's usual schedule (at least three quarters of the typical visit weeks; 2020 is left out at most sites) and a late first visit did not cut off what the metric could see. A site needs three monitored seasons before it gets a green-up or leaf-active value. |
| Median green-up (day of year) | Each plant's green-up is the median of its onsets in supported years, a species' day is the median over its plants, and the site value is the median over species, so each species counts once. A species votes with 3 or more plants seen in 2 or more calendar years; the line under the tile gives the species and plants behind the day and how many of the species rest on only two seasons. NEON replaced most of the watched plants partway through the record (about 3 species with 30 plants each at first, then about 20 species with 5 each, from 2021 at most sites), and a median over plants let the first three species outvote the rest. The same medians are taken of the last "no" day and the first "yes" day. When those are 14 or more days apart the app shows them as a range, which bounds visit spacing and censoring and is not a confidence interval. When most onsets were already underway at the first visit it shows "N or earlier" and no single day. When fewer than half the voting species start within 30 days of the site's median (SRER, JORN and LAJA) there is no single day either: the tile shows where half the species lie, and the line under it the earliest and the latest species' day. When fewer than half of a site's plants have a green-up, a badge says so and the hero, Map, trend and Across sites views lead with leaf-active days. |
| Leaving one out | How far the site's day moves when any one year, or any one species, is left out and the median is taken again: "Leaving out any one year or any one species moves this day by up to N days." It is given in How this site was sampled, the PDF report and the site summary CSV, with the same for the leaf-active median (one year left out). It is a check on how much one year or one species carries, not a confidence interval. |
| First flower | Interval-censored onset of "Open flowers", as a median across the plant's years. |
| Last leaf-week | The last day "Leaves" was "yes" in a year, as a median across years. It is the last week leaves were recorded, not measured senescence, and means little for plants that flush more than once a year. |
| Days carrying leaves (leaf-active) | Each run of consecutive "Leaves" = "yes" visits counts from the midpoint after the last "no" to the midpoint before the next "no", and the runs are summed for the year, so a shrub that flushes twice with the rains gets two short seasons. A run that reaches the new year is carried across it when the next visit is within 31 days. Where runs cut off at the year's first or last visit could add 14 or more days, the value reads "at least N days", and N is the span the visits prove: the days between each run's first and last "yes", with nothing credited for the gaps on either side. |
| Phenology Clock share | For each week of the year, the share of scored opportunities that were "yes", where one opportunity is one plant, phenophase, year and week. Repeat visits in a week count once, years stay separate, "uncertain" is excluded, and weeks with fewer than 5 opportunities are not drawn. It is a typical-year profile, not a trend. |
| Trend | One point per species and supported year (the median over 3 or more plants). A green-up point where half or more of the plants were already greening at the first visit, or a leaf-active point whose spans could run 14 or more days longer, is a bound: it is drawn open and left out. The fit puts a year effect and a species effect on every solid point, so each species is compared with itself (the species behind a year change from year to year), then draws a line through the year effects. No verdict is given on fewer than 6 linked years. The slope is reported in days per year with a 95% interval that also carries the noise in each year's effect; an interval that spans zero is reported as no detectable shift. No direction is claimed when the fit on every point as recorded does not agree, or when leaving out any single year brings the interval to zero. On RELEASE-2026 no site states a direction. |
| Latitude gradient | Median green-up against site latitude, with the line fitted only on sites where at least half the plants have a green-up and the median visit interval is 10 days or less; sites with no single green-up day are not plotted, and a site whose median is a range keeps its marker at the median, carries a vertical bar over the range and stays in the fit. Leaf-active days are shown as markers only, with no line, because they sort by biome; lower-bound sites are drawn open. Either way it mixes species and visit schedules, so it is a descriptive space-for-time pattern, not a controlled comparison or a temperature effect. The single-species view holds the species constant: it needs 6 sites with three supported seasons each, leaves out sites whose leaf-active value is only a low estimate, and reports the slope with its 95% CI and a Spearman rho. |
| Quality checks | Ranked flags (high, warn, info) phrased "verify, not errors"; each lists the records behind it. |

## Data

- **Product:** NEON [Plant phenology observations, DP1.10055.001](https://data.neonscience.org/data-products/DP1.10055.001),
  basic package, pulled with [`neonUtilities::loadByProduct()`](https://www.neonscience.org/neonUtilities).
- **Coverage:** 46 terrestrial sites, 9,537 tagged plants of 575 species-level
  taxa, about 5.7 million phenophase records, 2016 to 2024 (data through
  2024-12-31). Exact duplicate rows in NEON's tables are dropped (30,332 across
  the network). The 2013 to 2015 seasons that exist for 28 sites are not bundled:
  they were early years under an earlier protocol.
- **Release:** NEON RELEASE-2026, released data only
  ([doi:10.48443/p75s-7p48](https://doi.org/10.48443/p75s-7p48)). The release is
  pinned as `PHE_RELEASE` in `R/site_metadata.R`, and the fetch asks NEON for that
  release by name.
- **Cite NEON:** NEON (National Ecological Observatory Network). Plant phenology
  observations (DP1.10055.001), RELEASE-2026. https://doi.org/10.48443/p75s-7p48.
  Dataset accessed from https://data.neonscience.org/data-products/DP1.10055.001/RELEASE-2026.
- **Licence:** NEON data are released under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). This app derives
  summaries from them and is not endorsed by NEON, Battelle or the NSF.

Each site is a pre-built bundle, `data/sites/<SITE>.rds`, holding the observation
table (`obs`), the tagged plants (`inds`), site metadata (`meta`), and precomputed
per-plant summaries and trends. `data/site_index.rds` drives the picker,
`data/national_onsets.rds` the cross-site views (species with 3 or more plants
that have a green-up onset at a site) and `data/search_index.rds` the network
search. `data/annual_signals.rds` gives the NEON Response Atlas one green-up
value per site and year, with each species compared only with its own other
years. The app reads only these files; it makes no call to NEON at runtime.

The two headline numbers, median green-up and median leaf-active days, follow a
written rule sheet, [`scripts/headline_rules.md`](scripts/headline_rules.md).
`scripts/headline_oracle.R` computes them a second time from that sheet alone, and
`scripts/verify_bundle.R` fails unless the two agree for every site, site-year,
plant-year, species and trend.

## Run it locally

Tested on macOS with R 4.5.2 (the deployed app runs R 4.5.2 as well).

```sh
git clone https://github.com/tgilbert14/NEON-Plant-Phenology-Explorer.git
cd NEON-Plant-Phenology-Explorer
Rscript -e 'pkgs <- c("shiny", "bslib", "bsicons", "dplyr", "tidyr", "stringr", "tibble", "plotly", "leaflet", "DT", "shinyjs", "shinycssloaders", "RColorBrewer", "htmltools", "zip"); install.packages(setdiff(pkgs, rownames(installed.packages())), repos = "https://cloud.r-project.org")'
Rscript -e 'shiny::runApp(".", port = 7413, launch.browser = FALSE)'
```

Then open <http://127.0.0.1:7413/>. No NEON token is needed to run the app; the
token is only for rebuilding the bundles (see [`.env.example`](.env.example)).

Before you push, run the same checks CI runs:

```sh
bash ci/local.sh
```

If you changed a file the app publishes, `node ci/manifest.mjs fix` updates its checksum in
`manifest.json`. [`ci/README.md`](ci/README.md) explains each step.

### Rebuild the data

1. `PHE_RAW_OUT_DIR=/empty/staging Rscript scripts/fetch_all_phe.R` pulls every
   site from the pinned release (needs `neonUtilities` and a `NEON_TOKEN`) and
   fails if any site errors. `PHE_STARTDATE` defaults to `2016-01` and
   `PHE_ENDDATE` to the current `YYYY-MM`.
2. `PHE_RAW_DIR=/validated/staging Rscript scripts/bundle_phe_data.R` builds the 46
   site bundles, the demo bundle and the indexes.
3. `Rscript scripts/verify_bundle.R` checks the result, including that each stored
   summary reproduces from `obs` and matches the oracle.

## How it refreshes and deploys

- **Refresh:** `.github/workflows/refresh-data.yml` runs every Saturday at 13:17 UTC
  and proceeds only in the first week of the month (Arizona time). A read-only job
  fetches the product, a pinned R 4.5.2 validator rebuilds and checks all 46
  bundles and indexes, and a separate publisher pushes the result to the
  `automation/plant-phenology-data-refresh` review branch, warning in the run
  summary when that replaces a candidate still waiting for review. It never writes
  to `master`. A person opens the pull request from the link in the run summary,
  reviews it and merges it.
- **Deploy:** Posit Connect Cloud is git-backed and watches `master`, so a reviewed
  merge is the deploy. Every pull request has to pass one workflow, `check`
  ([`ci/README.md`](ci/README.md)), which also compares the package records in
  `manifest.json` with what it installs from the dated snapshot; the manifest keeps
  `terra` at 1.8-50 and leaves `neonUtilities` out. After a merge, the `live`
  workflow waits until the Connect app serves the merged files and checks the
  cover; a failure opens a production-outage issue.

[DEPLOY.md](DEPLOY.md) is the full runbook and
[docs/BUILD-TEST-HANDOFF.md](docs/BUILD-TEST-HANDOFF.md) the build and test record.

## Repository layout

```
global.R              packages, theme, bundle loaders, boot-time indexes
ui.R                  page layout: poster, site picker, hero band, tabs
server.R              all outputs, the site loader, downloads, search
R/phe_helpers.R       onsets, clock, trend, gradient and quality-check helpers
R/report_pdf.R        the PDF site report
R/codebook.R          the codebook shipped in every download
R/site_metadata.R     site code to name, state, domain and description
R/sampling_notes.R    NEON's dated sampling changes, per site, for the sampling view
www/                  app CSS, JS (counters, loader, pin cards, PNG export), poster art
data/sites/           one bundle per site (the app's database)
data/*.rds            site index, national onsets, search index, yearly Atlas feed
data-sample/demo.rds  the demo bundle
scripts/              fetch, bundle, index, manifest, test and verify scripts
ci/                   what the check and live workflows run (see ci/README.md)
docs/                 Pages cover (index.html), handoff, data notes, image provenance
assets/               README screenshots (not deployed; scripts/readme_shots.mjs retakes them)
manifest.json         Connect Cloud manifest (scripts/write_manifest.R; checked in CI)
DEPLOY.md             deploy and release runbook
```

## The rest of the NEON suite

| App | NEON product | Live app | Cover |
| --- | --- | --- | --- |
| Small Mammal Tracker | DP1.10072.001 | [app](https://019ec337-7100-317e-5052-c3bf32ffcb79.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Small-Mammal-Tracker-App/) |
| Plant Diversity Explorer | DP1.10058.001 | [app](https://019ee109-30ae-006e-cb3b-143afeac57e3.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Plant-Diversity/) |
| Breeding Bird Explorer | DP1.10003.001 | [app](https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Breeding-Birds/) |
| Vegetation Structure Explorer | DP1.10098.001 | [app](https://019ee110-8fd3-abae-aee3-02ea8e4274c8.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Vegetation-Structure-Explorer/) |
| Ground Beetle Tracker | DP1.10022.001 | [app](https://019ec8ff-2a4b-e0e9-871d-07a047a571d3.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Ground-Beetle-Tracker/) |
| Water Chemistry Analyte Viewer | DP1.20093.001 | [app](https://019ebf59-b2ff-a20a-cb35-6d227ca6261a.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-WaterChemistry-Analyte-Viewer-App/) |
| Mosquito Pulse | DP1.10043.001 | [app](https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Mosquito-Pulse/) |
| My Little Inverts | DP1.20120.001 | [app](https://019ef4fb-c6c4-7ddf-2667-7e1021b2ef10.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-My-Little-Inverts/) |
| NEON Response Atlas (cross-product) | several | [app](https://019ee1cf-a484-44eb-a181-cd495df24b3b.share.connect.posit.cloud/) | [cover](https://tgilbert14.github.io/NEON-Driver-Cascade/) |
| NEON Site Explorer | site metadata | static site | [site](https://tgilbert14.github.io/NEON-Site-Explorer/) |

## Built by Desert Data Labs

Questions or feedback: **desertdatalabs@gmail.com**. Not affiliated with NEON,
Battelle or the NSF.

## License

The code in this repository is released under the [MIT License](LICENSE): use it, change it and share it, and keep the copyright and license notice with any copy. Copyright (c) 2026 Desert Data Labs LLC.

The NEON data shown here is not covered by that license. It belongs to the National Ecological Observatory Network and is used under [NEON's data policy](https://www.neonscience.org/data-samples/data-policies-citation), which asks that you cite the data product and release you use.
