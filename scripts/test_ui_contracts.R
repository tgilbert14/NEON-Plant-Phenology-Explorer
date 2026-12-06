#!/usr/bin/env Rscript

# Static checks of how the app says a site is ready, and of the picker map's
# redraw. They read server.R and www/app.js; nothing is sourced or started.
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

cat(sprintf("\nAll %d UI contract checks passed.\n", passed))
