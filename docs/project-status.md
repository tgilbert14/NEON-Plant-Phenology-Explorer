# Project status: NEON Plant Phenology Explorer

> The context file coordinators (`vgs`, `hk`, `neonize`) give every specialist so a
> cold-booted agent does not re-flag shipped or deliberately deferred work. Keep it
> current after every review or ship. Depth: `README.md`, `DEPLOY.md`,
> `docs/BUILD-TEST-HANDOFF.md`, `docs/DRIVER-KNOWLEDGE-PACKAGE.md`.

**Last updated:** 2026-12-05. PR #14 (the corrected green-up and leaf-active
estimand) merged at 06:19 UTC as `790b4be`, and PR #20 (the sampling-effort pass)
at 14:31 UTC as `5932262`. Both passed `check` and `live`. PR #22 (the climate
driver card in the Onset Lab) merged at 15:53 UTC as `9dbeb6d`.

## Stage
- `master` is `9dbeb6d`. PR #14 closed the 2026-10-18 suite audit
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
- In progress on branch `method/2026-12-review-items`: the items deferred from the
  2026-12-04 iris and hk reviews (listed below), re-derived on the species-equal
  rule.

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
- **From the 2026-12-04 iris and hk reviews.** Each needs a rule-sheet change and a
  rebuild, so each waits for the owner:
  - drop a growth form with fewer than 3 supported green-up years (one 2017 season
    of *Ephedra viridis* sets MOAB's day 62);
  - no single value where per-plant medians are spread 90 days or more (LAJA
    "144 to 160");
  - a support rule for the 2020 to 2021 Young leaves record gap (JORN, GUAN, ONAQ,
    SRER);
  - export flags `greenup_upper_bound` and a flowering censoring flag;
  - the number of plants and the spread beside each headline;
  - a strict minimum for leaf-active beside the midpoint value, and a
    threshold-sensitivity table in `verify_bundle.R`;
  - range sites drawn open on the latitude plot;
  - the within-species trend check (fit C) replaced by year effects from a
    two-way year and species model. C is a gate only: it under-reads a shared
    trend, so the app never prints its slope (hk).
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
- Decided 2026-12-05: adopt the 2026-12-04 review items. They are being built on
  `method/2026-12-review-items`, and the owner merges after reading its table.
- Deleting merged branches (`delete_branch_on_merge` is off; 6 of 7 non-default
  branches were merged at the audit).
