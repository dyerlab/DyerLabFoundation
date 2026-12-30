# Generates hwe_fixtures.json for HardyWeinbergTests.
#
# gstudio's hwe.test() (1.17) on arapat_genotypes.csv, over the whole sample and within each Population, by both
# methods. Chi-square: the statistic against Hardy-Weinberg proportions, its degrees of freedom l(l - 1)/2, the
# upper-tail P and whether the continuity correction (max(|O - E| - 1/2, 0), used when any expected count is under 5)
# was applied. Exact: the P, with set.seed(seed) before each test, so the Monte Carlo ones (three or more alleles)
# check the permutations draw for draw. Loci with no genotypes or a single allele are NA in R and left out here, as
# HardyWeinbergAnalysis has no test for them. `rare` is the example in ?hwe.test: a locus in equilibrium with one copy
# of a rare allele, which the correction used to push to P = 6e-22.
#
# It also records pchisq(x, df, lower.tail = FALSE) and binom.test(k, n, p, alternative = "greater") over a grid, for
# Matrix's chiSquareUpperTail and binomialUpperTail.
#
# Run from this directory:  Rscript generate_hwe_fixtures.R
# Needs gstudio (>= 1.17.0) and jsonlite.

suppressPackageStartupMessages({
  library(gstudio)
  library(jsonlite)
})
stopifnot(packageVersion("gstudio") >= "1.17.0")
invisible(Sys.setlocale("LC_COLLATE", "C"))   # genotype labels in the order Swift sorts them

raw <- read.csv("arapat_genotypes.csv", colClasses = "character")
loci <- names(raw)[3:ncol(raw)]
df <- data.frame(Population = raw$Population, stringsAsFactors = FALSE)
for (l in loci) df[[l]] <- locus(raw[[l]], type = "separated")

one <- function(x, locus, B, seed = 1) {
  if (all(is.na(x))) return(NULL)
  chisq <- hwe.test(x, method = "chisq", suppress_warnings = TRUE)
  if (is.na(chisq$p.value)) return(NULL)
  set.seed(seed)
  exact <- hwe.test(x, B = B, suppress_warnings = TRUE)
  list(locus = locus, statistic = unname(chisq$statistic), df = unname(chisq$parameter), p = chisq$p.value,
       corrected = grepl("continuity", chisq$method),
       exact = exact$p.value, permuted = grepl("Monte Carlo", exact$method), B = B, seed = seed)
}
overall <- Filter(Negate(is.null), lapply(loci, function(l) one(df[[l]], l, B = 2000)))
strata <- list()
for (p in unique(df$Population)) for (l in loci) {
  r <- one(df[[l]][df$Population == p], l, B = 199)
  if (!is.null(r)) strata[[length(strata) + 1]] <- c(list(stratum = p), r)
}
rare <- c(list(genotypes = rep(c("A:A", "A:B", "B:B", "A:C"), c(81, 18, 1, 1))),
          one(locus(rep(c("A:A", "A:B", "B:B", "A:C"), c(81, 18, 1, 1)), type = "separated"), "rare", B = 2000))

grid <- expand.grid(x = c(0.01, 0.5, 1, 3.84, 10, 45, 120, 700), df = c(1, 2, 3, 6, 15, 45, 300))
chisq <- lapply(seq_len(nrow(grid)), function(i)
  list(x = grid$x[i], df = grid$df[i], p = pchisq(grid$x[i], grid$df[i], lower.tail = FALSE)))
binom <- list()
for (n in c(1, 5, 12, 40, 200)) for (k in unique(round(c(0, 1, n / 3, n / 2, n - 1, n)))) for (p in c(0.2, 0.5, 0.9))
  binom[[length(binom) + 1]] <- list(k = k, n = n, prob = p,
                                     p = binom.test(k, n, p, alternative = "greater")$p.value)

write_json(list(overall = overall, strata = strata, rare = rare, chisq = chisq, binom = binom), "hwe_fixtures.json",
           auto_unbox = TRUE, digits = NA, pretty = TRUE)
