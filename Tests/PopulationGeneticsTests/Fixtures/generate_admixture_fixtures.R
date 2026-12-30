#!/usr/bin/env Rscript
# Generates admixture_fixtures.json for AdmixtureTests: gstudio's genetic_admixture() on arapat_genotypes.csv. The
# seed is pinned, so EM's random starts, and every start's final log-likelihood, are checked against R. The Gibbs
# sampler's gamma variates aren't R's, so its chains are compared with eight of R's: the posterior has several modes
# (R's own chains differ by up to 0.55 in root-mean-square ancestry), and a chain stays near the one it finds.
#
#   Rscript generate_admixture_fixtures.R Tests/PopulationGeneticsTests/Fixtures
# Needs gstudio (>= 1.17.0) and jsonlite.

suppressPackageStartupMessages({ library(gstudio); library(jsonlite) })
stopifnot(packageVersion("gstudio") >= "1.17.0")
invisible(Sys.setlocale("LC_COLLATE", "C"))
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")

raw <- read.csv(file.path(dir, "arapat_genotypes.csv"), colClasses = "character")
x <- raw["Population"]
for (l in names(raw)[-(1:2)]) x[[l]] <- locus(raw[[l]], type = "separated")
rows <- function(m) lapply(seq_len(nrow(m)), function(i) unname(unlist(m[i, ])))

em <- lapply(2:3, function(K) {
  set.seed(40 + K)
  a <- genetic_admixture(x, K = K, nstart = 4)
  f <- attr(a, "frequencies")
  f <- f[order(f$Cluster), ]
  list(K = K, seed = 40 + K, q = rows(a), loglik = attr(a, "loglik"), starts = attr(a, "starts"),
       iterations = attr(a, "iterations"), loci = f$Locus, alleles = f$Allele, frequencies = f$Frequency)
})
gibbs <- lapply(1:8, function(seed) {
  set.seed(seed)
  g <- genetic_admixture(x, K = 3, mode = "Gibbs", burnin = 300, iter = 700)
  list(q = rows(g), alpha = attr(g, "alpha"), lnPD = attr(g, "lnPD"))
})
write_json(list(em = em, gibbs = gibbs),
           file.path(dir, "admixture_fixtures.json"), auto_unbox = TRUE, digits = 17, na = "null")
cat("wrote admixture_fixtures.json\n")
