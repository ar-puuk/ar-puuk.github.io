> **NOTE:**
>
> Use the cleaned copy of [Akash Adhikari’s constituency layer](https://github.com/akashadhikari/eon_election_analysis) saved with this post: [nepal-constituency.gpkg](./data/nepal-constituency.gpkg) (what was cleaned is described in the [data README](https://github.com/ar-puuk/ar-puuk.github.io/blob/master/posts/nepal-election-geojson/data/README.md)). It is an independent dataset, not an official one, but it is the more complete of the two. This post shows how to get constituency boundaries from a published web map, which is useful when no such layer exists, and [Section 7](#sec-check) compares the two.

## 1 Introduction

In this workflow, we tackle a common geospatial problem: extracting data from stylized news graphics (like election heatmaps) and converting them into GIS-ready formats.

Rather than just cleaning the rough edges of a scraped SVG, we will use a **reconstruction technique**. We will:

1.  **Scrape** the electoral map to get rough constituency shapes ([Section 3](#sec-scrape), [Section 4](#sec-parse)).
2.  **Georeference** the shapes to align them with real coordinates ([Section 5](#sec-georef)).
3.  **Reconstruct** the precise boundaries by grouping official administrative “Wards” based on which constituency shape they fall into ([Section 6](#sec-wards)).
4.  **Check** the result against an independent constituency layer ([Section 7](#sec-check)).

``` mermaid
flowchart LR
  A["Scrape<br/>SVG"] --> B["Parse and<br/>georeference"]
  B --> C["Rough<br/>shapes"]
  W["Official<br/>wards"] --> D["Match each ward<br/>to a shape"]
  C --> D
  D --> E["Dissolve by<br/>constituency"]
  E --> F["Final<br/>GeoJSON"]
  F --> G["Check against<br/>a reference"]
```

Figure 1: The workflow: rough shapes from the scraped map, precise boundaries from the wards.

The constituency map comes from ekantipur’s [election results site](https://election.ekantipur.com/) (first written against its 2079 heatmap, which has since gone offline; the 2082 site uses the same constituency shapes). Ward and district boundaries are the official administrative layers saved in this post’s `data/` folder.

## 2 Setup and Libraries

We use `sf` for spatial operations and `rvest` for scraping. We also define paths for our inputs (official ward data) and outputs.

Show the setup code

``` r
library(sf)       # Spatial data handling
library(xml2)     # Parsing XML/SVG
library(rvest)    # Web scraping
library(httr2)    # HTTP requests
library(stringr)  # String manipulation
library(dplyr)    # Data manipulation
library(here)     # Robust project-relative paths

sf_use_s2(FALSE) # <1>

post_dir <- here("posts", "nepal-election-geojson") # <2>

wards_path     <- here(post_dir, "data", "nepal-wards.gpkg") # <3>
districts_path <- here(post_dir, "data", "nepal-district.gpkg")
national_path  <- here(post_dir, "data", "nepal-national.gpkg")
reference_path <- here(post_dir, "data", "nepal-constituency.gpkg")

output_svg_path     <- here(post_dir, "output", "nepal_electoral_map.svg") # <4>
rough_map_path      <- here(post_dir, "output", "nepal_svg_rough.geojson")
output_geojson_path <- here(post_dir, "output", "nepal_electoral_map.geojson")
ward_lookup_path    <- here(post_dir, "output", "nepal_ward_constituency.csv")

if (!dir.exists(dirname(output_svg_path))) dir.create(dirname(output_svg_path), recursive = TRUE) # <5>
```

1.  All geometry here is planar (GEOS). The overlaps and dissolves run in UTM metres, where that is accurate.
2.  The path to this post’s own folder, so the code runs from anywhere in the project.
3.  Official ward, district and national boundaries, plus the independent constituency layer used as a check.
4.  Where the four outputs are written.
5.  Create the output folder if it is missing.

## 3 Scraping the SVG

The election site does not ship the map as GeoJSON or TopoJSON. Its page asks the server for the map with a separate request, and the server answers with finished SVG markup. We fetch that SVG directly with `httr2` and pick out the map with `xml2`. We also inject some CSS so the saved map looks right when opened in a browser.

> **WARNING:**
>
> The code sends a browser-like user agent, because the site can refuse bare requests, and it falls back to the SVG saved by an earlier run if the site is down. The site moves between elections: the 2079 map (`generalelection2079.ekantipur.com/heatmap`) is gone, and its successor for the 2082 election serves the same constituency shapes at a different scale. The georeferencing below does not depend on the scale.

``` r
url <- "https://election.ekantipur.com/map" # <1>

message("Fetching data from: ", url)

svg_node <- tryCatch({
  resp <- request(url) |>
    req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36") |> # <2>
    req_perform()

  node <- html_element(resp_body_html(resp), xpath = "//svg[.//g[@id='area']]") # <3>
  if (inherits(node, "xml_missing")) stop("SVG element not found in the response.")

  view_box <- xml_attr(node, "viewbox") # <4>
  xml_set_attr(node, "viewbox", NULL)
  xml_set_attr(node, "viewBox", view_box)
  view_box <- as.numeric(strsplit(view_box, "[ ,]+")[[1]])
  xml_set_attr(node, "width", view_box[3])
  xml_set_attr(node, "height", view_box[4])

  css_styles <- "
    path { fill: #cccccc; stroke: #fff; cursor: pointer; stroke-width: 1.75px; }
    path:hover { opacity: 0.9; }
    .national-park { fill: #55e5a5 !important; }
    svg { overflow: visible !important; }
  "
  xml_add_child(node, "style", css_styles, .where = 0) # <5>

  write_xml(node, output_svg_path)
  message("Success! Raw SVG saved to: ", output_svg_path)
  node
}, error = function(e) {
  message("Error fetching URL: ", conditionMessage(e))
  NULL
})

if (is.null(svg_node)) { # <6>
  if (!file.exists(output_svg_path)) stop("No SVG from the site and no saved copy.")
  message("Using the previously saved SVG: ", output_svg_path)
  svg_node <- xml_root(read_xml(output_svg_path))
}
```

1.  The map on its own: the site’s front page loads this address in the background and drops the SVG it returns into the page.
2.  Send a browser-like user agent, because the site can refuse bare requests.
3.  Pick the `<svg>` that holds the constituency group, `<g id="area">`.
4.  Keep the site’s own viewBox. The HTML parser lowercases it to `viewbox`, which SVG ignores, so write it back as `viewBox`. Then give the SVG the same width and height: without them a browser treats it as 300 by 150 pixels, so it opens tiny in the lightbox (the page itself still scales it to the column).
5.  Inject CSS so the saved SVG also looks right when opened in a browser.
6.  The source site is sometimes down: fall back to the SVG saved by an earlier run.

[![Scraped Electoral Map of Nepal in SVG format](./output/nepal_electoral_map.svg)](./output/nepal_electoral_map.svg "Scraped Electoral Map of Nepal in SVG format")

Scraped Electoral Map of Nepal in SVG format

## 4 Parsing SVG Paths to Geometry

SVG paths are stored as strings in the `d` attribute. This map was drawn by [d3](https://d3js.org/), whose paths use only three commands with absolute coordinates: `M x,y` starts a ring, `L x,y` draws a straight line to the next point, and `Z` closes the ring. One path can hold several rings: an island, an enclave, or a hole cut out of the shape. So the parser below splits each path into its rings and combines them the way a browser fills them.

``` r
parse_path <- function(d) {
  if (str_detect(d, "[^MLZ0-9.,eE +-]")) { # <1>
    stop("Unsupported SVG path command in: ", str_trunc(d, 60))
  }
  subpaths <- str_extract_all(d, "M[^MZ]+Z?")[[1]] # <2>
  rings <- lapply(subpaths, function(s) {
    nums <- str_extract_all(s, "-?[0-9]*\\.?[0-9]+(?:e-?[0-9]+)?")[[1]]
    xy <- matrix(as.numeric(nums), ncol = 2, byrow = TRUE)
    if (any(xy[1, ] != xy[nrow(xy), ])) xy <- rbind(xy, xy[1, ]) # <3>
    if (nrow(xy) < 4) NULL else st_polygon(list(xy))
  })
  rings <- st_make_valid(st_sfc(Filter(Negate(is.null), rings)))
  shape <- Reduce(st_sym_difference, as.list(rings)[-1], rings[1]) # <4>
  if (any(st_geometry_type(shape) == "GEOMETRYCOLLECTION")) shape <- st_collection_extract(shape, "POLYGON")
  st_union(shape) |> st_cast("MULTIPOLYGON")
}

path_nodes <- xml_find_all(svg_node, "//*[local-name()='path'][@data-slug]") # <5>
slugs <- xml_attr(path_nodes, "data-slug") |>
  str_replace("wildife", "wildlife") # <6>

shapes <- do.call(c, lapply(xml_attr(path_nodes, "d"), parse_path))
parts_of <- lapply(shapes, function(g) { # <7>
  parts <- st_cast(st_sfc(g), "POLYGON")
  parts[order(-as.numeric(st_area(parts)))]
})
main_shapes <- st_sfc(lapply(parts_of, function(p) p[[1]]))

stray_px2 <- 0
for (i in which(lengths(parts_of) > 1)) {
  for (k in seq_along(parts_of[[i]])[-1]) {
    piece <- parts_of[[i]][k]
    next_to <- setdiff(which(lengths(st_intersects(main_shapes, st_buffer(piece, 0.3))) > 0), i)
    if (!length(next_to)) next # <8>
    same_name <- next_to[slugs[next_to] == slugs[i]]
    if (length(same_name)) next_to <- same_name
    shared <- vapply(next_to, function(j) {
      sum(as.numeric(st_length(st_intersection(st_boundary(piece), st_buffer(main_shapes[j], 0.3)))))
    }, numeric(1))
    j <- next_to[which.max(shared)]
    bridge <- st_difference(st_buffer(piece, 0.3), st_union(main_shapes[-j])) # <9>
    merged <- st_union(main_shapes[j], bridge)
    if (st_geometry_type(merged) == "GEOMETRYCOLLECTION") merged <- st_union(st_collection_extract(merged, "POLYGON"))
    stopifnot(st_geometry_type(merged) == "POLYGON")
    main_shapes[j] <- merged
    stray_px2 <- stray_px2 + as.numeric(st_area(piece))
  }
}

nepal_sf <- st_sf(
  shape_id = seq_along(slugs), # <10>
  constituency_id = slugs,
  is_park = str_detect(slugs, "park|reserve"),
  geometry = main_shapes
)
```

Listing 1: Turning an SVG path string into a polygon, one ring per subpath

1.  Stop if a path uses anything other than `M`, `L`, `Z` and numbers. Relative commands (`l`, `m`), curves (`C`, `Q`, `A`) or `H`/`V` would need a real path parser, such as the [svgparser](https://github.com/coolbutuseless/svgparser) package.
2.  One subpath per `M…Z`: each is a separate ring.
3.  Close the ring if the path is open; a polygon must end where it starts.
4.  Combine the rings with the even-odd rule, as a browser fills them: a ring inside another cuts a hole, a ring outside it adds an island. Where two rings share an edge this can leave a zero-area line, so keep only the polygons.
5.  Only paths with a `data-slug` are map areas; the rest are buttons and background rectangles.
6.  The site misspells one of the two Koshi Tappu slugs, so both are joined into one name.
7.  Split each path into its separate pieces, largest first. Most paths are one piece; a few also carry stray pieces, mostly crumbs, but the Bajhang part of Khaptad National Park, for example, is drawn as two islands.
8.  A stray piece that touches nothing is a crumb and is dropped.
9.  Otherwise it joins the neighbouring path it shares the longest border with, preferring a path of the same name (another piece of the same park or constituency). A 0.3 px bridge, minus what belongs to other paths, makes sure the two join into one polygon.
10. One row per path, as the map draws it. A park that spans several districts is one path per district, and a few constituencies are split by a park into two paths. The result is still in raw SVG coordinates, which is why the next step georeferences it.

The map has 191 paths, each one polygon: 169 constituency pieces (165 constituencies) and 22 pieces of 11 national parks and reserves. Stray pieces covering 23.9 square pixels were joined to their neighbours.

## 5 Georeferencing

The extracted SVG uses screen coordinates (pixels). To make this map useful, we must align it with the real world (Longitude/Latitude).

**Which projection?** A d3 map is drawn in some map projection and then scaled and shifted to fit the screen. The way to find out which projection is to project known shapes in each candidate and check which one lines up with the SVG using nothing more than a uniform scale and a shift. Tested this way against the constituency layer in [Section 7](#sec-check), **Web Mercator (EPSG:3857)** lines up to about one SVG pixel, with equal scale in x and y and no rotation. UTM, Lambert conformal, Albers and Nepal’s own MUTM grid all leave about four times the error and need a slightly stretched, sheared fit. Plain longitude/latitude needs x stretched by 1.13 against y (1 / cos 28°), the tell-tale of a map that is not in degrees. So the SVG is d3’s `geoMercator()`, fitted to the screen.

**Fitting it.** Web Mercator times one scale plus a shift is three numbers, which a least-squares fit on matching points gives directly. The matching points are district centroids: the SVG’s constituencies dissolved into districts, and the official district boundaries in Web Mercator. Districts that touch a national park are left out, because the SVG cuts the parks out of them and the official layer does not, which moves their centroids.

``` r
district_spelling <- c( # <1>
  chitwan = "CHITAWAN", dhanusa = "DHANUSHA", dolkha = "DOLAKHA", illam = "ILAM",
  kavrepalanchowk = "KABHREPALANCHOK", kapilvastu = "KAPILBASTU", makwanpur = "MAKAWANPUR",
  nawalparasieast = "NAWALPARASI_E", nawalparasiwest = "NAWALPARASI_W", rauthat = "RAUTAHAT",
  rukumeast = "RUKUM_E", rukumwest = "RUKUM_W", sindhupalchowk = "SINDHUPALCHOK", tanahun = "TANAHU"
)

flip <- matrix(c(1, 0, 0, -1), ncol = 2)
svg_flipped <- st_geometry(nepal_sf) * flip # <2>

svg_districts <- st_sf(
  DISTRICT = str_remove(nepal_sf$constituency_id, "-[0-9]+$"),
  is_park = nepal_sf$is_park,
  geometry = svg_flipped
) |>
  filter(!is_park) |>
  mutate(DISTRICT = coalesce(district_spelling[DISTRICT], toupper(DISTRICT))) |>
  group_by(DISTRICT) |>
  summarise(.groups = "drop")

svg_parks <- st_union(svg_flipped[nepal_sf$is_park])
touches_park <- lengths(st_intersects(st_buffer(st_geometry(svg_districts), 0.5), svg_parks)) > 0
svg_districts <- svg_districts[!touches_park, ] # <3>

districts <- st_read(districts_path, quiet = TRUE) |> st_transform(3857)

control <- inner_join(
  data.frame(DISTRICT = svg_districts$DISTRICT, st_coordinates(st_centroid(st_geometry(svg_districts)))),
  data.frame(DISTRICT = districts$DISTRICT, st_coordinates(st_centroid(st_geometry(districts)))),
  by = "DISTRICT", suffix = c("_svg", "_map")
)

svg_c <- cbind(control$X_svg - mean(control$X_svg), control$Y_svg - mean(control$Y_svg))
map_c <- cbind(control$X_map - mean(control$X_map), control$Y_map - mean(control$Y_map))
scale_k <- sum(svg_c * map_c) / sum(svg_c^2) # <4>
shift <- c(mean(control$X_map) - scale_k * mean(control$X_svg),
           mean(control$Y_map) - scale_k * mean(control$Y_svg))

control$error_km <- sqrt(
  (scale_k * control$X_svg + shift[1] - control$X_map)^2 +
  (scale_k * control$Y_svg + shift[2] - control$Y_map)^2
) / 1000 * cos(28.3 * pi / 180) # <5>

st_geometry(nepal_sf) <- svg_flipped * scale_k + shift # <6>
st_crs(nepal_sf) <- 3857
```

1.  The site and the official layers spell some districts differently.
2.  Flip the y-axis: SVG puts the origin at the top left, maps put it at the bottom left.
3.  Leave out districts that touch a park shape.
4.  The least-squares scale: the one number that best maps the SVG’s spread of points onto the map’s.
5.  How far each fitted district centroid lands from the official one, in ground kilometres (Web Mercator metres shrink by cos(latitude) on the ground; Nepal is centred near 28.3°N).
6.  Scale and shift the whole map, and declare its coordinate system, now that the numbers really are Web Mercator metres.

``` r
knitr::kable(data.frame(
  `Control points` = nrow(control),
  `Metres per pixel` = round(scale_k * cos(28.3 * pi / 180)),
  `RMS error (km)` = round(sqrt(mean(control$error_km^2)), 2),
  `Worst district` = with(control[which.max(control$error_km), ], sprintf("%s (%.1f km)", DISTRICT, error_km)),
  check.names = FALSE
))
```

| Control points | Metres per pixel | RMS error (km) | Worst district |
|---------------:|-----------------:|---------------:|:---------------|
|             46 |              573 |           0.18 | DANG (0.9 km)  |

Table 1: The georeferencing fit: one SVG pixel in ground metres, and how far the fitted district centroids land from the official ones.

An error of a fraction of a kilometre is smaller than one SVG pixel, so the rough shapes now sit where they belong; what remains is the coarseness of the drawing itself.

``` r
# Create interactive map
mapview::mapview(nepal_sf, map.types = "Esri.WorldGrayCanvas")
```

### A Clean Coverage

Both outputs of this post, the georeferenced map and the final one, should be a clean *coverage*: every bit of Nepal belongs to exactly one feature, so that dissolving all features gives back Nepal’s national boundary, with no holes, no overlaps and nothing outside the border. The drawing does not quite give that: its paths leave hairline seams between neighbours (hidden by the white outlines in a browser), and its outer edge only roughly follows the border. The functions below make any layer into a clean coverage of the official national outline:

1.  **Clip** every feature to the national outline.
2.  **Overlaps:** ground claimed by two features stays with the first and is cut out of the other.
3.  **Gaps:** every piece of the outline that no feature covers, a seam between neighbours or a sliver along the border, goes to the feature it shares the longest border with. The merges leave a few new slivers from floating-point rounding, so this repeats until none are left; the last few are widened by 10⁻⁸ degrees (about 1 mm) so that they close.
4.  **One polygon each:** a crumb cut off from its feature joins the neighbour it touches most.

This runs on the longitude and latitude numbers that get written, because transforming a clean coverage into another coordinate system opens new hairline gaps. Holes that another feature fills, like a park inside a constituency, are real and stay.

``` r
national <- st_read(national_path, quiet = TRUE) |>
  st_transform(4326) |>
  st_geometry() |>
  st_set_crs(NA) |> # <1>
  st_make_valid() |>
  st_union()

polygons_only <- function(g) { # <2>
  if (!all(st_geometry_type(g) %in% c("POLYGON", "MULTIPOLYGON"))) g <- st_collection_extract(g, "POLYGON")
  st_cast(st_union(g), "MULTIPOLYGON")
}

ring_area <- function(r) abs(sum(r[-nrow(r), 1] * r[-1, 2] - r[-1, 1] * r[-nrow(r), 2])) / 2

gaps_in <- function(g) { # <3>
  u <- st_union(g)
  gaps <- st_difference(national, u)
  if (!length(gaps) || all(st_is_empty(gaps))) {
    gaps <- st_sfc()
  } else {
    gaps <- st_cast(polygons_only(gaps), "POLYGON")
    gaps <- gaps[as.numeric(st_area(gaps)) > 0]
  }
  holes <- unlist(lapply(st_cast(u, "POLYGON"), function(p) p[-1]), recursive = FALSE)
  holes <- holes[vapply(holes, ring_area, numeric(1)) <= 1e-12] # zero-width specks between features
  c(gaps, st_sfc(lapply(holes, function(r) st_polygon(list(r)))))
}

longest_border <- function(piece, g, exclude = integer()) { # <4>
  next_to <- setdiff(st_intersects(piece, g)[[1]], exclude)
  if (!length(next_to)) {
    candidates <- setdiff(seq_along(g), exclude)
    return(candidates[st_nearest_feature(piece, g[candidates])])
  }
  shared <- vapply(next_to, function(j) {
    b <- st_intersection(st_boundary(piece), g[j])
    if (length(b)) sum(as.numeric(st_length(b))) else 0
  }, numeric(1))
  next_to[which.max(shared)]
}

fill_gaps <- function(g, widen = 0) {
  gaps <- gaps_in(g)
  for (k in seq_along(gaps)) {
    j <- longest_border(gaps[k], g)
    add <- gaps[k]
    if (widen > 0) { # <5>
      add <- st_intersection(st_buffer(add, widen), national)
      others <- setdiff(st_intersects(add, g)[[1]], j)
      if (length(others)) add <- st_difference(add, st_union(g[others]))
    }
    g[j] <- polygons_only(st_union(g[j], add))
  }
  g
}

drop_specks <- function(p) { # interior rings of (near) zero area, left behind by unions
  st_polygon(c(p[1], Filter(function(r) ring_area(r) > 1e-12, p[-1])))
}
specks_in <- function(g) {
  rings <- unlist(lapply(g, function(p) p[-1]), recursive = FALSE)
  sum(vapply(rings, ring_area, numeric(1)) <= 1e-12)
}

clean_coverage <- function(x) {
  g <- st_set_crs(st_geometry(st_make_valid(x)), NA)
  g <- st_sfc(lapply(seq_along(g), function(i) polygons_only(g[i])[[1]]))
  on_border <- which(lengths(st_intersects(g, st_boundary(national))) > 0)
  for (i in on_border) g[i] <- polygons_only(st_intersection(g[i], national)) # <6>
  for (i in seq_along(g)[-1]) { # <7>
    earlier <- st_intersects(g[i], g[seq_len(i - 1)])[[1]]
    if (length(earlier)) g[i] <- polygons_only(st_difference(g[i], st_union(g[earlier])))
  }
  for (pass in 1:10) {
    if (!length(gaps_in(g))) break
    g <- fill_gaps(g, widen = if (pass > 2) 1e-8 else 0)
  }
  for (pass in 1:3) { # <8>
    for (i in which(lengths(g) > 1)) {
      parts <- st_cast(g[i], "POLYGON")
      main <- which.max(st_area(parts))
      for (b in seq_along(parts)[-main]) {
        j <- longest_border(parts[b], g, exclude = i)
        g[j] <- polygons_only(st_union(g[j], parts[b]))
      }
      g[i] <- polygons_only(parts[main])
    }
  }
  stopifnot(all(lengths(g) == 1))
  g <- st_sfc(lapply(g, function(p) drop_specks(st_cast(p, "POLYGON")))) # <9>
  st_geometry(x) <- st_set_crs(g, 4326)
  x
}

write_coverage <- function(x, path) { # <10>
  for (attempt in 1:3) {
    st_write(x, path, driver = "GeoJSON", delete_dsn = TRUE, quiet = TRUE)
    written <- st_read(path, quiet = TRUE)
    g <- st_set_crs(st_geometry(written), NA)
    clean <- all(st_is_valid(written)) && !length(gaps_in(g)) && specks_in(g) == 0 &&
      sum(as.numeric(st_area(st_difference(st_union(g), national)))) < 1e-12 # nothing outside the border
    if (clean) break
    x <- clean_coverage(written)
  }
  stopifnot(clean, nrow(written) == nrow(x))
  x
}
```

1.  The official national outline, used planar on its longitude/latitude numbers (no coordinate system, so `sf` does not switch to spherical maths).
2.  Keep only the polygon parts of a geometry (a difference or union can return stray lines or points) as one multipolygon.
3.  The gaps: every piece of the national outline that no feature covers, plus any zero-width specks enclosed between neighbours.
4.  The feature a piece shares the longest border with; if it touches none, the nearest.
5.  Rounding can leave needles too thin to close by merging; widen them a hair and take back what belongs to other features.
6.  Clip the features along the border to the national outline.
7.  Remove overlaps: each feature loses what earlier features already cover.
8.  Cutting can leave a feature with crumbs apart from its main body: each crumb joins the neighbour it touches most.
9.  Every feature is one piece, written as a `Polygon`, like the paths of the scraped map. Unions can leave interior rings of practically zero area (around 10⁻¹⁸ square degrees); those specks are dropped.
10. GeoJSON stores coordinates as text, which rounds them slightly, so read the file back, check it, and clean it once more if the rounding opened a gap.

``` r
rough_map <- nepal_sf |> st_transform(4326) |> clean_coverage()
rough_map <- write_coverage(rough_map, rough_map_path)

message("Rough SVG map saved to: ", rough_map_path)
```

The georeferenced map, saved as `nepal_svg_rough.geojson`, has one polygon for each of the 191 paths, and together they make up Nepal’s national outline exactly.

## 6 Reconstruction via Wards

The georeferenced SVG is in the right place, but it is *generalised*: at about 573 m per pixel, its borders cut corners and miss small bends. To fix this, we use the **Wards** method. Nepal’s constituencies are made of whole wards (every ward in the official layer falls inside one constituency), so the job is a lookup: give each ward the constituency it belongs to, then dissolve.

1.  Overlay the official ward polygons on the rough constituency shapes.
2.  Give each ward the shape that covers most of its area.
3.  Dissolve (merge) the Ward polygons by constituency.

Three details matter. Regular wards are numbered 1 to 33; the ward layer also has areas numbered 44 to 99, which are the national parks, reserves and the park parts of some municipalities. People live in regular wards and vote in a constituency, so a regular ward is matched to a constituency, not to a park, even where the drawn park covers it. The one exception is a ward that would end up as an island cut off from its constituency: every shape on the map is a single polygon, so such islands follow the map into the surrounding shape. No constituency crosses a district boundary, so a ward is only matched to a constituency of its own district, which settles most wards along district borders where the coarse drawing is ambiguous. And the official ward layer stops at the pre-2020 border, so the Kalapani–Lipulekh–Limpiyadhura area is taken from the official district layer, which does include it, and added back at the end.

``` r
message("Reconstructing boundaries using Wards...")

wards_utm <- st_read(wards_path, quiet = TRUE) |>
  st_make_valid() |>
  st_transform(32645) |> # <1>
  mutate(ward_row = row_number(), regular_ward = NEW_WARD_N < 40) # <2>
nepal_utm <- st_transform(rough_map, 32645) |>
  st_make_valid() |>
  mutate(district = str_remove(constituency_id, "-[0-9]+$"),
         district = if_else(is_park, NA_character_, coalesce(district_spelling[district], toupper(district))))

message("Matching wards to constituencies...")
overlap <- st_intersection(
  select(wards_utm, ward_row, regular_ward, ward_district = DISTRICT),
  select(nepal_utm, shape_id, is_park, district)
)
overlap$area <- as.numeric(st_area(overlap))
best <- st_drop_geometry(overlap) |>
  filter(is_park | district == ward_district, # <3>
         !(regular_ward & is_park)) |>
  group_by(ward_row) |>
  mutate(share = area / sum(area)) |>
  slice_max(area, n = 1, with_ties = FALSE) |> # <4>
  ungroup() |>
  select(ward_row, shape_id, share)

wards_utm <- left_join(wards_utm, best, by = "ward_row")

unmatched <- which(is.na(wards_utm$shape_id)) # <5>
for (w in unmatched) {
  same_district <- filter(nepal_utm, !is_park, district == wards_utm$DISTRICT[w])
  wards_utm$shape_id[w] <- same_district$shape_id[st_nearest_feature(wards_utm[w, ], same_district)]
}
wards_utm$share[unmatched] <- 0

message("Dissolving geometries...")
dissolve_wards <- function(w) {
  w |>
    group_by(shape_id) |>
    summarise(.groups = "drop") |> # <6>
    st_make_valid() |>
    st_cast("MULTIPOLYGON")
}

ward_points <- st_point_on_surface(st_geometry(wards_utm))
moved <- integer()
for (round in 1:5) { # <7>
  final_map_utm <- dissolve_wards(wards_utm)
  n_moved <- 0
  for (i in which(lengths(st_geometry(final_map_utm)) > 1)) {
    blobs <- st_cast(st_buffer(st_geometry(final_map_utm)[i], 1), "POLYGON") # <8>
    if (length(blobs) < 2) next
    main <- which.max(st_area(blobs))
    for (b in seq_along(blobs)[-main]) {
      own <- which(wards_utm$shape_id == final_map_utm$shape_id[i])
      inside <- own[lengths(st_intersects(ward_points[own], blobs[b])) > 0]
      next_to <- setdiff(st_intersects(blobs[b], final_map_utm)[[1]], i)
      next_shape <- match(final_map_utm$shape_id[next_to], nepal_utm$shape_id)
      allowed <- next_to[nepal_utm$is_park[next_shape] |
                         nepal_utm$district[next_shape] %in% wards_utm$DISTRICT[inside]]
      if (length(allowed)) next_to <- allowed
      shared <- vapply(next_to, function(j) {
        sum(as.numeric(st_length(st_intersection(st_boundary(blobs[b]),
                                                 st_buffer(st_geometry(final_map_utm)[j], 1)))))
      }, numeric(1))
      wards_utm$shape_id[inside] <- final_map_utm$shape_id[next_to[which.max(shared)]] # <9>
      moved <- c(moved, inside)
      n_moved <- n_moved + 1
    }
  }
  if (!n_moved) break
}
wards_utm$share[moved] <- 0
wards_utm$constituency_id <- nepal_utm$constituency_id[match(wards_utm$shape_id, nepal_utm$shape_id)]
final_map_utm <- left_join(final_map_utm, st_drop_geometry(select(nepal_utm, shape_id, constituency_id, is_park)),
                           by = "shape_id")

final_map_utm <- final_map_utm |>
  arrange(shape_id) |>
  select(shape_id, constituency_id, is_park) # <10>

districts_utm <- st_transform(districts, 32645) |> st_make_valid()
missing_land <- st_difference(st_union(districts_utm), st_union(final_map_utm)) |> st_cast("POLYGON")
missing_land <- missing_land[as.numeric(st_area(missing_land)) > 1e6] # <11>
final_district <- nepal_utm$district[match(final_map_utm$constituency_id, nepal_utm$constituency_id)]
added_to <- character(length(missing_land))
for (p in seq_along(missing_land)) {
  touching <- st_intersects(missing_land[p], districts_utm)[[1]]
  in_district <- districts_utm$DISTRICT[touching][which.max(vapply(touching, function(d) {
    sum(as.numeric(st_area(st_intersection(st_geometry(districts_utm)[d], missing_land[p]))))
  }, numeric(1)))]
  next_to <- st_intersects(st_buffer(missing_land[p], 1), final_map_utm)[[1]]
  next_to <- next_to[!final_map_utm$is_park[next_to] & final_district[next_to] %in% in_district]
  shared <- vapply(next_to, function(j) {
    sum(as.numeric(st_length(st_intersection(st_boundary(missing_land[p]),
                                             st_buffer(st_geometry(final_map_utm)[j], 1)))))
  }, numeric(1))
  j <- next_to[which.max(shared)] # <12>
  st_geometry(final_map_utm)[j] <- st_union(st_geometry(final_map_utm)[j], missing_land[p])
  added_to[p] <- final_map_utm$constituency_id[j]
}

final_map <- st_transform(final_map_utm, 4326) # <13>
n_shapes_svg <- nrow(nepal_sf)
stopifnot(nrow(final_map) == n_shapes_svg) # <14>
```

1.  Work in metres: Nepal falls mostly in UTM zone 45N (EPSG:32645), which keeps the areas accurate.
2.  Wards numbered 1 to 33 are regular wards; 44 to 99 are park and other non-ward areas.
3.  A ward may only go to a constituency of its own district, and a regular ward may not go to a park shape.
4.  Each ward goes to the shape that covers most of its area. `share` records how much that was, which flags the wards near a border.
5.  A few small wards have no allowed shape over them (they lie under a park, or under the drawing of a neighbouring district); they go to the nearest constituency of their own district.
6.  Merge the wards that share a shape into one polygon. Each piece of a national park or reserve stays its own row (`is_park`), as the map draws it: Khaptad, for example, is four rows, one each in Achham, Bajhang, Bajura and Doti.
7.  Every shape should come out as one polygon, as on the map. Where wards form an island cut off from the rest of their shape (for example inhabited wards inside a park), the island moves to the neighbour it shares the longest border with, as the map draws it. Repeat until nothing moves.
8.  Grow the shape by 1 m first, so that pieces separated only by the ward layer’s hairline gaps count as one.
9.  Prefer a park, or a constituency of the same district, as the new home.
10. The same rows, order and columns as the georeferenced SVG layer (`nepal_svg_rough.geojson`): only the boundaries change.
11. Land in the official district layer that no ward covers. Ignoring crumbs under 1 km², this is the Kalapani area.
12. Each missing piece takes its district from the district layer and joins the constituency of that district (never a park) it shares the longest border with.
13. Back to WGS84 (longitude and latitude) for the GeoJSON export.
14. One feature for every path on the scraped map: every constituency piece and every park piece got at least one ward.

``` r
knitr::kable(data.frame(
  `Area (km²)` = round(as.numeric(st_area(missing_land)) / 1e6, 1),
  `Added to` = added_to,
  check.names = FALSE
))
```

| Area (km²) | Added to   |
|-----------:|:-----------|
|      358.8 | darchula-1 |

Table 2: Land in the district layer that the ward layer leaves out, and where it was added.

Last, the result is made into a clean coverage of the national outline ([Section 5.1](#sec-coverage)). The official ward layer is not a perfect tiling either: it has about a thousand hairline gaps between neighbouring wards (a few square metres each, about 0.03 km² in all), a few dozen small overlaps, and an outer edge that differs from the national outline by slivers along the border.

``` r
final_map <- clean_coverage(final_map)
```

``` r
# Create interactive map. The widget embeds every vertex in the page, so map a
# simplified copy (200 m tolerance). The exported GeoJSON below stays full resolution.
final_map_utm <- st_transform(final_map, 32645)
final_map_preview <- final_map_utm |>
  sf::st_simplify(preserveTopology = TRUE, dTolerance = 200) |>
  st_transform(4326)

mapview::mapview(final_map_preview, map.types = "Esri.WorldGrayCanvas")
```

The final map and a ward-to-constituency lookup table are saved. The final map has the same rows as the georeferenced one; only the boundaries change. The lookup is the real product: any ward-level data (population, results by polling area) can be joined to it.

``` r
final_map <- write_coverage(final_map, output_geojson_path)
stopifnot(nrow(final_map) == nrow(rough_map), all(final_map$shape_id == rough_map$shape_id),
          all(final_map$constituency_id == rough_map$constituency_id)) # same rows as the rough map

final_map_utm <- st_transform(final_map, 32645)

wards_utm |>
  st_drop_geometry() |>
  transmute(DISTRICT, GaPa_NaPa, Type_GN, NEW_WARD_N, DDGNWW, shape_id, constituency_id,
            area_share = round(share, 3)) |>
  write.csv(ward_lookup_path, row.names = FALSE)

message("Reconstruction Complete! Saved to: ", output_geojson_path)
```

## 7 Checking the Result

How good is it? An independent constituency layer, [Akash Adhikari’s](https://github.com/akashadhikari/eon_election_analysis) (cleaned copy in `data/`), gives something to compare against. Neither is official, so where they disagree, the [Constituency Delimitation Commission’s](https://election.gov.np/) ward lists would decide.

``` r
reference <- st_read(reference_path, quiet = TRUE) |> st_transform(32645)
slug_spelling <- setNames(names(district_spelling), district_spelling)
reference$constituency_id <- ifelse(
  reference$CON == 0, NA,
  paste0(coalesce(slug_spelling[reference$DISTRICT], tolower(reference$DISTRICT)), "-", reference$CON)
)

ref_of_ward <- st_join(st_point_on_surface(select(wards_utm, ward_row)), # <1>
                       select(reference, reference_id = constituency_id)) |>
  st_drop_geometry() |>
  distinct(ward_row, .keep_all = TRUE)
wards_utm$reference_id <- ref_of_ward$reference_id[match(wards_utm$ward_row, ref_of_ward$ward_row)]

compared <- filter(wards_utm, regular_ward, !is.na(reference_id)) # <2>
disagree <- filter(compared, constituency_id != reference_id)

in_both <- intersect(reference$constituency_id, final_map_utm$constituency_id)
iou <- vapply(in_both, function(id) { # <3>
  a <- st_geometry(reference)[match(id, reference$constituency_id)]
  b <- st_union(st_geometry(final_map_utm)[final_map_utm$constituency_id == id])
  shared <- as.numeric(st_area(st_intersection(a, b)))
  shared / (as.numeric(st_area(a)) + as.numeric(st_area(b)) - shared)
}, numeric(1))
```

1.  Look up each ward’s constituency in the reference layer, at a point inside the ward.
2.  Compare regular wards only; the reference lumps all parks into one feature.
3.  Intersection over union: 1 means the two shapes are identical, 0 that they do not overlap.

``` r
knitr::kable(data.frame(
  Measure = c("Regular wards compared", "Wards in the same constituency",
              "Wards in a different constituency", "…of which near a border (under 80% in one shape)",
              "Constituencies identical (IoU > 0.999)", "Median IoU", "Lowest IoU"),
  Value = c(format(nrow(compared), big.mark = ","),
            sprintf("%.2f%%", 100 * (1 - nrow(disagree) / nrow(compared))),
            sprintf("%d (%.0f km²)", nrow(disagree), sum(disagree$Area_SQKM)),
            sum(disagree$share < 0.8),
            sprintf("%d of %d", sum(iou > 0.999), length(iou)),
            sprintf("%.3f", median(iou)),
            sprintf("%.3f (%s)", min(iou), names(iou)[which.min(iou)]))
))
```

| Measure                                          | Value             |
|:-------------------------------------------------|:------------------|
| Regular wards compared                           | 6,757             |
| Wards in the same constituency                   | 99.42%            |
| Wards in a different constituency                | 39 (272 km²)      |
| …of which near a border (under 80% in one shape) | 28                |
| Constituencies identical (IoU \> 0.999)          | 117 of 165        |
| Median IoU                                       | 1.000             |
| Lowest IoU                                       | 0.715 (kailali-1) |

Table 3: Agreement with the independent constituency layer.

``` r
disagree |>
  st_drop_geometry() |>
  group_by(`This post` = constituency_id, `Reference` = reference_id) |>
  summarise(Wards = n(), `Area (km²)` = round(sum(Area_SQKM), 1),
            Municipalities = paste(sort(unique(GaPa_NaPa)), collapse = ", "), .groups = "drop") |>
  arrange(desc(`Area (km²)`)) |>
  knitr::kable()
```

| This post                    | Reference   | Wards | Area (km²) | Municipalities   |
|:-----------------------------|:------------|------:|-----------:|:-----------------|
| shey-phoksundo-national-park | dolpa-1     |     9 |      123.1 | Shey Phoksundo   |
| kailali-2                    | kailali-1   |     6 |       53.1 | Janaki, Joshipur |
| kailali-1                    | kailali-3   |     2 |       28.0 | Bhajani          |
| kailali-4                    | kailali-3   |     1 |       17.7 | Kailari          |
| kailali-5                    | kailali-4   |     1 |       11.9 | Godawari         |
| bardiya-1                    | bardiya-2   |     1 |        8.5 | Madhuwan         |
| sarlahi-1                    | sarlahi-3   |     1 |        6.4 | Hariwan          |
| kaski-1                      | kaski-2     |     1 |        5.1 | Pokhara Lekhnath |
| sarlahi-2                    | sarlahi-3   |     2 |        3.8 | Chakraghatta     |
| banke-2                      | banke-3     |     1 |        3.6 | Nepalgunj        |
| kaski-2                      | kaski-3     |     2 |        2.2 | Pokhara Lekhnath |
| siraha-2                     | siraha-1    |     1 |        2.1 | Nawarajpur       |
| morang-6                     | morang-4    |     1 |        1.5 | Biratnagar       |
| morang-6                     | morang-5    |     1 |        1.5 | Biratnagar       |
| morang-4                     | morang-6    |     1 |        1.2 | Biratnagar       |
| parsa-2                      | parsa-1     |     3 |        0.8 | Birgunj          |
| kaski-3                      | kaski-2     |     1 |        0.5 | Pokhara Lekhnath |
| kathmandu-8                  | kathmandu-9 |     1 |        0.4 | Nagarjun         |
| dhanusa-4                    | dhanusa-3   |     1 |        0.2 | Janakpur         |
| kathmandu-7                  | kathmandu-8 |     1 |        0.2 | Kathmandu        |
| lalitpur-2                   | lalitpur-3  |     1 |        0.2 | Lalitpur         |

Table 4: Where the two layers disagree, grouped by constituency pair (largest first).

The two layers agree exactly on most constituencies. The largest disagreement is the nine wards of Shey Phoksundo rural municipality that lie inside the drawn Shey Phoksundo National Park: they vote in Dolpa 1, but keeping them there would leave Dolpa 1 as islands, so they follow the map into the park (the lookup table flags them with an `area_share` of 0). Every other disagreement is between two constituencies of the same district: a few wards per pair, most of them in Kailali, and single wards in the cities (Pokhara, Biratnagar, Birgunj, Kathmandu). Some sit on a border where the coarse SVG is ambiguous (flagged by their low `area_share` in the lookup table); the rest the ekantipur map and the reference really assign differently, which only the official ward lists can settle.

``` r
# Wards where the two layers disagree, over this post's constituencies
mapview::mapview(st_transform(final_map_preview, 4326), alpha.regions = 0.1, legend = FALSE,
                 map.types = "Esri.WorldGrayCanvas") +
  mapview::mapview(st_transform(disagree, 4326), zcol = "constituency_id", legend = FALSE,
                   layer.name = "Disagreeing wards")
```

> **TIP:**
>
> - [nepal-constituency.gpkg](./data/nepal-constituency.gpkg): the independent constituency layer, cleaned (recommended)
> - [nepal_electoral_map.geojson](./output/nepal_electoral_map.geojson): this post’s constituencies, rebuilt from wards
> - [nepal_ward_constituency.csv](./output/nepal_ward_constituency.csv): every ward and its constituency
> - [nepal_svg_rough.geojson](./output/nepal_svg_rough.geojson): the georeferenced SVG shapes
> - [nepal_electoral_map.svg](./output/nepal_electoral_map.svg): the scraped map

## Citation

BibTeX citation:

``` quarto-appendix-bibtex
@online{bhandari2026,
  author = {Bhandari, Pukar},
  title = {Nepal {Electoral} {Constituency} {GeoJSON}},
  date = {2026-01-18},
  url = {https://ar-puuk.github.io/posts/nepal-election-geojson/},
  langid = {en-US}
}
```

For attribution, please cite this work as:

Bhandari, Pukar. 2026. “Nepal Electoral Constituency GeoJSON.” January 18. <https://ar-puuk.github.io/posts/nepal-election-geojson/>.
