#!/usr/bin/env Rscript
# Generates assignment_fixtures.json for AssignmentTests and MatchProbabilityTests: gstudio's assignment_test(),
# exclusion_test() (RNG seed pinned, so the simulated residents are checked draw for draw), multilocus_assignment()
# and match_probability() on arapat_genotypes.csv, with Population as the stratum. The match profiles are two arapat
# individuals and one with an allele the reference lacks.
#
#   Rscript generate_assignment_fixtures.R Tests/PopulationGeneticsTests/Fixtures
# Needs gstudio (>= 1.17.0) and jsonlite.

suppressPackageStartupMessages({ library(gstudio); library(jsonlite) })
stopifnot(packageVersion("gstudio") >= "1.17.0")
invisible(Sys.setlocale("LC_COLLATE", "C"))
dir <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(dir)) stop("pass the output Fixtures dir as arg 1")

raw <- read.csv(file.path(dir, "arapat_genotypes.csv"), colClasses = "character")
loci <- names(raw)[-(1:2)]
x <- raw[c("Population", "ID")]
for (l in loci) x[[l]] <- locus(raw[[l]], type = "separated")

assign_case <- function(F, min_freq, loo) {
  a <- assignment_test(x, stratum = "Population", F = F, min_freq = min_freq, leave_one_out = loo)
  list(F = F, minFreq = min_freq, leaveOneOut = loo, assigned = a$Assigned, posterior = a$Posterior)
}
exclude_case <- function(F, min_freq, loo, nsim, seed) {
  set.seed(seed)
  e <- exclusion_test(x, stratum = "Population", nsim = nsim, F = F, min_freq = min_freq, leave_one_out = loo)
  list(F = F, minFreq = min_freq, leaveOneOut = loo, nsim = nsim, seed = seed, logLik = e$LogLik, p = e$p.value)
}

freqs <- frequencies(x, stratum = "Population")
multilocus <- lapply(c(1, 200), function(i) {
  m <- suppressWarnings(multilocus_assignment(x[i, ], freqs, F = 0.1, min_freq = 0.01))
  list(individual = i - 1, F = 0.1, minFreq = 0.01, strata = m$Stratum, logLik = m$LogLik, posterior = m$Posterior)
})
overall <- frequencies(x)
odd <- x[1, ]
odd$LTRS <- locus("01:77", type = "separated")
profiles <- list(x[1, ], x[200, ], odd)
match_case <- function(k, theta = 0, relationship = "unrelated", min_freq = 0) {
  m <- suppressWarnings(match_probability(profiles[[k]], overall, theta = theta, relationship = relationship,
                                          min_freq = min_freq))
  list(profile = k - 1, theta = theta, relationship = relationship, minFreq = min_freq,
       loci = I(m$Locus[-nrow(m)]), probability = m$Probability)
}
matches <- c(lapply(1:3, match_case), lapply(1:2, match_case, theta = 0.03),
             lapply(c("full-sib", "half-sib", "parent-child", "first-cousin"), function(r) match_case(2, 0, r)),
             list(match_case(3, min_freq = 0.007)))

write_json(list(assignment = list(assign_case(0, 0.01, TRUE), assign_case(0.2, 0.001, FALSE)),
                exclusion = list(exclude_case(0, 0.01, TRUE, 199, 7), exclude_case(0.25, 0.01, FALSE, 99, 8)),
                multilocus = multilocus, matches = matches),
           file.path(dir, "assignment_fixtures.json"), auto_unbox = TRUE, digits = 17, na = "null")
cat("wrote assignment_fixtures.json\n")
