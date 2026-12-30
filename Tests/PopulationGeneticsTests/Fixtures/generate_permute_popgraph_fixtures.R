#!/usr/bin/env Rscript
# Generates permute_popgraph_fixtures.json for PermutePopgraphTests: gstudio's permute_popgraph() with the RNG seed
# pinned, on the arapat and cornus genotypes whose to_mv()/popgraph() are already checked against Swift in
# PopulationGraphTests. The bootstrap needs 4 individuals in every stratum, so arapat's smaller sites are left out.
#
# `constant` is popgraph() on a small matrix with a rotated variable that is constant within every group, which
# gstudio >= 1.16 drops: V1 separates the groups exactly and is uncorrelated with the other variables.
#
#   Rscript generate_permute_popgraph_fixtures.R Tests/PopulationGeneticsTests/Fixtures
# Needs gstudio (>= 1.17.0), igraph and jsonlite.

suppressPackageStartupMessages({
  library(igraph)
  library(jsonlite)
  library(gstudio)
})
stopifnot(packageVersion("gstudio") >= "1.17.0")

fixture_dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(fixture_dir)) stop("pass the output Fixtures dir as arg 1")

edge_table <- function(g) {
  el <- igraph::as_edgelist(g, names = TRUE)
  data.frame(from = el[, 1], to = el[, 2], weight = igraph::E(g)$weight, stringsAsFactors = FALSE)
}

result <- list()
for (spec in list(list(name = "cornus", nboot = 80, seed = 8081), list(name = "arapat", nboot = 40, seed = 8082))) {
  dataset <- get(data(list = spec$name, package = "gstudio"))
  n <- table(as.character(dataset$Population))
  dropped <- names(n)[n < 4]
  # to_mv() on every individual, then the rows: the columns stay those Swift builds from the whole file.
  keep <- !(as.character(dataset$Population) %in% dropped)
  mv <- to_mv(dataset)[keep, , drop = FALSE]
  groups <- as.character(dataset$Population)[keep]
  set.seed(spec$seed)
  boot <- suppressMessages(permute_popgraph(mv, groups, nboot = spec$nboot))
  result[[spec$name]] <- list(nboot = spec$nboot, seed = spec$seed, dropped = I(dropped),
                              rows = cbind(edge_table(boot), probability = E(boot)$probability))
}

groups <- rep(LETTERS[1:6], each = 8)
set.seed(5)
effects <- residuals(lm(matrix(rnorm(6 * 5), 6, 5) ~ c(1:6)))      # group effects unrelated to V1's
x <- cbind(rep(1:6, each = 8) * 10,
           effects[match(groups, LETTERS), ] + apply(matrix(rnorm(48 * 5, sd = 0.7), 48, 5), 2, function(v) v - ave(v, groups)))
g <- suppressWarnings(popgraph(x, groups))
stopifnot(attr(g, "design")$constant_within == 1)
result$constant <- list(groups = groups, x = lapply(seq_len(nrow(x)), function(i) x[i, ]), edges = edge_table(g),
                        sizes = as.numeric(V(g)$size))

write_json(result, file.path(fixture_dir, "permute_popgraph_fixtures.json"), auto_unbox = TRUE, digits = 17,
           pretty = TRUE)
cat("wrote permute_popgraph_fixtures.json to", fixture_dir, "\n")
