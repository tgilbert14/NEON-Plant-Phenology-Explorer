// copied from tgilbert14/NEON-Small-Mammal-Tracker-App@22ae61c (www/app.js); adapted for Plant Phenology since.
/* =========================================================================
   app.js — count-up stat counters, the loading overlay, popover dismissal,
   and the Shiny custom-message handlers for the Plant Phenology Explorer.
   (Mammal-app leftovers — guided tour, dossier-card export, confetti — removed.)
   ========================================================================= */

// ---- animated count-up for the hero stat band ----------------------------
function animateCount(el) {
  if (el.dataset.animated === "1") return;
  el.dataset.animated = "1";
  // The counter only counts. It used to dismiss the loading overlay as soon as
  // it rendered, but it renders partway through the flush that also carries the
  // server's switch to Overview, so a tab chosen then was switched back. Only
  // the server's loadDone, sent after that flush, says ready.
  const target = parseFloat(el.getAttribute("data-target")) || 0;
  const suffix = el.dataset.suffix || "";
  const isFloat = !Number.isInteger(target);
  const fmt = (v) => (isFloat ? v.toFixed(1) : Math.round(v).toLocaleString()) + suffix;
  if (window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
    el.textContent = fmt(target); return;
  }
  const dur = 900, start = performance.now();
  function tick(now) {
    const t = Math.min(1, (now - start) / dur);
    const eased = 1 - Math.pow(1 - t, 3);
    el.textContent = fmt(target * eased);
    if (t < 1) requestAnimationFrame(tick); else el.textContent = fmt(target);
  }
  requestAnimationFrame(tick);
}
function runCounters() { document.querySelectorAll(".count-up").forEach(animateCount); }

const heroObserver = new MutationObserver(() => runCounters());
document.addEventListener("DOMContentLoaded", function () {
  heroObserver.observe(document.body, { childList: true, subtree: true });
  runCounters();
});

// ---- loading overlay (opaque, indeterminate) -----------------------------
// A site load is one blocking call whose duration we can't know, so show an
// INDETERMINATE animated bar on an opaque backdrop — no fake %, no half-drawn
// data peeking through; it just spins until the server signals done.
var smtSafetyTimer = null;
// Close the picker map's open popup before the splash hides, so "change site"
// comes back to a clean map instead of the last site's card sitting over the dots.
function pheClosePickerPopup() {
  try {
    var w = window.HTMLWidgets && HTMLWidgets.find("#nationalMap");
    var m = w && w.getMap && w.getMap();
    if (m) m.closePopup();
  } catch (e) {}
}
function smtLoadStart(label) {
  pheClosePickerPopup();
  var ov = document.getElementById("loadOverlay");
  if (!ov) return;
  var siteText = label || "";
  if (!siteText) {
    var sel = document.getElementById("site");
    if (sel && sel.options && sel.selectedIndex >= 0) siteText = sel.options[sel.selectedIndex].text;
  }
  var siteEl = document.getElementById("loadSite");
  if (siteEl) siteEl.textContent = siteText;
  ov.style.display = "flex";
  // haptic tick only after a tap: a ?site= deep link loads with no user gesture
  var tapped = !navigator.userActivation || navigator.userActivation.hasBeenActive;
  if (navigator.vibrate && tapped) { try { navigator.vibrate(12); } catch (e) {} }
  var note = document.querySelector(".load-note");
  if (note) { if (!note.dataset.base) note.dataset.base = note.textContent; note.textContent = note.dataset.base; }
  // Safety net so it can never stick: a note at 90 s, then the lift 5 s later.
  // Each step stores its timer in smtSafetyTimer, so smtLoadDone() and the next
  // smtLoadStart() clear whichever step is pending and an earlier load's lift
  // cannot close a later load's overlay (as in Small Mammal's smtLoadStart()).
  clearTimeout(smtSafetyTimer);
  smtSafetyTimer = setTimeout(function () {
    if (note) note.textContent = "This is taking longer than usual. If the site does not open, reload the page and pick it again.";
    smtSafetyTimer = setTimeout(smtLoadDone, 5000);
  }, 90000);
}
function smtLoadDone() {
  clearTimeout(smtSafetyTimer);
  var ov = document.getElementById("loadOverlay");
  if (ov) ov.style.display = "none";
}

// ---- after a load that opened a site: focus on the hero band ---------------
// from tgilbert14/NEON-Mosquito-Pulse@aa0426a www/app.js (smtFocusHeroBand,
// smtFocusHeroOnNextRender), with the guard from
// tgilbert14/NEON-WaterChemistry-Analyte-Viewer-App@0adbb69 app.R (wcFocusBand).
// The loadDone handler calls this only when the server says {ok: true}, so a
// refused load moves no focus. A person already on a visible control outside
// the splash and the map popup keeps their focus and their place on the page.
// The band takes focus without scrolling; only when its top is off screen (a
// picker load leaves the page where the map was) does the page go to the top,
// where the band sits under the top bar and the plant picker. A scroll still
// running at that moment (a fling, or a smooth scroll) is stopped first, so a
// band that was on screen when it took focus stays on screen.
function smtFocusHeroBand() {
  var band = document.querySelector("#heroStats .hero-band");
  if (!band) return false;
  var a = document.activeElement;
  var inUse = !!a && a !== document.body && a !== document.documentElement && a !== band &&
    document.contains(a) && a.getClientRects().length > 0 &&
    !(a.closest && (a.closest("#splash") || a.closest(".leaflet-popup")));
  if (inUse) return true;
  try { window.scrollTo({ top: window.scrollY, left: window.scrollX, behavior: "instant" }); } catch (err) {}
  var top = band.getBoundingClientRect().top;
  band.setAttribute("tabindex", "-1");
  try { band.focus({ preventScroll: true }); } catch (err) { band.focus(); }
  if (top < 0 || top >= window.innerHeight) window.scrollTo(0, 0);
  return true;
}
// The server sends loadDone after the flush that renders the hero, so the band
// is normally in place; if it is not, the focus waits for the hero's next render.
var smtHeroFocusOff = null;
function smtFocusHeroOnNextRender() {
  if (!window.jQuery) return;
  if (smtHeroFocusOff) smtHeroFocusOff();
  var expiry = null;
  var handler = function (e) {
    if (e.name !== "heroStats") return;
    smtHeroFocusOff();
    // shiny:value fires before the new HTML is in the DOM; wait one frame
    setTimeout(smtFocusHeroBand, 0);
  };
  smtHeroFocusOff = function () {
    jQuery(document).off("shiny:value", handler);
    clearTimeout(expiry);
    smtHeroFocusOff = null;
  };
  jQuery(document).on("shiny:value", handler);
  // one-shot: if the hero never re-renders for this load, stop listening
  expiry = setTimeout(function () { if (smtHeroFocusOff) smtHeroFocusOff(); }, 15000);
}

// ---- dismiss any open info popover (click-outside + Esc) ------------------
function smtClosePopovers() {
  document.querySelectorAll(".popover").forEach(function (pop) {
    var trig = pop.id ? document.querySelector('[aria-describedby="' + pop.id + '"]') : null;
    if (trig && window.bootstrap && bootstrap.Popover) {
      var inst = bootstrap.Popover.getInstance(trig);
      if (inst) { inst.hide(); return; }
    }
    pop.remove();
  });
}
document.addEventListener("click", function (e) {
  if (e.target.closest(".popover") || e.target.closest(".info-dot") ||
      e.target.closest("bslib-popover")) return;
  if (document.querySelector(".popover")) smtClosePopovers();
});

// ---- QC flags: role="button" divs, so Enter and Space must open them too ----
document.addEventListener("keydown", function (e) {
  if (e.key !== "Enter" && e.key !== " ") return;
  var flag = e.target.closest && e.target.closest(".qc-flag-click");
  if (flag && flag === e.target) { e.preventDefault(); flag.click(); }
});
document.addEventListener("keydown", function (e) { if (e.key === "Escape") smtClosePopovers(); });

// ---- Shiny custom message handlers ---------------------------------------
document.addEventListener("DOMContentLoaded", function () {
  if (!window.Shiny) return;
  Shiny.addCustomMessageHandler("countUp", function (_msg) { setTimeout(runCounters, 60); });
  // Ready: lift the overlay. After a load that opened a site ({ok: true}),
  // focus moves to the hero band; a refused load sends no ok and moves none.
  Shiny.addCustomMessageHandler("loadDone", function (msg) {
    smtLoadDone();
    if (msg && msg.ok) {
      if (smtHeroFocusOff) smtHeroFocusOff();
      if (!smtFocusHeroBand()) smtFocusHeroOnNextRender();
    }
  });
  // server-triggered overlay (e.g. a click on the national picker map / search)
  Shiny.addCustomMessageHandler("smtLoadStart", function (msg) { smtLoadStart(msg && msg.label); });
  // current site code, used to stamp export filenames (pincards.js)
  Shiny.addCustomMessageHandler("pheSite", function (msg) { window.__pheSite = (msg && msg.site) || ""; });
  // "Change site" re-shows the picker-map splash. The page_fillable layout (and
  // the relocated select panel) needs a moment to settle its width before
  // Leaflet measures, or the national map captures a half-width and paints
  // narrow. Dispatch resize across several frames to catch the settled layout.
  // Each pass only touches maps that are laid out (clientWidth > 0): a hidden
  // map measured at width 0 would cache a zero size and paint blank or narrow.
  Shiny.addCustomMessageHandler("kickMaps", function (_msg) {
    pheClosePickerPopup();
    var kick = function () {
      var shown = 0;
      document.querySelectorAll(".leaflet-container").forEach(function (el) {
        if (!(el.clientWidth > 0)) return;
        shown++;
        try {
          var w = (el.id && window.HTMLWidgets) ? HTMLWidgets.find("#" + el.id) : null;
          var map = w && w.getMap ? w.getMap() : null;
          if (map && map.invalidateSize) map.invalidateSize();
        } catch (e) {}
      });
      if (shown) { try { window.dispatchEvent(new Event("resize")); } catch (e) {} }
      // Leaflet holds back a render that reached the picker while it was hidden
      // (a ?site= load hides the splash) and draws it only when the widget's
      // own resize() runs; invalidateSize() and a window resize do not call it.
      // Without this, "change site" showed zoom buttons and no map.
      try {
        var el = document.getElementById("nationalMap"),
            w = el && window.HTMLWidgets && HTMLWidgets.find("#nationalMap");
        if (w && w.resize && el.clientWidth > 0) w.resize(el.clientWidth, el.clientHeight);
      } catch (e) {}
    };
    requestAnimationFrame(kick);
    [80, 250, 500, 900].forEach(function (t) { setTimeout(kick, t); });
  });
});

// Re-fit any Leaflet map the moment its tab becomes visible (hidden-init blank fix).
document.addEventListener("shown.bs.tab", function () {
  setTimeout(function () { try { window.dispatchEvent(new Event("resize")); } catch (e) {} }, 60);
});
