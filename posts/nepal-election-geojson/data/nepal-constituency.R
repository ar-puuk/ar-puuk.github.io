# Builds nepal-constituency.gpkg from the source GeoJSON (see README.md for what and why).
# Run from the project root:  Rscript posts/nepal-election-geojson/data/nepal-constituency.R

suppressMessages(library(sf))

src_url <- paste0(
  "https://raw.githubusercontent.com/akashadhikari/eon_election_analysis/main/data/",
  "Nepal%20Election%20Constituencies%20(FINAL).geojson"
)
out <- here::here("posts", "nepal-election-geojson", "data", "nepal-constituency.gpkg")

tmp <- tempfile(fileext = ".geojson")
download.file(src_url, tmp, mode = "wb", quiet = TRUE)
x <- st_read(tmp, quiet = TRUE)
stopifnot(st_crs(x) == st_crs(4326))

# All geometry work is planar (GEOS) on the lon/lat coordinates, the way the source was drawn.
# Working without a CRS keeps sf from switching to spherical or ellipsoidal maths.
g <- st_set_crs(st_geometry(x), NA)

polys_only <- function(g) {
  if (!all(st_geometry_type(g) %in% c("POLYGON", "MULTIPOLYGON"))) g <- st_collection_extract(g, "POLYGON")
  st_cast(st_union(g), "MULTIPOLYGON")
}
holes_of <- function(g) {
  # interior rings of a (multi)polygon, as polygons
  rings <- unlist(lapply(st_cast(st_sfc(g), "POLYGON"), function(p) p[-1]), recursive = FALSE)
  st_sfc(lapply(rings, function(r) st_polygon(list(r))))
}

# 1. Repair the self-intersecting rings
g <- st_make_valid(g)
g <- st_sfc(lapply(seq_along(g), function(i) polys_only(g[i])[[1]]))

# 2. Overlaps: ground claimed by two constituencies stays with the first in source order
#    and is cut out of the later one
for (i in seq_along(g)[-1]) {
  prev <- st_intersects(g[i], g[seq_len(i - 1)])[[1]]
  if (!length(prev)) next
  g[i] <- polys_only(st_difference(g[i], st_union(g[prev])))
}

# 3. Gaps: holes in the union of all constituencies that no constituency covers. Each gap
#    goes to the neighbour it shares the longest border with. Merging leaves a few hairline
#    slivers from floating-point rounding, so repeat while that keeps closing gaps. A plain
#    merge cannot close the last few needles (thinner than a millimetre), so in later passes
#    each gap is first widened by 1e-8 degrees (about 1 mm) and the neighbour takes it minus
#    whatever belongs to the other constituencies.
fill_gaps <- function(g, widen = 0) {
  gaps <- holes_of(st_union(g)[[1]])
  for (k in seq_along(gaps)) {
    nb <- st_intersects(gaps[k], g)[[1]]
    if (!length(nb)) next
    shared <- vapply(nb, function(j) {
      b <- st_intersection(st_boundary(gaps[k]), g[j])
      if (length(b)) sum(st_length(b)) else 0
    }, numeric(1))
    j <- nb[which.max(shared)]
    add <- gaps[k]
    if (widen > 0) {
      add <- st_buffer(add, widen)
      others <- setdiff(st_intersects(add, g)[[1]], j)
      if (length(others)) add <- st_difference(add, st_union(g[others]))
    }
    g[j] <- polys_only(st_union(g[j], add))
  }
  g
}
n_gaps <- function(g) length(holes_of(st_union(g)[[1]]))
for (pass in 1:10) {
  before <- n_gaps(g)
  if (!before) break
  message("gap pass ", pass, ": ", before, " gaps")
  g <- fill_gaps(g, widen = if (pass > 2) 1e-8 else 0)
}
stopifnot(n_gaps(g) == 0)

# Recompute the source's size fields from the cleaned shapes, in the same planar degree units
x$Shape_Leng <- as.numeric(st_length(st_boundary(g)))
x$Shape_Area <- as.numeric(st_area(g))

st_geometry(x) <- st_set_crs(g, 4326)
st_write(x, out, layer = "nepal-constituency", delete_dsn = TRUE, quiet = TRUE)
