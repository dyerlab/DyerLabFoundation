#!/usr/bin/env Rscript
# Generates symmetric_null_fixtures.json for SymmetricNullTests: gstudio's popgraph_null(), tune_Ne() and
# popgraph_diagnostics() on the arapat Peninsula populations with at least 8 individuals, and wf_frequencies() and
# wf_genotypes(). Seeds are pinned; Swift reproduces R's binomial and weighted draws, so every simulated data set,
# tuning step and replicate is checked against R.
#
#   Rscript generate_symmetric_null_fixtures.R Tests/PopulationGeneticsTests/Fixtures
# Needs gstudio (>= 1.17.0), igraph and jsonlite. Takes a few seconds.

suppressPackageStartupMessages({ library(gstudio); library(jsonlite); library(parallel) })
stopifnot(packageVersion("gstudio") >= "1.17.0")
invisible(Sys.setlocale("LC_COLLATE", "C"))
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")

data(arapat)
raw <- read.csv(file.path(dir, "arapat_genotypes.csv"), colClasses = "character")
x <- raw["Population"]
for (l in names(raw)[-(1:2)]) x[[l]] <- locus(raw[[l]], type = "separated")
at <- arapat[match(raw$ID, as.character(arapat$ID)), ]
stopifnot(!anyNA(at$ID))
keep <- as.character(at$Species) == "Peninsula"
n <- table(x$Population[keep])
keep <- keep & x$Population %in% names(n)[n >= 8]
rows <- which(keep) - 1
x <- x[keep, ]
rownames(x) <- NULL
lat <- tapply(at$Latitude[keep], x$Population, mean)
axis <- setNames(-as.vector(lat), names(lat))
K <- length(axis)
sizes <- setNames(round(9 + 12 * (rank(axis) - 1) / (K - 1)), names(axis))
D <- as.matrix(dist(cbind(axis, seq_len(K)^1.5 / 20)))
up <- outer(axis, axis, function(a, b) b > a)
stepping <- matrix(0, K, K, dimnames = list(names(axis), names(axis)))
o <- order(axis)
for (i in 1:(K - 1)) stepping[o[i], o[i + 1]] <- stepping[o[i + 1], o[i]] <- 0.05
diag(stepping) <- 1 - rowSums(stepping)

summarise <- function(z, seed, nsim, ngen) list(
  seed = seed, nsim = nsim, ngen = ngen, observed = as.list(z$observed), null = as.list(z$null),
  cutoff = z$cutoff[["all"]], connected = z$cutoff[["connected"]], pDeltaR2 = z$p.value[["dR2"]],
  pSourceSink = z$p.value[["r_S"]], falsePositives = z$fpr_rule, structure = as.list(z$structure),
  hsObserved = z$strata$hs_observed, hsNull = z$strata$hs_null, m = z$tuning[["m"]], scale = z$tuning[["scale"]],
  target = z$tuning[["gst_target"]])
jobs <- list(
  kernel = function() { set.seed(1); summarise(suppressWarnings(popgraph_null(x, axis = axis, Ne = 15, nsim = 30, ngen = 30, pilot = 4)), 1, 30, 30) },
  sizes = function() { set.seed(2); summarise(suppressWarnings(popgraph_null(x, axis = axis, Ne = sizes, nsim = 12, ngen = 30, pilot = 4,
    distance = D, forward = up, kernel_distance = D)), 2, 12, 30) },
  migration = function() { set.seed(3); summarise(suppressWarnings(popgraph_null(x, axis = axis, nsim = 12, ngen = 30,
    migration = stepping)), 3, 12, 30) },
  gradient = function() { set.seed(4); tune_Ne(x, axis = axis, mean_Ne = 15, ngen = 30, replicates = 10, pilot = 4, grid = c(0, 0.75, 1.5)) },
  site = function() { set.seed(5); tune_Ne(x, axis = axis, profile = "site", bounds = c(5, 500), mean_Ne = 15, ngen = 30, replicates = 10, pilot = 4,
    iterations = 4) })
done <- mclapply(jobs, function(f) f(), mc.cores = 5)
tuned <- function(z, seed) list(seed = seed, Ne = I(unname(z$Ne)), m = z$m, hsNull = z$strata$hs_null,
  slopeObserved = z$fit[["slope_obs"]], target = z$gst_target,
  slopes = z$history$slope_null, errors = z$history$rmse_rel, correlations = z$history$cor_hs, rates = z$history$m,
  gst = z$history$gst)

set.seed(6)
P <- wf_frequencies(list(A = c(a = 0.5, b = 0.3, c = 0.2), B = c(x = 0.9, y = 0.1)), stepping, Ne = 50, ngen = 25)
g <- wf_genotypes(P, n = 12)
dg <- popgraph_diagnostics(x)
write_json(list(
  rows = rows, populations = names(axis), axis = unname(axis), sizes = unname(sizes), distance = lapply(1:K, function(i) unname(D[i, ])),
  stepping = lapply(1:K, function(i) unname(stepping[i, ])),
  kernel = done$kernel, perStratum = done$sizes, migration = done$migration,
  gradient = tuned(done$gradient, 4), site = tuned(done$site, 5),
  wrightFisher = list(seed = 6, A = lapply(1:K, function(i) unname(P$A[i, ])), B = lapply(1:K, function(i) unname(P$B[i, ])),
                      genotypes = as.character(unclass(g$A)), strata = g$Population),
  diagnostics = list(strata = dg$strata, design = as.list(dg$design), graph = as.list(dg$graph),
                     falconer = as.list(dg$falconer), status = dg$checks$status)),
  file.path(dir, "symmetric_null_fixtures.json"), auto_unbox = TRUE, digits = 17, na = "null", dataframe = "columns")
cat("wrote symmetric_null_fixtures.json\n")
