// readme_shots.mjs - retake the eleven README screenshots in assets/.
//
// Run from the repository root, with the app already running locally:
//
//   Rscript -e 'shiny::runApp(".", port = 7493, launch.browser = FALSE)' &
//   node scripts/readme_shots.mjs [base-url]      # default http://127.0.0.1:7493
//
// Needs Playwright with Chromium. The script loads it from the repository,
// then from the global npm root (npm root -g), then from PLAYWRIGHT_MODULE if
// that names a playwright package directory. Nothing is installed.
//
// Desktop shots: a 1440 x 900 viewport at device scale 2, resized to
// 1600 x 1000 with sips (the text size of the earlier README images).
// Phone shot: 375 x 812 viewport at device scale 2, resized to 739 x 1600.
// Each shot waits for the real content (Shiny idle, plotly marks, Leaflet tiles,
// fonts) and fails loudly instead of writing a half-drawn image.
//
// Set SHOTS=name1,name2 to retake only some files (names without .jpg).

import { createRequire } from "node:module";
import { execFileSync } from "node:child_process";
import { mkdtempSync, renameSync, rmSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const root = resolve(import.meta.dirname, "..");
const outDir = join(root, "assets");
const base = (process.argv[2] || "http://127.0.0.1:7493").replace(/\/+$/, "");
const only = (process.env.SHOTS || "").split(",").map((s) => s.trim()).filter(Boolean);
const QUALITY = 82;
const MAX_BYTES = 400 * 1024;

// Plants used in the walkthrough. SRER.06230 is the Prosopis velutina the
// README shows pinned and profiled; SRER.06210 is a plant whose quality checks
// are an all-clear above one info note with two records behind it.
const SITE = "SRER";
const PINNED_PLANT = "NEON.PLA.D14.SRER.06230";
const QC_PLANT = "NEON.PLA.D14.SRER.06210";
const QC_FLAG_TEXT = "Same visit recorded both yes and no";

function loadPlaywright() {
  const tries = [join(root, "package.json")];
  try {
    const g = execFileSync("npm", ["root", "-g"], { encoding: "utf8" }).trim();
    if (g) tries.push(join(g, "noop.js"));
  } catch { /* npm not on PATH */ }
  if (process.env.PLAYWRIGHT_MODULE) tries.push(join(resolve(process.env.PLAYWRIGHT_MODULE), "..", "noop.js"));
  for (const from of tries) {
    try { return createRequire(from)("playwright"); } catch { /* next */ }
  }
  throw new Error("playwright not found; set PLAYWRIGHT_MODULE to its package directory");
}
const { chromium } = loadPlaywright();

// ---- waits ----------------------------------------------------------------

// Shiny is idle when the html element has no shiny-busy class and no visible
// output is recalculating, and stays that way for `quiet` ms. Outputs in a
// hidden tab keep the recalculating class until shown, so they do not count.
async function shinyIdle(page, quiet = 700, timeout = 90000) {
  await page.waitForFunction(() => window.Shiny && window.Shiny.shinyapp && window.Shiny.shinyapp.isConnected(), null, { timeout });
  const t0 = Date.now();
  let calmSince = null;
  while (Date.now() - t0 < timeout) {
    const busy = await page.evaluate(() =>
      document.documentElement.classList.contains("shiny-busy") ||
      Array.from(document.querySelectorAll(".recalculating")).some((el) => el.offsetParent !== null) ||
      (document.getElementById("loadOverlay") || {}).style?.display === "flex");
    if (busy) calmSince = null;
    else if (calmSince === null) calmSince = Date.now();
    else if (Date.now() - calmSince >= quiet) return;
    await page.waitForTimeout(100);
  }
  throw new Error("Shiny never went idle");
}

// A plotly output is drawn when its graph div has a full layout and marks.
async function plotlyDrawn(page, outputId, timeout = 60000) {
  await page.waitForFunction((id) => {
    const gd = document.querySelector(`#${id}.js-plotly-plot, #${id} .js-plotly-plot`);
    if (!gd || !gd._fullLayout || !gd.data || !gd.data.length) return false;
    const r = gd.getBoundingClientRect();
    if (r.width < 50 || r.height < 50) return false;
    return gd.querySelectorAll(".scatterlayer .trace path, .scatterlayer .point, .barlayer path, .polarlayer path").length > 0;
  }, outputId, { timeout });
}

// Leaflet is drawn when every tile in the visible map is loaded with pixels.
async function tilesLoaded(page, mapId, timeout = 60000) {
  await page.waitForFunction((id) => {
    const el = document.getElementById(id);
    if (!el || el.clientWidth === 0) return false;
    const tiles = Array.from(el.querySelectorAll("img.leaflet-tile"));
    if (!tiles.length) return false;
    return tiles.every((t) => t.complete && t.naturalWidth > 0 && t.classList.contains("leaflet-tile-loaded"));
  }, mapId, { timeout });
}

async function settle(page) {
  await page.evaluate(() => document.fonts.ready);
  // park the pointer where it opens no tooltip, and drop any focus ring
  await page.mouse.move(2, 2);
  await page.evaluate(() => { if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur(); });
  await page.waitForTimeout(400);
}

async function scrollToEl(page, selector, offset) {
  await page.evaluate(([sel, off]) => {
    const el = document.querySelector(sel);
    if (!el) throw new Error("no element " + sel);
    const y = el.getBoundingClientRect().top + window.scrollY - off;
    window.scrollTo({ top: Math.max(0, y), behavior: "instant" });
  }, [selector, offset]);
  await page.waitForTimeout(300);
}

async function guard(page) {
  const bad = await page.evaluate(() => {
    const vis = (el) => el && el.offsetParent !== null && getComputedStyle(el).visibility !== "hidden";
    const errs = Array.from(document.querySelectorAll(".shiny-output-error")).filter(vis)
      .map((e) => e.textContent.trim()).filter((t) => t.length);
    const tips = Array.from(document.querySelectorAll(".hoverlayer .hovertext, .leaflet-tooltip, .popover")).filter(vis).length;
    return { errs, tips };
  });
  if (bad.errs.length) throw new Error("error text on page: " + bad.errs.join(" | "));
  if (bad.tips) throw new Error("a tooltip or popover is open");
}

// Capture the viewport as PNG, resize to width x height with sips, write JPEG.
async function shoot(page, name, width = 1600, height = 1000, quality = QUALITY) {
  await settle(page);
  await guard(page);
  const tmp = mkdtempSync(join(tmpdir(), "phe-shot-"));
  try {
    const raw = join(tmp, "raw.png");
    const jpg = join(tmp, "out.jpg");
    await page.screenshot({ path: raw, type: "png" });
    execFileSync("sips", ["-z", String(height), String(width), "-s", "format", "jpeg",
      "-s", "formatOptions", String(quality), raw, "--out", jpg], { stdio: "ignore" });
    const out = join(outDir, name + ".jpg");
    renameSync(jpg, out);
    const bytes = statSync(out).size;
    if (bytes > MAX_BYTES) throw new Error(`${name}.jpg is ${bytes} bytes, over the limit`);
    console.log(`${name}.jpg  ${width}x${height}  ${bytes} bytes`);
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

// ---- page helpers ---------------------------------------------------------

async function openSite(page, site) {
  await page.goto(`${base}/?site=${site}`, { waitUntil: "domcontentloaded" });
  await page.waitForSelector("#heroStats .hero-stat", { timeout: 120000 });
  await shinyIdle(page);
}

async function openTab(page, value) {
  await page.click(`#tabs a[data-value="${value}"]`);
  await page.waitForSelector(`.tab-pane.active[data-value="${value}"]`);
  await shinyIdle(page);
}

async function setSelect(page, id, value) {
  await page.evaluate(([i, v]) => {
    const el = document.getElementById(i);
    if (el && el.selectize) el.selectize.setValue(v);
    else { el.value = v; el.dispatchEvent(new Event("change", { bubbles: true })); }
  }, [id, value]);
  await shinyIdle(page);
}

// Pin the card of the plant whose customdata names `tag`. Many SRER plants
// share one (green-up, leaf-active) position, so a mouse click there picks
// whichever dot is on top; instead send plotly's own click event for that
// exact point, which is what the app's pin handler listens to.
async function pinPlant(page, outputId, tag) {
  const ok = await page.evaluate(([id, t]) => {
    const gd = document.querySelector(`#${id}.js-plotly-plot, #${id} .js-plotly-plot`);
    for (let c = 0; c < gd.data.length; c++) {
      const tr = gd.data[c];
      if (!tr.customdata) continue;
      for (let i = 0; i < tr.customdata.length; i++) {
        if (String(tr.customdata[i]).includes(`data-tag='${t}'`)) {
          gd.emit("plotly_click", { points: [{ x: tr.x[i], y: tr.y[i], customdata: tr.customdata[i], curveNumber: c, pointNumber: i, data: tr }] });
          return true;
        }
      }
    }
    return false;
  }, [outputId, tag]);
  if (!ok) throw new Error(`no dot for ${tag} in ${outputId}`);
  await page.waitForFunction((t) => Array.from(document.querySelectorAll(".smt-pinnable .smt-pin"))
    .some((p) => p.innerHTML.includes(t)), tag, { timeout: 10000 });
}

// ---- the shots ------------------------------------------------------------

const desktop = { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2, reducedMotion: "reduce" };
const phone = { viewport: { width: 375, height: 812 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, reducedMotion: "reduce" };

async function firstScreen(page) {
  await page.goto(base + "/", { waitUntil: "domcontentloaded" });
  await shinyIdle(page);
  await page.waitForFunction(() => Array.from(document.images).filter((i) => i.offsetParent).every((i) => i.complete && i.naturalWidth > 0));
}

const shots = {
  async "hero-first-screen"(page) {
    await firstScreen(page);
    await shoot(page, "hero-first-screen");
  },

  async "walkthrough-01-site-map"(page) {
    await firstScreen(page);
    await scrollToEl(page, "#site-picker-start", 9);
    await tilesLoaded(page, "nationalMap");
    // the SRER dot, clicked where the map draws it
    const pt = await page.evaluate((site) => {
      const m = HTMLWidgets.find("#nationalMap").getMap();
      let ll = null;
      m.eachLayer((l) => { if (l.options && l.options.layerId === site && l.getLatLng) ll = l.getLatLng(); });
      if (!ll) return null;
      const p = m.latLngToContainerPoint(ll), r = m.getContainer().getBoundingClientRect();
      return { x: r.left + p.x, y: r.top + p.y };
    }, SITE);
    if (!pt) throw new Error("SRER marker not found");
    await page.mouse.click(pt.x, pt.y);
    await page.waitForSelector(".leaflet-popup .site-pop");
    await tilesLoaded(page, "nationalMap");
    await page.mouse.move(2, 2);
    await page.waitForFunction(() => !document.querySelector("#nationalMap .leaflet-tooltip"));
    await shoot(page, "walkthrough-01-site-map");
  },

  async "walkthrough-02-site-overview"(page) {
    await openSite(page, SITE);
    await plotlyDrawn(page, "formBar");
    await page.evaluate(() => window.scrollTo(0, 0));
    await shoot(page, "walkthrough-02-site-overview");
  },

  async "walkthrough-03-phenology-clock"(page) {
    await openSite(page, SITE);
    await openTab(page, "clock");
    await setSelect(page, "trendMetric", "leaf_active");
    await plotlyDrawn(page, "clockPlot");
    await plotlyDrawn(page, "trendPlot");
    // a little past the tab bar, so the caption under the trend card is whole
    await scrollToEl(page, "#mainTabsWrap", -14);
    await shoot(page, "walkthrough-03-phenology-clock");
  },

  async "walkthrough-04-onset-lab"(page) {
    await openSite(page, SITE);
    await openTab(page, "onset");
    await plotlyDrawn(page, "onsetBoard");
    await scrollToEl(page, '.tab-pane[data-value="onset"] .smt-pinnable', 155);
    await pinPlant(page, "onsetBoard", PINNED_PLANT);
    await shoot(page, "walkthrough-04-onset-lab");
  },

  async "walkthrough-05-plant-profile"(page) {
    await openSite(page, SITE);
    await openTab(page, "onset");
    await plotlyDrawn(page, "onsetBoard");
    await pinPlant(page, "onsetBoard", PINNED_PLANT);
    await page.click(".smt-pin .smt-open");
    await page.waitForSelector('.tab-pane.active[data-value="profile"]');
    await shinyIdle(page);
    const short = PINNED_PLANT.replace("NEON.PLA.D14.", "");
    await page.waitForFunction((t) => (document.querySelector("#plantProfile") || {}).textContent?.includes(t), short);
    await plotlyDrawn(page, "phenoSpark");
    await scrollToEl(page, "#mainTabsWrap", -8);
    await shoot(page, "walkthrough-05-plant-profile");
  },

  async "walkthrough-06-across-sites"(page) {
    await openSite(page, SITE);
    await openTab(page, "cross");
    await setSelect(page, "xsMetric", "leaf_active");
    await setSelect(page, "xsSpecies", "Acer rubrum L.");
    await plotlyDrawn(page, "gradientPlot");
    await plotlyDrawn(page, "speciesAcrossPlot");
    await scrollToEl(page, "#mainTabsWrap", 4);
    await shoot(page, "walkthrough-06-across-sites");
  },

  async "highlight-qc-inspector"(page) {
    await openSite(page, SITE);
    await page.evaluate((id) => Shiny.setInputValue("indSel", id, { priority: "event" }), QC_PLANT);
    await page.waitForSelector('.tab-pane.active[data-value="profile"]');
    await shinyIdle(page);
    const short = QC_PLANT.replace("NEON.PLA.D14.", "");
    await page.waitForFunction((t) => (document.querySelector("#plantProfile") || {}).textContent?.includes(t), short);
    await plotlyDrawn(page, "phenoSpark");
    await page.locator(".qc-flag-click", { hasText: QC_FLAG_TEXT }).click();
    await shinyIdle(page);
    await page.waitForFunction(() => document.querySelectorAll("#pheQcInspector tbody tr").length > 0);
    await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
    await shoot(page, "highlight-qc-inspector");
  },

  async "highlight-site-map"(page) {
    await openSite(page, SITE);
    await openTab(page, "map");
    await setSelect(page, "mapMetric", "leaf_active");
    await setSelect(page, "view", "Esri.WorldImagery");
    await scrollToEl(page, "#mainTabsWrap", 4);
    await page.waitForFunction(() => document.querySelectorAll("#map path.leaflet-interactive").length > 0);
    await page.waitForFunction(() => Array.from(document.querySelectorAll("#map img.leaflet-tile")).some((t) => t.src.includes("World_Imagery")));
    await tilesLoaded(page, "map");
    // satellite imagery compresses poorly; a lower quality keeps it under the limit
    await shoot(page, "highlight-site-map", 1600, 1000, 62);
  },

  async "highlight-search"(page) {
    await openSite(page, SITE);
    await openTab(page, "search");
    await page.click("#searchTaxon + .selectize-control .selectize-input");
    await page.keyboard.type("Acer rubrum");
    const opt = page.locator(".selectize-dropdown .option", { hasText: "Acer rubrum L." }).first();
    await opt.waitFor();
    await opt.click();
    await shinyIdle(page);
    await page.waitForFunction(() => document.querySelectorAll("#searchTaxonTbl tbody tr td").length > 3);
    await scrollToEl(page, "#mainTabsWrap", 4);
    await shoot(page, "highlight-search");
  },

  async "phone-first-screen"(page) {
    await firstScreen(page);
    await shoot(page, "phone-first-screen", 739, 1600);
  },
};

const browser = await chromium.launch();
let failed = 0;
try {
  for (const [name, fn] of Object.entries(shots)) {
    if (only.length && !only.includes(name)) continue;
    const ctx = await browser.newContext(name.startsWith("phone") ? phone : desktop);
    const page = await ctx.newPage();
    try { await fn(page); } catch (e) { failed++; console.error(`FAILED ${name}: ${e.message}`); }
    finally { await ctx.close(); }
  }
} finally {
  await browser.close();
}
process.exit(failed ? 1 : 0);
