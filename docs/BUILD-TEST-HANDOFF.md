# Plant Phenology Explorer build/test handoff

This is the durable cross-session record for the application, its scientific
contract, generated data, release state, and publication evidence. Read it before
work and re-read the latest entry immediately before appending or revising it.

## 2026-12-15 17:50 MST (2026-12-16 00:50 UTC) - [Claude] climate layer 2026-12-15, card statistics checked at 320, 375 and 390 px, and an id on each "How this site was sampled" link, on `fix/stat-line-breaks`; draft pull request, not merged

- **Scope:** branch `fix/stat-line-breaks` from `master` `be69915`. `R/climate.R` (md5 `846fe21e1f6d1747f0d8a24e6c3075b3`) and `scripts/test_climate.R` (md5 `7d518b0a49ecb30d2ce8183a36164d7d`) are copied unedited from the 2026-12-15 layer: `climate_nbsp()` now also binds <, >, ≤ and ≥ and their HTML names beside r and p. The driver table stays 2026-12-4; no number or card line changes. The climate test passes 91 checks with 6 skipped. `server.R` gives each sampling link an id, `scripts/test_ui_contracts.R` gains check 14, and `node ci/manifest.mjs fix` moved the two checksums.
- **Sampling links:** `sampling_link(id)` puts the id on the link and `sampling_line(txt, id)` passes it on. The five places: `samplingLinkHero` (the hero note), `samplingLinkOverview` (Overview insights), `samplingLinkClock`, `samplingLinkTrend` (both on the Phenology Clock tab) and `samplingLinkCross` (Across sites). `www/dialog-focus.js` finds a redrawn opener by its id, so with no id, focus fell to the page body when the link was redrawn while its dialog was open. Check 14 reads `server.R`: the helpers set and pass the id, and every place names its own id that no input or output uses. It fails on `master` (the new script beside a `git archive` of `be69915`) and on four one-line mutations of this branch (two places with one id, an id equal to an output id, one place with no id, the helper without `id = id`).
- **Browser proof:** this Mac, R 4.5.2, Playwright 1.62.1 Chromium, 1440 px, `?site=SRER`, `PHE_LIVE=0`, no NEON token. For each link: focus it, Enter opens the dialog, redraw the output that holds the link while the dialog is open, Escape. The redraw is either a real one from the server (Trend: `trendMetric` to `leaf_active`; Across sites: `xsMetric` to `leaf_active`) or the output's own HTML handed back through `Shiny.shinyapp.receiveOutput()`, the path a server value takes. In every case the old link left the page.

  | | `master` | branch |
  | --- | --- | --- |
  | focus on the new copy of the link after Escape (5 links, 7 redraws) | 0 of 7 (`BODY` each time) | 7 of 7 |
  | sampling links on the page, ids used twice | 5, no ids | 5 distinct ids, none twice |
  | console errors | 0 | 0 |

- **Statistics on one line:** a `git archive` of `master` against this branch, phone emulation, each site from `?site=`, every tab shown in turn, then How it works, How this site was sampled and the driver dialog opened. A statistic is r or p, a sign and a value; it splits when the DOM Range from its letter to the end of its value has client rects on more than one line.

  | | `master` | branch |
  | --- | --- | --- |
  | r and p statistics at 320, 375 and 390 px (SRER, HARV, WOOD) | 15, 0 split | 15, 0 split |
  | the Onset Lab tab at every width from 320 to 440 px, step 2 | 305 statistic-widths, 0 split | 305, 0 split |
  | statistics in a dialog, another tab or a note | none | none |
  | console errors | 0 | 0 |

  Every statistic on screen is on the driver card, which SRER does not test (it prints no r or p). The driver dialog's degree values (5, 7 and 8 °C) stay on one line too. No `server.R` line needed a new `climate_nbsp()` call.
- **Local:** `BOOT_PORT=8512 bash ci/local.sh` passes with Playwright (9 min 56 s; "phone ok: ?site=SRER, then HARV through the picker, at 390 px ... focus went back to #help, .hero-gu-note>.sampling-link, #climDetail after Escape and Close at 1440 px and to #help at 390 px; no update refused").
- **Left:** the `check` run on the pull request, the lead's review and merge, and `live` after the merge. The browser proof is a scratch script; no check in this repo runs it, and check 14 is what CI runs. Not verified: WebKit, Firefox, a real phone, the deployed app.

## 2026-12-09 13:38 MST (2026-12-09 20:38 UTC) - [Claude] Focus goes back to the control that opened a dialog, on `a11y/dialog-focus`; draft pull request, not merged

- `www/dialog-focus.js` is the suite's shared dialog focus block, version 4, copied unedited (md5 `8f62d373fa194fc91c31a124a2ef33ed`), loaded on every page from `ui.R` `tags$head` right after `pincards.js` through `asset_url()`; `scripts/check_cover.mjs` pins its SHA-256 and the `ui.R` line. `ci/phone.mjs` (template version 2, md5 `e36cabf38645d40ddc859727a9320336`) and `ci/README.md` (md5 `c436f91815cd881c7283105026b12142`) are the suite template's, and `DIALOG_OPENERS` in `ci/app.conf` names `#help`, `.hero-gu-note>.sampling-link` and `onset@#climDetail` for its dialog focus check.

## 2026-12-06 15:00 MST (2026-12-06 22:00 UTC) - [Claude] "All species" has a value of its own in the Phenology Clock's species list, on `fix/clock-all-species`; draft pull request, not merged

- Scope: branch `fix/clock-all-species` from `master` `5e4d0b3` (the merge of
  PR #30). Changed: `global.R` (`CLOCK_ALL_SPECIES` and `clock_species()`),
  `ui.R` (the `clockSp` control), `server.R` (the refill at lines 449 and 450
  and the reader at line 861), `scripts/test_ui_contracts.R` (check 13, 13 in
  all) and `manifest.json` (three checksums). No bundle, index, feed or package
  record changed. Driver package decision: NONE (no estimand, feed or Driver
  artifact changed). Nothing is merged and nothing is live.
- Before: the clock opens on the site's most-monitored species, and "All
  species" is the way back to the pooled view the tab's caption describes. Its
  value was "", so selectize 0.15.2 left it out of the list and used its words
  only as the placeholder: a pointer or a tap could not choose it, and only
  Backspace sent "".
- First attempt, replaced on this branch: `allowEmptyOption = TRUE` (as in
  Ground Beetle's compare picker) listed the "" entry and made it pickable, but
  Shiny's `selectize-plugin-a11y.js` neither labelled nor announced it.
  selectize draws an empty-value entry afresh each time it redraws the list
  (its render cache skips an empty value), the plugin gives `role="option"`
  and an id only when the list opens, and it points `aria-activedescendant`
  and its live region only at entries with a non-empty `data-value`. The lead
  chose a value of its own.
- What ships: `CLOCK_ALL_SPECIES <- c("All species" = "(all)")` in `global.R`,
  read by `ui.R` and `server.R` (the value is written once). `clock_species()`
  in `global.R` returns NULL, all species, for that value and for "", and the
  species name otherwise; it is the only reader of `input$clockSp`
  (`server.R` line 861). `ui.R`: `selectizeInput("clockSp", ..., choices =
  CLOCK_ALL_SPECIES, width = "300px", options = list(placeholder =
  names(CLOCK_ALL_SPECIES)))`, with no `allowEmptyOption` and no `selected`.
  It stays `selectizeInput()`: `selectInput()` would mark the control nonempty,
  so Backspace would put the old species back, and it takes no placeholder.
  The refill keeps the entry first (`c(CLOCK_ALL_SPECIES, setNames(sp, sp))`)
  and falls back to it when a site has no species; the first paint is still
  the most-monitored species. The entry now sits left-aligned like the
  species (the centring was selectize's style for an empty value).
- After Backspace: the value is "", the server draws all species, focus stays
  on the field, and the field shows the placeholder "All species" in grey
  (rgb 117, 117, 117, as on master); the list that opens has "All species"
  active and announced.
- Check: `scripts/test_ui_contracts.R` check 13 takes the two definitions from
  `global.R`, renders the control from `ui.R`'s own call, and reads the refill,
  the fallback and every `input$clockSp` in `server.R`. It requires one
  non-empty value labelled "All species", the constant and no copy of its
  value in `ui.R` and `server.R`, the entry first in the build and in the
  refill with the placeholder and no `allowEmptyOption`, and `clock_species()`
  around every `input$clockSp`, returning NULL for the value, "", NULL and NA.
  It fails on `5e4d0b3` and on `9b15820` (the `allowEmptyOption` head): the
  new script, run beside a `git archive` of each, prints "[constant no, no
  literal no, build no, refill no, reader no]". It also fails on each of 13
  changes to the branch, at the part each breaks, while checks 1 to 12 pass
  on every one of them: the value written into
  `ui.R`, or into the `server.R` fallback; the value ""; the label "Every
  species"; `allowEmptyOption` added back; no placeholder; `selectInput()`;
  the entry last in the refill; the fallback back to ""; a server-side
  refill; the old `nzchar()` reader; `clock_species()` without "", or
  without the value.
- Measured on this Mac, R 4.5.2, shiny 1.14.0, selectize 0.15.2, Playwright
  1.62.1 Chromium, `PHE_LIVE=0`, no NEON token, at 1440 px (mouse) and 390 px
  (Pixel 7 profile, touch, taps): a `git archive` of `5e4d0b3` against the
  branch, `?site=HARV`, then the Clock tab. "Server" is the clock's scope line,
  which `server.R` builds from `input$clockSp`. Both widths gave the same
  results.

  | | `5e4d0b3` | branch |
  | --- | --- | --- |
  | HARV, the list when the clock opens | 20 species, no "All species" | 21 entries, "All species" first |
  | HARV first paint | Aralia nudicaulis L. | Aralia nudicaulis L. |
  | pick "All species" by pointer or tap | not in the list | sends "(all)", server: all species |
  | after a species (Acer rubrum L.) | not in the list | still first; sends "(all)", server: all species |
  | after a species, ArrowUp to the top and Enter | the top entry is Acer pensylvanicum L., which it sends | "All species"; sends "(all)", server: all species, focus stays |
  | Backspace, list closed | sends "", server: all species, placeholder "All species", focus stays | same |
  | STER (2 species) after change site and the Browse list | 2 entries, Triticum aestivum L. | 3 entries, "All species" first, Triticum aestivum L.; picking it sends "(all)", server: all species |
  | console errors | 0 | 0 |

- Accessibility markup of the "All species" entry, by how the list opened,
  three opens each at 1440 and at 390 px (counts per width; both widths gave
  the same): its place, `role="option"` and an id; then ArrowUp to it, and
  whether `aria-activedescendant` points at it and the live region says "All
  species". No screen reader was run.

  | how the list opened | `5e4d0b3` | `9b15820` (`allowEmptyOption`) | branch |
  | --- | --- | --- | --- |
  | from an unfocused field | not in the list | first 3 of 3; role and id 0 of 3; named 0 of 3 | first, role, id, named: 3 of 3 |
  | from a field that kept focus after a pick | not in the list | first 3 of 3; role and id 3 of 3; named 0 of 3 | 3 of 3 |
  | with ArrowDown | not in the list | first 3 of 3; role and id 3 of 3; named 0 of 3 | 3 of 3 |

  On the branch the entry is one element across opens (cached, as the species
  are); on `9b15820` it was a new element at each open.
- Sites: the shortest species lists are KONA and STER (2 each), then DCFS and
  STEI (3). No bundled site has `sel_sp` fall back to the entry: every site's
  most-monitored species is in its list (46 of 46, the app's own helpers over
  `data/sites/`).
- The other empty-value pickers, read only and not changed: `indSel` ("Pick a
  tagged plant...") is only a prompt, since the server ignores "" and the
  empty Plant Profile is the state before a pick; `xsSpecies` shows an empty
  entry only when the bundle has no species at two or more sites (the
  committed one has 132), so it is a status line, not a state to return to.
- `env -u NEON_TOKEN BOOT_PORT=7481 bash ci/local.sh` passed in 8 min 11 s on
  this Mac with Playwright importable: "All 13 UI contract checks passed.",
  "phone ok: ?site=SRER, then HARV through the picker, at 390 px; the band
  named HARV 1541 ms after Explore; no update refused", "manifest files ok:
  68 files match", "All local checks passed."
- Not verified: WebKit and Firefox, a real phone, a screen reader, the
  deployed app.
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge. The branch
  `automation/plant-phenology-data-refresh` was not touched.

## 2026-12-06 11:41 MST (2026-12-06 18:41 UTC) - [Claude] climate layer 2026-12-4, `climate_nbsp()` on the driver card, and the CI template's setter scan and phone session, on `layer/2026-12-4`; draft pull request, not merged

- Scope: branch `layer/2026-12-4` from `master` `dbae53d`. Changed:
  `R/climate.R`, `data/driver_priors.csv` and `scripts/test_climate.R`,
  copied byte for byte from the 2026-12-4 release (md5 `e30e92d5...`,
  `97cccfda...`, `14b198e3...`; `data/climate.rds` stays `7996ccc3...`);
  `server.R` (five calls); `scripts/test_ui_contracts.R` (three checks);
  `manifest.json` (three checksums); and from the suite CI template at
  TG-Data-Apps `990deec`: `.github/workflows/check.yml` (one step name),
  `ci/README.md`, `ci/local.sh`, `ci/parse.R`, the new `ci/phone.mjs`,
  `ci/setter-priority.R` and `ci/setter-priority.allow` (empty), and the phone
  lines in `ci/app.conf`. No bundle, index, feed or package record changed.
  Nothing is merged and nothing is live.
- The layer is wording only: no card line, tier or number changes in this app
  (the release notes, section 0.6). `scripts/test_climate.R` passes 90 checks,
  6 skipped, and `climate_ci_check("data", "terrestrial", "greenup_doy")`
  passes on table 2026-12-4. No version pin here needed a change.
  `scripts/verify_bundle.R` keeps its exact manifest file list; the layer adds
  no file, and it passed unchanged ("46 bundles, indexes, demo, and exact
  manifest").
- `climate_nbsp()` puts a no-break space beside the "=" in "r = " and "p = "
  and before a degrees C value. Wrapped in `server.R`: the card's setting,
  driver and caveat lines (308 to 310), the "in context" sentence in the driver
  modal (366) and the modal's setting line (385). Not the "Why this driver"
  line (386). The app prints no r or p of its own outside the card, so nothing
  else is wrapped, and nothing that is downloaded changes.
- Checks: `scripts/test_ui_contracts.R` has 12 checks (was 9): the four `ln$`
  lines pass through `climate_nbsp()`, so does the "in context" sentence, and
  `climate_nbsp()` is called five times and never on the "Why this driver"
  text. All three fail on `dbae53d` ("0 of 4"; the new script run beside
  master's `server.R`). Dropping the call from the caveat line, wrapping the
  why line, or unwrapping the context sentence each fails one of them.
- Measured on this Mac, R 4.5.2, shiny 1.14.0, Playwright 1.62.1 Chromium,
  `PHE_LIVE=0`, no NEON token, a `git archive` of `dbae53d` against the
  branch. For each line on screen in the card and in the open modal that holds
  "r =", "p =" or a degrees C value: a DOM Range from the letter (or the
  number) to the end of the value, and the count of line boxes
  `Range.getClientRects()` returns.

  | | `dbae53d` | branch |
  | --- | --- | --- |
  | NOGP at 375 px, statistics that broke from their value | 2 of 5 (the caveat's "r = ±0.76.", the context's "0.5 °C") | 0 of 5 |
  | WOOD at 375 px | 2 of 4 ("r = −0.85", "6.5 °C") | 0 of 4 |
  | NOGP and WOOD at 1440 px | 0 of 9 | 0 of 9 |
  | the 29 sites whose card prints an r and a p, at 375 px | 20 of 151, on 20 lines at 17 sites | 0 of 151 |
  | statistics holding U+00A0 | 0 | all |
  | console errors | 0 | 0 |

- CI template: `ci/parse.R` runs `ci/setter-priority.R`: "setters ok: 24
  observers in 9 R files". The 15 shared files equal the template byte for
  byte; `ci/setter-priority.allow` stays empty.
- `BOOT_PORT=7731 bash ci/local.sh` passed in 9 min 2 s, with "phone ok:
  ?site=SRER, then HARV through the picker, at 390 px; the band named HARV
  1639 ms after Explore; no update refused". `NODE_PATH=/nonexistent
  BOOT_PORT=7733 bash ci/local.sh` passed in 8 min 59 s with the one line
  "phone check skipped: Playwright cannot be imported".
- Not verified: WebKit and Firefox, a real phone, the deployed app. The stale
  branch `automation/plant-phenology-data-refresh` was not touched.
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-06 10:26 MST (2026-12-06 17:26 UTC) - [Claude] the overlay's 5 s lift is stored in `smtSafetyTimer`, on `fix/overlay-timer`; draft pull request, not merged

- Scope: branch `fix/overlay-timer` from `master` `75086d6`. Changed:
  `www/app.js` (`smtLoadStart()`), `manifest.json` (one checksum),
  `scripts/test_ui_contracts.R`, `scripts/check_tab_after_load.mjs`. No
  bundle, index, feed or package record changed. Nothing is merged and
  nothing is live.
- Before: the 5 s lift inside the 90 s safety net was a bare
  `setTimeout(smtLoadDone, 5000)`, not stored in `smtSafetyTimer`, so neither
  `smtLoadDone()` nor the next `smtLoadStart()` could clear it: a load started
  inside those 5 s had its overlay closed by the earlier load's lift. It is
  now `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, as in Small Mammal
  (PR 115). The note was already put back at each start (`data-base`), so it
  is unchanged.
- Checks: `scripts/test_ui_contracts.R` (9 checks, was 8): every timer
  `smtLoadStart()` sets is stored in `smtSafetyTimer`, the one timed lift is
  `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, and both functions clear
  the timer first. It fails on `75086d6` ("(1 of 2)", the new script run in a
  `git archive` of `75086d6`). `scripts/check_tab_after_load.mjs` now also
  runs the safety net on Playwright's clock, at 1440 and 390 px: up at 89 s
  with the page's note and at 91 s with the 90 s note, down by 96 s; then a
  second start 92 s into a first one, right after a `loadDone` and with none
  between, must open with the page's note and still be up 10 s later.
- Measured on this Mac, R 4.5.2, headless Chromium 151, 2026-12-06, `git
  archive` of `75086d6` and of the branch, each run with `PHE_LIVE=0`, no NEON
  token:

  | | `75086d6` | branch |
  | --- | --- | --- |
  | sites that keep the chosen tab (SRER, HARV, KONZ, JORN, MOAB) | 5 of 5 | 5 of 5 |
  | safety-net checks passed (1440 and 390 px) | 12 of 16 | 16 of 16 |
  | a second start 92 s into a first (with or without a `loadDone` between), 10 s later | down (the first load's lift closed it) | up, note "Building the phenology clock..." |
  | cold `?site=SRER`, console errors at 1440 and 390 px | 0 | 0 |

- `BOOT_PORT=7723 bash ci/local.sh` passed.
- Not verified: WebKit and Firefox (Chromium only), a real phone, the deployed
  app, and a real slow load (the check calls `smtLoadStart()` with no load
  behind it).
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-06 04:21 MST (2026-12-06 11:21 UTC) - [Claude] focus moves to the hero band after a load that opened a site, on `fix/focus-after-load`; draft pull request, not merged

- Scope: branch `fix/focus-after-load` from `master` `75ab1ee`. Changed:
  `server.R` (the end of `ingest()`), `www/app.js` (two focus functions and
  the `loadDone` handler), `www/phe.css` (two rules), `manifest.json` (three
  checksums), `scripts/test_ui_contracts.R`. No bundle, index, feed or package
  record changed. Nothing is merged and nothing is live. The lead's decision
  on items 4 and 5 (option c): Mosquito's focus after a load with Water
  Chemistry's guard, in this app, My Little Inverts and Small Mammal.
- Before: the app moved no focus after a load. After a cold `?site=` load or a
  picker switch, focus stayed on the page body, and a switch left the page
  630 to 903 px down with the hero band out of view.
- `server.R`: `ingest()`'s `loadDone`, sent from `session$onFlushed()`, now
  carries `list(ok = TRUE)`. The three refused loads (no observations, an
  empty code, a site that is not bundled) still send `list()`.
- `www/app.js`: `smtFocusHeroBand()` and `smtFocusHeroOnNextRender()` from
  Mosquito `aa0426a`, with the guard from Water Chemistry `0adbb69`
  (`wcFocusBand`). The `loadDone` handler lifts the overlay, then on ok focuses
  `#heroStats .hero-band` (`tabindex="-1"`) unless the person is on a visible
  control outside the splash and the map popup. It focuses with
  `preventScroll`; when the band's top is off screen the page goes to the top,
  where the band sits under the top bar and the plant picker. A scroll still
  running at ready is stopped first (an instant `scrollTo` to the current
  position): in My Little Inverts, whose `html` has `scroll-behavior: smooth`,
  a running scroll carried a band that took focus in view off screen. This app
  has no smooth scrolling, so there the stop covers a fling or a scripted
  smooth scroll. If the band is not in place at ready, focus waits for the
  hero's next render (15 s limit).
- `www/phe.css`: the app's ring (the skip link's and the QC flags': 2 px
  `var(--green)`, offset 2 px) for keyboard focus; none for pointer focus.
  `--green` #1f7a3f is 4.85:1 on the light page and 3.27:1 on the dark
  #0f1c16 (computed).
- Checks: `scripts/test_ui_contracts.R` (8 checks, was 4): one `loadDone`
  carries `ok = TRUE`, from `session$onFlushed()`, and every other sends
  `list()`; the handler focuses only on ok and nothing else calls
  `smtFocusHeroBand()`; the focus keeps the guard, stops a running scroll, sets
  `tabindex -1`, uses `preventScroll` and goes to the top only when the band is
  off screen; the ring. The `smtLoadDone()` check reads the new handler. On
  `master` the first new check fails ("server.R: one loadDone carries ok =
  TRUE, ..."), and each of 13 mutants fails the matching check (ok on a refused
  send or on none; no ok gate; no guard; no splash and popup in the guard; no
  `preventScroll`; always to the top; no `tabindex`; no scroll stop; the stop
  after the measure; no ring; an extra focus caller; an extra `smtLoadDone()`
  caller).
- Measured on macOS arm64, R 4.5.2, headless Chromium 151, `git archive` of
  `master` and of `5d7fb10`, `PHE_LIVE=0`, no NEON token, every non-local
  request refused. One session per width (cold `?site=SRER`, then picker
  switches), and a second for the cold case with the help button focused
  before ready.

  | at 1440 and 390 px | `master` | branch |
  | --- | --- | --- |
  | cold `?site=SRER` | page body | band focused, ring shown, in view, scrollY 0 |
  | switch by key (Enter on HARV's Explore) | page body, page 630 / 756 px down | band focused, ring shown, in view, scrollY 0 |
  | switch by mouse (SRER's Explore) | page body, page 877 / 903 px down | band focused, no ring (pointer), in view, scrollY 0 |
  | help button focused before ready, switch | help button, page 724 / 827 px down | help button, page 724 / 827 px down |
  | help button focused before ready, cold | help button | help button |
  | a smooth scroll from 0 to 700 px running at ready | page body, page at 700 px | band focused, in view, scrollY 0 |
  | refused (`pickSite` ZZZZ, focus on body) | page body, `loadDone` `[]` | page body, `loadDone` `[]` |
  | console errors | 0 | 0 |

  The band's outline on keyboard focus is `solid 2px rgb(31, 122, 63) offset
  2px`. Screenshots at 1440 and 390 px
  show the whole ring; no ancestor clips it. `scripts/check_tab_after_load.mjs`
  on `5d7fb10`: 5 of 5 sites keep the chosen tab (exit 0).

- `neon-app-revision` (md5 of `manifest.json`) is now
  `ef15020adbfde0b737ef0ea6bc1dd4f0` (was `483bb71499a857678f6ba654cd0ddf8c`).
- `BOOT_PORT=7495 bash ci/local.sh` passed (UI contracts 8, bundle identity
  27, helpers 83, climate 86 passed and 5 skipped, release verification,
  boot, manifest 68 files).
- Not verified: WebKit and Firefox (Chromium only), a screen reader's reading
  of the focused band, a real phone, the deployed app, and the next-render
  fallback (in every measured load the band was in place at ready).
- Open, not changed here: the 90 s safety net's 5 s lift in `smtLoadStart()`
  is a bare `setTimeout(smtLoadDone, 5000)`, so a late lift can close a later
  load's overlay (Small Mammal stores it in `smtSafetyTimer`, PR 115).
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-05 23:49 MST (2026-12-06 06:49 UTC) - [Claude] a tab chosen at ready stays chosen, and the picker draws after a `?site=` load, on `fix/ready-after-flush`; draft pull request, not merged

- Scope: branch `fix/ready-after-flush` from `master` `c57ad2a`. Changed:
  `server.R` (the end of `ingest()`), `www/app.js` (`animateCount()` and the
  `kickMaps` handler), `manifest.json` (two checksums), `ci/test.sh`, and two
  new scripts. No bundle, index, feed or package record changed. Nothing is
  merged and nothing is live.
- The defect: `ingest()` sent `countUp` and `loadDone` at once, while
  `nav_select("tabs", "overview")` waits for the end of the flush, so a tab
  chosen when the overlay lifted was switched back when the flush landed. The
  hero count-up also hid the overlay itself, partway through that flush. Both
  messages now go from `session$onFlushed(..., once = TRUE)` and
  `animateCount()` only counts (the Plant Diversity pull request 39 fix).
  Refused loads still send `loadDone` at once; they switch no tab. The overlay
  now lifts about 0.4 s later than before (SRER cold: 1.2 to 1.9 s on `master`,
  1.6 to 2.2 s here), once the hero has drawn.
- After a `?site=` load, "change site" showed the picker with zoom buttons
  only (0 layers, 0 tiles): Leaflet holds back a render that arrives while the
  map is hidden until the widget's own `resize()` runs, and `invalidateSize()`
  does not call it. `kickMaps` now calls it for `nationalMap` once the map has
  a width.
- Checks: `scripts/test_ui_contracts.R` (4 checks, run by `ci/test.sh`) fails
  when a block that calls `nav_select("tabs", ...)` sends `countUp` or
  `loadDone` outside `session$onFlushed()`, when `countUp` is sent at once
  anywhere, when anything but the `loadDone` handler calls `smtLoadDone()`, and
  when `kickMaps` stops resizing the picker; all four fail on `master`.
  `scripts/check_tab_after_load.mjs` is the browser check (exit 0 kept, 1
  switched back, 2 could not run): on `master` 5 of 5 sites switched back
  (exit 1), on this branch 5 of 5 kept (exit 0).
- Measured on macOS arm64, R 4.5.2, headless Chromium 151, `git archive` of
  `master` and of this branch, NEON requests blocked (none made). Cold: SRER,
  HARV and KONZ, 3 runs each, a tab clicked the moment the ready message ran
  and checked 2 s later. In session: change site, then the next site's popup
  Explore, 3 times.

  | | `master` | branch |
  | --- | --- | --- |
  | cold, tab kept at ready (1440 px) | 0 of 9 | 9 of 9 |
  | in session, tab kept at ready (1440 px) | 0 of 3 | 3 of 3 |
  | the same at 390 px, cold and in session | not run | 9 of 9, 3 of 3 |
  | ready before the hero named the site | 12 of 12 | 0 of 12 |
  | picker drawn after `?site=` load and change site | 0 of 3 | 3 of 3 (50 layers, 15 tiles) |

  On `master` the in-session runs had to start from the bare URL, because the
  picker was blank after the deep link. Count-ups reached their targets, the
  address kept `?site=`, the overlay was hidden and `ddl-app-ready`
  (`plant-phenology-v1`) was set in every run; no console error at 1440 or
  390 px. The app does not move focus on load, on `master` or here.
- The probe's popup step matched the site code as a whole word, and this
  popup's text runs the code into the state ("SRERArizona"), so the first
  in-session runs could not find the Explore button on either tree. They were
  repeated on both trees with a plain match; the app was not at fault.
- `neon-app-revision` (md5 of `manifest.json`) is now
  `483bb71499a857678f6ba654cd0ddf8c`.
- `BOOT_PORT=7434 bash ci/local.sh` passed.
- Left: the `check` run on the pull request, the lead's review and merge, and
  the `live` workflow after the merge.

## 2026-12-05 20:56 MST (2026-12-06 03:56 UTC) - [Claude] shared climate layer 2026-12-3 on `drivers/2026-12-3`; draft pull request, not merged

- Scope: branch `drivers/2026-12-3`, cut from `master` `b99047a`. The suite's
  climate layer moves from 2026-12-1 to 2026-12-3: `R/climate.R`,
  `data/driver_priors.csv` and `scripts/test_climate.R` were copied byte for
  byte from the release and each md5 checked (`bb8fc3a7`, `1d82047d`,
  `bd4ad47a`); `data/climate.rds` was already the release file (`7996ccc3`).
  Also changed: `server.R` (the detail view's short-record sentence and the
  latitude chart's width), `ci/app.conf`, `ci/test.sh`,
  `scripts/write_manifest.R`, `scripts/verify_bundle.R`, `manifest.json` (68
  files) and two docs. No bundle, index, feed value or estimator changed.
  Nothing is merged and nothing is live.
- The layer now reads `data/driver_priors.csv` beside `data/climate.rds` and
  hides the card when the table is missing or is the older copy inside the
  weather file, so the table is now a published file. It joins `APP_FILES`, the
  manifest writer's list and the exact manifest file set in `verify_bundle.R`.
  Without that last one the gate stopped with "manifest file set differs:
  missing=[] extra=[data/driver_priors.csv]", and so would every refresh, whose
  validate step runs `write_manifest.R` and then `verify_bundle.R`. `ci/test.sh`
  runs `climate_ci_check("data", "terrestrial", "greenup_doy")` after the
  climate test; it checks the table's md5, the weather file, the settings, and
  that the manifest lists the layer, the table and the weather file.
- Cards, measured at all 46 sites from the committed feed with `master`'s
  layer and with this one: no tier, setting or driver line changes, and all 46
  cards equal the release's pinned answers. 42 caveat lines change wording
  only:
  - 25 no-clear-link lines add "yet" and the r a record this short would need.
    HARV: "No clear link yet in these 8 years, 2016 to 2024: r = −0.39, p =
    0.36. A record this short can only show one beyond about r = ±0.68.";
  - 13 short records drop "Six are needed before a direction is stated." and
    read "n of 6 years so far." (BARR, DSNY, MOAB, RMNP, SJER, SOAP, TEAK) or
    "0 usable years so far." (DCFS, KONA, ONAQ, STEI, STER, YELL);
  - DELA, TREE, UNDE and WOOD read "Suggestive, not settled: p = ..." (a colon
    where a full stop was).
  Tiers stay 25 no clear link, 4 suggestive, 13 too few years, 4 with no
  stated driver. The live app (revision `3b516399`, `master`'s manifest) was
  read at HARV, NIWO, SOAP and DELA and prints `master`'s lines exactly.
- The detail view's own sentence under six years now reads as the card does,
  "3 of 6 years so far." at SOAP ("year-pairs" only where the driver is
  lagged; no green-up driver is). It read "3 usable year-pairs so far. Six are
  needed before a direction or a correlation is shown.", "year-pairs" at every
  site.
- The latitude chart (`output$gradientPlot`) read its width straight from
  `session$clientData` to wrap its notes, so every pixel of width change redrew
  it and swapped it for the spinner. It now reads `chart_width("gradientPlot")`,
  the steadied width from the Small Mammal Tracker (PR 111): taken once,
  replaced only on a change of 24 px or more, kept while the chart is hidden.
  No other raw width read is left. Measured in headless Chromium at HARV on
  Across sites, 1440 and 390 px, counting the chart's redraws: on `master`, 1
  on first show, 6 more after six 17 px width changes, 1 after a real resize;
  on this branch, 1 on first show, none after the six small changes, 1 after a
  real resize.
- Refresh: `refresh-data.yml` builds the candidate in the checkout and nothing
  in it deletes from `data/`; it regenerates the manifest (which now lists the
  table) and runs `verify_bundle.R` before packing `data/`, `data-sample/` and
  `manifest.json` whole; the publisher wipes both folders and unpacks that
  tarball. So `data/climate.rds` and `data/driver_priors.csv` survive a
  refresh, and the candidate's manifest carries both checksums.
- Commands and results (macOS, R 4.5.2, Node 24, Playwright 1.62 with
  Chromium):
  - `BOOT_PORT=7412 bash ci/local.sh` passed on the final tree in 8 min 22 s:
    27 bundle-identity fixtures, 83 helper tests, 86 climate checks (5 skipped,
    as in every app copy), the climate release check, `data/` and
    `data-sample/` equal a rebuild, `verify_bundle.R` passed with 0 oracle
    mismatches, boot, 68 manifest files;
  - the app on port 7412 with no NEON token and live fetch off, headless
    Chromium at 1440 and 390 px, HARV, SRER, NIWO and PUUM: the card and its
    detail view show the lines above (SRER's card is unchanged: no stated
    driver, "Waiting for a separate summer green-up date to set against the
    monsoon onset date."); PUUM has no bundle, so the app stays on its cover
    and shows no card. No console error, no zero-width widget, and every
    output drew once on the way to the Onset Lab. SOAP and DELA were read the
    same way at 1440 px. Screenshots are in
    `neon-polish-2026-12/shots/drivers-v3/phenology/`.
- Not verified: `check` on the pull request (the package comparison runs only
  in CI), the deployed app after a merge, Safari, a real phone. The README
  images were not retaken; they show SRER, whose card did not change.
- Next action: the lead reviews the draft pull request. After a merge, `check`
  and `live` on the merge commit; the live revision moves and HARV reads "No
  clear link yet in these 8 years". Leave `automation/plant-phenology-data-refresh`
  alone.

## 2026-12-05 12:10 MST (2026-12-05 19:10 UTC) - [Claude] December review items built on `method/2026-12-review-items`; draft pull request, not merged

- Scope: branch `method/2026-12-review-items`, cut from `master` `5932262` and
  merged up to `4b1e282`. Rule sheet, oracle, helpers, server, PDF report,
  codebook, tests, the gate, all 46 site bundles, the demo bundle and the four
  indexes (rebuilt from the observations already in the committed bundles; no
  NEON or Daymet download), `manifest.json`, README, six of the eleven
  screenshots and three docs. Pushed as a draft pull request, "Green-up method:
  December review items". Nothing is merged and nothing is live.
- Order of work. `scripts/headline_rules.md` was amended first (sections 3b, 6,
  7, 8, 8c, 9, 10, 11, 12, 13). `scripts/headline_oracle.R` was rewritten from
  the sheet alone, without reading `R/`. The helpers followed. The first run
  with both gave 0 mismatches at all five levels, and five readings both sides
  already shared were then written into the sheet as plain statements (day
  numbers in 3b come from each row's own dayOfYear; phase-gap rows are in
  neither site share; `greenup_n_species_short` uses the three-season floor; the
  roster labels use the new vote; a plant with no scientificName makes no leaf
  trend point).
- What the rule changes, in the sheet's words:
  - 3b: a plant-year whose green-up phase went unrecorded for more than 31 days
    before its first 'yes' keeps its values (`greenup_phase_gap` in the export)
    and is left out of every summary. 127 plant-years, 110 of them in supported
    years (JORN 2021 24 of 24, ONAQ 2021 32 of 35, YELL 2021 30 of 67, GUAN 2021
    17 of 41).
  - 6: a species votes with 3 or more plants over 2 or more calendar years.
    Where fewer than half the voting species start within 30 days of the site
    median the status is `species_spread` and no single day is published.
  - 7 and 8: `leaf_active_min`, the span the visits prove, goes through the same
    medians as the midpoint value; every "at least" label prints it.
  - 8c: leave-one-out columns for green-up (by year and by species) and for
    leaf-active (by year).
  - 9: fit W (a year effect and a species effect on every point) replaces fits
    A, B and C, with a one-year-out check before a direction is stated.
  - 11: a range site keeps a filled marker with a bar and stays in the latitude
    fit. 12: export flags.
- Measured against `master` (`4b1e282` carries the same `data/site_index.rds` as
  `5932262`), from the two committed index files:
  - green-up headline: 11 of 46 sites change. CLBJ 60 to 59, GUAN 44 to 42, JERC
    69 to 72, MOAB 80 to 78, OSBS 70 to 67, SCBI 83 to 80, SOAP "74 to 106" to
    "62 to 108", YELL "132 or earlier" to "131 or earlier"; SRER "50 to 72",
    JORN 92 and LAJA 157 to no single day (half the species between day 22 and
    90, 61 and 122, 149 and 196). Statuses now: 31 point, 4 range (BLAN, LENO,
    OAES, SOAP), 4 upper bound (BARR, NIWO, ONAQ, YELL), 3 no single day, 4
    short record (DCFS, KONA, STEI, STER);
  - days carrying leaves: the value is unchanged at every site; the "at least"
    label drops at all 27 lower-bound sites, by 2 to 19 days (ONAQ 100 to 81,
    LAJA 336 to 322, CLBJ 257 to 245, TOOL 92 to 90);
  - trend verdicts (computed when the app runs): green-up at ABBY, BLAN, JERC
    and SCBI goes from "direction not claimed" to "no detectable shift", ORNL
    the other way; leaf-active at CPER and OAES goes to "no detectable shift".
    After: green-up 28 no shift, 1 not claimed, 17 too few years; leaf-active
    22 no shift, 24 too few years. No site states a direction;
  - leaving one out: green-up moves 7 days or more at 16 of the 39 sites with a
    day or a bound (YELL 25, SOAP 21, ONAQ 20, WOOD 17); leaf-active at 19 of 42
    (SRER 52, SOAP 51, WREF 39). SRER's 358 days carrying leaves reads 306
    without one of its six years.
- The Atlas feed and the driver card. `data/annual_signals.rds` keeps its 369
  rows, its 100 missing values and its 126 thin flags. 48 values change, at 8
  sites, by one constant per site: CLBJ -1, GUAN -2, JERC +3, JORN -8, MOAB -2,
  OSBS -3, SCBI -3, SOAP +5 days. That is the site's species median moving; no
  year-to-year difference changed. YELL's median also moved (132 to 131) but it
  has no valued year. The driver card was measured at all 46 sites with
  `master`'s feed and with this branch's: tier, stated driver, years tested, r,
  p, adjusted p and the card's text are identical at every site (25 no clear
  link, 4 suggestive, 13 too few years, 4 with no stated driver). The four
  suite climate files (`R/climate.R`, `data/climate.rds`,
  `data/driver_priors.csv`, `scripts/test_climate.R`) are byte-identical to the
  suite package.
- Not changed, and left for the Atlas side to judge:
  - the feed still anchors SRER, JORN and LAJA at the species median (68, 84,
    157), which the app no longer shows as a day there. The year-to-year
    differences are unaffected;
  - `annual_greenup_index()` does not leave out `greenup_phase_gap`
    plant-years, and the feed's rule is not in the rule sheet. Two such
    plant-years sit inside its rows (CPER 2020, OSBS 2020); leaving them out
    changes no value, thin flag or note (measured by building the feed both
    ways in memory). The change would be `& !gap_flag(g)` on the line that
    picks the feed's rows.
- Stored data: `obs` and `inds` are identical to `master`'s in all 46 bundles;
  `ind_summary` gains `leaf_active_min`, `greenup_upper_bound`,
  `flower_lc_years` and `flower_upper_bound`.
- On screen (the display pass):
  - no single day: the tile reads "Day 22 to 90" labelled "half the species",
    and the line under it "No single green-up day: the 12 species start from
    day 6 to day 216. 1 of them has only two seasons." The same wording is in
    the picker popup, the site card, the sampling view, the PDF and the site
    summary CSV; the national map draws these sites grey with a "no single day"
    key; the latitude view counts them in its note and does not plot them. With
    fewer than 8 voting species the tile would read "Day {min} to {max}"
    labelled "the {n} species" (no site is in that case on RELEASE-2026);
  - a point: "Median over 19 species (199 plants). Half the species: day 106 to
    120." A range: "It lies between day 66 and day 86." Votes on two seasons are
    counted ("19 species, 16 of them with only two seasons (178 plants)" at
    TREE);
  - leaving one out, in the sampling view, the PDF and the site summary CSV:
    "Leaving out any one year or any one species moves this day by up to 2
    days." It says "the median" beside a range and "this bound" beside an upper
    bound, and is absent where no day is shown. The leaf-active line reads
    "Leaving out any one year moves the leaf-active median by up to 4 days.";
  - every "at least N days" prints `leaf_active_min` (site card, the Overview
    line, plant card and profile, plot map popup, Search, the leaf-active
    latitude hover and banner, the species plot, the trend plot hover, PDF,
    site summary CSV);
  - the latitude view draws a bar from the lower to the upper day on BLAN,
    LENO, OAES and SOAP and notes "bar: the days the median lies between (4
    sites, kept in the fit)". 35 sites are drawn, 1 grey (SJER), 11 not plotted
    (3 with no shared season, 4 upper bounds, 4 short records);
  - exports: `greenup_phase_gap`, `flower_left_censored` and `leaf_active_min`
    are in the per-year list, the backfill list and the zip README; three
    columns PR #20 exported without a codebook row now have one (`roster`,
    `greenup_last_no_date`, `greenup_interval_days`);
  - the Onset Lab's driver card already says SRER and JORN have two green-ups a
    year and states no driver there. The new tile says the same thing from the
    species' days; neither text repeats the other.
- Wording implemented and waiting for the lead's yes:
  - "leaf-active days showed no detectable shift" (past tense for both metrics);
  - ORNL green-up: "changed -1.4 days/yr (95% interval -2.8 to just below 0),
    but the interval reaches zero when a single year is left out (0 of 8 hold),
    so no direction is claimed." A bound that rounds to 0.0 without being zero
    prints "just below 0" or "just above 0";
  - too few years: "Only 1 year here can be compared within species; about 6
    are needed." and "No year here can be compared within species; about 6 are
    needed."
- Fixed on the way, both on the latitude screen: the leaf-active caption above
  the plot now wraps to the card (it ran off the right edge at 390 px), and the
  visit-interval note is one sentence (on a phone it broke into three narrow
  columns).
- Seen on screen and not fixed here (older than this branch, or a decision):
  - picker map at 390 px: the zoom control covers the top-left of the SRER
    popup, so the site name starts "Rita"; both buttons are clear. Fix:
    `autoPanPaddingTopLeft = c(5, 95)` in the picker's `popupOptions()`. Left
    alone because it changes the suite picker contract;
  - Across sites, leaf-active banner: "They are driven by temperature and
    water". Suggested: "They follow temperature and water and sort by biome";
  - upper-bound insight line: "greens up by Mar 15 or earlier (day 74 or
    earlier)" says "by" and "or earlier" together;
  - Search and the species plot give one species two "at least" values at one
    site (*Bromus tectorum* at ONAQ: 73 days over 35 plants from
    `data/search_index.rds`, 76 over 33 from `data/national_onsets.rds`). Each
    follows its own documented rule;
  - where leaf-active is a lower bound the marker still sits at the midpoint
    value: the plot map key at ONAQ runs 99 to 106 while its popups say "at
    least 81 d/yr", and the latitude view draws ONAQ at 100;
  - on a phone the trend panel's notes sit over the rotated 2020 label, the
    year ticks touch the first legend entry, and a long "nothing to plot" note
    is clipped; at ONAQ, JORN and LAJA on a desktop six or seven note lines
    squeeze the trend plot and the 2020 label runs over the last of them. The
    note, legend and margin code in `output$trendPlot` is `master`'s;
  - Onset Lab: a quadrant label sits under dots at ONAQ and KONZ; ONAQ's driver
    card reads "0 usable years so far" (suite climate text);
  - JORN's tile wraps to two lines at 390 px ("Day 61 to" over "122").
- README: "How the numbers work" and step 2 describe the no single day case,
  the two-year vote, the leave-one-out line and fit W. Six screenshots were
  retaken from this build and differ from `master`'s (the picker popup, the
  SRER overview, the trend panel, the Onset Lab caption, Across sites, and one
  Search cell: SCBI red maple "at least 32 days" to "at least 28 days"). Five
  came out byte for byte the same.
- Commands and results (macOS, R 4.5.2, Node 24, Playwright with Chromium):
  - `BOOT_PORT=7496 bash ci/local.sh` passed on the final tree: 82 helper
    tests; `data/` and `data-sample/` equal a rebuild of the committed bundles;
    `verify_bundle.R` with 0 oracle mismatches over 46 sites, 369 site-years,
    34,474 plant-years, 710 species rows and 92 trend rows; boot; 67 manifest
    files;
  - the app on a local port, headless Chromium at 1440 and 390 px: first
    screen, Onset Lab, sampling view, latitude view and trend panel at SRER,
    JORN, LAJA, HARV, ONAQ and KONZ, each image looked at, and the text of the
    tiles, the driver card, the banners and the sampling view read by the
    script: no sideways scroll, no console error, no "n/a" or "NA" where a
    number belongs, nothing clipped after the two fixes above. A second pass
    covered all 46 picker popups, eight site cards, a plant profile, the plot
    map, both latitude hovers, Search, About, and the first screen at STER,
    BLAN, SOAP, TREE and ORNL. "n/a" remains in four deliberate places, each
    with its reason beside it: the tile and the site card of a short-record
    site, the PDF's green-up coverage tile at the same four sites ("undefined
    without a supported season"), and a Search green-up cell for a species with
    no green-up there;
  - the PDF report, the site summary CSV and the zip were downloaded from the
    running app at the six sites. The CSVs were read whole and the PDFs as
    text; page one of the SRER, LAJA, ONAQ and BLAN reports was looked at as an
    image. The PDF was also rendered for all 46 sites straight from the report
    function and read as text: no "NA", "NaN" or "Inf";
  - `node scripts/readme_shots.mjs` wrote the eleven README images. A second
    session on the same tree (no code changed between the runs) ran the gate,
    the screen pass, the downloads and the PDFs again, looked at every image,
    and retook the six changed README images: byte for byte the same.
- Not verified: Safari, Edge, a real phone. The deployed app (nothing is
  merged). `check` on the pull request. Pages two to four of the PDF were read
  as text only. The rule changes came from the iris and hk reviews, and the
  oracle reproduced the values they reported; the second review, of the built
  tree with its screens and final copy, has not been done.
- Next action: the second review (iris for phenology, hk for statistics) on the
  built tree and its copy. Then the owner reads the before and after table in
  the pull request and decides the SRER point (keep the no single day rule, or
  go back to a range there). After a merge, `check` and `live` on the merge
  commit; then a refresh dispatch only once `master` is quiet.

## 2026-12-05 08:30 MST (2026-12-05 15:30 UTC) - [Claude] PR #14 and PR #20 are live; README retaken; December refresh reproduces the bundles

- Scope: branch `docs/post-merge-2026-12`, cut from `master` `5932262`. README,
  `assets/`, one new script and three docs. No app file, data file or
  `manifest.json` changed, so the deployed bundle is the same. The owner's clone
  was only fetched.
- PR #14 merged 2026-12-05 06:19:54 UTC as `790b4be` (the owner). On that commit
  `check` passed (06:19:58 to 06:38:30) and `live` passed (to 06:20:54). At 12:57
  UTC the live app served `<meta name="neon-app-revision">`
  `567a1559d74f49a723898584a339a4fd`, the md5 of that commit's `manifest.json`
  (read in a browser).
- PR #20 (`effort/2026-12`, the sampling-effort pass, built in another session)
  merged 14:31:59 UTC as `5932262`. `check` and `live` passed on it; the md5 of its
  `manifest.json` is `bc16549280102eff9b98d6d72518e8ba`. It rewrote rule sheet
  section 6 so each species counts once in the site green-up day, and added the
  "How this site was sampled" view, roster marks on the trend charts and
  `data/annual_signals.rds`. It changed no site bundle.
- What PR #20 did to the green-up headline, measured here from the two committed
  `data/site_index.rds` files (`790b4be` against `5932262`): 34 of 46 sites
  changed. ABBY 106 to 96, BLAN 77 to "66 to 86", BONA 138 to 136, CLBJ 65 to 60,
  CPER "79 to 96" to 85, DEJU 144 to 140, DSNY 51 to 28, GRSM 90 to 88, GUAN 40 to
  44, HEAL 141 to 142, JERC 80 to 69, JORN 79 to 92, KONZ 92 to 94, LAJA "144 to
  160" to 157, LENO "46 to 70" to "53 to 68", MOAB 62 to 80, NIWO "158 or
  earlier" to "159 or earlier", NOGP 100 to 116, OAES 66 to "57 to 77", ONAQ "49
  or earlier" to "74 or earlier", ORNL 80 to 82, OSBS 68 to 70, RMNP 155 to 147,
  SCBI 90 to 83, SERC 90 to 89, SJER 64 to 55, SOAP "62 to 110" to "74 to 106",
  SRER "73 to 91" to "50 to 72", TALL 78 to 74, TEAK 154 to 159, TOOL 158 to 160,
  TREE 128 to 113, WOOD "86 or earlier" to 126, WREF 138 to 116. Unchanged: BARR,
  BART, DELA, HARV, MLBS, UKFS, UNDE, YELL and the four sites with no value
  (DCFS, KONA, STEI, STER). The species' own days behind a headline span 90 days
  or more at 13 of the 42 sites with a value (SRER day 6 to 216, LAJA 100 to 234).
- December refresh: the scheduled run 47524643428 started 13:22 UTC from
  `790b4be`. It fetched RELEASE-2026 from NEON, rebuilt the 46 bundles, the
  indexes, the demo bundle and `manifest.json`, and passed every gate (50 helper
  tests; oracle 46 sites, 369 site-years, 34,474 plant-years and 710 species rows
  with 0 mismatches). The candidate artifact was downloaded and compared with
  `790b4be`: all 51 files are byte-identical. So NEON has no new released data,
  and the raw path, including the identity-row rule, reproduces the PR #14
  bundles. The publish job then failed on its own guard ("master moved from
  790b4be to 5932262; rebuild the candidate"), so nothing was published. That is
  the guard working: the candidate carried the indexes from before PR #20. The
  run shows red in the Actions list. Nothing is waiting to merge.
- The review branch `automation/plant-phenology-data-refresh` still holds the
  2026-11-07 candidate `e5c7546` (built on `b6bc165`, before PR #14). Never merge
  it. The next scheduled run replaces it.
- README: the eleven screenshots in `assets/` were retaken from `5932262` at SRER
  (and again from `9dbeb6d` once PR #22 had merged at 15:53 UTC: ten came out
  byte for byte the same and the Onset Lab image was replaced)
  with the new `scripts/readme_shots.mjs` (Playwright, Chromium; one command
  against a running app; `SHOTS=a,b` retakes some). The quality-check example is
  now plant SRER.06210: no SRER plant shows the all-clear above a two-record
  "already underway" note any more (all 219 were checked). Text corrected for what is live: SRER reads
  "50 to 72"; the green-up row says each species counts once and why; the tagged
  plants row no longer calls the roster fixed; the sampling view, the trend marks
  and `data/annual_signals.rds` are named; two alt texts match their images.
- Repository setting: ruleset `master requires check` (id 28818545), created
  2026-12-05 at the owner's request. `check` (GitHub Actions) is required on
  `master`, force pushes and deletion are blocked, and a repository admin can
  bypass only from a pull request page. Remove it under Settings, Rules.
- Seen in the app while taking the screenshots, not fixed here:
  - trend panel at SRER: the caption above the plot runs to six lines and the
    "20 species from 2021" label sits on the 365-day lines;
  - a plant card in the Onset Lab says "6 yr watched (any metric)" where the
    plant's profile says "9 years watched" (SRER.06230);
  - about 25 velvet mesquite share one Onset Lab position (day 88, 365 days), so
    a tap pins whichever dot is on top.
- Commands and results (macOS, R 4.5.2, Node 24, Playwright 1.62.1):
  `node scripts/readme_shots.mjs http://127.0.0.1:7493` wrote eleven files (ten at
  1600 x 1000, the phone shot at 739 x 1600, each under 400 KB);
  `BOOT_PORT=7493 bash ci/local.sh` passed on the final tree (helper tests,
  `data/` and `data-sample/` equal a rebuild, `verify_bundle.R` with 0 oracle
  mismatches over 46 sites, 369 site-years, 34,474 plant-years and 710 species
  rows, boot, 65 manifest files).
- Not verified: Safari, Edge, a real phone. The deployed app was checked only
  through `live` and the revision tag, not walked in a browser after PR #20.
- Next action: the review items deferred on 2026-12-04 are being re-derived on
  the species-equal rule on branch `method/2026-12-review-items`. When that pull
  request merges, run `scripts/readme_shots.mjs` again.

## 2026-12-04 22:45 MST (2026-12-05 05:45 UTC) - [Claude] PR #14 brought up to `master`, reviewed again, not merged

Revised 22:51 MST the same evening, after hk's re-check of the review fixes.

- Scope: worktree branch `pr14/merge-master`, pushed to
  `fix/phenology-audit-12-13` (PR #14). `origin/master` `a2cbd6a` was merged
  into the October head `1e6f5f8` (merge base `b6bc165`, 16 conflicted files);
  the merge commit is `7479d2b`, and two commits of review fixes follow it
  (`b9a2fcd` and the one that carries this line).
  Nothing was merged to `master`, dispatched or deployed. The owner's clone was
  only fetched.
- Why now: on `master`, `individual_summary()` reassigns `greenup`, `flower`,
  `leaf_off` and `leaf_active` inside one `summarise()` and then counts years from
  the collapsed value, so `greenup_n_years`, `flower_n_years` and
  `leaf_active_n_years` in the per-plant export are 0 or 1 (ABBY: 205 plants at 1,
  24 at 0, while `n_years` runs 1 to 9). This branch computes the counts first.
- Review branch: at 2026-12-05 05:38 UTC `automation/plant-phenology-data-refresh`
  still held the 2026-11-07 candidate `e5c7546`, which the December record below
  already judged as no new data. The 2026-12-05 13:17 UTC run had not happened,
  so the merge started from `master`. A candidate built before this branch
  merges must not be merged after it: its bundles carry `master`'s summaries.
  Dispatch a refresh from the new `master` instead.
- Kept from `master`, byte for byte: `.github/workflows/check.yml`, `live.yml`,
  `refresh-data.yml` and all of `ci/` (`git diff origin/master -- .github ci` is
  empty; the suite lint reports `ci=template ok (13 files)`). Also `APP_REVISION`
  and `<meta name="neon-app-revision">`, the picker, popup and copy fixes, the
  one-value Map legend, the README structure and screenshots, `LICENSE`.
- Kept from this branch: the green-up and leaf-active method
  (`R/phe_helpers.R`, `scripts/headline_rules.md`, `scripts/headline_oracle.R`),
  all 50 data files, `R/report_pdf.R`, full-roster search, `?site=` deep links,
  the escaping of NEON strings, the computed About and banner copy.
- Not carried from this branch. Each is a choice the owner can reverse:
  - `ci.yml` and `post-deploy.yml` (deleted on `master`);
  - `APP_BUILD` and the `plant-phenology-v1 build-<id>` marker
    (`neon-app-revision` proves the served commit; the ready marker is the plain
    `plant-phenology-v1` again);
  - three October additions to `refresh-data.yml`: the "Phenology refresh ready
    for review" issue with `issues: write`, the in-workflow NEON release and
    issue-log watch, and the `neonUtilities@4.0.1` pin with its assertion.
    `master`'s workflow is kept whole; the suite probe already reports a release
    newer than `release_pin`;
  - a second Enter and Space handler for quality flags in `www/pincards.js`
    (`master`'s handler in `www/app.js` stays, so one key press fires once).
- Derived data: `master` changed no file under `data/` or `data-sample/` after
  `b6bc165`, so the branch's 50 data files are already built on the current
  bundles. Proof: `normalize_empty_trends.R` plus `rebuild_indexes.R`, run in a
  scratch copy on the committed files and again starting from `master`'s 46
  bundles, reproduced all 50 files byte for byte. The review fixes below change
  no stored value (the trend verdict and the single-species gradient are
  computed when the app runs), so no data file changed in either commit.
- Fixed while merging (not in the October head):
  - open and hollow markers were invisible in four plots (trend, Onset Lab, both
    Across sites plots). The code set `marker.color` to transparent for them, and
    plotly strokes an open symbol with `marker.color`. In the browser the
    leaf-active plot drew 15 of its 42 markers; it now draws 42, 27 of them open.
  - the trend plot's notes sat at separate paper heights and ran into each other
    when the plot was short; they are one wrapped annotation above the plot.
  - `scripts/test_helpers.R` gained two tests on the ABBY bundle: the exported
    `*_n_years` equal the supported years counted from the plant-year table, and
    they are not capped at 1.
  - README, DEPLOY.md step 7 and `docs/project-status.md` describe the merged
    method and CI.
- Method review, iris (phenology) and hk (statistics), on the merged tree. Both
  returned "ship with fixes". Both reproduced the estimand: iris by hand checks
  and by confirming on all 46 bundles that each `*_n_years` equals the count of
  supported years; hk by recounting seven count columns for 9,537 plants and
  re-deriving the headline at 46 of 46 sites.
  - Fixed, hk must-fix 1: a trend direction could come from a changing species
    list alone. `trend_verdict()` gained fit C (each species centred on its own
    mean, then the year medians), and a direction now needs A, B and C to agree;
    otherwise the banner reads "not confirmed within species". iris signed the
    amended section 9 of `scripts/headline_rules.md` with that wording. On the
    current bundles no site states a direction: green-up reads "depends" at ABBY,
    JERC, SCBI (species) and BLAN (left-out points), leaf-active at OAES
    (species) and CPER (left-out points). `master` states a green-up direction
    at 6 sites and a leaf-active direction at 4.
  - Fixed, hk must-fix 2: the single-species leaf-active fit ran through sites
    whose value is only a low estimate. `within_species_gradient()` takes a
    `bound` column and leaves those sites out by name. Red maple now reads -8.5
    days per degree (-15.6 to -1.4) over 6 sites, rho -0.83 (-0.99 to 0.13),
    with TREE and UNDE left out; with them it read -8.3 (-12.0 to -4.5).
  - Fixed, iris must-fix: the codebook rows for `greenup_n_years`,
    `flower_n_years` and `leaf_active_n_years` said what the columns were meant
    to be on `master`; they now say "supported years" and list why a count is 0.
  - Fixed, wording and codebook: the About bullet that contradicted the
    "N or earlier" display; the Overview sentence for a range ("The median
    green-up day lies between"); "at least N days" described as a low estimate,
    not a strict minimum (leaf-active credits half of each gap between a "no"
    and a "yes" visit); the Young leaves record gap of 2020 to 2021; `flower`
    has no bracket or censoring flag; `carryover` cannot tell a carried-over
    year with no later flush from no record; `n_years_watched` is blank for 288
    roster plants with no key metric; SERC removed from the codebook's list of
    dropped growth forms (only LAJA's are dropped).
  - Deferred, each needs a rule-sheet change, a rebuild and the owner's yes:
    1. iris: drop a growth form with fewer than 3 supported green-up years
       (one 2017 season of *Ephedra viridis* moves MOAB's headline to day 62;
       without it MOAB reads about day 43 to 63);
    2. iris: no single value where the per-plant medians are spread 90 days or
       more (LAJA "144 to 160" rests on 57 forbs over 3 years);
    3. iris: a support rule for the 2020 to 2021 Young leaves gap;
    4. both: export columns `greenup_upper_bound` (1,295 of 7,574 plant medians)
       and a flowering censoring flag (727 of 14,070);
    5. hk: show the number of plants and the spread beside each headline (13 of
       37 sites move 7 days or more with one year left out);
    6. hk: a strict minimum for leaf-active beside the midpoint value, and a
       threshold-sensitivity table in `verify_bundle.R` (SRER 2021 sits exactly
       on the censoring cut; LAJA 2021 at 0.723 of the 0.75 visit cut);
    7. hk: draw range sites open on the latitude plot (their stored median runs
       4 to 15 days late).
  - hk's caveat for the post-merge refresh: it re-derives every cut from raw
    NEON, and LAJA, SRER and SERC can change display status on a handful of rows.
  - hk re-checked both must-fix implementations on `b9a2fcd` and confirmed both:
    `trend_verdict()` matches an independent base-R recomputation on all 84 trend
    tables (of 51 fitted series none claims a direction), and the gradient
    matches an independent fit with TREE and UNDE named. Two points from that
    check are in the second review commit:
    - fit C is a gate, not an estimate. It centres on species but not on year,
      so species that joined late pull its slope toward zero (hk measured a
      median of 65% of an injected shared trend). The banner no longer prints
      its slope; it says the within-species change "cannot be told from zero".
      As a gate C can only withhold a direction, never add one.
    - a `bound` column that is named but absent now returns NULL (no fit)
      instead of silently fitting through the bounds; a test covers it.
  - Deferred with the list above, 8: hk would replace fit C with year effects
    from `lm(onset ~ factor(year) + factor(scientificName))`, which returns the
    whole of an injected trend. Under it JERC reads -2.8 days/yr (-5.4 to -0.2)
    where C reads -1.9 (-4.8 to 1.0); hk would still withhold JERC (its interval
    spans zero in five of seven leave-one-year-out fits). ABBY, SCBI and OAES
    stay unconfirmed either way.
- Commands and results (macOS, R 4.5.2, Node 24):
  - `node ci/manifest.mjs fix`: 63 files, 92 package records unchanged from
    `master`, `R/report_pdf.R` added.
  - `BOOT_PORT=7482 bash ci/local.sh`: passed on the final tree. Static and parse
    steps, 5 message handlers, cover check, `test_bundle_identity.R`,
    `test_helpers.R` 50 of 50, `data/` and `data-sample/` equal a rebuild,
    `verify_bundle.R` (46 bundles; oracle compared 46 sites, 369 site-years,
    34,474 plant-years and 710 species rows with 0 mismatches), boot, and 63
    manifest files.
  - `neon-suite-lint.mjs --app phenology --worktree`: green, 0 red, 0 yellow
    (`master` shows 4 yellow L13 findings for the `summarise()` reassignment).
  - Browser (built-in pane, local `runApp`, 800 px and 375 px) on the merge
    commit: SRER "73 to 91", ONAQ "49 or earlier", ABBY 106, LAJA leading with
    "at least 336" days and the 19% badge; Across sites in both metrics; the
    trend panel at ABBY and ONAQ; Search finds *Larrea tridentata* at SRER; no
    horizontal overflow at 375 px; no server or console errors.
    `phe_report_pdf()` wrote a PDF for SRER, STER, ONAQ and LAJA.
  - Browser on the final tree (port 7481): the ABBY trend banner reads "The
    direction here is not confirmed within species ... With each species
    compared only with its own other years, the change cannot be told from
    zero, so no direction is claimed"; the Across sites leaf-active banner
    gives red maple over 6 sites, -8.5 days per degree, and names TREE and UNDE
    as left out; the SRER Overview reads "The median green-up day lies between
    Mar 14 and Apr 01 (day 73 to 91)"; the ONAQ Overview calls "at least 100
    days" a low estimate. No server errors.
- Before and after: the 46-site table (headline green-up, coverage, leaf-active,
  trend banners, years used, record counts) is in the PR #14 description.
- Not verified: Safari, Edge, a real phone, the deployed app, the PDF and CSV
  download links clicked in a browser, the reworded verdict line in a rendered PDF (its
  text was read from `rp_verdict()` for ABBY, BLAN and SRER), and the raw refresh path (only the refresh workflow runs it; the identity-row rule first
  acts on raw data there).
- Residual risks: the README screenshots in `assets/` were taken on `master` and
  show the old green-up numbers. The low end of the leaf-active palette is pale
  on the card background, so open markers there are faint. The green-up
  gradient caption is clipped at narrow widths (also on `master`).
- Next action: the owner reads the table in the PR and decides. After a merge:
  `check` and `live` on the merge commit, a refresh dispatched from the new
  `master`, and new README screenshots.

## 2026-12-05 MST - [Claude] `live` proves which commit Connect serves, draft PR from `ci/app-revision`

- Scope: branch `ci/app-revision` from `origin/master` `4be65b8`. `global.R` sets
  `APP_REVISION` to the md5 of `manifest.json`; `ui.R` prints it as
  `<meta name="neon-app-revision">` in the page head; `ci/app.conf` sets
  `REVISION_META=neon-app-revision`, so `ci/live-assets.mjs` waits until Connect
  serves this commit's value. `manifest.json` changed only in the checksums of
  `global.R` and `ui.R` (`node ci/manifest.mjs fix`). No data, package or pin
  changed; `refresh-data.yml` is unchanged.
- Local proof: `BOOT_PORT=7471 bash ci/local.sh` passed (macOS, R 4.5.2). The app
  on port 7471 served `content="1a3c89674e97e1ddb3e3a33d439e8f4a"`, equal to
  `md5 -q manifest.json`. Against production (the build before this merge),
  `LIVE_MAX_ATTEMPTS=1 node ci/live-assets.mjs` failed with "first page has no
  <meta name="neon-app-revision">", as expected.

## 2026-12-04 MST - [Claude] CI moved to the suite `check` and `live` workflows, draft PR from `ci/check-live`

- Scope: branch `ci/check-live` from `origin/master` `e88be35`. `ci.yml` and
  `post-deploy.yml` are replaced by the suite's `check.yml` and `live.yml` and
  the `ci/` scripts (`ci/README.md`). `refresh-data.yml`, `manifest.json`, data
  and every published file are unchanged.
- Why: `master` was red only because `ci.yml` required `manifest.json` to equal a
  CI rebuild byte for byte (run 47465719361: the installer wrote different notes
  for bslib). Every failed `ci.yml` run since August failed that comparison or a
  manifest-writer error, not a defect in the app.
- What `check` runs here: actionlint and script parsing, R parse, the
  message-handler and cover contracts, `test_bundle_identity.R`,
  `test_helpers.R`, the committed bundles and indexes compared byte for byte with
  `normalize_empty_trends.R` plus `rebuild_indexes.R` run in a scratch copy,
  `verify_bundle.R`, the app started on a local port, and `manifest.json` checked
  as file checksums plus package name, version and source.
- Local proof: `BOOT_PORT=7471 bash ci/local.sh` passed on macOS, R 4.5.2 (the
  rebuilt data bytes also matched on macOS).

## 2026-12-04 17:35:32 MST - [Claude] December polish pass, draft PR from `polish/2026-12-cleanup`

- Scope: a separate worktree on branch `polish/2026-12-cleanup`, cut from
  `origin/master` `b6bc165`. Nothing was merged, dispatched or pushed to
  `master`; the owner's clone was only fetched. No bundle, index, estimator, QC
  rule, threshold, schema or Driver artifact changed. `manifest.json` is the
  validator's own artifact, promoted byte for byte (see CI drift below).
- Environment: macOS, R 4.5.2, shiny 1.14.0, bslib 0.12.0, leaflet 2.2.3,
  plotly 4.12.1, dplyr 1.2.1; Playwright 1.62.1 Chromium (WebKit and Firefox for
  the PNG-save probe); the app on `127.0.0.1:7413` started with
  `Rscript -e 'shiny::runApp(".", port = 7413, launch.browser = FALSE)'`.
- Fixed: page `title` and `lang` (the stray `window_title`/`fillable` arguments
  had landed on `<body>`); the hard-coded Windows `setwd()` in
  `scripts/build_search_index.R`; plant-card and Onset Lab PNG saves, which
  failed in Chromium and WebKit because a `blob:` foreignObject SVG taints the
  canvas (now a `data:` URL); the picker opens on the lower 48 with Arizona and
  SRER pre-selected, and its legend no longer swallows taps; the picker popup
  closes on load and on "change site"; Overview story lines; NaN ticks on a
  one-value Map legend; QC flags open with Enter and Space; em dashes in the
  cover, poster and UI strings (placeholders are en dashes); search scope and
  loading copy; in-chart captions clipped or overlapping; the QC all-clear that
  contradicted an info note under it; "monitor Acer rubrum L.."; metric menus
  and the Site box that wrapped to two lines. The refresh publisher now warns in
  the run summary when it replaces a waiting review candidate (ported from Small
  Mammal). Retired `scripts/deploy.R` (shinyapps.io) and the spent ALTREP repair
  script; `.gitignore` covers `rsconnect/`. README rewritten with a seven-step
  walkthrough and eleven screenshots in `assets/` (not in the manifest).
- Gates, run locally after the manifest promotion (`c815e60`): R parse,
  `node --check` (app.js, pincards.js), `check_custom_message_handlers.mjs` (5
  handlers), `check_cover.mjs`, `bash -n scripts/post_deploy_smoke.sh`,
  `test_bundle_identity.R` (11/11), `test_helpers.R` (11/11), the offline
  source check and `verify_bundle.R` ("46 bundles, indexes, demo, and exact
  manifest") all passed. `actionlint` reports one shellcheck SC2034 warning (an unused
  `attempt` loop variable in the publisher), also present on `master`. The suite
  lint went from RED (L1 title/lang, L12 local paths, L6/L14 em dashes) to
  YELLOW: L10 copied-chrome headers and L13 below remain.
- Browser walk at `462c24e` (no runtime file changed after it; desktop 1440 px
  on SRER, HARV, STER; phone 375 px on SRER, STER): the tab reads "NEON Plant
  Phenology Explorer", `lang="en"`, the picker opens on AZ/SRER, every tab
  settles in under 1 s, no zero-width widget, no horizontal
  overflow, the map click and the sidebar sync (contract B) hold on every site,
  and every download returns a non-empty file (analysis zip, report card CSV,
  Onset Lab PNG, plant-card PNG, history CSV, QC report and per-flag CSVs). The
  one console error left is Leaflet 1.3.1's `_leaflet_pos` on the Map tab of the
  second site loaded in a session (benign, pre-existing). The Shiny log has no
  warnings. The walk's second species search in one session timed out: a
  single-select box with a value ignores typing until Backspace clears it (stock
  selectize; the sidebar State box does the same), not a regression.
- Not changed, for the lead: (1) `individual_summary()` reassigns `greenup`,
  `flower`, `leaf_off` and `leaf_active` inside `summarise()` before the
  `*_n_years` counts read them, so those counts are 0 or 1 instead of the number
  of years (SRER 33 of 219 plants and HARV 181 of 216 have a green-up median from
  2 or more years; STER none); the medians and `n_years` are unaffected, and the
  bundles carry the same values. (2) The green-up year-outlier warn flag compares
  linear day of year, so a late-December green-up reads as "336 days later":
  13 of 57 flags at SJER, 2 of 9 at SRER and 1 of 36 at DSNY are year-boundary
  wraps. (3) The leaf-active banner on Across sites hard-codes R² 0.17 and SRER
  266 days; the bundles give 0.15 (p 0.26) and 268. (4) Search lists a species
  at a site only with 3 or more green-up plants, so SRER's three most-tagged
  species are not findable there (now said in the Search info note).
- Review branch `automation/plant-phenology-data-refresh` (`e5c7546`, 1 ahead of
  `master`): the same row multisets in a different order and byte-identical
  indexes, so no new data. Verdict: close it; do not merge.
- CI drift: the first run on this PR (`47455778565`) failed in the manifest
  writer, "Can't re-install packages installed from source: shiny". The validator
  listed live CRAN next to the 2026-07-15 snapshot, so the unpinned `shiny` and
  `rsconnect` resolved to CRAN's newer source builds, 1.15.0 and 1.12.0 (the
  snapshot has 1.14.0 and 1.10.1). CI on `master` and the refresh
  `build_candidate` job use the same setup and should fail the same way until
  this merges (not run). Per the lead's suite ruling, `setup-r` now takes the
  snapshot as its CRAN mirror in both places and both package caches moved to new
  keys (`plant-phenology-geo-closure-v3`, `plant-phenology-refresh-geo-closure-v3`);
  pak 0.11.1 on this Mac then resolves shiny 1.14.0 and rsconnect 1.10.1. No
  package is pinned. Exception, for the lead: the R 4.1.1 fetch job keeps live
  CRAN, because its 2024-12-31 lane holds neonUtilities 2.4.3 (pak resolves 2.4.3
  there without live CRAN, 4.1.1 with it), older than the token-aware 4.x.
- Manifest: run `47459052315` (head `462c24e`) passed every gate up to the
  intended byte-match stop. Its artifact
  `plant-phenology-manifest-462c24e82274e85039b94c402ee691d68e2d82ca` is promoted
  byte for byte in `c815e60`. Next to the old manifest it changes the five edited
  runtime checksums, glue's `Built` stamp (Posit rebuilt the binary in the
  snapshot on 2026-12-01) and pak install metadata on plotly 4.12.0 and zip 3.0.1,
  same versions; shiny 1.14.0, terra 1.8-50, no neonUtilities. The run's derived
  indexes and KONA bundle equal the committed bytes.
- Next action: a green `ci.yml` run on the final head, then the lead's review.
  After a merge, close the waiting review branch and decide the fetch job's lane
  before the January first-week refresh.

## 2026-10-26 MST - [Claude, Opus 5.5] finish pass: hk follow-ups, PDF report, audit appendix P1 to P3

- Scope: Tim's 2026-10-22 finish instruction (`neon-audit-2026-10-18/reports/FINISH-LEDGER.md`):
  every Plant Phenology finding in the 2026-10-18 audit appendix (P1, then P2,
  then P3), the ledger's cross-cutting list and the PDF report, plus hk's three
  deferred PR #14 items and audit items a to l. The child session "Phenology hk
  follow-ups" did the estimand, pipeline and gate files under an agreed file split
  (branch `claude/silly-mirzakhani-e217cb`, tip `c27aaad`, merged here at `deedc1e`
  and `f85d09a`); this session did the app, report, workflow and doc files. All
  of it stays in PR #14: no stacked PR.
- Identities: PR #14, branch `fix/phenology-audit-12-13` from `master` `b6bc165`;
  code head `2a5f2bb`; watched branch `master`; Pages and Connect URLs as in the
  2026-10-21 entry. State at start: pushed head `895242b`, whose CI run
  `39730467992` failed only the committed-manifest gate; nothing merged.
- Model note: planned and reviewed on Opus 5.5 at max effort because the Fable
  limit was reached (fleet policy fallback, approved by Tim 2026-10-21); the PDF
  report and UI-wiring workers ran on Opus 5.5 at medium. iris signed off every
  estimand and QC rule (three reviews, including a line-by-line review of
  `scripts/headline_rules.md`); hk set the gradient statistics and the oracle design.
- Estimand (child, `R/phe_helpers.R`, every threshold a named constant):
  - green-up is bracketed by the visit gap: `greenup_lo` is the two-stage median of
    each plant-year's last 'no' (left-censored years count as -Inf), `greenup_hi`
    the median of the first 'yes', and the published value stays the midpoint
    median; point when hi - lo < 14 days (`BOUND_POINT_TOL` 7 -> 14), else range;
    an upper bound reads the first-'yes' median;
  - leaf spans bridge the new year when the nearest visit on the other side is at
    most 31 days away; an unbridged edge fills to the year boundary in
    `leaf_active_hi`, and a site reads "at least N days" (`leaf_active_status`
    lower_bound) when hi exceeds the value by 14 days or more;
  - trend points are hollow when `lc_share` >= 0.5 (green-up) or onset_hi - onset
    >= 14 (leaf); `trend_verdict()` needs 6 solid years (`TREND_MIN_YEARS`) and the
    fits with and without the hollow points to agree, else "depends";
  - `within_species_gradient()` adds Spearman rho with a Fisher z (Bonett-Wright)
    interval, a per species-site year floor and min_sites 6;
  - `uncertain_share` per site (disclosed in the app at 0.10 or more); exact
    duplicate obs rows removed; a same-visit yes/no conflict QC flag; the
    out-of-sequence flag redesigned; the latest-edited identity row wins;
  - deterministic bundles (`scripts/bundle_identity.R`: canonical row order and
    write-if-changed), the SRER demo, and an independent headline oracle
    (`scripts/headline_oracle.R`, written from the signed `scripts/headline_rules.md`)
    that `verify_bundle.R` compares exactly at site, site-year, plant-year and
    species level.
- App, report and pipeline (this session, `5012010` to `2a5f2bb`):
  - `R/report_pdf.R`: a three-page vector PDF site report (base grid and
    `cairo_pdf`, no new package) with headline tiles, green-up status and coverage,
    composition, season bands, trends with the years left out, caveats, CAN and
    CANNOT, and the NEON citation on every page; the CSV stays as "site summary".
  - `?site=CODE` deep links with Back and Forward; an allowlist before any bundle
    path; NEON strings HTML-escaped in pin cards, popups and tables.
  - Provenance: `PHE_RELEASE` (RELEASE-2026, DOI 10.48443/p75s-7p48, CC BY 4.0) in
    `R/site_metadata.R`; the hero, About and codebook name the release, DOI and
    "observations through December 2024"; About names NEON's 2026 scope cut (core
    sites only from 2026; DELA closed on 2025-12-31).
  - The bracketed estimand wired into every surface: greenup_label and
    leaf_label, iris's range note, the threshold table, hollow trend points and the
    verdict banner, "at least N days" (hero, insights, Onset Lab, plant card, plot
    map, search, gradient, species-across, report card, PDF), `WS_GREENUP` and
    `WS_LEAF` in `global.R`, the uncertain disclosure, bound columns in the export,
    and the About CANNOT list.
  - Shell, phone and copy: CTA within the 375 px fold, phone text sizes, 16 px
    selectize, 44 px targets, AA footer contrast, skip link, overlay Close button,
    scope chips, info-dot labels, ten-explorer registry with the NEON Cross-Product
    Response Atlas, no em dashes in visible copy (`check_cover.mjs` now fails on
    any), no sincerity labels (two "honest" codebook rows fixed in `8b8cb26`), the
    haptic tick only after a tap (`8c07db2`), and a pin-card close button with a
    type and an accessible name plus a legend-only picker hint (`2a5f2bb`).
  - Pipeline: build-fingerprint smoke (`plant-phenology-v1 build-<manifest md5[:12]>`
    plus title and lang); a refresh-ready issue opened by the publisher and closed
    by post-deploy; a release and issue-log watch; neonUtilities 4.0.1 pinned and
    asserted; the fetch pins RELEASE-2026 with `include.provisional = FALSE`, fails
    on any site error and never reads a token file in CI; the handler check scans R
    sources; `scripts/deploy.R` removed.
- Outcome. Before = `master` `b6bc165`; first estimand = `3c40912`; final = this head.

  | Site | Green-up master | 3c40912 | final | Leaf-active master | 3c40912 | final |
  |---|---|---|---|---|---|---|
  | SRER | day 33 | 77 to 88 | 73 to 91 (value 88) | 268 d | 350 d | 358 d |
  | ONAQ | day 66 | 46 or earlier | 49 or earlier | 77 d | 100 d | at least 100 d |
  | STER | day 186 | unavailable | unavailable (2 seasons) | 35 d | unavailable | unavailable |
  | LAJA | day 5 | 156 | 144 to 160 (value 156) | 258 d | 331 d | at least 336 d |
  | HARV | day 116 | 116 | 116 (bracket 114 to 118) | 147 d | 174 d | 174 d |

  Network: green-up 32 point, 5 range (CPER, LAJA, LENO, SOAP, SRER), 5 upper bound
  (BARR, NIWO, ONAQ, WOOD, YELL), 4 short record (DCFS, KONA, STEI, STER);
  leaf-active 15 point, 27 lower bound, 4 short record. national_onsets 710 rows
  (556 point, 55 range, 99 upper bound). obs 5,735,598 -> 5,705,266 rows (30,332
  exact duplicates; no estimate moves). Uncertain share at 0.10 or more: NIWO 0.254,
  RMNP 0.143. QC over 9,537 plants: out-of-sequence 1,083 -> 135, green-up outlier
  749 -> 73, same-visit conflict 573 plants (1,007 cells). Red maple within-species
  gradient (8 sites; SCBI's single season left out): green-up +4.33 d per degree N
  (1.91 to 6.76), rho 0.874 (0.310 to 0.983); leaf-active -8.25 (-11.99 to -4.51),
  rho -0.922 (-0.990 to -0.506). Trend verdicts over all 46 sites: green-up down 3
  (ABBY, JERC, SCBI), depends 1 (BLAN), none 25, too short 17; leaf-active down 1
  (OAES), depends 1 (CPER), none 20, too short 24. Search: 818 taxon-site rows,
  575 species. Data sha256 prefixes: `data/site_index.rds` 737f7b13,
  `data/national_onsets.rds` eb006c9a, `data/search_index.rds` b1b1412c,
  `data-sample/demo.rds` = `data/sites/SRER.rds` f7e84ff3.
- Commands (macOS 26.6.2, R 4.5.2, Node v24.20.0, actionlint 1.7.12), final tree:
  `Rscript --vanilla scripts/test_helpers.R` 46/46; `scripts/test_bundle_identity.R`
  27/27; `scripts/normalize_empty_trends.R` no-op; `scripts/rebuild_indexes.R`
  reproduces every committed `data/` and `data-sample/` byte, then stops at its
  manifest step on macOS as before (`manifest.json` untouched);
  `scripts/verify_bundle.R` passes every bundle, index and science gate with the
  oracle receipt "compared site 46, support 369, plant_years 34474, species 710
  rows; mismatches site 0, support 0, plant_years 0, species 0", and reports only
  the expected manifest notes (file set lacks `R/report_pdf.R`; checksums); offline
  source, the handler check (5 one-payload handlers, every sent type handled),
  `check_cover.mjs`, `bash -n` on the smoke and actionlint pass; `git diff --check`
  clean; no em dash on any added line. `phe_report_pdf()` for SRER, ONAQ and STER
  gives three US-letter pages each (`pdfinfo`), and the extracted text carries the
  table's headlines ("day 73 to 91", "358 days"; "day 49 or earlier", "at least 100
  days"; "Unavailable"), the release and DOI on every page, and no em dash. Suite lint
  (`neon-suite-lint.mjs --worktree --app phenology`): GREEN, 0 red, 0 yellow (the
  2026-10-22 baseline on `master` had 5 red, 14 yellow).
- Browser (in-app Chromium, local `runApp`), final tree: title, lang and one main
  landmark; `?site=` deep links for SRER, ONAQ, STER, LAJA and NIWO read as the
  table; NIWO discloses 25% uncertain records; the report PDF downloads (47,633
  bytes, `%PDF`); About shows the 2026 scope note; no horizontal overflow at 390 px;
  no server errors; no haptic call on a site load without a tap; an Onset Lab pin's
  close button has `type="button"` and the name "Close card" and closes the card. The hidden preview
  pane runs no requestAnimationFrame, so hero count-ups read 0 until a frame paints
  (a screenshot shows NIWO 201, 22, 2); the count-up code is unchanged from master.
  Not checked: Safari, Edge, a real phone, the deployed app.
- Release identities: pinned-validator run `40339102270` on code head `2a5f2bb`
  passed every validator step and failed only the committed-byte gate; its
  release-candidate artifact matched all 50 committed data files byte for byte.
  `efadd17` promotes that artifact's `manifest.json` unchanged (63 files, R 4.5.2,
  terra 1.8-50, no neonUtilities, `R/report_pdf.R` listed; md5 build id
  `5a1a0c2aefdf`, so the deploy marker is `plant-phenology-v1 build-5a1a0c2aefdf`),
  and `scripts/verify_bundle.R` passes against it. This records commit sits on top
  and changes no manifest-listed file; CI on the final PR head is in PR #14.
- Failed attempts and cleanup: two child workers stopped on the weekly usage limit
  (2026-10-21); their saved work was finished on 2026-10-26, and the signed rule
  sheet, lost from a cleared scratchpad, was restored into the repo. The local test
  rebuild was discarded (`git checkout -- data data-sample`) before merging the
  child's rebuild. CI runs on `5012010`, `fe9b475` and `9380306` were cancelled by
  newer pushes; the `895242b` run failed only the manifest gate and its artifacts
  expired before promotion. The hero once never filled because `#heroStats:empty`
  hid it and Shiny suspends hidden outputs; `outputOptions(suspendWhenHidden = FALSE)`
  fixed it (`04cc088`).
- Residual risks: obs bytes changed in all 46 bundles (duplicates removed,
  canonical order), and the Atlas refresh reads `data/sites` from this repo's HEAD
  without a PR gate (note for cass); the identity-row rule (latest editedDate wins)
  is unmeasured until the next raw refresh; 27 of 42 sites with a leaf value now read
  "at least N days", a large visible change; from 2026 NEON observes phenology only
  at core sites, so gradient sites will add no years after 2025.
- Next action: Tim merges PR #14; CI must pass on the merge; dispatch
  `refresh-data.yml` with `skip_download=false` from `master` and review the
  automation PR (it should reproduce the bundles; review the inds diff for the
  identity-row rule); confirm Connect serves `plant-phenology-v1 build-<id>` for the
  merged manifest.

## 2026-10-21 MST - [Claude, Opus 5.5] audit 2026-10-18 items 12 and 13 plus shell items

- Scope: the Wave 2 Plant Phenology items of the 2026-10-18 suite audit. Item 12
  (green-up definition, leaf-active effort confound, capped n_years, NA dayOfYear,
  calendar-year anchor and left-censoring artifacts) and item 13 (Onset Lab and QC
  card PNG export, "Find a plant" roster), plus this app's share of the suite
  shell items (page title and lang, one main landmark, picker-map keepInView and
  resize guard, SRER default, QC flags operable with Enter and Space).
- Identities: PR #14, source branch `fix/phenology-audit-12-13` from `master`
  `b6bc165cdf2b60a68eecc63249679d91914b88f0` (after the cron PR #13 merge);
  watched deployment branch `master`; Pages
  <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/>; Connect
  <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>.
  Test state at start: clean tree, last refresh runs skipped by the calendar gate.
- Model note: planned and reviewed on Opus 5.5 at max effort because the Fable
  limit was reached (fleet policy fallback, approved by Tim 2026-10-21). The
  estimand rules were set by the iris review (Opus, max), reviewed by hk (Opus,
  max, verdict SHIP WITH FIXES), and the two estimand amendments hk asked for
  were signed off by iris before the final rebuild.
- Estimand (R/phe_helpers.R, every threshold a named constant):
  - green-up is the earliest bud-break onset, with a per-plant-year Young-leaves
    fallback for Drought deciduous broadleaf only (`greenup_source`);
  - a 31-day carry-over rule at the year boundary (`carryover`);
  - growth forms dropped per site when >= 35% of >= 10 onsets fall on or after
    day 274 (SJER and SOAP forbs and graminoids) or >= 35% of >= 10 plant-years
    carry over the new year (LAJA graminoids and semi-evergreen broadleaf);
  - separate support flags (`greenup_supported`, `leaf_supported`): >= 3 watched
    seasons else `short_record`; median visit-weeks >= 0.75 of the site's typical;
    a first visit > 30 days after the site's typical counts as `late_start` only
    when that metric was truncated (green-up: >= half of the year's onsets
    left-censored, or coverage < half the site's typical; leaf: >= half of the
    plant-years already in leaf at the first visit);
  - two-stage site and species medians with a censoring lower bound
    (`greenup_status` point, range, upper_bound, short_record; the numeric median
    is withheld for upper_bound);
  - leaf-active as the interval-censored span of each run of Leaves = yes visits,
    with weeks x 7 kept as `leaf_weeks`; two-stage species flowering and
    leaf-active;
  - `*_n_years` counted before the summarise reassignment; dayOfYear coalesced
    from date in the bundler and in `rebuild_indexes.R`, which now re-derives
    `ind_summary` and `trend` from `obs` and rewrites a bundle only when they change.
- Network outcome: 33 point, 4 range (CPER, LENO, SOAP, SRER), 5 upper-bound
  (BARR, NIWO, ONAQ, WOOD, YELL) and 4 short-record sites (DCFS, KONA, STEI, STER).
  Of 369 watched site-years, 276 are supported for green-up (76 low effort, 36 of
  them in 2020; 11 late start; 6 short record) and 273 for the leaf metrics (14 late
  start). Supported finite-green-up site-years: 272 across 42 sites, 33 with >= 6
  (was 346 across 45, 39 with >= 6).

  | Site | Green-up before | Green-up after | Leaf-active before | Leaf-active after |
  |---|---|---|---|---|
  | SRER | day 33 (coverage 0.18) | day 77 to 88 (coverage 0.64) | 268 d | 350 d |
  | ONAQ | day 66 | day 46 or earlier (value withheld) | 77 d | 100 d |
  | STER | day 186 | unavailable, 2 seasons | 35 d | unavailable |
  | SJER | day 80 | day 64, woody plants only | 122 d | 140 d |
  | LAJA | day 5 | day 156 (coverage 0.19) | 258 d | 331 d |
  | TEAK | day 162 | day 154 | 119 d | 166 d |
  | HARV | day 116 | day 116 | 147 d | 174 d |

- Runtime and shell: PNG export renders through a data: URL (blob: URLs taint
  the canvas in Chromium and WebKit); the search roster lists every species-level
  plant (818 taxon-site rows, 575 species, SRER 20 species, was 723 / 499 / 7),
  with green-up from `national_onsets` and leaf-active from the per-plant summary
  (>= 3 plants); `<title>`, `lang="en"` and `<main id="main">`; picker popups
  `keepInView = FALSE` and `kickMaps` invalidates only maps with `clientWidth > 0`;
  SRER (Arizona) is the default site; one delegated keydown handler makes
  `.qc-flag-click` operable with Enter and Space; a stale Windows `setwd()` left
  `scripts/build_search_index.R` (suite lint L12).
- Commands (macOS 26.6.2, R 4.5.2, Node v24.20.0), final tree: `Rscript --vanilla
  scripts/test_helpers.R` (26/26 PASS; new fixtures for n_years, dayOfYear,
  fallback scope, carry-over, autumn and carry-over forms, bounds, short record,
  per-metric late start, coverage guard, leaf span); `scripts/test_bundle_identity.R`
  (11/11); `scripts/rebuild_indexes.R` (bundles re-derived, indexes rebuilt);
  `scripts/normalize_empty_trends.R` (no-op); `scripts/verify_bundle.R` (all
  bundle, index and science gates PASS; the only failure is the manifest checksum,
  which the pinned CI regenerates); handler and cover checks PASS; offline source
  PASS; `git diff --check` clean; no em dash on any added line. The new verify
  gates fire against master's bundles (n_years cap in 42 bundles, NA dayOfYear in
  8, 95 unfindable species, non-reproducing summaries, unsupported trend years).
  The Atlas v2 adapter's own `phenology_v2_validate_bundle` (sourced read-only
  from NEON-Driver-Cascade) passes 46/46 rebuilt bundles. The suite lint
  (`neon-suite-lint.mjs --app phenology --worktree`) clears L1, L2, L12 and L13 on
  the branch; L15 (refresh publish gate) remains a pipeline-lane item.
- CI evidence on the first PR head `27fab70`: run `39691847702` passed every step
  on the pinned validator (tests, the two-build deterministic index check,
  manifest regeneration, `verify_bundle.R`, offline source) and failed only the
  intentional committed-byte gate on `manifest.json`. Its release-candidate
  artifact matched all 50 local data files byte for byte, so macOS and Linux
  builds of the same code agree; only the manifest needs promotion.
- Browser (in-app Chromium pane, local `shiny::runApp`): title, lang and one main
  landmark present; SRER/AZ selected on first paint; the Onset Lab PNG (243 KB)
  and QC card PNG (1.3 MB) save, and a same-page control reproduces the
  tainted-canvas SecurityError with a blob: URL; Enter and Space open the QC flag
  inspector; SRER, ONAQ, STER, SJER and LAJA heroes and insights read as in the
  table; no horizontal overflow at 1280 and 390 px; the picker map returns at full
  width after "change site"; the analysis zip (731 KB) and the status-aware report
  card download. Not checked: Safari and Edge, a real phone, the deployed app.
- Failed attempts and cleanup: the first estimand review died on the Fable usage
  limit and was re-run on Opus. A first draft labelled every year of a site with
  its first year's support reason (`ifelse()` on a scalar); the label is fixed and
  tested. `rebuild_indexes.R` stops at the manifest step on macOS (rsconnect cannot
  bundle the local library); the tracked `manifest.json` was never hand-edited.
- hk follow-ups not in this PR: species-year trend points where most plants were
  left-censored are drawn and fitted like the others (11% of points); the bounds
  carry censoring but not the visit-interval width; leaf spans that touch the
  year's first or last visit are not labelled "at least N days" (54% of supported
  plant-years, most at year-round sites).
- Residual risks: leaf-active rises at most sites (span plus the support gate);
  nine sites no longer publish a single green-up day; the Atlas computes its own
  green-up (bud-break only, no carry-over) and weeks x 7 leaf-active from these
  bundles, so the same defects remain there until cass decides; the raw refresh
  path (`bundle_phe_data.R` from NEON) runs only in the refresh workflow.
- Next action: promote the manifest from the final head's validator artifact,
  require green CI on that exact head, Tim merges, then dispatch
  `refresh-data.yml` with `skip_download=false` from `master` so the review branch
  reproduces the bundles from raw, and verify Connect deploys the merge with the
  `plant-phenology-v1` marker.

## 2026-08-05 19:37:36 MST - [Codex] pinned release-byte promotion

- Draft PR #11 validated exact source head
  `3979175ae05868c46bdd6ff7593127abef422fd6` in run `31065668215`, job
  `92502746696`. Static, scientific-helper, idempotent normalization,
  deterministic-index, pinned-manifest, bundle/index/manifest, and offline-source
  gates passed. The run stopped only at the intentional committed-release-byte
  equality guard after uploading the validated candidate.
- Downloaded artifact `8953827399`,
  `plant-phenology-release-candidate-3979175ae05868c46bdd6ff7593127abef422fd6`,
  and verified its archive digest as
  `sha256:6e28bbb8b2de4f560f07de5187f05a5f15e1f9426d74fffadb86defe5c0ef7b9`.
  Extracted all five registered files directly without rebuilding or hand editing.
  The four RDS files reproduced the reviewed candidate bytes; only
  `manifest.json` changed, from SHA-256
  `512737700fdad555264737303439a1816eb189f5ec456e7420aa40dc9165d29b` to
  `77f4a43544cba60cf8a14df7eb7d3838000d29598c899dc20f261b05ea78bc1d`.
- This is release-byte promotion for the cover-only source change. It does not
  alter a bundle, index, estimator, scientific threshold, source family,
  ecological disposition, or Driver artifact. Next action: commit and push the
  promoted manifest, then require the complete validator to pass on that exact
  amended PR head before review or publication.

## 2026-08-05 19:23:15 MST - [Codex] visible art-label removal candidate

- Scope began from clean exact `origin/master`
  `30be615dc438b60e4fa6454973b3b42589b22234` on branch
  `agent/remove-cover-art-disclaimer`. The watched deployment branch remains
  `master`; Pages remains
  <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/> and Connect remains
  <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>
  (content ID `019ee118-bf17-1622-bd5d-e59cab3b36a7`). Nothing was pushed,
  merged, dispatched, or deployed in this local candidate pass.
- Pages and the in-app first-run poster no longer overlay the sentence
  “Editorial illustration—not a field photograph or data record.” The matching
  caption-only CSS was removed. Descriptive image alt text, the durable source/
  prompt/hash register in `docs/IMAGE-PROVENANCE.md`, the tagged-plant scope,
  `DP1.10055.001`, and the abundance/productivity/causal limits are unchanged.
  `scripts/check_cover.mjs` now fails if either poster restores that sentence or
  any visible `figcaption`.
- Local PASS on Node `v24.4.1` and R `4.5.3`: `node --check
  scripts/check_cover.mjs`; `node scripts/check_cover.mjs`; `node
  scripts/check_custom_message_handlers.mjs` (five handlers); parse of all app,
  helper, and script R sources; `bash -n scripts/post_deploy_smoke.sh`; and final
  `git diff --check`. The cover gate retained alt text, hook/promise/CTA, claim,
  source-product, accessibility, local-asset, dimension, and checksum assertions.
- Local scientific fixtures were attempted but stopped before assertions because
  this host library lacks `data.table` and `dplyr`. Manifest generation was also
  attempted with `Rscript --vanilla scripts/write_manifest.R` and stopped before
  writing because `rsconnect` is absent. The tracked manifest was not hand-edited.
  Exact runtime-file checksums and the full fixture/release contract therefore
  remain pending the pinned Ubuntu 22.04 / R 4.5.2 / Haswell / one-thread PR
  validator and promotion of its exact manifest candidate.
- Learning/Driver decision: `NONE / NO DRIVER BYTE CHANGE` (`cover-system` and
  `suite-platform`). This changes presentation only; no bundle, index, estimator,
  scientific threshold, source family, ecological disposition, or Driver artifact
  changed. No temporary repository artifact required cleanup.

Next action: push this local commit for review, promote only the exact green
validator-generated manifest if its committed-byte gate requests it, merge only a
green exact head, republish/sync the watched `master` revision in Connect if Last
deployed lags, and require workflow `Verify Phenology production after master
publication` to pass marker `ddl-app-ready=plant-phenology-v1` plus host-error
rejection before browser QA.

## 2026-08-04 15:13:38 EDT - [Codex] manifest dependency-drift repair candidate

- Scope began on branch `agent/suite-synthesis-phenology-governance` at exact
  PR #10 head `f4399dab6f4d2c7de0299e7be43cc07d92974edd`. The watched branch remains
  `master`; Pages remains
  <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/> and Connect remains
  <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>
  (content ID `019ee118-bf17-1622-bd5d-e59cab3b36a7`). No app, data, estimator,
  generated index, tracked `manifest.json`, Pages, Connect, or Driver byte was
  changed by this repair.
- Exact-head validation run `30940936808` / job `92098810379` passed the static,
  scientific-helper, trend-normalization, and first deterministic-index build
  work. Its second `scripts/rebuild_indexes.R` invocation correctly attempted
  manifest regeneration because `rsconnect` was installed, then failed closed in
  `rsconnect::createAppManifest()` before publication. The install resolver had
  moved the unversioned direct requests from the committed-manifest identities
  `bslib 0.11.0` and `zip 3.0.1` to source-built `bslib 0.12.0` and `zip 3.0.2`;
  those source installs had no reproducible reinstall location, so `rsconnect`
  rejected them. This was dependency-resolution/cache drift, not a scientific or
  index determinism failure.
- Both manifest-producing lanes now request exact `bslib@0.11.0` and
  `zip@3.0.1`, matching the committed manifest. The PR validator cache key moved
  from `plant-phenology-geo-closure-v1` to `-v2`, and the refresh validator key
  moved from `plant-phenology-refresh-geo-closure-v1` to `-v2`, so neither lane can
  restore the stale source-built closure. The dated RSPM lane, R 4.5.2, exact
  geospatial URLs, Haswell/one-thread contract, generator, and provenance gate
  remain unchanged.
- Local PASS: Ruby parsed all three workflow YAML files; R 4.5.3 parsed
  `scripts/write_manifest.R` and `scripts/rebuild_indexes.R`; Node parsed the cover
  and custom-message checkers; static assertions found both exact package pins and
  both `v2` cache keys in the only two workflows that invoke manifest generation;
  and `git diff --check` passed. A local macOS install is not equivalent to the
  pinned Ubuntu binary resolver, so exact manifest equality and the full release
  contract remain pending a fresh GitHub Actions run on the amended PR head.

Next action: commit and push this focused workflow/handoff repair, then require a
fresh exact-head PR validator to regenerate the byte-identical manifest and pass
all remaining gates before merge.

## 2026-08-04 14:49:56 EDT - [Codex] current-production governance closeout

- Scope was documentation-only suite synthesis from clean branch
  `agent/suite-synthesis-phenology-governance` at exact `origin/master`
  `7d0f29f7886cfae1c760a9ffc9e056184ec6fc68`. The watched branch remains
  `master`; Pages remains
  <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/> and Connect remains
  <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>
  (content ID `019ee118-bf17-1622-bd5d-e59cab3b36a7`). No runtime, data,
  estimator, manifest, workflow, Pages, Connect, or Driver artifact was changed.
- The former portability candidate is now closed by promoted production. Validated
  data candidate `3089dc8e527340245735efbc62c95aa2faee5b25` passed PR-head
  check `30841258764`; reviewer-authenticated PR #9 merged it as
  `7d0f29f7886cfae1c760a9ffc9e056184ec6fc68`. Merged validation
  `30842200764`, Pages `30842196863`, and exact production health
  `30842199076` passed. Current `manifest.json` SHA-256 is
  `512737700fdad555264737303439a1816eb189f5ec456e7420aa40dc9165d29b`.
- The measured suite audit ran from the Driver worktree with
  `Rscript --vanilla scripts/audit_suite_compatibility.R
  /Users/vgs/Documents/Codex/2026-07-22/we-have-been-working-through-updating/work/repos
  phenology`. It found 346 distinct app-supported finite-onset site-year keys
  across 45 sites; all 346/346 match Driver calendar keys, and 39 sites have at
  least six supported years. That is calendar compatibility for an app-supported
  result, not a registered Driver estimator, independent adapter, or vote receipt.
- Decision axes are now explicit: the current app scientific/release contract is
  `VERIFIED`; the ecological Driver disposition remains
  `HOLD / NO DRIVER BYTE CHANGE`. The existing temperature -> green-up vote is not
  re-authorized by the 346/346 key match. It still requires a registered
  temperature/onset analysis that preserves support and censoring, an independent
  current-source adapter, and old/new parity.
- Static documentation checks passed: `git diff --check`; a changed-path audit
  limited this closeout to `docs/BUILD-TEST-HANDOFF.md` and
  `docs/DRIVER-KNOWLEDGE-PACKAGE.md`; and exact-identity/disposition assertions
  found the promoted candidate, merge, four workflow receipts, measured join,
  explicit contract-trust axis, and no-byte authorization. Full R/app/browser and
  deployment gates are `N/A` because no release byte changed. No failed mutation,
  temporary repository artifact, or cleanup remained.

Next action: keep green-up `HOLD`; only a separately registered current-source
adapter and temperature/onset analysis with support, censoring, and parity can
request a Driver byte change.

## 2026-08-03 live-data.table producer-boundary follow-up candidate

- Audit time: `2026-08-03 12:21:41 EDT (-0400)`. This focused source-only
  follow-up began from exact current `origin/master` merge
  `849d4fb17824b21db0e1b0e9fd632e841e86b9b9` in isolated worktree
  `/Users/vgs/Documents/Codex/2026-07-22/we-have-been-working-through-updating/work/trees/NEON-Plant-Phenology-datatable-boundary-30831102602`,
  branch `codex/phenology-datatable-boundary-fix`. The watched branch remains
  `master`; Pages remains
  <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/> and Connect remains
  <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>
  (content ID `019ee118-bf17-1622-bd5d-e59cab3b36a7`).
- The first portability repair head
  `5414cef7d242066b17b35a4b4ffbbabf76e6f967` passed exact-head CI run
  `30828987483` / job `91737844063`; validated artifacts were release candidate
  ID `8862640658`, SHA-256
  `45d80c43b71086c9aaa049cc5084cdc8f7a2f4ed745ff9ad5483ac1ee773f0f1`,
  and manifest ID `8862639837`, SHA-256
  `df8dcaa7ddbb11563aaa80bdfafd2a651bcac82f965581ed1d214e7af01e0f23`.
  PR #7 merged as `849d4fb17824b21db0e1b0e9fd632e841e86b9b9`.
  Post-merge validator `30830610250`, semantic-production run `30830611272`,
  and Pages run `30830607424` all passed on that exact merge.
- The one authorized complete `skip_download=false` refresh, run `30831102602`,
  was bound to exact master `849d4fb17824b21db0e1b0e9fd632e841e86b9b9`.
  Gate job `91744959578` passed. Fetch job `91744990072` installed its pinned
  R 4.1.1 closure, downloaded and stacked first site HARV, then failed before
  serialization at `scripts/bundle_identity.R:42` with
  `Error in [.data.table(x, ordered_names)` and the data.table character-`i`
  join-contract message. Raw-artifact upload was skipped; build job `91745707628`
  and publisher job `91745707857` were skipped; the run has zero artifacts; no
  `automation/plant-phenology-data-refresh` ref exists; and no generated-data PR
  was opened. No candidate or production data byte changed.
- Root cause was a producer-container test gap, not NEON schema or value drift.
  `validate_phenology_raw_result()` correctly validated saved base data frames in
  local and pinned tests, but the live `neonUtilities` producer returns
  `data.table` containers. `x[ordered_names]` is base-data-frame column selection
  but invokes join semantics for `[.data.table`. The failure was therefore a
  deterministic code compatibility defect; retrying the unchanged workflow would
  not be meaningful.
- The repair computes each column length through subclass-neutral
  `x[[column]]`, retaining required-first ordering, duplicate/missing/nonempty
  checks, exact column names in diagnostics, and all existing fail-closed shape
  rules. The executable producer fixture uses real `data.table` containers and
  verifies Date, factor, typed-NA, custom-column attributes, legitimate zero-row
  metadata, container classes, exact values/attributes, and rectangularity. It
  would execute the failed join path against the old implementation.
- Local PASS on R 4.5.3/macOS arm64: all 11 raw-boundary fixtures and all 11
  scientific helper fixtures; parse of all 18 R sources; five one-payload Shiny
  handlers; Living Poster/cover contract; all three workflow YAML files; and
  `git diff --check`. An exact ABBY reproduction used the immutable raw file
  `824ded7ee13754951c93072c697bab7ddf242f9ef95d66ed4f6c3ac190fd2301`,
  Arrow 25.0.0, and data.table 1.18.4: all nine data-frame containers / 139
  columns remained value-and-attribute identical after materialization and
  rectangular; a second Arrow-free process read the staged RDS with zero warnings,
  244 identity rows, and 136,563 status rows. The first isolated local
  data.table source install was blocked by missing macOS `libintl.h`; the official
  R 4.5 macOS binary supplied the test-only dependency, and the failed compiler
  attempt is not counted as evidence.
- No estimator, threshold, grouping, label, generated RDS, demo, index,
  `manifest.json`, app runtime, workflow authority, token, publisher, Connect,
  Pages, or Driver artifact byte changed. Scientific disposition remains
  `HOLD / NO DRIVER BYTE CHANGE`. Residual gates: independent diff review, green
  exact-head CI on pinned Ubuntu/R 4.5.2/Haswell/one thread, guarded merge, then
  exactly one new complete refresh and review of its generated candidate. This
  local proof is not permission to merge a data candidate.

## 2026-08-03 raw-staging portability repair candidate

- Audit time: `2026-08-03 11:31:09 EDT (-0400)`. This source-only repair began
  from exact `origin/master` `19ba023a0bf957cb993be11639e5ee38a412beaa`
  in isolated worktree
  `/Users/vgs/Documents/Codex/2026-07-22/we-have-been-working-through-updating/work/trees/NEON-Plant-Phenology-identity-schema-30819294736`,
  branch `agent/phenology-identity-schema-30819294736`. The watched branch remains
  `master`; Pages remains
  <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/> and Connect remains
  <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>
  (content ID `019ee118-bf17-1622-bd5d-e59cab3b36a7`). This candidate has not
  been pushed, merged, dispatched, or deployed.
- Full-refresh run `30819294736` fetched all 46 sites successfully in job
  `91704881226`, then failed in build job `91719922015` while bundling first site
  ABBY. Publisher job `91724482179` was skipped. Its unexpired raw artifact is ID
  `8859906292`, name
  `plant-phenology-raw-19ba023a0bf957cb993be11639e5ee38a412beaa`,
  224,861,437 bytes, artifact SHA-256
  `8ebd712f36875077e42202912278ff6a94e0f3cc98b9f71dcf40a9d1c7416239`.
  Exact ABBY raw-file SHA-256 is
  `824ded7ee13754951c93072c697bab7ddf242f9ef95d66ed4f6c3ac190fd2301`.
- Root cause is storage-backend drift, not an upstream field-name or value-schema
  change. The producer's `neonUtilities` 2.4.3 result contained Arrow-backed
  ALTREP columns even though Arrow is not a declared `neonUtilities` import. With
  Arrow loaded, exact ABBY `phe_perindividual` is a rectangular 244-row,
  38-column table and all eight app identity fields are present and complete.
  Without Arrow, `readRDS()` retains the 244-row frame but warns that it cannot
  unserialize `arrow::array_*_vector` values and substitutes length-zero columns,
  producing the misleading `$<-.data.frame` replacement error. The complete
  artifact has one identity schema across all 46 sites, 10,176 raw identity rows,
  and 5,739,845 raw status rows; none of the eight identity fields is absent,
  NA, or blank. Optional metadata semantics are unchanged: unknown values are
  full-length typed `NA`; a length-zero column is valid only in a zero-row table.
- `scripts/fetch_all_phe.R` now materializes every raw data-frame column into a
  dependency-free base vector before `saveRDS()`, preserving names, classes,
  attributes, factors, dates, and typed all-NA values. The shared helper validates
  every table's rectangular shape before and after materialization.
  `scripts/bundle_phe_data.R` also validates required tables, fields, nonempty
  row sets, unique column names, and column lengths immediately after `readRDS()`.
  Corrupt legacy artifacts therefore fail closed with the table/site/column and
  expected length rather than continuing into identity assignment. No Arrow
  runtime dependency was added and the existing stable first-source identity
  deduplication contract is unchanged.
- Regression coverage now includes typed optional NAs, Date/factor preservation,
  legitimate zero-row metadata, dependency-free RDS round-trip, and the exact
  corrupt shape from this run: a nonempty frame with a zero-length
  `individualID`. `Rscript --vanilla scripts/test_bundle_identity.R` passes all
  10 fixtures. `scripts/test_helpers.R` passes all 11 fixtures using a temporary
  local library; every R source parses, all five one-payload handler and cover
  checks pass, all three workflow YAML files and the embedded publisher Bash
  parse, and `git diff --check` passes.
- Exact-artifact local proof used R 4.5.3 on macOS arm64, temporary Arrow 25.0.0
  only to decode and normalize the producer bytes, then an explicitly Arrow-free
  library to read and validate all 46 normalized RDS files with zero warnings.
  The sorted aggregate normalized-raw SHA-256 is
  `0aa0d4f44d527b6ea2a996a160814b5ca00f7cb0402fff4d3408cbfab461ab92`.
  A full isolated build from those bytes succeeded for all 46 sites: 5,735,598
  bundled observations, 9,537 retained individuals, 723 national onsets, 723
  search taxa, 46 search sites, demo site HARV, and KONA `trend = NULL`.
  Two index rebuilds had identical MD5 values (`3850299bdc76e069b7d839e4ae87be74`
  national, `7cc7a5503f26bcc2d1ecc2acac6c797c` search,
  `d8ef3c8dfcb9fde1496e52fe5c350be8` site), and two trend normalizations were
  idempotent across 47 files.
- Diagnostic attempts that did not pass were resolved rather than counted as
  evidence: the first full-build assertion expected 244 ABBY identities before
  accounting for the existing observation semi-join (the correct final count is
  240); helper tests initially lacked temporary `tidyr` and `RColorBrewer`;
  local Ruby 2.6 rejected the newer `aliases:` keyword and an initial workflow
  list named nonexistent `pages.yml`; and an early error-substring assertion was
  too order-specific. The first aggregate R-parse wrapper also misescaped its
  filename regex. An exact Arrow-free validator assertion initially surfaced a
  corrupt auxiliary categorical-code table before the required identity table;
  validation now deliberately checks the two required build tables first.
  Corrected assertions and environment-independent parsers pass. Temporary
  evidence/libraries remain only under explicit `/private/tmp` paths and are not
  repository or release artifacts.
- No estimator, threshold, grouping, label, generated RDS, demo, index,
  `manifest.json`, workflow authority, token, publisher, Connect, Pages, or Driver
  byte changed. Scientific disposition remains `HOLD / NO DRIVER BYTE CHANGE`.
  Residual gates after local review and commit: run exact-head CI on pinned R
  4.5.2 / Ubuntu 22.04 / Haswell / one thread, merge only a green head, then
  dispatch a complete `skip_download=false` refresh and promote only its fully
  validated candidate through the review-branch publisher. The macOS proof is
  strong diagnostic evidence but is not a release or publication receipt.

## 2026-08-03 scheduled-refresh native-crash repair candidate

- Audit time: `2026-08-03 08:40:38 EDT (-0400)`. Work began from exact
  `origin/master` `50106f205a38ab5abf1e807f1c54e44a9b5d8885` in isolated
  worktree `/private/tmp/neon-phenology-refresh-fix.duRTRe`, branch
  `codex/phenology-refresh-native-crash`. At audit time no repair candidate had
  been committed, pushed, merged, dispatched, or deployed; the publication
  receipt below remains required before any production claim.
- Scheduled run `30736823432` did not update production. `fetch_raw` job
  `91467014297` succeeded for all 46 expected sites. Its immutable raw artifact
  was ID `8830739400`, 224,849,352 bytes, SHA-256
  `5bc89c0b7c919a115735f6b2e8100ab23f2869e364f1eef74a1845b5a1092856`;
  the former one-day retention expired it before this repair pass. ABBY, the
  first alphabetic bundle, contained 136,563 status rows and 244 individual rows.
- `build_candidate` job `91473889852` used pinned R 4.5.2 with dplyr 1.2.1,
  vctrs 0.7.3, and tibble 3.3.1, then received SIGSEGV / null address at
  `scripts/bundle_phe_data.R:36`. The trace entered
  `vctrs::vec_unique_loc(cols)` through
  `dplyr::distinct(individualID, .keep_all = TRUE)`. ABBY being first does not
  establish malformed ABBY data, and the expired raw artifact prevents a
  lower-level reproduction from those exact bytes. Publisher job `91475415648`
  was skipped, so there was no validated candidate artifact, review-branch
  update, PR update, merge, Pages update, or Connect update.
- Repair scope is build/release hardening only. New pure-base helper
  `scripts/bundle_identity.R` requires the eight identity fields, materializes
  `individualID` as UTF-8, fails closed on absent fields or NA/blank keys, and
  keeps the complete first source row with stable `!duplicated()` selection.
  `scripts/bundle_phe_data.R` applies that boundary before tibble conversion and
  no longer routes the raw identity key through vctrs hashing. Dependency-free
  adversarial fixtures cover unsorted and non-ASCII keys, conflicting duplicate
  metadata, exact output schema, absent fields, NA keys, and whitespace-only keys.
- Raw-evidence retention is now seven days. The publisher now follows the
  Breeding Birds exact-head contract: exact `master` base, direct-child promotion
  commit, scoped staged-byte comparison, force-with-lease, remote-head receipt,
  one unambiguous `master <- automation/plant-phenology-data-refresh` PR, and
  verification that an existing PR's `headRefOid` equals the pushed commit. It
  never calls `gh pr create`; when no PR exists it emits the reviewer-authenticated
  exact-head PR notice, and when one exists it emits the workflow-approval notice.
- Local PASS on R 4.5.3: `Rscript --vanilla scripts/test_bundle_identity.R`
  (all six fixtures); parse of `scripts/bundle_identity.R`,
  `scripts/bundle_phe_data.R`, `scripts/test_bundle_identity.R`, and
  `scripts/test_helpers.R`; Ruby YAML parse plus `bash -n` of the embedded
  publisher; `node scripts/check_custom_message_handlers.mjs` (five exact
  one-payload handlers); workflow static assertions; and `git diff --check`.
  `Rscript --vanilla scripts/test_helpers.R` is locally BLOCKED before fixture
  execution because this worktree runtime lacks `dplyr` and `tibble`; those are
  installed by the pinned workflow, and no substitute result is claimed.
- No generated bundle, index, demo, or `manifest.json` byte was touched. Scientific
  disposition remains `HOLD / NO DRIVER BYTE CHANGE`; no estimator, threshold,
  grouping, label, or app runtime contract changed.
- Residual gate and next action: review and publish this source-only candidate,
  require green exact-head CI, merge it, then manually run the complete refresh
  with `skip_download=false`. The old failed run cannot validate the repair because
  it remains attached to the old source SHA and its raw artifact expired; the
  `skip_download=true` path only rebuilds committed indexes and does not execute
  the repaired bundler. Review and merge only the new workflow's fully validated
  generated candidate, then verify the exact production merge.

## 2026-07-22 Suite Living Poster V1 source candidate

- Working branch: `agent/phenology-living-poster-v1`; production remains the
  verified release recorded later in this ledger until the pinned validator,
  review, merge, and Connect/Pages promotion path completes.
- Pages and the in-app first-run surface now share the approved poster contract:
  **“Read the seasons.”** / **“Follow tagged plants through the turning year.”** /
  **“Pick a place.”** The face has one Driver route, one contextual CTA, dominant
  responsive editorial art, an explicit illustration/data boundary, and compact
  source and claim-boundary notes. The prior fact band, method cards, release
  receipt, and full suite directory were removed from the companion face.
- The documented seasonal desktop/mobile art was reused without a new generative
  operation and mirrored byte-for-byte into `www/assets/`. The 1200×630 social
  card was recomposed from its checked-in HTML/SVG sources around the same hook
  and promise; `docs/IMAGE-PROVENANCE.md` carries the new exact hashes.
- Local source verification passed `node --check scripts/check_cover.mjs`,
  `node scripts/check_cover.mjs`, `git diff --check`, a clean 1280×720 browser
  render with one H1/Driver route and no root overflow, and an exact 1200×630
  social-card inspection. This shell has no R runtime, so the R parse, manifest,
  deterministic artifact, 390/320 browser, Connect, and Pages gates remain for
  the pinned validator. No scientific estimator, bundle, or Driver vote changed.

## Product and release identity

- Repository: `tgilbert14/NEON-Plant-Phenology-Explorer`
- Watched branch: `master`
- Data product: NEON Plant Phenology Observations `DP1.10055.001`
- Expected site roster: 46 terrestrial sites from `R/site_metadata.R`
- Baseline source: `master` commit
  `1917f760bddd1781388462bcfebedff322edc6af`
- Pages: <https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/>
- Connect: <https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/>
- Connect content ID: `019ee118-bf17-1622-bd5d-e59cab3b36a7`

## Current release state

`P0 OUTAGE / RELEASE UNSAFE` as of the baseline below. The public Connect URL
renders Posit's `Startup Error` page. The signed-in record reports its last deploy
as 2026-07-08 from source `1917f76`; available logs show Shiny starting, listening,
connecting to a worker, and then stopping without the underlying R error being
visible in the inspected excerpt. Do not report recovery until a content-aware
public check finds this app's semantic-ready marker.

The tracked `manifest.json` claims R 4.5.2, 92 packages, and 60 files, but its
checksums disagree with eight tracked runtime files: `global.R`, `R/codebook.R`,
`R/phe_helpers.R`, `R/site_metadata.R`, `server.R`, `ui.R`, `www/phe.css`, and
`www/styles.css`. Its ordinary repository is a moving `jammy/latest` snapshot and
some installed-package metadata originated on Windows. The manifest is not a
publishable source of truth.

The only workflow, `.github/workflows/refresh-data.yml`, currently uses moving
action/runner references, combines build and write authority, and pushes generated
data directly to `master`. `scripts/fetch_all_phe.R` requests only through
`2024-12`. These are release blockers, not maintenance conveniences.

## Scientific contract and known issue

The observational unit is a status record for a tagged plant and phenophase. The
Phenology Clock response opportunity is one
`individualID x phenophaseName x year x week` cell after excluding uncertain
status. Multiple visits within a cell collapse with `yes` winning; different years
remain separate plant-year opportunities. Pooling those opportunities produces a
descriptive typical-year curve.

Baseline `weekly_yesrate()` incorrectly omits `year` from its first grouping. It
therefore turns one plant's `yes` in a calendar week in any year into `yes` for that
plant-week across all years and can report an ever-yes construct rather than
plant-year prevalence. Correct the estimand, labels, codebook, exports, and
adversarial fixtures together.

Existing source already contains several important protections that must remain:
interval-censored onset, explicit left censoring, plant-year de-pseudoreplication
for onset trends, leaf-active duration, green-up coverage, desert-aware metric
selection, cadence guards, and within-species slope framing. They are source
findings only until the pinned build and deployed semantic receipt pass.

## Required release gates

1. Static R parse, JavaScript syntax, workflow syntax, and cover/accessibility
   contracts.
2. Assertion-based scientific fixtures for plant-year clock opportunity, repeated
   visits, uncertain status, support suppression, onset censoring, trend
   de-pseudoreplication, leaf-active duration, and green-up coverage.
3. All 46 committed site bundles load and satisfy required schemas; site, national,
   search, and demo indexes load and agree with the site roster.
4. Pinned R 4.5.2 / Ubuntu 22.04 / Haswell / one-thread build with exact geospatial
   source closure and a dated package snapshot.
5. Manifest generated in that environment, exact file/checksum equality, required
   runtime packages present, build-only packages absent, and trusted provenance.
6. Bundle-only offline boot; all custom-message handlers accept one payload.
7. Green exact PR head and green merge; Connect explicitly deploys the merge commit.
8. Public semantic-ready marker and representative interaction with no unexpected
   first-party console/server failure.
9. Pages cover at desktop and 390 px: stable geometry, no persistent horizontal
   overflow, canonical/social metadata and natural image dimensions, keyboard
   access, and every public/suite link healthy.
10. Final knowledge package, Driver disposition, suite register, and Driver backlog
    updated before beginning the next app.

## Baseline entry

### 2026-07-18 16:54 MST - pass 2 baseline / Codex

- Started on clean local branch `agent/phenology-pass1` at immutable source
  `1917f760bddd1781388462bcfebedff322edc6af`; `origin/master` matched.
- Expected public result: a functioning bundle-backed Plant Phenology Explorer.
  Actual: the share URL displayed `Startup Error`. The signed-in Connect record
  identified commit `1917f76`, last deployed 2026-07-08 21:19; the inspected log
  excerpt started/listened/connected and then stopped without a visible R exception.
- Audited the tracked manifest and found the eight runtime checksum mismatches and
  moving/provenance risks summarized above. Manifest SHA-256 at baseline:
  `e96b7e43511e602fa96bd32bc4e8751c8fa4e710bc3b9ab56b9a207bd859cceb`.
- Audited the refresh path and found direct write-to-`master`, combined authority,
  moving workflow inputs, fixed `enddate = "2024-12"`, and print-only helper
  diagnostics rather than assertions.
- Audited the Clock and found the missing-`year` plant-week grouping bug. The
  intended replacement estimand is one scored plant-year-week opportunity; repeat
  visits collapse within year, years remain independent opportunities, and weeks
  with fewer than five opportunities remain suppressed.
- Local environment has no `Rscript`; R execution, manifest generation, bundle
  validation, and boot tests must therefore run in pinned GitHub Actions. This is a
  baseline constraint, not evidence that any R gate passed.
- Changed only the app-local governance/handoff/knowledge-package scaffold in this
  baseline step. No runtime, generated data, manifest, deployment, or Driver
  artifact byte was changed. Release evidence remains invalidated by the outage and
  manifest drift.
- Next concrete action: implement the plant-year estimand and adversarial fixtures,
  repair custom-message contracts, then install the pinned read-only validator and
  restricted refresh-candidate pipeline before visual/product changes.

### 2026-07-18 17:33 MST - release candidate assembled / Codex

- Corrected `weekly_yesrate()` to one scored opportunity per
  `individualID x phenophaseName x year x week`, aligned every Clock label/export
  description, and replaced print diagnostics with fail-closed fixtures covering
  repeat visits, independent years, uncertain status, n suppression, onset
  censoring, trend de-pseudoreplication, multi-flush leaf-active duration,
  green-up coverage, and within-species gradient support.
- Installed a pinned R 4.5.2 validator, exact geospatial source closure (including
  the full `https://cran.r-project.org/.../wk_0.9.5.tar.gz` archive reference),
  deterministic two-build index gate, full bundle/index/schema verifier, exact
  manifest artifact, bundle-only source test, and custom-message signature check.
  The isolated R 4.1.1 fetch lane now uses a dated 2024-12-31 package snapshot; the
  validator/publisher remain read-only/review-branch separated.
- Removed the search index's `Sys.Date()` build input. Its compatibility field
  `built` is now the maximum committed observation date, so identical input does
  not manufacture a refresh. Added key/schema/cross-index checks for individual
  summaries, trends, search taxa, and search sites.
- Removed all font, toast, and DOM-to-image CDNs from app startup. Card export now
  uses a local SVG-foreignObject renderer and local status toast. All five Shiny
  custom-message handlers accept one payload argument.
- Rebuilt the Pages cover with local responsive seasonal imagery, explicit CAN / 
  CANNOT / suite-role boundaries, all ten suite destinations, canonical/social
  metadata, a new exact 1200 x 630 social card, and no opaque app prewarm. Image
  prompts, source assets, alt text, dimensions, and SHA-256 receipts are in
  `docs/IMAGE-PROVENANCE.md`.
- Local checks passed: Ruby parsed all three workflow YAML files; Node parsed the
  cover/checkers/app/pin-card JavaScript; exactly five message handlers passed;
  Bash parsed the semantic smoke; `git diff --check` passed; and the cover/image
  contract passed. No local `Rscript` is installed, so these are not substitutes
  for the pending pinned R gates.
- Local browser receipt: desktop rendered at 1280 x 720 with a 1180 px hero and no
  content wider than the viewport; 390 x 844 selected the 864 x 1821 portrait
  asset, kept both launch controls at least 51 px tall, and reported
  `scrollWidth = innerWidth = 390`. Semantic landmark inspection found one h1,
  one main, labeled navigation, the complete can/cannot boundary, and all suite
  links.
- Independent subagent audit identified and drove the deterministic search receipt,
  pinned fetch lane, stronger derived schemas, corrected 2016-2024 cover vintage,
  and explicit distinction between an HTTP identity smoke and a real Shiny-session
  receipt. Those rules were also fed back into the app-local NEONize playbook.
- Generated/derived release bytes (`manifest.json` and derived RDS indexes) are
  intentionally not hand-edited. Next concrete action: commit and push this review
  head, promote only the exact green validator artifact when CI exposes the
  expected generated-byte diff, then merge, republish the exact merge on Connect,
  and run public app/Pages browser verification.

### 2026-07-18 18:20 MST - first pinned validator finding and repair / Codex

- Published candidate `8b443c4adf2d0687cf9f02ac8474b3965cd05477` to draft PR #3.
  Pinned run `29667231377`, job `88139693110`, compiled the full R 4.5.2 source
  closure in 22m00s, then passed the loaded Haswell/one-thread runtime, static
  contracts, all original scientific fixtures, deterministic index rebuild, and
  manifest generation.
- The run failed closed at bundle verification with one exact finding:
  `data/sites/KONA.rds trend must be NULL or a non-empty data frame`. Offline boot,
  validated artifact upload, and committed-byte equality were correctly withheld.
  The uploaded manifest was explicitly diagnostic/unvalidated.
- Root cause: `onset_trend()` returned `NULL` when no onset observations existed,
  but returned a typed zero-row data frame when observations existed and every
  species-year was removed by the `n >= 3` support gate. KONA preserved that
  semantically unavailable container. The verifier's rule is correct and was not
  weakened.
- Repair: `onset_trend()` now normalizes an all-suppressed result to `NULL`, with a
  new two-individual adversarial fixture. A focused bundle normalizer changes only
  historical zero-row `trend` fields to `NULL`, fetches no data, fails on malformed
  containers, and is executed twice under the pinned runtime with exact all-bundle
  hashes to prove idempotence.
- Artifact boundary: the validator now includes exact `data/sites/KONA.rds` bytes
  alongside the three rebuilt indexes and generated manifest in the immutable
  release candidate. The expected next run may fail only at committed-byte equality
  after every semantic, bundle, manifest, and offline-boot gate passes; only that
  validated artifact is eligible for promotion.
- Local static gates (PASS): Ruby parsed all three workflows; Node parsed the two
  runtime scripts and passed the five-handler and cover contracts; Bash parsed the
  semantic smoke; `git diff --check` passed. Local R remains unavailable, so the new
  R fixture, normalizer, bundle verifier, and artifact bytes require the pinned
  GitHub run.
- Artifacts/non-impact: no RDS or manifest byte was hand-edited, no Connect publish
  occurred, and no Driver artifact changed. The public app remains a P0 Startup
  Error until a green promoted release is merged and explicitly deployed.
- Next action: commit and push the focused repair to PR #3, inspect the exact failing
  or passing gate, download and promote only a fully validated release-candidate
  artifact, then require a clean exact-head rerun.

### 2026-07-18 18:40 MST - migration idempotence finding / Codex

- Run `29668461839`, job `88143068558`, on repair head `fbf854b` passed the full
  dependency install, loaded Haswell/one-thread check, static contracts, and the
  expanded scientific helper suite. The new all-suppressed-trend fixture therefore
  passed in pinned R 4.5.2.
- The first normalizer pass found and changed exactly one file,
  `data/sites/KONA.rds`. Its second/idempotence pass failed because R list assignment
  with `bundle$trend <- NULL` deletes the named field. The strict bundle-container
  check then correctly reported that KONA no longer had a `trend` field. All later
  build, manifest, bundle, boot, and artifact steps were withheld.
- Repair: use `bundle["trend"] <- list(NULL)` so the required name is retained with
  an unavailable `NULL` value. This is an R container-semantics correction; no
  scientific threshold, verifier, bundle schema, or artifact rule changed.
- Next action: push the one-line structure-preserving correction, rerun the pinned
  validator from its now-populated dependency cache, and require the normalizer's
  second pass to reproduce exact all-bundle hashes before any artifact promotion.

### 2026-07-18 19:05 MST - validated release-byte promotion / Codex

- Run `29668976235`, job `88144464344`, on source head `72c6271` and PR merge
  revision `a87e44bb1edf91366fdd32f43c34e69b185c59cb` completed the full R 4.5.2
  dependency closure and passed the loaded Haswell/one-thread runtime, static
  contracts, expanded scientific helpers, two-pass trend normalization with exact
  all-bundle hashes, two-build deterministic indexes, pinned manifest generation,
  bundle/index/manifest verification, and complete offline app sourcing.
- The run failed only at the intended final committed-byte equality guard. Both
  validated artifact uploads had already completed; no semantic or runtime gate
  failed. Exact release candidate:
  `plant-phenology-release-candidate-a87e44bb1edf91366fdd32f43c34e69b185c59cb`.
- Promoted all five files directly from that artifact, without rebuilding or hand
  editing: `data/sites/KONA.rds`, `data/site_index.rds`,
  `data/national_onsets.rds`, `data/search_index.rds`, and `manifest.json`.
  SHA-256 receipts, in that order: `9b294811f7e880a29f05d3c11d0305d9034367b3822a529338e5b79c358b6f9e`,
  `c2686b9e744384bbec16acaf43ff4da125f12f50bd9db19987bdb8d293516a63`,
  `c0935aacbfeb319146eadef29f720d748f39fd03cebcef3cd10444f1767e5446`,
  `0e3c1e3790c1a108fb991699442d5721e4b54018e7725d8609ceb0bacff899bc`,
  and `cc5e2a464b2c96772c6e2b441b55a4eabb603f36311c08d4342e4ed0f59a5325`.
- A fresh browser release pass at 390 and 320 CSS pixels found a page-level
  horizontal overflow in the mobile suite carousel: `100vw` included the reserved
  scrollbar. The carousel now extends from its shell with `calc(100% + 15px)`, and
  the body's minimum width allows the 305-pixel usable content area on a 320-pixel
  test viewport. Final 390 result: client/scroll `375/375`; final 320 result:
  `305/305`. The carousel itself remains independently scrollable, both launch
  controls remain visible, and the responsive portrait artwork is selected.
- Next action: commit the exact promoted bytes and responsive correction, push the
  PR head, and require the complete exact-head validator to finish green before
  merge or Connect publication.

### 2026-07-18 19:32 MST - publication closeout / Codex

- Exact PR head `cc0151dae58d4128e831e74cc44f2f7c01ec3ac6` passed the complete
  release validator in run `29669603912`, job `88146136480` (21m08s). The final
  committed-byte equality guard was clean after every scientific, deterministic,
  manifest, bundle, and offline-source gate.
- PR #3 merged as `29c0ed119fe7a4183d77b9fae475a8d6ddff9154`. GitHub Pages
  published that exact merge in run `29670192167`. Connect was explicitly
  republished from watched branch `master`; Content Info reports Last deployed
  `29c0ed1` at 2026-07-18 19:26 MST.
- Production semantic run `29670192516` passed the app-specific marker and host
  error rejection. An independent one-attempt smoke also returned HTTP 200 plus
  semantic body checks for both Connect and Pages.
- Fresh unauthenticated browser session: selected HARV, loaded 211 tagged plants,
  20 species, two plots, median green-up day 116, and analysis-bundle/report-card
  download routes. Overview, Phenology Clock, Onset Lab, and Across Sites rendered;
  the Clock exposed its scored plant-year opportunity, no-shift CI, and roster
  caveat, while Across Sites led with a 10-site within-species Acer rubrum view,
  cadence support, interval censoring, and explicit observational/non-causal limits.
- Public app at 390 x 844 reported root client/scroll `375/375`, retained semantic
  marker `plant-phenology-v1`, loaded HARV, and showed KPI values 211/20/2/116.
  Public Pages passed desktop `1425/1425`, 390 `375/375`, and 320 `305/305` root
  geometry; selected the 1666 x 944 desktop and 864 x 1821 mobile assets; retained
  57/52-pixel launch controls at 390 and 77/52-pixel controls at 320; and exposed
  the canonical URL, exact `og-image-v2.jpg`, all ten suite links, and one current
  app marker.
- Driver disposition is `HOLD / NO DRIVER BYTE CHANGE`. The corrected app-local
  onset/leaf-active/coverage signals are trusted; adoption still requires the exact
  eligible site-year join, support/censoring gates, and a registered analysis.
- Master validator run `29670192503`, job `88147654406`, passed the same complete
  contract on merge `29c0ed1` in 20m26s, including exact committed data/manifest
  equality and offline source. No release gate remains.
- Central Driver PR #25 merged the reusable R-list, idempotent migration,
  documentary/stylized cover, and 320-pixel overflow lessons as Driver master
  `9c70951`; its post-merge rebuild `29670522783` and Pages run `29670522519`
  passed with no Driver artifact change. Final action: merge this documentation-only
  app receipt and advance the suite to Plant Diversity.
