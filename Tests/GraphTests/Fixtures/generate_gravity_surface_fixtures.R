#!/usr/bin/env Rscript
# Generates gravity_surface_fixtures.json for GravitySurfaceTests: gstudio's gravity_surface() on a small two-component
# graph placed by longitude and latitude, for both masks and interpolations and with clipping polygons.
#
#   Rscript generate_gravity_surface_fixtures.R Tests/GraphTests/Fixtures
# Needs gstudio (>= 1.17.0), igraph, sf, ggplot2 and jsonlite.

suppressPackageStartupMessages({ library(gstudio); library(igraph); library(jsonlite); library(sf) })
stopifnot(packageVersion("gstudio") >= "1.17.0")
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")

from <- c("a", "a", "b", "c", "c", "e", "f", "f"); to <- c("b", "c", "c", "d", "e", "d", "g", "h")
w <- c(3.1, 4.4, 2.7, 5.2, 6.3, 3.9, 2.2, 4.8)
g <- graph_from_data_frame(data.frame(from, to, weight = w), directed = FALSE)
class(g) <- c("popgraph", class(g))
lon <- c(a = -112.4, b = -111.9, c = -111.2, d = -110.6, e = -111.0, f = -110.9, g = -109.8, h = -110.1)
lat <- c(a = 28.1, b = 27.2, c = 27.6, d = 26.3, e = 25.9, f = 27.1, g = 26.8, h = 27.9)
V(g)$Longitude <- lon[V(g)$name]; V(g)$Latitude <- lat[V(g)$name]; V(g)$size <- 10
ring <- function(x, y) cbind(c(x, x[1]), c(y, y[1]))
square <- list(ring(c(-112.6, -110.7, -110.7, -112.6), c(26.5, 26.5, 28.3, 28.3)),
               ring(c(-111.8, -111.4, -111.4, -111.8), c(27.3, 27.3, 27.7, 27.7)))
triangle <- list(ring(c(-110.5, -109.5, -110), c(26.5, 26.5, 28.2)))
clip <- st_sfc(st_polygon(square), st_polygon(triangle), crs = 4326)
field <- gravity_field(g, gamma = 0.5)
case <- function(...) {
  s <- gravity_surface(field, grid_n = 24, ...)
  list(x = sort(unique(s$x)), y = sort(unique(s$y)), component = s$component, S = s$S)
}
write_json(list(from = from, to = to, weight = w, nodes = V(g)$name, longitude = unname(lon[V(g)$name]),
                latitude = unname(lat[V(g)$name]),
                clip = lapply(list(square, triangle), function(p) lapply(p, function(r) lapply(seq_len(nrow(r)), function(i) r[i, ]))),
                hull = case(), nodesMask = case(mask = "nodes", mask_dist = 0.5), voronoi = case(surface = "voronoi"),
                clipped = case(clip = clip)),
           file.path(dir, "gravity_surface_fixtures.json"), auto_unbox = TRUE, digits = 17, na = "null")
cat("wrote gravity_surface_fixtures.json\n")
