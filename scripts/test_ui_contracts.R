#!/usr/bin/env Rscript

# Static checks of how the app says a site is ready, and of the picker map's
# redraw. They read server.R, ui.R and the www/ files; nothing is sourced or
# started (the last check renders one control from ui.R's own call).
# Run from the repository root: Rscript --vanilla scripts/test_ui_contracts.R

args <- commandArgs(trailingOnly = FALSE)
file_arg <- sub("^--file=", "", args[grepl("^--file=", args)])
root <- if (length(file_arg)) normalizePath(file.path(dirname(file_arg), "..")) else
  normalizePath(".")

passed <- 0L
check <- function(ok, label) {
  if (!isTRUE(ok)) stop(sprintf("FAIL: %s", label), call. = FALSE)
  passed <<- passed + 1L
  cat(sprintf("PASS %02d: %s\n", passed, label))
}

# ---- a tab chosen at "ready" stays chosen (2026-12-05) ----------------------
# A load ends with nav_select("tabs", "overview"), which reaches the browser
# with the rest of that flush, while a custom message goes out at once: sent
# straight after it, the loadDone hid the overlay before the switch landed, and
# a tab chosen then was switched back. So in any block that switches tabs, a
# later loadDone or countUp goes out from session$onFlushed(). Refused loads
# switch no tab and send loadDone at once. The browser check is
# scripts/check_tab_after_load.mjs.
on_session <- function(f, fn) {
  is.call(f) && identical(f[[1]], as.name("$")) &&
    identical(f[[2]], as.name("session")) && identical(f[[3]], as.name(fn))
}
ready_sends <- function(e, flushed = FALSE) {
  if (!is.call(e)) return(NULL)
  out <- NULL
  if (on_session(e[[1]], "sendCustomMessage") && length(e) >= 2L &&
      is.character(e[[2]]) && e[[2]] %in% c("loadDone", "countUp")) {
    out <- data.frame(msg = e[[2]], flushed = flushed)
  }
  inner <- flushed || on_session(e[[1]], "onFlushed")
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- rbind(out, ready_sends(e[[i]], inner))
  }
  out
}
tab_switch <- function(s) {
  is.call(s) && identical(s[[1]], as.name("nav_select")) && length(s) >= 3L &&
    identical(s[[2]], "tabs")
}
switch_blocks <- list()
find_switch_blocks <- function(e) {
  if (!is.call(e)) return(invisible())
  if (identical(e[[1]], as.name("{"))) {
    stmts <- as.list(e)[-1L]
    k <- which(vapply(stmts, tab_switch, logical(1)))
    if (length(k)) {
      after <- do.call(rbind, lapply(stmts[seq_along(stmts) > min(k)], ready_sends))
      switch_blocks[[length(switch_blocks) + 1L]] <<-
        if (is.null(after)) data.frame(msg = character(), flushed = logical()) else after
    }
  }
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) find_switch_blocks(e[[i]])
  }
}
server_exprs <- parse(file.path(root, "server.R"), keep.source = FALSE)
for (ex in server_exprs) find_switch_blocks(ex)
all_sends <- do.call(rbind, lapply(server_exprs, ready_sends))
check(length(switch_blocks) >= 1L &&
        all(vapply(switch_blocks, function(s) all(s$flushed), logical(1))) &&
        any(vapply(switch_blocks, function(s) {
          all(c("loadDone", "countUp") %in% s$msg[s$flushed])
        }, logical(1))),
      "after nav_select(\"tabs\", ...) a load sends its countUp and loadDone from session$onFlushed(), not at once")
check(!is.null(all_sends) && any(all_sends$msg == "countUp") &&
        all(all_sends$flushed[all_sends$msg == "countUp"]),
      "server.R sends countUp only from session$onFlushed()")

js_text <- paste(readLines(file.path(root, "www", "app.js"), warn = FALSE, encoding = "UTF-8"),
                 collapse = "\n")
js_lines <- strsplit(js_text, "\n", fixed = TRUE)[[1]]
js_code <- js_lines[!grepl("^\\s*(//|/?\\*)", js_lines)]
done_calls <- grep("smtLoadDone(", js_code, fixed = TRUE, value = TRUE)
count_body <- regmatches(js_text, regexpr("function animateCount\\(el\\) \\{[\\s\\S]*?\\n\\}",
                                          js_text, perl = TRUE))
js_nc <- paste(js_code, collapse = "\n")
done_handler <- regmatches(js_nc, regexpr(
  'Shiny\\.addCustomMessageHandler\\("loadDone", function \\(msg\\) \\{[\\s\\S]*?\\n  \\}\\);',
  js_nc, perl = TRUE))

# ---- focus after a load (2026-12-06) -----------------------------------------
# Mosquito's hero-band focus with Water Chemistry's guard. The server marks the
# load that opened a site with loadDone list(ok = TRUE), sent from
# session$onFlushed() after the flush that renders the hero; every refused load
# sends list(), so it moves no focus. On ok the browser stops any scroll still
# running and focuses #heroStats .hero-band (tabindex -1) without scrolling
# while the band's top is on screen, unless the person is already on a visible
# control outside the splash and the map popup. The browser measurement is in
# docs/BUILD-TEST-HANDOFF.md (2026-12-06).
done_payloads <- function(e, flushed = FALSE) {
  if (!is.call(e)) return(NULL)
  out <- NULL
  if (on_session(e[[1]], "sendCustomMessage") && length(e) >= 3L &&
      identical(e[[2]], "loadDone")) {
    out <- data.frame(payload = paste(deparse(e[[3]]), collapse = " "), flushed = flushed)
  }
  inner <- flushed || on_session(e[[1]], "onFlushed")
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- rbind(out, done_payloads(e[[i]], inner))
  }
  out
}
payloads <- do.call(rbind, lapply(server_exprs, done_payloads))
ok_sends <- if (is.null(payloads)) NULL else payloads[payloads$payload == "list(ok = TRUE)", , drop = FALSE]
check(!is.null(payloads) && nrow(ok_sends) == 1L && all(ok_sends$flushed) &&
        all(payloads$payload[payloads$payload != "list(ok = TRUE)"] == "list()"),
      "server.R: one loadDone carries ok = TRUE, sent from session$onFlushed() after a load; every other loadDone sends list()")
check(length(done_handler) == 1L &&
        grepl("if \\(msg && msg\\.ok\\) \\{\\n      if \\(smtHeroFocusOff\\) smtHeroFocusOff\\(\\);\\n      if \\(!smtFocusHeroBand\\(\\)\\) smtFocusHeroOnNextRender\\(\\);\\n    \\}",
              done_handler, perl = TRUE) &&
        lengths(regmatches(js_nc, gregexpr("smtFocusHeroBand(", js_nc, fixed = TRUE))) == 2L,
      "www/app.js: the loadDone handler focuses the hero band only when the server says ok, and nothing else calls smtFocusHeroBand()")
focus_fn <- regmatches(js_nc, regexpr("function smtFocusHeroBand\\(\\) \\{[\\s\\S]*?\\n\\}", js_nc, perl = TRUE))
at <- function(s, x) regexpr(x, s, fixed = TRUE)[[1]]
guard_terms <- c("a !== document.body", "a !== document.documentElement", "a !== band",
                 "document.contains(a)", "a.getClientRects().length > 0",
                 'a.closest("#splash")', 'a.closest(".leaflet-popup")')
stop_scroll <- 'window.scrollTo({ top: window.scrollY, left: window.scrollX, behavior: "instant" });'
check(length(focus_fn) == 1L &&
        at(focus_fn, 'document.querySelector("#heroStats .hero-band")') > 0L &&
        all(vapply(guard_terms, function(x) at(focus_fn, x) > 0L, logical(1))) &&
        at(focus_fn, "if (inUse) return true;") > 0L &&
        at(focus_fn, stop_scroll) > 0L &&
        at(focus_fn, "if (inUse) return true;") < at(focus_fn, stop_scroll) &&
        at(focus_fn, stop_scroll) < at(focus_fn, "var top = band.getBoundingClientRect().top;") &&
        at(focus_fn, "var top = band.getBoundingClientRect().top;") < at(focus_fn, 'band.setAttribute("tabindex", "-1");') &&
        at(focus_fn, 'band.setAttribute("tabindex", "-1");') < at(focus_fn, "band.focus({ preventScroll: true })") &&
        at(focus_fn, "if (top < 0 || top >= window.innerHeight) window.scrollTo(0, 0);") >
          at(focus_fn, "band.focus({ preventScroll: true })"),
      "www/app.js: smtFocusHeroBand() leaves a person on a visible control outside the splash and the map popup, then stops any running scroll and focuses the band (tabindex -1) without scrolling while its top is on screen")
phe_css <- paste(readLines(file.path(root, "www", "phe.css"), warn = FALSE, encoding = "UTF-8"),
                 collapse = "\n")
check(grepl("#heroStats .hero-band:focus-visible { outline: 2px solid var(--green); outline-offset: 2px; }",
            phe_css, fixed = TRUE) &&
        grepl("#heroStats .hero-band:focus:not(:focus-visible) { outline: none; }",
              phe_css, fixed = TRUE),
      "www/phe.css: the focused hero band shows the app's focus ring to keyboard users and none to pointer users")
check(length(done_calls) == 2L &&
        sum(grepl("^function smtLoadDone\\(", done_calls)) == 1L &&
        length(done_handler) == 1L &&
        grepl("^Shiny\\.addCustomMessageHandler\\(\"loadDone\", function \\(msg\\) \\{\\n    smtLoadDone\\(\\);\\n",
              done_handler, perl = TRUE) &&
        length(count_body) == 1L && !grepl("smtLoadDone", count_body, fixed = TRUE),
      "www/app.js: only the loadDone handler calls smtLoadDone(); the hero count-up only counts")

# ---- the picker map draws after "change site" (2026-12-05) -------------------
# After a ?site= load, "change site" showed the picker with zoom buttons only:
# Leaflet keeps a render that arrived while the map was hidden until the
# widget's own resize() runs. kickMaps calls it for the picker.
kick_at <- regexpr('Shiny.addCustomMessageHandler("kickMaps"', js_text, fixed = TRUE)
resize_at <- regexpr('HTMLWidgets.find("#nationalMap");\n        if (w && w.resize && el.clientWidth > 0) w.resize(el.clientWidth, el.clientHeight);',
                     js_text, fixed = TRUE)
check(kick_at > 0L && resize_at > kick_at,
      "kickMaps calls the picker widget's own resize() once the picker has a width")

# ---- the overlay's safety net (2026-12-06) -----------------------------------
# When no loadDone comes, smtLoadStart() writes a note at 90 s and lifts the
# overlay 5 s later. The 5 s lift was an unstored setTimeout inside the 90 s
# callback, so a late loadDone and a new start inside those 5 s let the earlier
# load's lift close the new load's overlay. Every timer smtLoadStart() sets is
# now stored in smtSafetyTimer, which smtLoadDone() and the next smtLoadStart()
# clear first (as in Small Mammal's scripts/test_ready_signal.R). This check
# fails on master 75086d6; the browser version is the safety-net part of
# scripts/check_tab_after_load.mjs.
src <- gsub("/\\*.*?\\*/", "", js_text, perl = TRUE)                  # block comments out
src <- gsub("(^|[^:\"'\\\\])//[^\n]*", "\\1", src, perl = TRUE)      # line comments out
body_of <- function(src, name) {
  at <- regexpr(sprintf("function %s(", name), src, fixed = TRUE)
  if (at < 0) return("")
  chars <- strsplit(substring(src, at), "")[[1]]
  open <- match("{", chars)
  if (is.na(open)) return("")
  depth <- 0L
  for (i in seq.int(open, length(chars))) {
    if (chars[i] == "{") depth <- depth + 1L
    if (chars[i] == "}") {
      depth <- depth - 1L
      if (depth == 0L) return(paste(chars[(open + 1L):(i - 1L)], collapse = ""))
    }
  }
  ""
}
count_of <- function(x, re) sum(gregexpr(re, x, perl = TRUE)[[1]] > 0)
load_start <- body_of(src, "smtLoadStart")
load_done <- body_of(src, "smtLoadDone")
n_set <- count_of(load_start, "\\bsetTimeout\\s*\\(")
n_kept <- count_of(load_start, "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(")
lift_re <- "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(\\s*smtLoadDone\\s*,\\s*5000\\s*\\)"
clear_at <- regexpr("clearTimeout(smtSafetyTimer)", load_start, fixed = TRUE)
set_at <- regexpr("smtSafetyTimer = setTimeout(", load_start, fixed = TRUE)
check(n_set >= 2L && n_kept == n_set &&
        count_of(src, "\\bsetTimeout\\s*\\(\\s*smtLoadDone\\b") == 1L && count_of(load_start, lift_re) == 1L &&
        grepl("^\\s*clearTimeout\\(smtSafetyTimer\\);", load_done) && clear_at > 0 && set_at > clear_at,
      sprintf(paste("www/app.js: every timer smtLoadStart() sets is stored in smtSafetyTimer (%d of %d), the one",
                    "timed lift is smtSafetyTimer = setTimeout(smtLoadDone, 5000), and smtLoadDone() and",
                    "smtLoadStart() clear smtSafetyTimer first"), n_kept, n_set))

# ---- a statistic stays on one line of the driver card (2026-12-06) -----------
# Climate layer 2026-12-4 returns the card's sentences as plain text, and
# climate_nbsp() puts a no-break space beside the "=" in "r = " and "p = " and
# between a number and its degrees C, so a phone does not break a statistic
# from its value. The call goes where a line becomes HTML: each card line, the
# modal's setting line and the "in context" sentence. The line under "Why this
# driver" is table text with no statistic and stays as the table has it. These
# checks fail on master dbae53d, where the five lines print the plain text.
card_fields <- c("setting", "driver", "caveat", "note", "pixel_caveat")
fn_of <- function(e) if (is.call(e) && is.name(e[[1]])) as.character(e[[1]]) else ""
ln_refs <- function(e, parent = "") {
  if (!is.call(e)) return(NULL)
  if (identical(e[[1]], as.name("$")) && identical(e[[2]], as.name("ln")) &&
      as.character(e[[3]]) %in% card_fields) {
    return(data.frame(field = as.character(e[[3]]), parent = parent))
  }
  out <- NULL
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- rbind(out, ln_refs(e[[i]], fn_of(e)))
  }
  out
}
calls_where <- function(e, keep) {
  if (!is.call(e)) return(list())
  out <- if (keep(e)) list(e) else list()
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- c(out, calls_where(e[[i]], keep))
  }
  out
}
refs <- do.call(rbind, lapply(server_exprs, ln_refs))
shown <- refs[refs$parent != "is.null", , drop = FALSE]
check(!is.null(refs) && nrow(shown) == 4L && all(shown$parent == "climate_nbsp") &&
        sum(shown$field == "setting") == 2L && all(c("driver", "caveat") %in% shown$field),
      sprintf("server.R: the card's setting, driver and caveat lines and the modal's setting line pass through climate_nbsp() (%d of %d)",
              sum(shown$parent == "climate_nbsp"), nrow(shown)))
context_p <- unlist(lapply(server_exprs, calls_where, function(e) {
  identical(e[[1]], quote(tags$p)) && identical(e[["class"]], "clim-context")
}), recursive = FALSE)
check(length(context_p) == 1L && {
        a <- as.list(context_p[[1]])[-1L]
        a <- a[if (is.null(names(a))) TRUE else names(a) != "class"]
        length(a) == 1L && identical(fn_of(a[[1]]), "climate_nbsp")
      },
      "server.R: the \"in context\" sentence in the driver modal passes through climate_nbsp()")
nbsp_calls <- unlist(lapply(server_exprs, calls_where, function(e) identical(fn_of(e), "climate_nbsp")),
                     recursive = FALSE)
check(length(nbsp_calls) == 5L &&
        !any(grepl("why_row|reason", vapply(nbsp_calls, function(e) paste(deparse(e), collapse = " "), ""))),
      "server.R: climate_nbsp() is called at the five render lines and never on the \"Why this driver\" text")

# ---- "All species" in the clock's species list (2026-12-06) ------------------
# The clock opens on the most-monitored species, and "All species" is the way
# back to the pooled view the tab's caption describes. On master 5e4d0b3 its
# value was "": selectize left it out of the list, so only Backspace sent it.
# Listed with allowEmptyOption, an entry whose value is "" is still neither
# labelled nor announced by Shiny's selectize-plugin-a11y.js. So the entry has
# a value of its own, CLOCK_ALL_SPECIES in global.R, which ui.R and server.R
# both read, and clock_species() in global.R reads it and "" (Backspace) as all
# species. This takes the two definitions from global.R, renders the control
# from ui.R's own call, and reads the refill and every input$clockSp in
# server.R. It fails on master 5e4d0b3; the browser measurement is in
# docs/BUILD-TEST-HANDOFF.md (2026-12-06).
suppressPackageStartupMessages({ library(shiny); library(bsicons) })
str_lits <- function(e) {
  if (is.character(e)) return(e)
  if (!is.call(e)) return(character(0))
  out <- character(0)
  for (i in seq_along(e)) if (!identical(e[[i]], quote(expr = ))) out <- c(out, str_lits(e[[i]]))
  out
}
attempt <- function(expr) tryCatch(isTRUE(expr), error = function(e) FALSE)
global_exprs <- as.list(parse(file.path(root, "global.R"), keep.source = FALSE))
clock_defs <- Filter(function(e) is.call(e) && identical(e[[1]], as.name("<-")) && is.name(e[[2]]) &&
                       as.character(e[[2]]) %in% c("CLOCK_ALL_SPECIES", "clock_species"), global_exprs)
clock_env <- new.env(parent = globalenv())
for (e in clock_defs) try(eval(e, clock_env), silent = TRUE)
all_sp <- clock_env$CLOCK_ALL_SPECIES
const_ok <- length(clock_defs) == 2L &&
  setequal(vapply(clock_defs, function(e) as.character(e[[2]]), ""), c("CLOCK_ALL_SPECIES", "clock_species")) &&
  is.character(all_sp) && length(all_sp) == 1L && identical(names(all_sp), "All species") &&
  !is.na(all_sp) && nzchar(all_sp)
ui_exprs <- parse(file.path(root, "ui.R"), keep.source = FALSE)
literal_ok <- const_ok &&
  all(vapply(list(ui_exprs, server_exprs), function(x) {
    "CLOCK_ALL_SPECIES" %in% unlist(lapply(x, all.names)) && !(unname(all_sp) %in% unlist(lapply(x, str_lits)))
  }, logical(1)))
clock_ui <- unlist(lapply(ui_exprs, calls_where, function(e) {
  length(e) >= 2L && identical(e[[2]], "clockSp")
}), recursive = FALSE)
clock_html <- if (const_ok && length(clock_ui) == 1L)
  tryCatch(paste(as.character(eval(clock_ui[[1]], clock_env)), collapse = ""), error = function(e) "") else ""
clock_cfg <- regmatches(clock_html, regexpr('<script type="application/json" data-for="clockSp"[^>]*>[^<]*</script>',
                                            clock_html))
clock_opts <- if (length(clock_cfg) == 1L)
  jsonlite::fromJSON(sub("^<script[^>]*>(.*)</script>$", "\\1", clock_cfg)) else list()
clock_first <- regmatches(clock_html, regexpr("<option[^>]*>[^<]*</option>", clock_html))
build_ok <- const_ok && length(clock_cfg) == 1L && !grepl("data-nonempty", clock_cfg, fixed = TRUE) &&
  is.null(clock_opts$allowEmptyOption) && identical(clock_opts$placeholder, names(all_sp)) &&
  identical(clock_first, sprintf('<option value="%s" selected>%s</option>',
                                 htmltools::htmlEscape(unname(all_sp), attribute = TRUE),
                                 htmltools::htmlEscape(names(all_sp))))
refill <- unlist(lapply(server_exprs, calls_where, function(e) {
  length(e) >= 3L && fn_of(e) %in% c("updateSelectInput", "updateSelectizeInput") &&
    identical(e[[3]], "clockSp")
}), recursive = FALSE)
sel_def <- unlist(lapply(server_exprs, calls_where, function(e) {
  identical(e[[1]], as.name("<-")) && identical(e[[2]], as.name("sel_sp"))
}), recursive = FALSE)
refill_ok <- length(refill) == 1L && length(sel_def) == 1L && attempt({
  r <- refill[[1]]; ch <- r$choices
  is.call(ch) && identical(fn_of(ch), "c") && length(ch) >= 3L &&
    identical(ch[[2]], as.name("CLOCK_ALL_SPECIES")) && (is.null(names(ch)) || !nzchar(names(ch)[2])) &&
    is.null(r$options) && !isTRUE(r$server) && identical(r$selected, as.name("sel_sp")) &&
    "CLOCK_ALL_SPECIES" %in% all.names(sel_def[[1]][[3]]) && !("" %in% str_lits(sel_def[[1]][[3]]))
})
clock_reads <- function(e, parent = "") {
  if (!is.call(e)) return(NULL)
  if (identical(e[[1]], as.name("$")) && identical(e[[2]], as.name("input")) &&
      identical(e[[3]], as.name("clockSp"))) return(parent)
  out <- NULL
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- c(out, clock_reads(e[[i]], fn_of(e)))
  }
  out
}
reads <- unlist(lapply(server_exprs, clock_reads))
f <- clock_env$clock_species
reader_ok <- const_ok && length(reads) >= 1L && all(reads == "clock_species") && is.function(f) &&
  attempt(is.null(f("")) && is.null(f(unname(all_sp))) && is.null(f(all_sp)) && is.null(f(NULL)) &&
            is.null(f(NA_character_)) && identical(f("Acer rubrum L."), "Acer rubrum L."))
yn <- function(x) if (isTRUE(x)) "yes" else "no"
check(const_ok && literal_ok && build_ok && refill_ok && reader_ok,
      sprintf(paste("the clock's \"All species\" entry has one value, CLOCK_ALL_SPECIES in global.R (%s);",
                    "ui.R builds it first (settings %s) and server.R's refill keeps it first, and every",
                    "input$clockSp goes through clock_species(), which reads it and \"\" as all species",
                    "[constant %s, no literal %s, build %s, refill %s, reader %s]"),
              if (const_ok) sprintf('"%s"', unname(all_sp)) else "missing",
              if (length(clock_cfg)) sub("^<script[^>]*>(.*)</script>$", "\\1", clock_cfg) else "none",
              yn(const_ok), yn(literal_ok), yn(build_ok), yn(refill_ok), yn(reader_ok)))

# ---- each "How this site was sampled" link has an id of its own (2026-12-15) --
# The link opens its dialog from the server, and www/dialog-focus.js gives focus
# back to the control that opened it. When the output holding the link redraws
# while the dialog is open, the old link is gone and the block finds the new
# copy by its id; with no id, focus fell to the page body on close. So
# sampling_link() puts the id it is given on the link, sampling_line() passes
# its own on, and every place that draws a link names a different id, none of
# them an input or output id. This fails on master be69915, where no link has an
# id; the browser proof is in docs/BUILD-TEST-HANDOFF.md (2026-12-15).
fn_def <- function(name) {
  d <- unlist(lapply(server_exprs, calls_where, function(e) {
    identical(e[[1]], as.name("<-")) && identical(e[[2]], as.name(name)) &&
      is.call(e[[3]]) && identical(e[[3]][[1]], as.name("function"))
  }), recursive = FALSE)
  if (length(d) == 1L) d[[1]][[3]] else NULL
}
link_def <- fn_def("sampling_link")
line_def <- fn_def("sampling_line")
link_tag <- if (!is.null(link_def)) link_def[[3]] else NULL
def_ok <- !is.null(link_def) && identical(names(link_def[[2]]), "id") && is.call(link_tag) &&
  identical(link_tag[[1]], quote(tags$a)) && identical(link_tag[["id"]], as.name("id")) &&
  !is.null(line_def) && "id" %in% names(line_def[[2]]) && attempt({
    inner <- calls_where(line_def[[3]], function(e) identical(fn_of(e), "sampling_link"))
    length(inner) == 1L && length(inner[[1]]) == 2L && identical(inner[[1]][[2]], as.name("id"))
  })
link_id <- function(e) {
  a <- as.list(e)[-1L]
  nm <- if (is.null(names(a))) rep("", length(a)) else names(a)
  if ("id" %in% nm) return(a[[which(nm == "id")[1]]])
  pos <- a[!nzchar(nm)]
  k <- if (identical(fn_of(e), "sampling_link")) 1L else 2L
  if (length(pos) >= k) pos[[k]] else NULL
}
link_uses <- unlist(lapply(server_exprs, calls_where, function(e) fn_of(e) %in% c("sampling_link", "sampling_line")),
                    recursive = FALSE)
use_ids <- lapply(link_uses, link_id)
passed_on <- vapply(use_ids, function(x) identical(x, as.name("id")), logical(1))
named <- vapply(use_ids, function(x) is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x), logical(1))
id_vals <- unlist(use_ids[named])
io_ids <- unique(c(str_lits(ui_exprs), unlist(lapply(server_exprs, function(x) {
  vapply(calls_where(x, function(e) identical(e[[1]], as.name("$")) &&
                       (identical(e[[2]], as.name("output")) || identical(e[[2]], as.name("input")))),
         function(e) as.character(e[[3]]), "")
}))))
calls_ok <- sum(passed_on) == 1L && all(named | passed_on) && length(id_vals) == length(link_uses) - 1L &&
  length(id_vals) >= 1L && !anyDuplicated(id_vals) && !any(id_vals %in% io_ids)
check(def_ok && calls_ok,
      sprintf(paste("server.R: sampling_link() sets the id it is given, sampling_line() passes its own on, and",
                    "each of the %d places that draw a \"How this site was sampled\" link names its own id",
                    "(%s) [helpers %s, places %s]"),
              sum(!passed_on), if (length(id_vals)) paste(id_vals, collapse = ", ") else "none",
              yn(def_ok), yn(calls_ok)))

cat(sprintf("\nAll %d UI contract checks passed.\n", passed))
