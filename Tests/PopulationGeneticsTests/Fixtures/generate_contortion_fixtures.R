#!/usr/bin/env Rscript
# Generates contortion_fixtures.json for EdgeContortionTests: gstudio's edge_contortion() in both modes, with a seeded
# bootstrap, and to_sf(what = "paths"), on the arapat populations with at least 4 individuals.
#
#   Rscript generate_contortion_fixtures.R Tests/PopulationGeneticsTests/Fixtures
# Needs gstudio (>= 1.17.0), igraph, sf and jsonlite.

suppressPackageStartupMessages({ library(gstudio); library(igraph); library(jsonlite) })
stopifnot(packageVersion("gstudio") >= "1.17.0")
invisible(Sys.setlocale("LC_COLLATE", "C"))
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")

data(arapat)
raw <- read.csv(file.path(dir, "arapat_genotypes.csv"), colClasses = "character")
x <- raw["Population"]
for (l in names(raw)[-(1:2)]) x[[l]] <- locus(raw[[l]], type = "separated")
keep <- x$Population %in% names(which(table(x$Population) >= 4))
x <- x[keep, ]
centre <- strata_coordinates(arapat[as.character(arapat$Population) %in% x$Population, ], stratum = "Population")
centre$Stratum <- as.character(centre$Stratum)

graph <- population_graph(x, stratum = "Population")
at <- match(V(graph)$name, centre$Stratum)
V(graph)$Longitude <- centre$Longitude[at]
V(graph)$Latitude <- centre$Latitude[at]

cases <- lapply(c("spatial", "graph"), function(mode) {
  set.seed(12)
  g <- edge_contortion(graph, mode = mode, x = x, nboot = 40, conf = 0.9)
  el <- as_edgelist(g)
  list(mode = mode, seed = 12, nboot = 40, conf = 0.9, from = el[, 1], to = el[, 2], contortion = E(g)$contortion,
       low = E(g)$contortion_low, high = E(g)$contortion_high, stretch = E(g)$stretch,
       line = if (mode == "spatial") I(unname(g$contortion_ibgd)) else I(numeric(0)))
})
paths <- to_sf(graph, what = "paths")
fit <- attr(paths, "ibgd")
paths <- sf::st_drop_geometry(paths)
write_json(list(cases = cases, nodes = centre$Stratum, longitude = centre$Longitude, latitude = centre$Latitude,
                paths = c(as.list(paths[c("from", "to", "steps", "cGD", "distance", "contortion")]), list(line = unname(fit))),
                design = unclass(attr(graph, "design"))[c("dims", "constant_within", "rank_within", "rank_between")]),
           file.path(dir, "contortion_fixtures.json"), auto_unbox = TRUE, digits = 17, na = "null")
cat("wrote contortion_fixtures.json\n")
