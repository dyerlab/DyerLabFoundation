#!/usr/bin/env Rscript
# Generates simulation_fixtures.json for PopulationSimulationTests: gstudio's simulate_pop(engine = "matrix") with
# seeded draws, for each mating rule, migration model and mutation process, with censuses, an early stop and
# extinctions. Swift compares every genotype.
#
#   Rscript generate_simulation_fixtures.R Tests/PopulationGeneticsTests/Fixtures
# Needs gstudio (>= 1.17.0) and jsonlite.

suppressPackageStartupMessages({ library(gstudio); library(jsonlite) })
stopifnot(packageVersion("gstudio") >= "1.17.0")
invisible(Sys.setlocale("LC_COLLATE", "C"))
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")

pops <- c("A", "B", "C", "D")
M <- matrix(c(.8, .1, .1, 0,  .2, .7, 0, .1,  0, .3, .5, .2,  .05, .05, .1, .8), 4, byrow = TRUE, dimnames = list(pops, pops))
away <- matrix(c(1, 0, 0, 0,  .5, .5, 0, 0,  .4, .4, .2, 0,  .3, .3, .3, .1), 4, byrow = TRUE, dimnames = list(pops, pops))
set.seed(100)
start <- function(n) {
  x <- data.frame(Population = rep(pops, n), stringsAsFactors = FALSE)
  N <- nrow(x)
  # alleles sorted within genotypes, as locus() writes them one at a time
  draw <- function(a) {
    first <- sample(a, N, TRUE); second <- sample(a, N, TRUE)
    locus(paste(pmin(first, second), pmax(first, second), sep = ":"), type = "separated")
  }
  x$MS1 <- draw(c("098", "100", "102")); x$MS2 <- draw(c("3", "5", "7", "9")); x$SNP <- draw(c("C", "T"))
  x
}
genotypes <- function(x) lapply(x[c("MS1", "MS2", "SNP")], function(g) as.character(unclass(g)))
big <- start(c(9, 14, 11, 8)); small <- start(c(6, 3, 2, 1))
run <- function(name, seed, x, ngen, ...) {
  set.seed(seed)
  out <- simulate_pop(x, ngen = ngen, engine = "matrix", verbose = FALSE, ...)
  list(name = name, seed = seed, start = genotypes(x), startStrata = x$Population, ngen = ngen,
       end = genotypes(out), endStrata = out$Population, nextDraw = runif(1),
       census = I(as.integer(names(attr(out, "census")))), stoppedAt = attr(out, "stopped_at"))
}
events <- list(migration_event(M, 1, 3), migration_event(away, 5, 6))
cases <- list(
  run("individual", 1, big, 8, mating = "wright_fisher", selfing_rate = 0.3, migration = events,
      mutation = mutation_model(0.03, "smm")),
  run("parental", 2, big, 6, mating = "wright_fisher", migration = migration_event(M), migration_model = "parental",
      mutation = mutation_model(0.05, "kam", k = 6)),
  run("equalFamily", 3, big, 6, mating = "equal_family", migration = migration_event(M), selfing_rate = 0.1),
  run("infinite", 4, big, 1, mating = "equal_family", mutation = mutation_model(0.1, "iam")),
  run("extinction", 5, small, 12, mating = "wright_fisher", migration = migration_event(away)),
  run("census", 6, big, 10, mating = "wright_fisher", census_interval = 3, on_census = function(x, g) runif(1),
      stop_when = function(x, g) g >= 6),
  run("lastCensus", 7, big, 5, mating = "equal_family", census_interval = 2, on_census = function(x, g) g))
write_json(list(strata = pops, M = lapply(1:4, function(i) unname(M[i, ])), away = lapply(1:4, function(i) unname(away[i, ])),
                cases = cases), file.path(dir, "simulation_fixtures.json"), auto_unbox = TRUE, digits = 17, null = "null")
cat("wrote simulation_fixtures.json\n")
