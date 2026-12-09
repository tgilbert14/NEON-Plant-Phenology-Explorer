# ===========================================================================
# NEON Plant Phenology Explorer: ui.R
# ===========================================================================

phenology_poster <- function() {
  tags$section(
    class = "phe-poster",
    `aria-labelledby` = "phe-poster-title",
    div(class = "phe-poster-copy",
      div(class = "phe-poster-topline",
        div(class = "phe-poster-brand", "Desert Data Labs"),
        tags$nav(class = "phe-poster-nav", `aria-label` = "NEON Explorer Suite",
          tags$a(class = "phe-poster-suite-link",
            href = "https://tgilbert14.github.io/NEON-Driver-Cascade/",
            target = "_blank", rel = "noopener",
            "Whole suite: ", tags$strong("NEON Cross-Product Response Atlas"), tags$span(`aria-hidden` = "true", "↗")))),
      div(class = "phe-poster-app", "NEON Plant Phenology Explorer · unofficial"),
      h1(id = "phe-poster-title", tags$span("Read the "), tags$em("seasons.")),
      p(class = "phe-poster-promise", "Follow tagged plants through the turning year."),
      tags$a(class = "phe-poster-cta", href = "#site-picker-start",
        onclick = "window.setTimeout(function(){var target=document.getElementById('site-picker-start');if(target){target.focus({preventScroll:true});}},0)",
        "Pick a place ", bs_icon("arrow-down")),
      p(class = "phe-poster-note",
        "Public NEON DP1.10055.001 · monitored timing on tagged plants, not abundance, productivity, or a causal climate signal.")),
    tags$figure(class = "phe-poster-art",
      tags$picture(
        tags$source(media = "(max-width: 700px)",
          srcset = asset_url("assets/phenology-seasonal-mobile-v1.jpg")),
        tags$img(src = asset_url("assets/phenology-seasonal-hero-v1.jpg"),
          width = "1666", height = "944", fetchpriority = "high", decoding = "async",
          alt = "Cut-paper landscape showing plants and the same tree through spring, summer, autumn, and winter.")))
  )
}

ui <- bslib::page_fillable(
  # page_fillable() has no window_title or fillable argument: anything unnamed
  # in its signature leaks onto <body> as an attribute. title sets <title>.
  theme = app_theme, title = "NEON Plant Phenology Explorer", lang = "en",
  # Skip link: the first body child, so it is the first focusable element.
  tags$a(class = "skip", href = "#main", "Skip to main content"),
  tags$head(
    tags$meta(name = "neon-app-revision", content = APP_REVISION),  # read by ci/live.sh and the weekly suite probe
    tags$meta(name = "ddl-app-ready", content = "plant-phenology-v1"),
    tags$link(rel = "stylesheet", href = asset_url("styles.css")),
    tags$link(rel = "stylesheet", href = asset_url("phe.css")),
    tags$script(src = asset_url("app.js")),
    tags$script(src = asset_url("pincards.js")),
    tags$script(src = asset_url("dialog-focus.js"))
  ),
  useShinyjs(),

  # ---- persistent top bar (theme + help) ---------------------------------
  # v2 flow: the sidebar is gone. The picker map IS the site selector (its
  # by-name fallback + Browse list live on the splash). The two controls that
  # must stay reachable everywhere (the theme toggle and the How-it-works
  # dialog) live in this slim top-right bar above the hero.
  div(class = "top-bar",
    div(class = "top-bar-brand",
      tags$span(class = "tb-mark", "\U0001F33F"),
      tags$span(class = "tb-title", "Plant Phenology Explorer"),
      tags$span(class = "tb-role", "Plant timing · NEON suite")),
    div(class = "top-bar-actions",
      actionButton("help", tagList(bs_icon("question-circle"), tags$span(class = "tb-help-lab", " How it works")),
                   class = "btn-outline-dark btn-sm tb-help", `aria-label` = "How it works"),
      div(class = "tb-theme",
        tags$span(class = "tb-theme-lab", bs_icon("circle-half")),
        input_dark_mode(id = "colorMode", mode = "light")))
  ),

  # One main landmark: everything after the top bar, up to the footer.
  tags$main(id = "main", class = "bslib-gap-spacing", tabindex = "-1",
  # "Open a plant's profile" picker: was in the sidebar, now a hidden body
  # block revealed on site load (server: shinyjs::show("spPickerWrap")). Same
  # ids (indSel, surpriseBtn) so the server logic is untouched.
  hidden(div(id = "spPickerWrap", class = "indiv-picker-wrap",
    div(class = "ipw-row",
      div(class = "ipw-sel",
        selectizeInput("indSel", label = tagList(bs_icon("search"), " Open a plant's profile"),
                       choices = NULL, width = "100%",
                       options = list(placeholder = "Pick a tagged plant…"))),
      actionButton("surpriseBtn", tagList(bs_icon("dice-5-fill"), " Surprise me"),
                   class = "btn-outline-dark ipw-surprise")))),

  div(id = "loadOverlay", class = "load-overlay", div(class = "load-card",
    div(class = "load-spin mascot-spin", MASCOT_CRITTER), div(class = "load-title", "Loading site data"),
    div(id = "loadSite", class = "load-site"), div(class = "load-bar"),
    div(class = "load-note", "Building the phenology clock, onset board, and plant careers."),
    tags$button(type = "button", class = "btn btn-outline-dark btn-sm load-close",
                onclick = "smtLoadDone()", "Close"))),
  uiOutput("heroStats"),
  div(id = "splash",
    phenology_poster(),
    div(id = "site-picker-start", class = "splash", tabindex = "-1",
    div(class = "picker-start-head",
      div(class = "picker-start-kicker", "START HERE"),
      h2("Pick a place"),
      local({
        # Data vintage, built once at UI time from the bundled release identity
        # and the search index build date. Either can be absent; the UI still builds.
        rel <- if (exists("PHE_RELEASE", inherits = TRUE)) PHE_RELEASE else NULL
        built <- if (exists("SEARCH_INDEX", inherits = TRUE) && !is.null(SEARCH_INDEX))
          suppressWarnings(tryCatch(as.Date(SEARCH_INDEX$built), error = function(e) as.Date(NA)))
          else as.Date(NA)
        if (is.null(rel) || is.null(rel$product) || is.null(rel$tag) ||
            length(built) != 1 || is.na(built)) NULL
        else p(class = "picker-vintage",
          sprintf("NEON %s (%s), observations through %s. ", rel$product, rel$tag, format(built, "%B %Y")),
          if (!is.null(rel$doi) && nzchar(rel$doi))
            tags$a(href = rel$doi, target = "_blank", rel = "noopener", "Data citation (DOI)"))
      }),
      p(tags$b("Bigger dots"), " carry more tagged plants; ", tags$b("color"), " is median green-up (green = early spring, amber = late).")),
    div(class = "picker-map-wrap", leafletOutput("nationalMap", height = "460px")),

    # ---- relocated select panel (was the sidebar) ----------------------
    # Same input ids the server's cascade + load path depend on (stateSel,
    # site, loadBtn) plus the by-name siteSearch. Tapping a dot is the primary
    # path; this panel is the accessible by-name fallback. Same ids, so the
    # server is untouched.
    div(class = "select-panel",
      div(class = "sp-head", bs_icon("sliders"),
          " Or pick a site by name"),
      div(class = "sp-row",
        div(class = "sp-field sp-field-wide",
          selectizeInput("siteSearch", label = tagList(bs_icon("search"), " Jump to a site"),
            choices = NULL, width = "100%",
            options = list(placeholder = "By code, name, or state…"))),
        div(class = "sp-field",
          selectInput("stateSel", label = tagList(bs_icon("geo-alt-fill"), " State"),
                      choices = NULL, width = "100%")),
        div(class = "sp-field",
          selectInput("site", label = tagList(bs_icon("pin-map-fill"), " Site"),
                      choices = NULL, width = "100%"))),
      uiOutput("siteBio"),
      actionButton("loadBtn", tagList(bs_icon("globe-americas"), " Explore this site"),
                   class = "btn-primary btn-lg load-btn sp-load", onclick = "smtLoadStart()")),

    local({
      ord <- site_table[order(site_table$name), , drop = FALSE]
      n_plants <- suppressWarnings(as.integer(ord$n_individuals))
      tags$details(class = "picker-list",
        tags$summary(class = "picker-list-summary",
          tags$span(class = "pls-label", bs_icon("list-ul"),
                    tagList(" Browse all ", nrow(ord), " sites")),
          tags$span(class = "pls-chevron", bs_icon("chevron-down"))),
        div(class = "picker-list-grid",
          lapply(seq_len(nrow(ord)), function(i)
            tags$a(class = "picker-list-link", href = "#",
              onclick = sprintf("smtLoadStart('%s · loading…');Shiny.setInputValue('pickSite','%s',{priority:'event'});return false;",
                                gsub("'", "\\\\'", ord$name[i]), ord$site[i]),
              tags$span(class = "pll-text",
                tags$b(ord$site[i]), sprintf(" · %s ", ord$name[i]),
                tags$span(class = "pll-meta",
                  if (!is.na(n_plants[i]))
                    sprintf("%s · %s plants", ord$state[i], format(n_plants[i], big.mark = ","))
                  else ord$state[i])))))) }))),
  div(id = "mainTabsWrap", class = "main-tabs-wrap",
    navset_card_tab(id = "tabs",
      nav_panel(title = tagList(bs_icon("compass"), " Overview"), value = "overview",
        div(class = "home-nav",
          actionButton("goClock", tagList(bs_icon("clock-history"), div("Phenology Clock"), tags$small("the year, week by week")), class = "home-btn home-btn-star"),
          actionButton("goOnset", tagList(bs_icon("bullseye"), div("Onset Lab"), tags$small("every plant, pinnable")), class = "home-btn"),
          actionButton("goProfile", tagList(bs_icon("flower1"), div("Plant Profile"), tags$small("one plant's career")), class = "home-btn"),
          actionButton("goMap", tagList(bs_icon("map-fill"), div("Map"), tags$small("plots across the site")), class = "home-btn")),
        card(full_screen = TRUE,
          card_head("bar-chart-steps", "What's tagged here",
            info_pop("Growth forms",
              p("The tagged plants at this site, grouped by ", tags$b("growth form"), ": deciduous broadleaf trees, evergreen conifers, forbs, and so on. Each is watched for the phenophases its growth form shows."),
              p(class="caveat", bs_icon("exclamation-triangle"), " Phenology is monitored on a ", tags$b("fixed roster of tagged individuals"), " along transects. It is a within-site timing signal, not a site-wide census of abundance."))),
          uiOutput("overviewInsight"),
          spin(plotlyOutput("formBar", height = "380px"))),
        card(card_head("stars", "The story so far"),
          uiOutput("siteInsights")),
        card(card_head("download", "Take the data with you",
          info_pop("Analysis-ready export",
            p("A zip of tidy CSVs: the long observation table, per-plant-year onsets (with a ", tags$b("left-censored"), " flag), per-plant summaries, the weekly clock table, and the species green-up trend, plus a ", tags$b("codebook"), " decoding every column, the phenophases, and the methods."),
            p(class="caveat", bs_icon("check-circle"), " Plain CSV with a codebook for every column."))),
          div(style = "padding:2px 2px 4px",
            p(style = "color:var(--muted);font-size:13.5px;margin-bottom:10px",
              "Everything this site computes, as documented CSVs you can analyze yourself."),
            downloadButton("siteBundle", "Download analysis bundle (CSV + codebook)", class = "btn-primary")))),

      nav_panel(title = tagList(bs_icon("clock-history"), " Phenology Clock"), value = "clock",
        div(class = "tab-head", div(class = "tab-head-text",
          h4("The year, week by week",
             info_pop("Phenology Clock",
               p("Each colored arc is a ", tags$b("phenophase"), ": breaking leaf buds, leaves, open flowers, colored leaves, falling leaves. The further the arc reaches out from the center in a given week, the larger the ", tags$b("share of scored plant-year opportunities"), " recorded 'yes' that week."),
               p("Read it like a clock of the year: where the green arcs peak is leaf-out; where the pink peaks is bloom; where the orange peaks is autumn."),
               p(class="caveat", bs_icon("exclamation-triangle"), " This view pools plant-year opportunities to show the typical season. Repeat visits collapse within a plant-year-week; years remain separate opportunities. Use the trend beside the clock to see year-to-year shifts."))),
          p("The typical seasonal cycle of every phenophase, pooled across years. Switch species to compare how different plants time their year.")),
          div(class = "sizelab-controls",
            # "All species" is CLOCK_ALL_SPECIES (global.R), a value of its own,
            # so selectize lists it and its screen reader plugin announces it.
            # Backspace sends "", which server.R also reads as all species, and
            # the placeholder then keeps the words on the field
            # (scripts/test_ui_contracts.R).
            selectizeInput("clockSp", tagList(bs_icon("flower2"), " Species"),
                           choices = CLOCK_ALL_SPECIES, width = "300px",
                           options = list(placeholder = names(CLOCK_ALL_SPECIES))))),
        layout_columns(col_widths = c(7, 5),
          card(full_screen = TRUE,
            card_head("clock-history", "Phenophase clock (share of scored plant-years 'yes')",
              info_pop("Reading the clock", p("Angle = week of the year (Jan at the top, moving clockwise). Radius = % of scored plant-year opportunities recorded 'yes' for that phenophase/week; n is the number of those opportunities."))),
            uiOutput("clockCoverage"),
            spin(plotlyOutput("clockPlot", height = "470px")), uiOutput("clockSampling")),
          card(full_screen = TRUE,
            card_head("graph-down-arrow", "Is the timing shifting?",
              info_pop("Year trend", p("Per year, across plants of each species (need ", tags$b("≥3 plants"), " in a species-year to show): median ", tags$b("green-up onset"), " (when plants leaf out), or median ", tags$b("leaf-active days"), " (how long they carry leaves, the desert-safe read that works where green-up is too thin). Use ", tags$b("Show"), " to switch."))),
            div(class = "sizelab-controls", style = "margin-bottom:8px",
              selectInput("trendMetric", tagList(bs_icon("palette"), " Show"), width = "270px",
                          choices = c("Green-up onset (DOY)" = "greenup", "Leaf-active days (desert-safe)" = "leaf_active"))),
            uiOutput("trendInsight"), spin(plotlyOutput("trendPlot", height = "360px")), uiOutput("trendSampling")))),

      nav_panel(title = tagList(bs_icon("bullseye"), " Onset Lab"), value = "onset",
        # the site's stated climate driver, year against year
        uiOutput("climateDriver"),
        div(class = "tab-head", div(class = "tab-head-text",
          h4("Every plant on one board",
             info_pop("Onset Lab",
               p("Each dot is a ", tags$b("tagged plant"), ", placed by its ", tags$b("green-up onset"), " (median day-of-year it first breaks leaf) and its ", tags$b("leaf-active days"), " (how many days a year it actually carries leaves, summed over each run of leafy visits, so a desert plant that flushes twice with the rains isn't credited a 300-day season)."),
               p(tags$b("Tap a dot"), " to pin its card; tap “Open plant profile” for its full phenophase career. Faint dots don't yet have both leaf-out and leaf-active days recorded."))),
          p("Each dot is a plant: when it wakes × how many days it carries leaves. Tap to pin a card; open any plant's full career.")),
          div(class = "sizelab-controls",
            selectInput("onsetColor", tagList(bs_icon("palette"), " Colour by"),
                        choices = c("Growth form" = "growthForm", "Species" = "scientificName", "Native status" = "nativeStatusCode"),
                        selected = "growthForm", width = "200px"))),
        card(full_screen = TRUE,
          card_head("bullseye", "Green-up onset × leaf-active days, by plant",
            info_pop("Reading this", p("Left = early risers (wake early in spring); right = late sleepers. High = carries leaves many days a year; low = brief. The ", tags$span(style="color:#d98014;font-weight:700","amber diamond"), " is the plant you're viewing."))),
          div(class = "sizelab-toolbar",
            tags$button(class = "smt-snap-btn", type = "button", onclick = "smtSaveScatter()", bsicons::bs_icon("camera-fill"), " Download (with pinned cards)"),
            tags$button(class = "smt-clear-btn", type = "button", onclick = "smtClearPins()", bsicons::bs_icon("eraser-fill"), " Clear pins"),
            tags$span(class = "sizelab-hint", bs_icon("hand-index-thumb"), " interactive · tap a dot to pin its card")),
          uiOutput("onsetCoverage"),
          div(class = "smt-pinnable", spin(plotlyOutput("onsetBoard", height = "560px")))),
        uiOutput("indCardSlot")),

      nav_panel(title = tagList(bs_icon("flower1"), " Plant Profile"), value = "profile", uiOutput("plantProfile")),

      nav_panel(title = tagList(bs_icon("map-fill"), " Map"), value = "map",
        div(class = "tab-head", div(class = "tab-head-text",
          h4("Phenology plots across the site"),
          p("Each marker is a NEON phenology plot, sized by how many plants are tagged there and coloured by your chosen metric.")),
          div(class = "map-controls",
            selectInput("mapMetric", "Colour by", width = "270px", choices = c("Median green-up (DOY)" = "greenup", "Leaf-active days (desert-safe)" = "leaf_active", "Plants tagged" = "n_ind")),
            selectInput("view", "Basemap", width = "160px", choices = c("Light" = "CartoDB.Positron", "Terrain" = "Esri.WorldTopoMap", "Satellite" = "Esri.WorldImagery")))),
        uiOutput("mapCoverage"),
        card(full_screen = TRUE, spin(leafletOutput("map", height = "620px")))),

      nav_panel(title = tagList(bs_icon("globe-americas"), " Across sites"), value = "cross",
        div(class = "tab-head",
          div(class = "tab-head-text",
            div(class = "tab-scope", span(class = "scope-chip scope-all", bs_icon("globe-americas"), paste("All", nrow(site_table), "sites"))),
            h4("Across the network",
               info_pop("Across-site views",
                 p("Each point is a ", tags$b("bundled site"), ". Use ", tags$b("Show"), " to switch between ", tags$b("median green-up day"), " (when plants leaf out) and ", tags$b("leaf-active days"), " (how long they carry leaves, the desert-safe read)."),
                 p(class="caveat", bs_icon("exclamation-triangle"), " Sites differ in which species they monitor and how often they're visited, so read these as a ", tags$b("gradient across the network"), ", not a controlled experiment. Green-up leads with the ", tags$b("within-species"), " slope (species held constant); leaf-active is shown markers-only because it sorts by ", tags$b("biome"), ", not by a clean latitude law."))),
            p("Forty-six sites from desert to tundra, and how the calendar of the canopy shifts across the continent.")),
          div(class = "sizelab-controls",
            selectInput("xsMetric", tagList(bs_icon("palette"), " Show"), width = "270px",
              choices = c("Median green-up (DOY)" = "greenup", "Leaf-active days (desert-safe)" = "leaf_active")))),
        uiOutput("xsNudge"),
        uiOutput("gradientInsight"),
        layout_columns(col_widths = c(7, 5),
          card(full_screen = TRUE, card_head("graph-up-arrow", "Site medians vs latitude"),
            spin(plotlyOutput("gradientPlot", height = "460px")), uiOutput("xsSampling")),
          card(full_screen = TRUE, card_head("signpost-split", "The same species, across its range",
            info_pop("Same species across sites", p("For a species monitored at several sites, its median ", tags$b("green-up day"), " or ", tags$b("leaf-active days"), " at each (it follows the ", tags$b("Show"), " toggle), a cleaner read because the species is held constant (≥3 plants per site)."))),
            div(class = "sizelab-controls", style = "margin-bottom:8px",
              selectInput("xsSpecies", tagList(bs_icon("flower2"), " Species (≥2 sites)"), choices = NULL, width = "100%")),
            spin(plotlyOutput("speciesAcrossPlot", height = "380px"))))),

      nav_panel(title = tagList(bs_icon("search"), " Search"), value = "search",
        div(class = "tab-head", div(class = "tab-head-text",
          div(class = "tab-scope", span(class = "scope-chip scope-all", bs_icon("globe-americas"), paste("All", nrow(site_table), "sites"))),
          h4("Search the network",
             info_pop("Search the network",
               p("Search every bundled site by species or by green-up day."),
               p(class="caveat", bs_icon("exclamation-triangle"), " The measure is each site's ", tags$b("median green-up day"), " for a species, a within-site index, not an absolute ranking. Sites differ in which species they monitor and how often they visit, so read the numbers as approximate."))),
          p("Find which sites monitor a plant, or pull the sites whose spring lands before or after a day you choose."))),
        div(class = "search-mode-wrap",
          radioButtons("searchMode", NULL, inline = TRUE,
            choices = c("Find a plant" = "taxon", "Find sites by green-up day" = "threshold"),
            selected = "taxon")),
        # (a) FIND A TAXON ---------------------------------------------------
        conditionalPanel("input.searchMode == 'taxon'",
          card(card_head("flower2", "Find a plant"),
            div(class = "search-controls",
              selectizeInput("searchTaxon", "Plant species", width = "100%",
                choices = NULL, options = list(
                  placeholder = "Type a species name, e.g. Quercus, Pinus, Bouteloua…",
                  maxOptions = 60L))),
            uiOutput("searchTaxonCaption"),
            div(class = "search-table-wrap", DTOutput("searchTaxonTbl")))),
        # (b) THRESHOLD QUERY ------------------------------------------------
        conditionalPanel("input.searchMode == 'threshold'",
          card(card_head("calendar-range", "Find sites by green-up day"),
            div(class = "search-controls",
              layout_columns(col_widths = c(5, 4, 3),
                selectInput("thrDir", "Sites where spring is", width = "100%",
                  choices = c("earlier than (green-up before day)" = "before",
                              "later than (green-up after day)" = "after",
                              "earliest first" = "earliest",
                              "latest first" = "latest"),
                  selected = "before"),
                conditionalPanel("input.thrDir == 'before' || input.thrDir == 'after'",
                  sliderInput("thrDay", "Day of year", min = 1, max = 250, value = 120, step = 1, width = "100%")),
                div(class = "thr-readout", uiOutput("thrDayLabel")))),
            uiOutput("searchThresholdCaption"),
            div(class = "search-table-wrap", DTOutput("searchThresholdTbl")))),
        div(class = "search-foot",
          p(class = "caveat", bs_icon("info-circle"),
            " A site's median green-up day counts each species once. For a species, green-up is shown where at least three tagged plants at that site have one in fully visited years, and days carrying leaves where at least three plants carry a value; other rows still list the species with those values blank. Day 1 is January 1; day 120 is about the end of April. Sites where most plants were already greening at the first visit, whose species do not share a season, or that were watched for fewer than three seasons have no single green-up day and are left out of the day search; where a site's green-up is a range, the day search uses its published median day, which lies inside that range. A leaf-active value marked \"at least\" is the span the visits prove: those spans run into the year's first or last visit, so the full period is longer."))),

      nav_panel(title = tagList(bs_icon("info-circle"), " About"), value = "about", uiOutput("aboutPanel"))
    ))),
  div(class = "ddl-footer",
    p(tags$strong("Desert Data Labs"), " · Tucson, AZ · ",
      tags$a(href = "mailto:desertdatalabs@gmail.com?subject=NEON%20Plant%20Phenology%20Explorer", "desertdatalabs@gmail.com")),
    p(style = "font-size:12px;color:var(--ink-2)", "Data: NEON Plant Phenology Observations (DP1.10055.001). Not affiliated with NEON, Battelle, or the NSF. An educational data-exploration tool."))
)
