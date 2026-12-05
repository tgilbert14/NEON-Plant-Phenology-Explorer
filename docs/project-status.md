# Project status: NEON Plant Phenology Explorer

> The context file coordinators (`vgs`, `hk`, `neonize`) give every specialist so a
> cold-booted agent does not re-flag shipped or deliberately deferred work. Keep it
> current after every review or ship. Depth: `README.md`, `DEPLOY.md`,
> `docs/BUILD-TEST-HANDOFF.md`, `docs/DRIVER-KNOWLEDGE-PACKAGE.md`.

**Last updated:** 2026-12-05. PR #14 (the corrected green-up and leaf-active
estimand) merged at 06:19 UTC as `790b4be`, and PR #20 (the sampling-effort pass)
at 14:31 UTC as `5932262`. Both passed `check` and `live`. PR #22 (the climate
driver card in the Onset Lab) merged at 15:53 UTC as `9dbeb6d`, PR #21 (README
images and records) at 16:29 UTC as `f9761be`, and PR #23 (the site code in dialog
titles) at 16:38 UTC as `4b1e282`. The December review items are built on branch
`method/2026-12-review-items` and wait in a draft pull request, "Green-up method:
December review items". Nothing from that branch is live until the owner merges it.

## Stage
- `master` is `4b1e282`. PR #14 closed the 2026-10-18 suite audit
  findings for this repo and carried hk's follow-ups: the bracketed green-up and
  leaf-active estimand, the PDF report, deep links, the shell and copy fixes,
  provenance, the independent headline oracle and deterministic bundles.
- PR #20 made the site green-up day species-equal (rule sheet section 6: the
  median over species with 3 or more plants, each counted once), because NEON
  replaced most of the watched plants partway through the record. It also added
  the "How this site was sampled" view (`R/sampling_notes.R`), the roster marks
  on the trend charts, and `data/annual_signals.rds` for the Response Atlas.
  Against `790b4be`, 34 of 46 site green-up headlines changed (SRER "73 to 91"
  to "50 to 72", DSNY 51 to 28, WOOD "86 or earlier" to 126, WREF 138 to 116).
- Built on branch `method/2026-12-review-items`, in a draft pull request and not
  merged: the items deferred from the 2026-12-04 iris and hk reviews, re-derived
  on the species-equal rule. The section below lists them. The rule sheet
  (`scripts/headline_rules.md`) was amended first, the oracle was rewritten from
  the sheet alone, and the helpers followed; the two agree at every level.
  Against `master`, 11 of 46 site green-up headlines change, the "at least" leaf
  label drops at all 27 lower-bound sites, and 7 trend verdicts change. No site
  states a direction.

## Built on `method/2026-12-review-items` (draft pull request; do not re-flag)
- **A species needs two calendar years to vote** (section 6). 15 voting species
  had one supported year; one 2017 season of *Ephedra viridis* no longer sets
  MOAB's day. The line under the tile says how many votes rest on two seasons
  (100 of 700 across the network, at 20 sites).
- **No single day where the species do not share a season** (section 6, status
  `species_spread`): fewer than half the voting species start within 30 days of
  the site median. On RELEASE-2026 that is SRER, JORN and LAJA. The tile reads
  "Day 22 to 90" labelled "half the species", and the line under it gives the
  earliest and the latest species' day. These sites are grey on the national map
  and are not plotted on the green-up latitude view.
- **A green-up phase not recorded before its first 'yes'** (section 3b,
  `greenup_phase_gap`): such a plant-year keeps its values in the per-year
  export and is left out of every summary. It marks 127 plant-years, most of
  them in 2021 at JORN, ONAQ, YELL and GUAN.
- **Export flags** (section 12): `greenup_phase_gap`, `flower_left_censored` and
  `leaf_active_min` per plant-year; `greenup_upper_bound`, `flower_lc_years`,
  `flower_upper_bound` and `leaf_active_min` per plant. Each is in the codebook
  and the zip README.
- **Counts and spread beside the headline:** "Median over 19 species (199
  plants). Half the species: day 106 to 120." The species' days are printed
  beside a point only.
- **"At least N days" prints the span the visits prove** (`leaf_active_min`,
  sections 7 and 8), 2 to 19 days under the midpoint value at the 27 lower-bound
  sites. Markers are still placed and coloured at the midpoint value.
  `verify_bundle.R` prints a threshold sensitivity table with `PHE_SENS=1`; it
  never changes the exit status.
- **Leaving one out** (section 8c): how far a headline moves without any one
  year or any one species, as one sentence in the sampling view, the PDF and the
  site summary CSV.
- **Range sites on the latitude view** (section 11) keep a filled marker, carry
  a bar from the lower to the upper day and stay in the fit (BLAN, LENO, OAES,
  SOAP). Open markers stay reserved for values left out of a line.
- **Trend fit W** (section 9) replaces fits A, B and C: a year effect and a
  species effect on every point, with a one-year-out check before a direction is
  stated. The gate has a fifth level, `trend` (92 rows: 46 sites, two metrics).
- **Seen on screen and left alone** (each is older than this branch or needs a
  decision; details in the build and test record for 2026-12-05):
  - on a phone the zoom control covers the top-left of the SRER popup on the
    picker map (the buttons are clear);
  - the leaf-active banner on Across sites says "driven by temperature and
    water", against the copy rule;
  - an upper-bound site's insight line says "by Mar 15 or earlier";
  - Search and the species-across-range plot count a species' leaf-active
    plants differently (*Bromus tectorum* at ONAQ: at least 73 days over 35
    plants, at least 76 over 33);
  - on a phone the trend panel's notes sit over the 2020 label, and a long
    "nothing to plot" note is clipped.

## Shipped in PR #14 (do not re-flag as missing)
- **Green-up:**
  - Bud-break onset, with a Young-leaves fallback for drought-deciduous shrubs.
  - A 31-day carry-over rule at the year boundary.
  - Autumn-sprouting and carry-over-dominated growth forms are excluded per site.
  - Two-stage site and species medians bracketed by the visit gap (lo = median
    last 'no', hi = median first 'yes'); point under 14 days, else range; upper
    bound; short record.
- **Leaf-active:** the interval-censored span of each leafy run with a 31-day
  year-boundary bridge; "at least N days" where unbridged edges could add 14 days or
  more; weeks x 7 kept as the `leaf_weeks` QC column.
- **Trends and gradient:** censoring-heavy points drawn open and left out of the fit;
  a direction needs 6 years, must agree with and without them, and must hold with
  each species compared only with its own other years (fit C, added 2026-12-04
  after hk's review; no direction is claimed otherwise, and on RELEASE-2026 no
  site states one); the within-species gradient carries Spearman rho with an
  interval, needs 6 sites, and leaves out sites whose leaf-active value is only a
  low estimate.
- **Support:** separate green-up and leaf support flags (visit effort, late start
  judged per metric, at least 3 seasons).
- **Counts and dates:** n_years counted correctly; dayOfYear coalesced from date;
  exact duplicate obs rows removed; uncertain records disclosed at 10% or more.
- **QC flags:** out-of-sequence redesigned (1,083 -> 135 plants); a same-visit yes/no
  conflict flag.
- **Gates:** `verify_bundle.R` checks that every stored summary reproduces from obs,
  gates each audit defect, and compares every headline exactly with the independent
  oracle (`scripts/headline_oracle.R`, from the signed `scripts/headline_rules.md`).
  Bundles are byte-identical on rebuild (`scripts/bundle_identity.R`).
- **Report and exports:** PDF site report (`R/report_pdf.R`, base grid); standalone
  codebook CSV in About.
- **Navigation:** `?site=CODE` deep links, with Back and Forward following the URL.
- **Runtime:** data: URL PNG export (Chrome, Edge, Safari); a full-roster plant
  search; title, lang, main landmark and skip link; keepInView off with a resize
  guard; SRER default; QC flags operable with Enter and Space.
- **Provenance:** NEON RELEASE-2026 pinned with released data only, DOI
  10.48443/p75s-7p48, "observations through December 2024" on the landing and in
  About, CC BY 4.0. About also names NEON's 2026 scope cut (phenology at core sites
  only from 2026; DELA closed on 2025-12-31).
- **Pipeline:**
  - The fetch asks NEON for the pinned release by name and fails loudly on any site
    error.
  - CI, the live check and the refresh workflow are `master`'s (`check.yml`,
    `live.yml`, `refresh-data.yml`, `ci/`). The 2026-12-04 merge of `master` did
    not carry three October additions to `refresh-data.yml`: the refresh-ready
    issue, the in-workflow NEON release and issue-log watch, and the
    neonUtilities 4.0.1 pin. The suite probe already reports a NEON release newer
    than the pinned one.

## Post-merge steps
1. Done: `check` and `live` passed on both merge commits, so Connect serves the
   merged files (`live` waits for `<meta name="neon-app-revision">` to equal the
   md5 of the merged `manifest.json`).
2. Done: the README screenshots in `assets/` were retaken from `5932262`, and
   again from `9dbeb6d` after PR #22 (only the Onset Lab image differed).
   `node scripts/readme_shots.mjs` retakes all eleven from a running app; run it
   again whenever a headline number moves.
3. Open: a refresh candidate is safe to merge only if it was built from the
   `master` it merges into. One built before a method merge carries the old
   summaries and indexes and would undo them. The scheduled run of
   2026-12-05 (47524643428) started from `790b4be`, rebuilt all 46 bundles, the
   indexes, the demo bundle and `manifest.json` from raw NEON, and matched
   `790b4be` byte for byte (51 files). Its publisher then refused, because
   `master` had moved to `5932262`, so no December candidate exists and there is
   nothing to merge. The review branch still holds the 2026-11-07 candidate
   `e5c7546`, built before PR #14: never merge it. The next scheduled run
   replaces it.
4. Open: set `CARTO_BASEMAP_KEY` on the Connect content and republish if the
   Light map still shows the Esri grey canvas.
5. Open, for the method pull request: its branch already carries the rebuilt
   indexes, the `manifest.json` and the README screenshots taken from its own
   build, so the merge needs no follow-up commit. After the merge, `check` and
   `live` should pass on the merge commit, and a refresh dispatch is useful only
   once `master` is quiet (step 3 applies: a candidate built before the merge
   would undo it).

## Deliberately deferred / non-goals
- **PUUM (Pu'u Maka'ala, Hawaii).** NEON has released plant phenology for PUUM, but it
  is not bundled. Adding it means a site row, a 47-site gate in `verify_bundle.R`
  and `refresh-data.yml`, and a token-holding fetch through the review branch, and
  it adds a tropical montane site to the latitude gradient. Owner decision: include
  it with the next full refresh, or record it as excluded.
- **2013 to 2015 seasons.** Released for 28 sites but not bundled: early,
  pre-operational years under an earlier protocol. `PHE_STARTDATE` makes a later
  change a one-line decision.
- **Season-anchored green-up** (a site-specific season start instead of the
  calendar year). This was held by iris because it changes the plant-year keys, and
  so the Driver calendar join and the trend axis. The autumn and carry-over form
  exclusions stand in for it.
- **A domain-borrowed visit-schedule reference** for short-record sites (would
  recover STEI 2017). Held by iris.
- **The 2026-12-04 iris and hk review items** are no longer deferred: all eight
  are built on `method/2026-12-review-items` (the section above). Three took a
  different form from the one first listed here. The one-season rule is per
  species (two calendar years to vote), not per growth form. "No single value"
  is decided by how many species start near the site median, not by a 90-day
  spread of plants. Range sites carry a bar and stay filled, not open.
- **A species-equal leaf-active headline.** Days carrying leaves is still a
  median over plants. Counting each species once would move 20 of 42 sites by 7
  days or more (SRER 358 to 267). Owner decision; not changed.
- **Marker position where leaf-active is a lower bound.** Labels print the span
  the visits prove; the plot map, the latitude view and the Onset Lab still
  place and colour the marker at the midpoint value (ONAQ: drawn at 100, labelled
  "at least 81 days").
- **The Atlas feed under the new rules.** `data/annual_signals.rds` still
  anchors SRER, JORN and LAJA at the species median the app no longer shows as
  a day, and `annual_greenup_index()` does not leave out `greenup_phase_gap`
  plant-years (no value changes if it did, measured 2026-12-05). The feed's
  rule is not in the rule sheet. For the Atlas side (cass) and the lead.
- **Infraspecific keying of the within-species gradient.** Only nominate varieties
  (the epithet repeats the species, as in "Acer rubrum L. var. rubrum") should merge
  into their species, at the plant level; every other variety stays separate (iris).
  Red maple would gain GRSM. Needs a rebuild and a recheck of the gradient table.
- **NEON dayOfYear vs date.** At six sites one or two visit dates carry a dayOfYear
  that disagrees with the date (ABBY -8, DSNY -1, GRSM -4, LAJA +14, ONAQ -3,
  SRER -7 and -1). Kept as recorded: the estimand uses day numbers for arithmetic
  and dates only to form visits and measure the year-boundary gap.
- **Per-site "record ends 2025" labels.** From 2026 NEON observes phenology only at
  core sites (issue log 2026-01-28). No bundled year is affected (data end in
  December 2024); a per-site label needs a verified core and gradient site table
  and matters once a release covers 2026.
- **Cross-promo grid on the cover.** Settled by Living Poster V1: the cover carries
  one Atlas route, and the in-app About lists all ten explorers.
- **Live NEON API calls at runtime.** Avoided by design; the app boots from
  committed bundles.
- **Not a framework rewrite and not multi-tenant.** It is one public explorer.

## Owner decisions open
- PUUM: include or exclude (above).
- Done 2026-12-05: ruleset `master requires check` (id 28818545). `check` is
  required, force pushes and deletion are blocked, and a repository admin can
  bypass only from a pull request page.
- Whether `refresh-data.yml` should open a refresh-ready issue and pin
  neonUtilities, as the October branch did (above).
- `CARTO_BASEMAP_KEY` on the Connect content.
- Decided 2026-12-05: adopt the 2026-12-04 review items. They are built on
  `method/2026-12-review-items`; the owner merges its draft pull request after
  reading the before and after table.
- SRER, the default site, has no single green-up day under the new rule. It is
  a choice. With the rule (the branch): the tile reads "Day 22 to 90", half the
  species, and the line under it says the 12 species start from day 6 to day
  216. Without it (what `master` shows): "50 to 72", a range around a median of
  day 68 that only 5 of the 12 species start within 30 days of. Going back means
  a change to rule sheet section 6, the helpers and the oracle, and an index
  rebuild from the committed bundles; JORN and LAJA would return to day 84 and
  day 157.
- Wording to confirm in the trend banner: "leaf-active days showed no detectable
  shift", and an interval bound that rounds to zero printed as "just below 0"
  (ORNL green-up: "-2.8 to just below 0").
- Whether the leaf-active headline should count each species once (above).
- Deleting merged branches (`delete_branch_on_merge` is off; 6 of 7 non-default
  branches were merged at the audit).
