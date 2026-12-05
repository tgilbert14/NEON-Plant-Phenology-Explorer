# Plant Phenology headline estimand: the written rules (signed off by iris, 2026-10-21)

This is the plain-language contract for the two headline site metrics, median green-up and
median leaf-active days, plus their bounds. It is the single source for both the app helpers
(R/phe_helpers.R) and the independent oracle (scripts/headline_oracle.R), which was written from
this sheet alone. scripts/verify_bundle.R requires the two to agree exactly at four levels
(site, site-year, plant-year, species x site), and on the trend verdict of section 9 for
every site and both metrics. A disagreement is settled by correcting this sheet with the
estimand owner's sign-off, never by bending the oracle to match the helpers.

Five readings were written out on 2026-12-05, after the first gate run with both
implementations (0 mismatches at all five levels): the day numbers and the two site shares
of section 3b, the 3 in greenup_n_species_short and the roster labels of section 6, and
the unnamed plants in the leaf points of section 9. They state what the helpers and the
oracle already do. No value changes.

Days are day-of-year (Jan 1 = 1). R's round() is used everywhere a value is rounded (IEC 60559,
half to even: round(196.5) = 196, round(103.5) = 104). "Median" is R's stats::median (the mean of
the two middle values for an even count).

## 0. Observations

- Input: a site bundle's `obs` table. Columns used: individualID, year, date, dayOfYear,
  phenophaseName, status, growthForm (factor columns compare by their character values).
- If dayOfYear is NA but date is valid, dayOfYear = the date's day-of-year.
- Only status 'yes' and 'no' are scored; 'uncertain' never counts as either.
- If date is missing or invalid, the row's date is January 1 of its year plus
  (dayOfYear - 1) days.
- One status per plant x phenophase x visit date, formed from that date's 'yes' and 'no' rows
  only: 'yes' if any of them is 'yes', else 'no'. A date with no 'yes' or 'no' row is not a
  visit. The visit's day d is the smallest dayOfYear among those rows. Section 7 groups
  Leaves rows by plant x day number instead.
- Dates and day numbers. NEON's recorded dayOfYear disagrees with the date on one or two
  visit dates at six sites: ABBY -8, DSNY -1, GRSM -4, LAJA +14 (part of one date's rows),
  ONAQ -3, and SRER -7 and -1 days. Keep the recorded value. Green-up (section 2) uses dates
  only to group rows into visits, to pick the year's first and last visit, to measure the
  31-day gap across the new year, and to place the previous year's last visit on this year's
  day scale (p in the bridged case). Every other comparison, and all onset arithmetic, uses
  the visits' day numbers d. Sections 5 and 7 never read the date column: section 5 works on
  rows, and section 7 groups Leaves rows by plant x day number, orders visits by day number
  and measures its 31-day bridge in day numbers. This keeps lo <= hi even where date and day
  number disagree.
- A plant's growth form is the growthForm on its obs rows (constant per plant).

## 1. Green-up phases

- Bud-break phases: "Breaking leaf buds", "Initial growth", "Emerging needles",
  "Breaking needle buds".
- Fallback phase: "Young leaves", only for plants whose growth form is
  "Drought deciduous broadleaf".

## 2. Onset of one phase in one calendar year (per plant)

Take the plant's scored visits for the phase in that year. Let Y be the day numbers d of the
'yes' visits and N those of the 'no' visits. If Y is empty there is no onset. Let f = min(Y).
- Standard case. If some n in N has n < f: lo = the largest such n, onset = (lo + f) / 2,
  hi = f, left_censored = FALSE. Otherwise onset = f, lo = NA, hi = f,
  left_censored = TRUE. Call this onset s (the standard onset).
- Year-boundary check, applied only when the year's first visit BY DATE is 'yes'. Take the
  plant's last visit BY DATE for the same phase in the previous calendar year. If it exists
  and its date is at most 31 days before the date of this year's first visit:
  - previous visit 'yes' (carried over): let d1 = the day number of this year's first visit
    (by date). Let N1 = the n in N with n > d1; if N1 is empty there is no onset. Let y2 =
    the smallest y in Y with y > min(N1); if none, no onset. Else lo = the largest n in N with
    n < y2, onset = (lo + y2) / 2, hi = y2, left_censored = FALSE. The plant-year is flagged
    carryover = TRUE whether or not a later transition exists.
  - previous visit 'no' (bridged): let p = the previous visit's date expressed as a day of
    this year (Dec 31 of last year = 0, Dec 30 = -1, ...). onset = max(1, (p + s) / 2),
    lo = max(1, p) (always 1), hi = f, left_censored = FALSE.
  - Otherwise (no previous visit within 31 days) the standard case stands.

## 3. Green-up per plant-year

Among the bud-break phases with an onset that year, take the one with the smallest onset
(greenup = its onset; lo, hi, left_censored and carryover come from that same phase);
source "bud-break". If there is none and the plant is "Drought deciduous broadleaf", use the
"Young leaves" onset under the same rules; source "young-leaves". (On the committed data no
plant-year has two bud-break phases.)

## 3b. Phase not recorded before the onset (per plant-year)

Some visits scored a plant for other phenophases but carry no row at all for its green-up
phase. Where that hole falls before the phase's first 'yes', the spring flush can sit
inside it and a later flush is read as the first (JORN 2021: Young leaves median day 192,
against 84 to 106 in its other supported years).

For a plant-year with a green-up from section 3, let P be the phase it came from and hi
its hi (the day of the 'yes' that closes the onset bracket).
- A = the day numbers d of that plant's rows that year, for any phenophase, with status
  'yes' or 'no'.
- R = the day numbers d of that plant's rows that year for phase P, whatever the status
  ('uncertain' counts as recorded, and so does a row with no status).
- For each u in A with u < hi and u not in R: prev = the largest r in R with r < u, or
  min(A) when there is none; nxt = the smallest r in R with r > u (hi is in R, so it
  exists). If nxt - prev > 31 for any such u, phase_gap = TRUE; otherwise FALSE.
- The day numbers of A and R are each row's own dayOfYear (filled from the date where it
  is blank, section 0). Rows are not grouped into visits by date here and the date column
  is not read: where one date's rows carry two day numbers (LAJA), both are in A and in R.
  A row with no finite day number is in neither. hi is the day of a row of phase P, so it
  is in R.
- A phase_gap plant-year keeps its green-up, lo, hi and flags in the plant-year table and
  in the per-year export (column greenup_phase_gap), and is left out of every summary: the
  per-plant summary and the rows of sections 6, 9 and 10. Sections 4 and 5 are computed on
  all plant-years of section 3, phase_gap or not, and are unchanged.
- The two site shares in site_index, greenup_lc_share (left-censored) and
  greenup_carry_share (carryover TRUE), are shares of the rows of section 6, so a
  phase_gap plant-year is in neither the numerator nor the denominator. Each is rounded
  to 3 decimals and is NA with no rows. The oracle does not compare them (section 13).

Added 2026-12-05 (iris). 31 days is the gap across which section 2 already lets a status
carry. Only holes before the first 'yes' count; a later one cannot move the onset. The
site-year gate of section 5 cannot see this: it counts visit weeks from rows of any
phenophase. The cause is measured in the bundles, not read from NEON's issue log (the
bundles carry none). On RELEASE-2026 it marks 127 plant-years, 110 of them in supported
years: JORN 2021 (24 of 24), ONAQ 2021 (32 of 35), YELL 2021 (30 of 67), GUAN 2021 (17 of
41) and 7 scattered bud-break plant-years. Counting 'uncertain' rows as not recorded was
rejected: it would remove 27 of MOAB's 32 bud-break plant-years of 2023, each of which has
a 'no' after the uncertain stretch.

## 4. Growth forms with no calendar-year green-up (per site, all years)

- Autumn forms: over the plant-years kept in step 3, per growth form, with n plant-years and
  s = share with greenup >= 274: if n >= 10 and s >= 0.35 the form is dropped.
- Carry-over forms: over every plant-year that has at least one scored relevant phase (a
  bud-break phase, or Young leaves for Drought deciduous broadleaf), whether or not it has an
  onset, per growth form: carried = the plant-year has carryover = TRUE on any relevant
  phase. If n >= 10 plant-years and the carried share >= 0.35 (and the form is not already an
  autumn form), the form is dropped.
- Plants of dropped forms have no green-up at that site.

## 5. Site-year support

Use every obs row with a finite dayOfYear (all phenophases and all statuses, including
'uncertain'). Visit week = (dayOfYear - 1) %/% 7 + 1.
- Per plant-year: weeks = number of distinct visit weeks. Per year: med_weeks = median of
  weeks over the plants with any row that year; n_plants = that number of plants;
  first_doy = the smallest dayOfYear that year.
- typical_weeks = median of med_weeks over the site's years; typical_first = median of
  first_doy over the years. low_effort = NOT (med_weeks / typical_weeks >= 0.75).
  late_date = first_doy - typical_first > 30. short = fewer than 3 years at the site.
- Green-up truncation: from the plant-years of step 4 with a green-up, per year:
  lc = share left-censored, cov = (distinct plants with a green-up) / n_plants (0 when none).
  typical_cov = median of cov over the years; cov_ratio = cov / typical_cov (NA when
  typical_cov is not > 0). The year is late for green-up when late_date AND (lc is NA OR
  lc >= 0.5 OR cov_ratio < 0.5 with cov_ratio finite).
- Leaf truncation: per plant-year with scored "Leaves" visits, first_in_leaf = whether the
  plant-year's earliest Leaves visit day has a 'yes'. Per year, lf = mean of first_in_leaf.
  The year is late for leaf when late_date AND (lf is NA OR lf >= 0.5).
- Reason per year and metric: "supported"; else "late_start" when late for that metric;
  "low_effort" overrides late_start; "short_record" overrides everything when short.
  greenup_supported and leaf_supported mean reason == "supported".

## 6. Site green-up summary (three-stage bounds, each species one vote)

Rows: plant-years with greenup_supported, a green-up and phase_gap FALSE (section 3b), for
every plant in obs (listed in inds or not).
- Per plant: mid = round(median(greenup)); lo = median(lo, with left-censored plant-years
  set to -Inf), rounded when finite; hi = round(median(hi)).
- A plant's species is the scientificName on its obs rows (constant per plant), whatever
  its rank: a species group ("Betula glandulosa/nana") or a genus-level name is one voting
  unit. A plant with no scientificName joins no species.
- A species votes when it has at least 3 plants in the rows and its rows (over all its
  plants) span at least 2 distinct calendar years. For a voting species: mid =
  round(median of its plants' mid); hi = round(median of its plants' hi); lo = median of
  its plants' lo, rounded when finite; years = the number of distinct calendar years among
  its rows. Other species are left out.
- Site: v = round(median of the species' mid); hi = round(median of the species' hi);
  lo = median of the species' lo, rounded when finite.
- Species spread: near = the number of voting species with |mid - v| <= 30;
  q1, q3 = round(stats::quantile(mids, c(0.25, 0.75), type = 7)) over the species' mid;
  sp_min, sp_max = the smallest and largest mid.
- Status: "short_record" when every year is short_record (this overrides "none");
  otherwise "none" when no species votes; otherwise "species_spread" when
  2 * near <= the number of voting species (a tie counts as spread: with an even count
  split into two clusters the median lands in the gap between them); otherwise "upper_bound" when lo is -Inf,
  "point" when hi - lo < 14, else "range".
- Published: median_greenup = v for point and range, NA otherwise; greenup_lo = lo for
  point and range, NA otherwise; greenup_hi = hi for point, range and upper_bound, NA
  otherwise. Counts, 0 for none and short_record: greenup_n_species = voting species;
  greenup_n_plants = plants of the voting species in the rows; greenup_n_species_short =
  voting species with years < 3. That 3 is the season floor of section 5 (short = fewer
  than 3 years; SUPPORT_MIN_YEARS in the helpers), not the 2-year voting floor: with the
  voting floor at 2 it counts the species that vote on exactly two calendar years.
  Whenever a species votes, NA for none and short_record:
  greenup_species_raw = v; greenup_species_q1 = q1; greenup_species_q3 = q3;
  greenup_species_min = sp_min; greenup_species_max = sp_max; greenup_species_near = near.
- Labels: point "day {value}"; range "day {lo} to {hi}"; upper_bound "day {hi} or
  earlier"; species_spread "no single day; half the species between day {q1} and day
  {q3}", or with fewer than 8 voting species "no single day; the {n} species between day
  {sp_min} and day {sp_max}".
- On screen (the helpers' greenup_tile and greenup_note; not part of the oracle). The tile
  reads the day (point), "{lo} to {hi}" (range), "{hi} or earlier" (upper_bound), or for
  species_spread "Day {q1} to {q3}" labelled "half the species" (with fewer than 8 voting
  species "Day {sp_min} to {sp_max}" labelled "the {n} species"). The line under it gives
  the votes, "Median over {n} species ({plants} plants)", with "{k} of them with only two
  seasons" after the species when greenup_n_species_short is above 0. Beside a point it
  then reads "Half the species: day {q1} to {q3}." (fewer than 8: "The {n} species: day
  {sp_min} to {sp_max}."); beside a range it reads "It lies between day {lo} and day
  {hi}." A species_spread line reads "No single green-up day: the {n} species start from
  day {sp_min} to day {sp_max}." (with fewer than 8 voting species the tile already gives
  that span, so the line reads "No single green-up day for the {n} species."), followed
  by "{k} of them have only two seasons." when greenup_n_species_short is above 0. The
  species' days are printed beside a point only:
  beside a range or an upper bound they are censored the same way the headline is (SOAP's
  median lies between day 62 and day 108 while its five species' midpoint days run from
  86 to 155).
- Roster labels (site_index greenup_first_roster and greenup_later_roster, with
  greenup_first_n_species and greenup_later_n_species; not part of the oracle): this
  whole section applied to the rows of one roster's plants. The roster change is the first
  year the site watched more than 5 species. The first roster is the plants whose species
  was watched in any year before it; the later roster is the plants of every other named
  species. Each roster uses the 3-plant and 2-year floors, the species spread and the
  labels above, so a roster can read "no single day; ..." where the site reads a day. The
  label is NA and the count 0 when the roster has no voting species, when the site is
  short_record, or when the site has no roster change.

Amended 2026-12-04 (effort audit, lead's fix 2). NEON replaced most of the watched plants
partway through the record (3 species with about 30 plants each, then about 20 species
with about 5 each), so a median over plants let the three first-roster species outvote
the rest and mixed the two rosters (WOOD: first roster day 80, species added later day
128). The plant stage and the brackets are unchanged. Section 10 (one species at a time)
keeps the two-stage form, which is the same rule for a single species.

Amended 2026-12-05 (iris, on the species-equal rule).
- Two years to vote. One season cannot be told from that year's weather (the median
  site's year-to-year spread for a long-record species is 7.7 days, over 20 at dry sites).
  15 voting species had one supported year (MOAB's *Ephedra viridis*: 29 plants, 2017
  only, day 228). The floor is 2 and not 3 because 3 removes 115 votes, 85 of them at the
  six sites whose larger roster is two or three years old (BARR, CLBJ, OAES, TREE, WREF,
  YELL), and returns those sites to the first roster's 3 or 4 species.
  greenup_n_species_short lets the app say how many votes rest on two seasons.
- Species spread. Where cold sets the season the species cluster and their median
  describes spring (HARV: 19 of 19 species within 30 days of the site's day; TOOL 20 of
  20). Where water sets it the roster mixes winter grasses, spring shrubs and monsoon
  species, and the median can fall where few species start (SRER: 5 of 12 within 30 days
  of day 68). No single day is shown where no more than half the voting species start within
  30 days of it: JORN, LAJA and SRER on RELEASE-2026. The same three sites result for any
  window from 24 to 31 days; the next lowest share is OSBS's 0.65 (MOAB 0.75). The upper
  edge is thin: JORN returns to a day at 33 days, SRER at 35, LAJA at 40. A count is used, not
  the range, because one species sets the range (SERC runs day 56 to 282 with a middle
  half of 82 to 99).
- Rank. Section 6 takes the name as NEON records it, so the dwarf birch species group
  votes at BONA, DEJU, HEAL and TOOL and *Anemone* sp. at WREF. Section 10 still requires
  is_species, because it compares one species across sites.

## 7. Leaf span per plant-year

Use "Leaves" visits with status 'yes' or 'no' and a finite dayOfYear; one status per plant x
day ('yes' wins). Within the calendar year, order by day.
- Each run of consecutive 'yes' visits counts from a = the midpoint between the previous
  'no' and the run's first 'yes' (or the first 'yes' itself if the run starts at the year's
  first visit) to b = the midpoint between the run's last 'yes' and the next 'no' (or the
  last 'yes' itself if the run ends at the year's last visit). leaf_active = sum of (b - a).
  Plant-years with no 'yes' have no leaf row (but their visits still count for bridging).
- Year-boundary bridge. ylen = 366 in a leap year, else 365. If the year's first Leaves
  visit is 'yes': take the plant's last Leaves visit in the previous calendar year, at day p
  of that year, and let p_rel = p - ylen(previous year) (a day <= 0 in this year's terms).
  If it exists and first_day - p_rel <= 31: a 'yes' there moves the run's start to day 1; a
  'no' there moves it to max(1, (p_rel + first_day) / 2). Then leaf_edge_start = FALSE.
  Otherwise leaf_edge_start = TRUE and the start stays at the first visit.
  If the year's last Leaves visit is 'yes': take the plant's first Leaves visit in the next
  calendar year, at day q, and let q_rel = q + ylen(this year). If it exists and
  q_rel - last_day <= 31: a 'yes' there moves the run's end to ylen + 1; a 'no' there moves
  it to min(ylen + 1, (last_day + q_rel) / 2). Then leaf_edge_end = FALSE. Otherwise
  leaf_edge_end = TRUE. A visit in any adjacent year counts, supported or not. A plant in
  leaf all year with bridges on both sides gets exactly ylen days.
- leaf_active_hi = leaf_active + (first_day - 1) * leaf_edge_start
  + (ylen + 1 - last_day) * leaf_edge_end, where first_day and last_day are the year's first
  and last Leaves visit days. It fills unbridged edges out to the year boundary; gaps
  inside the year stay at their midpoints, so it is not the longest span the visits allow.
- leaf_active_min = for each run, (the run's last 'yes' day - its first 'yes' day), summed.
  A bridge that found a 'yes' across the year boundary still moves the run's start to day
  1 or its end to ylen + 1; a 'no' there, and every gap between a 'no' and a 'yes', adds
  nothing. It is the span the visits prove:
  leaf_active_min <= leaf_active <= leaf_active_hi.
- Wherever leaf_active is summarised (plant, plot, species-year in section 9, species x
  site in section 10, site in section 8), leaf_active_min goes through the same medians
  and the same rounding. Statuses, values and hi are unchanged.

Added 2026-12-05 (hk). "At least N days" promises a bound, and the midpoint value is not
one: at the 27 lower-bound sites it sat 2 to 19 days above what the visits prove (median
6). Every "at least" label prints leaf_active_min at its level.

## 8. Site leaf-active summary (two-stage)

Rows: plant-years with leaf_supported and a leaf row, for plants listed in the bundle's
inds table only. (PR #14 takes the site value from the per-plant summary, which is built on
inds. DSNY has one obs plant, NEON.PLA.D03.DSNY.00653, that is missing from inds.)
- Per plant: n = round(median(leaf_active)); m = round(median(leaf_active_hi));
  k = round(median(leaf_active_min)).
- Site: value = round(median of the plants' n); hi = round(median of the plants' m);
  min = round(median of the plants' k).
- Status: "short_record" when every year is short_record (value, hi and min NA; this
  overrides "none"); otherwise "none" with no rows; otherwise "lower_bound" when
  hi - value >= 14 (label "at least {min} days"), else "point" (label "{value} days").
- Published: median_leaf_active = value, leaf_active_hi = hi, leaf_active_min = min,
  leaf_n_plants = the number of plants in the rows (0 for none and short_record).
- leaf_edge_share = share of the rows with leaf_edge_start or leaf_edge_end, rounded to 3
  decimals; NA when there are no rows.

## 8b. Site counts (site_index)

n_years_watched = number of years at the site (section 5); n_supported_years = years with
greenup_supported; n_leaf_supported_years = years with leaf_supported.

## 8c. Leave-one-out columns (site_index)

Whole days; NA when undefined. They say how far a headline moves when one year or one
species is taken away. They gate nothing.
- Green-up anchor = v of section 6; for status upper_bound, hi.
- The voting species are those of section 6 on the full rows. In a refit a species still
  needs 3 plants in the remaining rows or it drops out; the 2-year floor is not
  re-applied. A refit with no species left is skipped. In a refit the anchor is that
  refit's v, or its hi when the site's status is upper_bound.
- greenup_loyo_lo, greenup_loyo_hi = the lowest and highest refit anchor with one calendar
  year's rows removed, over each calendar year in which a voting species has a row. NA
  with fewer than 2 such years.
- greenup_loso_lo, greenup_loso_hi = the same with one voting species removed, over each
  voting species. NA with fewer than 2 voting species.
- leaf_loyo_lo, leaf_loyo_hi = the lowest and highest section 8 value with one calendar
  year's rows removed, over each calendar year that has a row. NA with fewer than 2 such
  years.
- All are computed whenever a species votes (species_spread included) or, for the leaf
  columns, whenever section 8 has rows; NA for none and short_record.
- Shown beside a headline as one number, N = the largest distance from the anchor (or the
  section 8 value) to those bounds. Green-up: "Leaving out any one year or any one species
  moves this day by up to N days." (for a range, "the median"; for an upper bound, "this
  bound", since the anchor is hi and the screen shows "day N or earlier"), naming only the
  refits that exist; a site with no day shown (species_spread, none, short_record) has no
  sentence. Leaf-active: "Leaving out any one year moves the leaf-active median by up to N
  days." They appear in the sampling view, the PDF report and the site summary CSV.

Added 2026-12-05 (hk). With one year left out the green-up headline moved 7 days or more
at 16 of 42 sites, with one species left out at 5, and leaf-active at 19 of 42 (measured
before the 2026-12-05 amendments to sections 3b and 6).

## 10. Species x site summary (national_onsets)

- Plants: from the bundle's `inds` table, keep plants with is_species TRUE and a
  scientificName; their scientificName and growthForm come from `inds`.
- Rows: those plants' plant-years with greenup_supported, a green-up (section 3/4) and
  phase_gap FALSE (section 3b).
  Group by scientificName x growthForm. A group needs at least 3 distinct plants (n_ind).
- greenup, greenup_lo, greenup_hi, greenup_status: section 6 applied to the group's rows
  (two-stage over its plants; status point / range / upper_bound / none). The 2-year
  floor and the species spread of section 6 belong to the site vote and do not apply
  here; n_years says how many seasons a row rests on.
- lc_share = share of the group's rows left-censored, rounded to 3 decimals.
- Leaf: for each plant of the group (the plants present in its rows), la = median of its
  leaf_active over its leaf-supported years with a leaf row, NOT rounded; la_hi likewise for
  leaf_active_hi. leaf_active = round(median of the group's finite la), NA when none;
  leaf_active_hi = round(median of the group's finite la_hi); leaf_active_min likewise
  from leaf_active_min (NA when none); leaf_active_lower_bound =
  leaf_active_hi - leaf_active >= 14 (NA when leaf_active is NA).
- leaf_edge_share = share of edge-flagged leaf rows (leaf_edge_start or leaf_edge_end) over
  the group's plants' leaf-supported plant-years with a leaf row, 3 decimals, NA when none.
- n_years = number of distinct years among the group's rows (supported green-up years);
  leaf_n_years = number of distinct leaf-supported years in which at least one of the
  group's plants has a leaf row.

## 9. Trend points and verdict (per site and metric)

A plant's species is the scientificName on its obs rows; a plant with none joins no
species. Points use every plant in obs.
- Green-up points: from the plant-years with a green-up after section 4, bud-break
  source only, phase_gap plant-years left out (section 3b): per species x supported year
  with >= 3 plants, onset = round(median of the plant-years' greenup); n = those plants; lc_share = share of those plant-years left-censored,
  rounded to 3 decimals. The point is hollow when lc_share >= 0.5 (with k of n censored,
  2k >= n: the median has no lower bound).
- Leaf points: per species x leaf-supported year with >= 3 plants, onset = round(median
  leaf_active), onset_hi = round(median leaf_active_hi), onset_min = round(median
  leaf_active_min); hollow when onset_hi - onset >= 14. Spans come from all years (the
  bridge), then supported years are kept. A plant with no scientificName joins no
  species, so its leaf rows make no point, the same as for green-up.
- Solid points are the points that are not hollow.
- Fit W, on the solid points. Keep species with 2 or more solid points. Two years are
  linked when one kept species has a solid point in both; use the linked group with the
  most years (tie: the group holding the latest year). Y years, S species, N points.
- Least squares, unweighted, on onset = year effect + species effect: X has one 0/1 column
  per year, then one per species except the first in radix order. g = the Y year
  coefficients; V = the year block of (X'X)^-1; s2 = RSS / (N - Y - S + 1), or 0 when that
  divisor is 0 (it is never negative: every kept species links its own years). W cannot
  be fitted when Y < 3.
- x = year - mean(year) over the Y years; Sxx = sum(x^2); slope = sum(x*g) / Sxx;
  Q = the sum of squared residuals of g about that line; C = I - 1/Y - x x'/Sxx;
  t2 = max(0, (Q - s2 * trace(C V C)) / (Y - 2));
  se = sqrt(s2 * (x'Vx) / Sxx^2 + t2 / Sxx);
  interval = slope -/+ qt(0.975, df) * se, with df = min(Y - 2, N - Y - S + 1), or Y - 2
  when N - Y - S + 1 is 0.
- W_all: the same fit, from its first step, on all points as recorded. One-year-out: the
  same fit, from its first step, on the solid points without each of W's Y years in turn.
- A fit excludes zero on a side when its lo > 0 (up) or its hi < 0 (down); a fit that
  cannot be fitted excludes zero on neither.
- Verdict: Y < 6, or W cannot be fitted -> "too_short", and no slope is returned. W does
  not exclude zero -> "none". W excludes zero and W_all does not on the same side ->
  "depends", reason "left_out". Otherwise, any one-year-out fit that does not exclude zero
  on W's side -> "depends", reason "one_year". Otherwise "up" (slope > 0: later green-up,
  or more leaf-active days) or "down".
- Returned: verdict, reason (NA unless "depends"), slope, lo, hi, slope_all, lo_all,
  hi_all, ny = Y, n_species = S, n_points = N, species_min and species_max (the fewest and
  most points in one of W's years), n_left_out = the number of hollow points among all
  the points (whatever the verdict; 0 with no points), loyo_same = the number of
  one-year-out fits that exclude zero on the side W does, and 0 when W does not exclude
  zero, loyo_n = Y. For "too_short": ny, n_species, n_points, species_min and species_max
  are still those of W's first step (0, 0, 0, NA, NA when no species is kept); every slope
  and interval is NA and loyo_same and loyo_n are 0.
- Computed at run time from the bundle's green-up trend table and from the leaf points;
  nothing is stored. The oracle builds its own points and recomputes the verdict for
  every site and both metrics: verdict, reason and counts equal; slope, lo and hi within
  1e-6. Printed to 0.1 day/yr. W's slope and interval are printed in every fitted banner.
  An interval bound that rounds to 0.0 without being zero is printed "just below 0" or
  "just above 0", so the print cannot contradict the verdict (ORNL green-up: -2.79 to
  -0.04 reads "-2.8 to just below 0").

Amended 2026-12-04 (fit C; hk's review of pull request 14, wording signed by iris), and
replaced 2026-12-05 (fit W; hk). The species behind a year median change from year to
year, so a line through year medians (the old fit A) can move when no species did: A and
W have opposite signs at 19 of 51 fitted series. Fit C centred each species on its own
mean but not on year, and returned a median of 66% of an injected shared shift. W puts a
year effect and a species effect on every point, so adding 1 or 2 days a year to every
point moves its slope by exactly that at 51 of 51 series. Its interval adds the noise in
each year effect to the year-to-year scatter: lm() on the year effects alone covered 91%
(69% at the worst design), because the thinnest years rest on 1 to 3 species; this
interval covered 98% in simulation on the real designs. The one-year-out check is a
judgment, not a derivation: a direction stated from 6 to 8 years overstates a true 1 day
a year shift about fourfold. On RELEASE-2026 no site states a direction; without that
check ORNL green-up would read 1.4 days a year earlier (-2.8 to -0.0), with all 8
one-year-out intervals reaching zero. Fits A, B and C are removed.

## 11. Latitude view (green-up)

Plotted: sites with a median_greenup (point and range) that NEON did not stop monitoring
after 2017. Fit: lm(median_greenup ~ lat) over the plotted sites with gu_share >= 0.5 and
median_visit_interval <= 10. A range site keeps its filled marker at median_greenup,
carries a vertical bar from greenup_lo to greenup_hi, and stays in the fit. Open markers
stay reserved for values left out of a line. Its hover reads "green-up day {lo} to {hi},
median day {median} ({n} species)". Sites with no single day (species_spread,
upper_bound, short_record) are not plotted; the note above the plot counts them by
reason. The helpers' latitude_greenup_view builds all of this from the site index (not
part of the oracle).

Added 2026-12-05 (hk). Leaving the five range sites out moves the slope from 2.33 to 2.25
days per degree north; an interval-censored fit gives 2.36. (Measured before the
2026-12-05 amendments to sections 3b and 6. After them SRER is species_spread and four
range sites remain, BLAN, LENO, OAES and SOAP: 2.35 with them, 2.29 without, on the
committed site index.)

## 12. Export flags (not part of the oracle)

- greenup_phase_gap (per-year export): section 3b; NA when the plant-year has no green-up.
- Per-plant green-up columns are taken over the plant's rows of section 6 (supported, a
  green-up, phase_gap FALSE): greenup_n_years = those years; greenup_lc_years = those
  left-censored.
- greenup_upper_bound (per-plant export) = 2 * greenup_lc_years >= greenup_n_years: at
  least half the plant's green-up years were already 'yes' at the first visit, so its
  green-up reads "day N or earlier". NA when the plant's green-up is NA. It is TRUE
  exactly when the plant's lo of section 6 is -Inf.
- flower_left_censored (per-year export): TRUE when "Open flowers" was 'yes' at the
  plant's first scored visit of that phase in the year (the standard case of section 2
  with no 'no' before the first 'yes'). There is no year-boundary check, so a plant in
  flower across the new year is TRUE. NA when the plant-year has no flower onset.
- flower_lc_years (per-plant export) = the years counted in flower_n_years with
  flower_left_censored TRUE; flower_upper_bound = 2 * flower_lc_years >= flower_n_years,
  NA when the plant's flower is NA.

Added 2026-12-05 (iris).

## 13. What the oracle returns

headline_oracle_tables(bundle) returns one list per site. The gate compares each table
with the app's value column by column; NA matches NA only.
- site (key site), against site_index: median_greenup, greenup_lo, greenup_hi,
  greenup_status, greenup_species_raw, greenup_n_species, greenup_n_plants,
  greenup_n_species_short, greenup_species_q1, greenup_species_q3, greenup_species_min,
  greenup_species_max, greenup_species_near, greenup_loyo_lo, greenup_loyo_hi,
  greenup_loso_lo, greenup_loso_hi, median_leaf_active, leaf_active_hi, leaf_active_min,
  leaf_active_status, leaf_edge_share, leaf_n_plants, leaf_loyo_lo, leaf_loyo_hi,
  n_years_watched, n_supported_years, n_leaf_supported_years.
- support (key site, year): greenup_reason, leaf_reason, greenup_supported,
  leaf_supported.
- plant_years (key site, individualID, year; every plant-year with a green-up or a leaf
  row): greenup, greenup_lo, greenup_hi, left_censored, carryover, greenup_source,
  greenup_phase_gap (NA without a green-up), leaf_active, leaf_active_hi, leaf_active_min,
  leaf_edge_start, leaf_edge_end, greenup_supported, leaf_supported.
- species (key site, scientificName, growthForm), against national_onsets: n_ind, greenup,
  greenup_lo, greenup_hi, greenup_status, lc_share, leaf_active, leaf_active_hi,
  leaf_active_min, leaf_active_lower_bound, leaf_edge_share, n_years, leaf_n_years.
- trend (key site, metric; always two rows, metric "greenup" and "leaf_active"), against
  the app's verdict of section 9: verdict, reason, ny, n_species, n_points, species_min,
  species_max, n_left_out, loyo_same, loyo_n equal; slope, lo, hi, slope_all, lo_all,
  hi_all within 1e-6.
