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

Phenology here is a **timing** signal on a fixed roster of tagged plants. It says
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
   plants, species and phenology plots, and gives the median green-up day. At
   desert sites such as SRER an amber badge says green-up is scored for only a
   small share of plants; tap it for the reason. The Overview tab links to each
   view and says what is tagged here.

   ![SRER loaded: the hero band and the Overview tab](assets/walkthrough-02-site-overview.jpg)

3. **See the typical year.** Open **Phenology Clock**. Each coloured shape is a
   phenophase: the angle is the week of the year (January at the top) and the
   distance from the centre is the share of scored plant-year-weeks recorded
   "yes". Pick a species to compare. Beside it, the trend panel says whether
   green-up (or leaf-active days) has shifted, and fits no line to fewer than five
   years.

   ![The Phenology Clock for SRER with the trend panel](assets/walkthrough-03-phenology-clock.jpg)

4. **Find one plant.** Open **Onset Lab**: every tagged plant is a dot, placed by
   its green-up day and the days it carries leaves. Where few plants score
   green-up, as at SRER, it places them by days carrying leaves and years watched
   instead. Tap a dot to pin its card; **Download (with pinned cards)** saves the
   board as a PNG.

   ![The Onset Lab at SRER with one plant's card pinned](assets/walkthrough-04-onset-lab.jpg)

5. **Open its profile.** Press **Open plant profile** on the pinned card (or use
   **Open a plant's profile** above the site name). The card shows the plant's
   onset days, its phenophase calendar and its quality checks. Save the card as a
   PNG or its full history as a CSV.

   ![A Plant Profile card with its phenophase calendar](assets/walkthrough-05-plant-profile.jpg)

6. **Compare across sites.** Open **Across sites** to see median green-up (or
   leaf-active days) against latitude for every bundled site, and one species
   across the sites where it has 3 or more plants.

   ![Across sites: leaf-active days against latitude, and red maple across its sites](assets/walkthrough-06-across-sites.jpg)

7. **Take the data with you.** On the Overview, **Download analysis bundle (CSV +
   codebook)** saves a zip of tidy CSVs and a codebook for the site. The **report
   card** link next to the site name saves the site's headline numbers and
   growth-form roster as one CSV.

## Highlights

**Quality checks you can open.** Each plant's profile lists ranked checks, phrased
"verify, not errors": leaf stages out of sequence, a green-up year far off the
plant's own norm, leaf-out already underway at the first visit, a single monitored
year. Tap a flag, or focus it and press Enter, to list the exact records behind it
and download them as a CSV. The out-of-sequence check runs only on single-cycle
growth forms (deciduous broadleaf and conifers), so a drought-deciduous shrub that
leafs out after each rain is not flagged for it.

![A plant's quality checks: the all-clear above one info note, opened to the two records behind it](assets/highlight-qc-inspector.jpg)

**The site's plots on a map.** The Map tab draws each phenology plot, sized by
plants tagged and coloured by median green-up, leaf-active days or plant count, on
a light, terrain or satellite basemap. A plot with no green-up record is drawn
grey under a "no green-up scored" key rather than given an estimated value.

![The Map tab: SRER's two phenology plots on the satellite basemap](assets/highlight-site-map.jpg)

**Search the network.** Find the sites that record green-up for a species, or list
the sites whose median green-up falls before or after a day you choose. Each row
can jump straight to that site.

![Search the network: the sites that record green-up for red maple](assets/highlight-search.jpg)

It also has a light and dark theme, a "How it works" guide in the top bar, and an
About tab with the method notes, the data licence and the rest of the suite.

![The first screen on a 375 px phone](assets/phone-first-screen.jpg)

## How the numbers work

These definitions are taken from the app's code, codebook and in-app notes.

| Metric | Definition and caveat |
| --- | --- |
| Tagged plants | Tagged individuals in the site's bundle. The roster is fixed and chosen along transects, so it is not a census of abundance. |
| Species | Distinct species-level taxa among the tagged plants (genus-only records are not counted). |
| Phenology plots | Distinct NEON plots holding tagged plants. |
| Green-up onset (per plant and year) | The earliest interval-censored onset across the green-up phenophases: the midpoint between the last "no" visit and the first "yes". If the first visit is already "yes" the onset is left-censored and the true day is earlier than shown. |
| Median green-up (day of year) | Each plant's green-up is the median of its yearly onsets; the hero shows the median across plants. When fewer than half of a site's plants ever record a green-up phenophase (warm deserts), a badge says so and the Map, trend and Across sites views default to leaf-active days. |
| First flower | Interval-censored onset of "Open flowers", as a median across the plant's years. |
| Last leaf-week | The last day "Leaves" was "yes" in a year, as a median across years. It is the last week leaves were recorded, not measured senescence, and means little for plants that flush more than once a year. |
| Days carrying leaves (leaf-active) | Distinct weeks with "Leaves" = "yes", times 7. A summed leaf-presence extent, not a green-up to leaf-off span, so it works for multi-flush desert plants. |
| Phenology Clock share | For each week of the year, the share of scored opportunities that were "yes", where one opportunity is one plant, phenophase, year and week. Repeat visits in a week count once, years stay separate, "uncertain" is excluded, and weeks with fewer than 5 opportunities are not drawn. It is a typical-year profile, not a trend. |
| Trend | The median onset (or leaf-active days) per species and year (3 or more plants), then one median per year. No line is fitted to fewer than 5 years; the slope is reported in days per year with a 95% CI, and a CI that spans zero is reported as no detectable shift. The roster and species mix can change between years. |
| Latitude gradient | Median green-up against site latitude, with the line fitted only on sites where at least half the plants score green-up and the median visit interval is 10 days or less. Leaf-active days are shown as markers only, with no line, because they sort by biome. Either way it mixes species and visit schedules, so it is a descriptive space-for-time pattern, not a controlled comparison or a temperature effect. The single-species view holds the species constant. |
| Quality checks | Ranked flags (high, warn, info) phrased "verify, not errors"; each lists the records behind it. |

## Data

- **Product:** NEON [Plant phenology observations, DP1.10055.001](https://data.neonscience.org/data-products/DP1.10055.001),
  basic package, pulled with [`neonUtilities::loadByProduct()`](https://www.neonscience.org/neonUtilities).
- **Coverage:** 46 terrestrial sites, 9,537 tagged plants of 575 species-level
  taxa, about 5.7 million phenophase records, 2016 to 2024 (data through
  2024-12-31).
- **Release:** the bundles were built on 2026-08-03 from NEON's released data
  (provisional data excluded), when RELEASE-2026 was the current release
  ([doi:10.48443/p75s-7p48](https://doi.org/10.48443/p75s-7p48)). The bundles do not
  store the release tag themselves.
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
search. The app reads only these files; it makes no call to NEON at runtime.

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

The repository's own checks, all runnable from the repository root:

```sh
Rscript scripts/test_helpers.R          # scientific helper fixtures
Rscript scripts/test_bundle_identity.R  # bundle identity contract
Rscript scripts/verify_bundle.R         # 46-site bundle, index and manifest gates
node scripts/check_cover.mjs            # Pages cover and in-app poster contract
node scripts/check_custom_message_handlers.mjs
```

`verify_bundle.R` also compares every file against `manifest.json`, so it fails
locally on any file you have edited until the pinned CI job regenerates the
manifest.

### Rebuild the data

1. `PHE_RAW_OUT_DIR=/empty/staging Rscript scripts/fetch_all_phe.R` pulls every
   site (needs `neonUtilities` and a `NEON_TOKEN`). `PHE_ENDDATE` defaults to the
   current `YYYY-MM`.
2. `PHE_RAW_DIR=/validated/staging Rscript scripts/bundle_phe_data.R` builds the 46
   site bundles, the demo bundle and the indexes.
3. `Rscript scripts/verify_bundle.R` checks the result.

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
  merge is the deploy. `ci.yml` runs every gate on each pull request, including a
  manifest regenerated in the pinned validator; `manifest.json` is never edited by
  hand, keeps `terra` at 1.8-50 and leaves `neonUtilities` out. `post-deploy.yml`
  checks that the live app and cover answer after a merge.

[DEPLOY.md](DEPLOY.md) is the full runbook and
[docs/BUILD-TEST-HANDOFF.md](docs/BUILD-TEST-HANDOFF.md) the build and test record.

## Repository layout

```
global.R              packages, theme, bundle loaders, boot-time indexes
ui.R                  page layout: poster, site picker, hero band, tabs
server.R              all outputs, the site loader, downloads, search
R/phe_helpers.R       onsets, clock, trend, gradient and quality-check helpers
R/codebook.R          the codebook shipped in every download
R/site_metadata.R     site code to name, state, domain and description
www/                  app CSS, JS (counters, loader, pin cards, PNG export), poster art
data/sites/           one bundle per site (the app's database)
data/*.rds            site index, national onsets and search index
data-sample/demo.rds  the demo bundle
scripts/              fetch, bundle, index, manifest, test and verify scripts
docs/                 Pages cover (index.html), handoff, data notes, image provenance
assets/               README screenshots (not deployed)
manifest.json         Connect Cloud dependency manifest (generated in CI)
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
