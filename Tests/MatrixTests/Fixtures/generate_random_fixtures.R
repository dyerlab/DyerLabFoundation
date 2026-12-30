#!/usr/bin/env Rscript
# Generates random_fixtures.json for RandomVariateTests: base R's random variates with the seed pinned. The binomial
# cases cover inversion (n p < 30), BTPE's direct and squeeze steps (large n), and p > 1/2; the weights include ties
# and zeros.
#
#   Rscript generate_random_fixtures.R Tests/MatrixTests/Fixtures

suppressPackageStartupMessages(library(jsonlite))
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")
seed <- 20261230
draw <- function(expr) { set.seed(seed); expr }

binomial <- lapply(list(c(10, 0.3), c(200, 0.05), c(200, 0.4), c(200, 0.97), c(2000, 0.02), c(5000, 0.5),
                        c(100000, 0.31), c(1e6, 0.8), c(7, 0), c(7, 1)), function(z)
  list(size = z[1], p = z[2], draws = I(draw(rbinom(if (z[1] > 1000) 2000 else 300, z[1], z[2])))))
weights <- list(c(0.2, 0.5, 0.3), c(1, 1, 1, 1), c(0, 3, 0, 1, 1), c(0.1, 0.1, 0.2, 0.05, 0.05, 0.3, 0.2), 1)
write_json(list(seed = seed,
                exponential = draw(rexp(500)),
                normal = draw(rnorm(500)),
                binomial = binomial,
                multinomial = lapply(weights, function(p) list(p = I(p), draws = I(draw(c(rmultinom(1, 250, p)))))),
                sample = lapply(weights, function(p) list(p = I(p), draws = I(draw(sample.int(length(p), 200, TRUE, p)) - 1L)))),
           file.path(dir, "random_fixtures.json"), auto_unbox = TRUE, digits = 17)
cat("wrote random_fixtures.json\n")
