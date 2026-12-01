# Start and stop the Nepal ORS server that the local-openrouteservice post runs against.
#
# The post's setup chunk sources this file and calls ors_up(), so whenever the post's code
# actually runs (rendering the file directly, or no _freeze on a new machine) the server
# comes up by itself, and the last chunk calls ors_down() if this render started it.
# Site renders reuse _freeze and never get here.
#
# By hand, from the project root:
#   Rscript posts/local-openrouteservice/_ors/ors-server.R up
#   Rscript posts/local-openrouteservice/_ors/ors-server.R down
#
# First run on a new machine: downloads the Nepal map from Geofabrik (about 400 MB) and builds
# the routing graphs (a few minutes, about 4 GB of memory). Later starts take seconds.
# The map is Geofabrik's latest, so results can drift a little from the published ones.

ors_dir <- local({
  # This file's folder. When sourced (from the post's setup chunk, where knitr adds many
  # frames on top), source() keeps the path in its own frame as `ofile`: find that frame.
  # Only at the top level of Rscript does --file= name this file; inside a Quarto render it
  # names Quarto's own knitr script instead, so it is not used there.
  f <- NULL
  for (i in rev(seq_len(sys.nframe()))) {
    f <- tryCatch(sys.frame(i)$ofile, error = function(e) NULL)
    if (!is.null(f)) break
  }
  if (is.null(f) && sys.nframe() == 0L) {
    arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
    if (length(arg)) f <- sub("^--file=", "", arg[1])
  }
  if (is.null(f)) here::here("posts", "local-openrouteservice", "_ors") else dirname(normalizePath(f))
})

# Progress and problems go to stderr, so they show in the render output even though the
# post's setup chunk hides messages
ors_say <- function(...) cat("ORS: ", ..., "
", sep = "", file = stderr())

ors_url     <- "http://localhost:8080/ors/v2/health"
ors_map_url <- "https://download.geofabrik.de/asia/nepal-latest.osm.pbf"
ors_map     <- file.path(ors_dir, "ors-docker", "files", "nepal-latest.osm.pbf")
ors_name    <- "ors-post-nepal"   # container_name in docker-compose.yml

ors_is_ready <- function() {
  tryCatch(
    identical(jsonlite::fromJSON(ors_url)$status, "ready"),
    error = function(e) FALSE,
    warning = function(w) FALSE
  )
}

# Run docker quietly; returns the output lines, or NULL if docker failed
ors_docker <- function(...) {
  out <- suppressWarnings(tryCatch(
    system2("docker", c(...), stdout = TRUE, stderr = TRUE),
    error = function(e) structure(character(), status = 127L)
  ))
  if (!is.null(attr(out, "status")) && attr(out, "status") != 0) return(NULL)
  out
}

ors_compose <- function(...) {
  ors_docker("compose", "-f", shQuote(file.path(ors_dir, "docker-compose.yml")), ...)
}

# Make sure a Nepal ORS server answers on port 8080.
# Returns TRUE if this call started it (so the caller should stop it again), FALSE otherwise.
ors_up <- function(timeout_min = 45) {
  if (ors_is_ready()) return(FALSE)   # something is already serving: use it as it is

  if (is.null(ors_docker("info", "--format", "{{.ServerVersion}}"))) {
    ors_say("Docker is not running. Start Docker Desktop and render again.")
    return(FALSE)
  }

  # Port 8080 held by another container (for example a different region's ORS): leave it alone
  holder <- ors_docker("ps", "--filter", "publish=8080", "--format", "{{.Names}}")
  holder <- setdiff(holder, ors_name)
  if (length(holder)) {
    ors_say("port 8080 is used by the container '", holder[1], "'. Stop it and render again ",
            "(this post needs its own Nepal server on that port).")
    return(FALSE)
  }

  if (!file.exists(ors_map)) {
    ors_say("downloading the Nepal map (about 400 MB) from Geofabrik...")
    dir.create(dirname(ors_map), recursive = TRUE, showWarnings = FALSE)
    old <- options(timeout = 3600); on.exit(options(old), add = TRUE)
    tmp <- paste0(ors_map, ".part")
    ok <- tryCatch(utils::download.file(ors_map_url, tmp, mode = "wb", quiet = TRUE) == 0,
                   error = function(e) FALSE)
    if (!ok) {
      unlink(tmp)
      ors_say("the map download failed.")
      return(FALSE)
    }
    file.rename(tmp, ors_map)
  }

  ors_say("starting the Nepal server (the first start builds the graphs, which takes a few minutes)...")
  if (is.null(ors_compose("up", "-d"))) {
    ors_say("'docker compose up' failed.")
    return(FALSE)
  }

  deadline <- Sys.time() + timeout_min * 60
  while (Sys.time() < deadline) {
    if (ors_is_ready()) {
      ors_say("ready.")
      return(TRUE)
    }
    Sys.sleep(10)
  }
  ors_say("not ready after ", timeout_min, " minutes; check 'docker logs ", ors_name, "'.")
  TRUE   # it was started here, so let the caller stop it
}

ors_down <- function() {
  invisible(ors_compose("down"))
}

# Command line: Rscript ors-server.R up|down
if (!interactive() && sys.nframe() == 0L) {
  cmd <- commandArgs(TRUE)[1]
  if (identical(cmd, "up")) {
    ors_up()
    quit(status = if (ors_is_ready()) 0 else 1)
  } else if (identical(cmd, "down")) {
    ors_down()
  } else {
    cat("usage: Rscript ors-server.R up|down\n")
    quit(status = 2)
  }
}
