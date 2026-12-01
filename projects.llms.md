[![Two maps of Kathmandu side by side: on the left, the fastest route in blue and the shortest route in orange between Thamel and Patan Durbar Square; on the right, shaded areas reachable on foot from Thamel in 10, 20 and 30 minutes.](./posts/local-openrouteservice/local_openrouteservice.png)](posts/local-openrouteservice/index.llms.md)

### [Run openrouteservice on Your Own Computer](posts/local-openrouteservice/index.llms.md)

Step-by-step guide to running your own openrouteservice routing server with Docker on Windows, macOS or Linux, for any region, and calling it from R and Python with no API key and no daily limits.

Nov 2026

41 min

[![UGRC Lite vector basemap of downtown Salt Lake City and Liberty Park, rendered by basemapper, with street names, TRAX lines and highway shields.](./posts/basemapper/ugrc_lite_vector.png)](posts/basemapper/index.llms.md)

### [basemapper: Vector Basemaps for R and Python, Rendered Headlessly](posts/basemapper/index.llms.md)

Static maps in R and Python could only use raster tiles for basemaps. basemapper renders MapLibre vector styles at the figure’s own zoom and resolution, as PNG or true vector SVG, without a browser or GPU. Here is what it does and what it took to build.

Nov 2026

15 min

[![The Demographic Profiles dashboard for Utah, with headline indicator tiles, a county choropleth of median household income and two trend charts.](./work/community-profiles/demographic_profiles.png)](work/community-profiles/index.llms.md)

### [Demographic Profiles](work/community-profiles/index.llms.md)

A static, map-first dashboard of Census and economic indicators for Utah, its counties and its cities and towns, plus the data pipeline behind it. Forked from the Wasatch Front Regional Council’s Community Profiles.

Nov 2026

8 min

[![Proposal Evaluation Scoresheet landing page with a five-step workflow from configuring the project to exporting the PDF report.](./work/proposal-scoresheet/proposal_scoresheet.png)](work/proposal-scoresheet/index.llms.md)

### [Proposal Evaluation Scoresheet](work/proposal-scoresheet/index.llms.md)

A browser-only tool for configuring weighted criteria, collecting reviewer scores through Excel workbooks, and ranking consulting firm proposals, with every number traceable to its raw score. Developed at the Wasatch Front Regional Council.

Nov 2026

6 min

[![Synthetic Data Generator start screen with a Start from a file card, a Start from scratch card and a privacy banner.](./work/synthetic-data-generator/synthetic_data_generator.png)](work/synthetic-data-generator/index.llms.md)

### [Synthetic Data Generator](work/synthetic-data-generator/index.llms.md)

A browser-only tool that turns a private survey table into a fake table with the same columns, types, formats and summary statistics, so analysis code can be written against it and run later on the real file. Developed at the Wasatch Front Regional Council.

Nov 2026

7 min

[![Map of places in Salt Lake County downloaded from Overture Maps.](./posts/overture-data-download/overture_data_download.png)](dashboards/slco-places.llms.md)

### [Salt Lake County Places Dashboard](dashboards/slco-places.llms.md)

Interactive dashboard of Overture Maps places in Salt Lake County: filter by category and confidence, see where they cluster and which cities have the most.

Oct 2026

4 min

[![Scatter plot of bikeway miles against total road miles for Utah cities.](./posts/utah-bikeways/utah_bikeways.png)](dashboards/utah-bikeways.llms.md)

### [Utah Bikeways Dashboard](dashboards/utah-bikeways.llms.md)

Interactive dashboard comparing bikeway miles with road miles for every Utah municipality, filterable by facility type.

Oct 2026

3 min

[![Utah Education Explorer map of public schools, private schools and colleges as clustered markers, with a layers panel and a year timeline.](./posts/education-explorer/education_explorer.png)](posts/education-explorer/index.llms.md)

### [An Education Explorer for Public NCES Data](posts/education-explorer/index.llms.md)

A static, map-first dashboard for publicly available NCES data (CCD, PSS, IPEDS) for one U.S. state at a time, powered by DuckDB-WASM. Here is why NCES data is hard to use, what the explorer does, and the pipeline problems behind it.

Oct 2026

11 min

[![Freight Explorer dashboard for Utah with freight flow lines on a map, summary tonnage and value figures, and mode and direction charts.](./posts/freight-explorer/freight_explorer.jpg)](posts/freight-explorer/index.llms.md)

### [A Zero-Cost Freight Flow Explorer for Utah](posts/freight-explorer/index.llms.md)

A map-first explorer for the public Freight Analysis Framework (FAF) data, built as a static site that queries Parquet files directly in the browser. Here is why FAF is awkward to use, what the explorer shows, and what it took to build.

Oct 2026

11 min

[![UGRC Vector Map Tile Styles editor showing a dark Salt Lake City basemap and a layer list.](./posts/ugrc-styles/ugrc_styles.png)](posts/ugrc-styles/index.llms.md)

### [Restyling Utah’s Vector Basemap for MapLibre](posts/ugrc-styles/index.llms.md)

Alternate MapLibre styles for UGRC’s Lite vector basemap, generated by rules from live upstream sources, and a visual editor to tweak, compare and download them. How it works, and the bugs that shaped it.

Sep 2026

11 min

[![Borderline game start screen with mode, difficulty, timing and round options and a Play button, in a dark theme.](./posts/borderline/borderline.png)](posts/borderline/index.llms.md)

### [Borderline: A U.S. Geography Guessing Game](posts/borderline/index.llms.md)

A browser geography game for U.S. states and counties, built as plain static HTML, CSS and JavaScript with no build step. Here is how it plays, and the projection, hit-testing and caching problems behind it.

Sep 2026

9 min

[![Drut documentation page introducing the Cube Voyager script linter, formatter and editor tooling suite.](./posts/drut/drut.png)](posts/drut/index.llms.md)

### [Drut: Linting and Formatting for Cube Voyager Scripts](posts/drut/index.llms.md)

Drut is a linter, formatter and editor tooling suite for Cube Voyager scripts (.s / .block), with a CLI, a VS Code extension built on a language server, and an MCP server. Here is why it exists, what it does, and what it took to parse a language with no public grammar.

Aug 2026

10 min

[![Map comparing GTFS transit lines and stops with travel demand model transit lines along the Wasatch Front.](./work/gtfs-vs-tdm/gtfs_vs_tdm.png)](work/gtfs-vs-tdm/index.llms.md)

### [GTFS vs. TDM Transit Network Comparison](work/gtfs-vs-tdm/index.llms.md)

A web map for comparing the base-year transit network in the Wasatch Front travel demand model with GTFS transit data, built as an R Shiny app and a static browser app. Developed at the Wasatch Front Regional Council.

Jul 2026

6 min

[![Commute Flow Explorer map of the Wasatch Front with commute flow lines scaled by volume.](./work/commute-explorer/commute_explorer.png)](work/commute-explorer/index.llms.md)

### [Commute Flow Explorer](work/commute-explorer/index.llms.md)

A client-side web app for exploring origin-destination commuter flows across the Wasatch Front using H3 cells and DuckDB-WASM. Developed at the Wasatch Front Regional Council.

Jun 2026

6 min

[![A tract detail page for Salt Lake County: a header with the tract name and investment likelihood, four key measures, a tract map and panels of housing, transit, auto access and growth metrics.](./work/opportunity-zones-info-sheets/oz_detail_page.png)](work/opportunity-zones-info-sheets/index.llms.md)

### [Opportunity Zones 2.0 Tract Info Sheets](work/opportunity-zones-info-sheets/index.llms.md)

A Quarto, R and Typst pipeline that turns a dozen regional GIS layers into a one-page profile for every census tract on Utah’s Opportunity Zones 2.0 eligible list. Developed at the Wasatch Front Regional Council.

May 2026

5 min

[![Utah Commuter Flow Patterns dashboard with a map of Salt Lake City inflow, top flow bars and a commute length chart.](./work/commute-patterns/commute_patterns.png)](work/commute-patterns/index.llms.md)

### [Utah Commuter Flow Patterns](work/commute-patterns/index.llms.md)

An interactive, client-side map of commute flows across Utah, built on LEHD LODES data and open-source tools. Developed at the Wasatch Front Regional Council.

May 2026

7 min

[![Map of H3 hexagons on the Wasatch Front shaded by population and employment density, with a smoothed versus raw swipe divider.](./work/se2025-h3/se2025_h3.png)](work/se2025-h3/index.llms.md)

### [SE 2025 Urban Form D Variables (H3)](work/se2025-h3/index.llms.md)

Calculates the D variables of urban form (density, diversity, design, destinations, demographics, distance to transit) for the Wasatch Front region at H3 resolution, with neighbor smoothing and a swipe map to compare smoothed and raw values. Developed at the Wasatch Front Regional Council.

May 2026

7 min

[![Title slide: Initialization and Accessibility, an ActivitySim deep dive for travel demand modelers.](./slides/activitysim-accessibility/activitysim_accessibility.png)](slides/activitysim-accessibility/index.llms.md)

### [ActivitySim Initialization & Accessibility](slides/activitysim-accessibility/index.llms.md)

A deep dive for travel demand modelers on how ActivitySim loads data, validates inputs, and computes its first aggregate measure, accessibility.

Apr 2026

1 min

[![Parquet Explorer with a column list, a map of points, a data table and a schema panel for a Nodes.parquet file.](./posts/parquet-explorer/parquet_explorer.png)](posts/parquet-explorer/index.llms.md)

### [Building a Client-Side Geo/Parquet File Viewer](posts/parquet-explorer/index.llms.md)

A browser-based viewer for GeoParquet and Parquet files with SQL and map views. It runs on DuckDB-WASM, so the data stays on your computer. Here is what it does, and what it took to get geometry from a Parquet file onto a map in the browser.

Apr 2026

9 min

[![OMX Viewer showing a 3,629 by 3,629 trip matrix as a scrollable table with a file info side panel.](./posts/omx-viewer/omx_viewer.png)](posts/omx-viewer/index.llms.md)

### [Building a Client-Side Open Matrix (OMX) File Viewer](posts/omx-viewer/index.llms.md)

A browser-based viewer for OMX matrix files from travel demand models. It runs on WebAssembly, so the data never leaves your computer. Here is what it does and what it took to scroll a multi-hundred-megabyte matrix in a browser tab.

Apr 2026

9 min

[![Title slide for Prompt Engineering Best Practices over a darkened photo of a humanoid robot reading.](./slides/prompt-engineering/prompt_engineering.png)](slides/prompt-engineering/index.llms.md)

### [Prompt Engineering Best Practices](slides/prompt-engineering/index.llms.md)

Slides on prompt engineering best practices for analytics and modeling work, presented in WFRC’s Tech, Skills, and Beyond series.

Apr 2026

15 min

[![Spatial Explorer landing page, \&#039;Open a map file. Query it like a database.', with a SQL query over a hex-binned world map.](./posts/spatial-sql-explorer/spatial_sql_explorer.png)](posts/spatial-sql-explorer/index.llms.md)

### [Spatial Explorer: Spatial SQL for Maps, in the Browser and in VS Code](posts/spatial-sql-explorer/index.llms.md)

Open a geospatial file, query it with spatial SQL, style it and export it without a desktop GIS. How the project grew from a single-page experiment into a web app and a VS Code extension.

Feb 2026

9 min

[![Cartoon contrasting CSV, which checks every box of mixed fruit, with Parquet, which opens only the box of apples.](./slides/spatial-benchmark/csv_vs_parquet.jpg)](slides/spatial-benchmark/index.llms.md)

### [Modernizing Spatial Workflows](slides/spatial-benchmark/index.llms.md)

Benchmarks of DuckDB, SedonaDB and GeoParquet against sf and GeoPandas on Utah address and county data, in R and Python.

Feb 2026

11 min

[![Fetch in the Conduit app: a Target form with a web address and save folder, preset buttons along the top and the generated wget command on the right.](./posts/wget-gui/wget_gui.png)](posts/wget-gui/index.llms.md)

### [Fetch: a Wget Command Builder](posts/wget-gui/index.llms.md)

A browser-based builder for GNU Wget commands, covering every option in wget 1.21 with plain-language explanations and warnings for risky choices

Jan 2026

7 min

[![Map of Nepal\&#039;s electoral constituencies in grey with national parks highlighted in green.](./posts/nepal-election-geojson/nepal_election_geojson.png)](posts/nepal-election-geojson/index.llms.md)

### [Nepal Electoral Constituency GeoJSON](posts/nepal-election-geojson/index.llms.md)

Scraping a constituency map from an election results site, converting its SVG paths to GIS geometry, georeferencing it, and rebuilding exact boundaries from wards in R.

Jan 2026

28 min

### [Housing Site Evaluator](work/housing-site-evaluator/index.llms.md)

Scores every parcel and H3 hexagon in the Wasatch Front region on access to jobs, transit and everyday necessities, and lets planners weight those factors on a live map. Developed at the Wasatch Front Regional Council.

Dec 2025

6 min

### [Analyzing the Utah Bikeways data](posts/utah-bikeways/index.llms.md)

This analysis calculates and compares roadway lane miles and bikeway facility miles across Utah municipalities using spatial data from the Utah Geospatial Resource Center (UGRC).

Nov 2025

19 min

### [Building an Interactive Storymap using {mapgl}](posts/storymap_my_journey/index.llms.md)

Creating an open-source, interactive storymap with the {mapgl} R package to visualize my journey across the world.

Sep 2025

6 min

### [Quantifying Economic Effects of Transportation Investments](slides/quantifying-economic-impacts/index.llms.md)

Slides on methods and applications for quantifying the economic effects of transportation investments in regional planning.

Aug 2025

10 min

### [Base Year SE Data Development](posts/socioeconomic-demo/index.llms.md)

Developing base-year socioeconomic data by traffic analysis zone for the Lower Savannah COG 2050 Long Range Transportation Plan, using R and Python.

Jul 2025

53 min

### [Building an Interactive Population Pyramid Explorer](posts/population-pyramid-explorer/index.llms.md)

A Shiny app that pairs a scrolling {mapgl} story map of tract-level median age with a population pyramid for any U.S. county, built on two Census Bureau products. Why I built it, how the story map and the pyramid work, and ideas for what comes next.

Jun 2025

7 min

### [Mirror: a Robocopy Command Builder](posts/robocopy-gui/index.llms.md)

A browser-based builder for Windows Robocopy commands, covering every option in robocopy /? with plain-language explanations and warnings before anything deletes files

Jun 2025

7 min

### [pukRhelpers: A Personal Toolbox of R Helpers](posts/pukrhelpers/index.llms.md)

An R package collecting the helper functions I kept copying between projects, from ArcGIS and Open SGID loaders to KML parsing and line splitting, with one function you can run in your browser. Maintained lightly.

May 2025

8 min

### [Overture Maps Data Download](posts/overture-data-download/index.llms.md)

Downloading Overture Maps data for an area of interest with DuckDB, in both R and Python.

May 2024

8 min

### [Building a U.S. Census Data Explorer](posts/uscensus-dashboard/index.llms.md)

A Shiny app that puts the American Community Survey, the Decennial Census and LEHD employment data behind one point-and-click interface, with a map, a searchable variable picker and CSV or shapefile downloads. Why I built it, how it works, and what I would change.

May 2024

11 min

### [3D Population Density Mapping of Nepal](posts/nepal-population-density/index.llms.md)

A 3D population density map of Nepal built in R with rayshader and Kontur population data.

Jan 2023

12 min
