//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnalysisType+PopulationGenetics.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.11.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AnalysisType {

    /// Outlier loci: loci whose differentiation among populations stands out from the rest.
    public static let outlierLoci = AnalysisType("outlierLoci",
                                                 displayName: "Outlier Loci",
                                                 operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                            AnalysisOperand(role: "populations", kind: .partition)],
                                                 usesIterations: true)

    /// Mating-system estimation: the posterior outcrossing rate (`t`) and
    /// inbreeding coefficient from maternal families, by MCMC.
    public static let outcrossing = AnalysisType("outcrossing",
                                                 displayName: "Outcrossing Rate",
                                                 operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                            AnalysisOperand(role: "families", kind: .families)],
                                                 usesIterations: false)

    /// Correlated paternity (`r_p`): the probability that two sibs share a
    /// father, and from it the effective number of pollen donors.
    public static let correlatedPaternity = AnalysisType("correlatedPaternity",
                                                         displayName: "Correlated Paternity",
                                                         operands: [AnalysisOperand(role: "genotypes",
                                                                                    kind: .genotypes),
                                                                    AnalysisOperand(role: "families",
                                                                                    kind: .families)],
                                                         usesIterations: false)

    /// Isolation by distance (Rousset 1997): linearized pairwise
    /// differentiation, `F / (1 − F)`, against spatial separation, tested by a
    /// Mantel permutation test.
    public static let isolationByDistance = AnalysisType("isolationByDistance",
                                                         displayName: "Isolation by Distance",
                                                         operands: [AnalysisOperand(role: "differentiation",
                                                                                    kind: .pairwise),
                                                                    AnalysisOperand(role: "separation",
                                                                                    kind: .pairwise)],
                                                         usesIterations: true)

    /// Weir & Cockerham's (1984) θ at one locus, with F_IS and F_IT, from a
    /// nested analysis of variance of allele frequencies.
    public static let weirCockerham = AnalysisType("weirCockerham",
                                                   displayName: "Weir & Cockerham θ",
                                                   operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                              AnalysisOperand(role: "strata", kind: .partition)],
                                                   usesIterations: true)

    /// Genetic differentiation among strata locus by locus: θ, F_IS and F_IT, Φ_ST, Gst, G′st and Dest, with
    /// multilocus values as ratios of sums over loci (Gst, G′st and Dest from the mean Hs and Ht, as in mmod).
    public static let geneticDifferentiation = AnalysisType("geneticDifferentiation",
                                                            displayName: "Genetic Differentiation",
                                                            operands: [AnalysisOperand(role: "genotypes",
                                                                                       kind: .genotypes),
                                                                       AnalysisOperand(role: "strata",
                                                                                       kind: .partition)],
                                                            usesIterations: true)

    /// A test of Hardy–Weinberg proportions at one locus (gstudio's `hwe.test()`): exact by default, using iterations
    /// to estimate the P for three or more alleles, or chi-square.
    public static let hardyWeinberg = AnalysisType("hardyWeinberg",
                                                   displayName: "Hardy–Weinberg Equilibrium",
                                                   operands: [AnalysisOperand(role: "genotypes", kind: .genotypes)],
                                                   usesIterations: true)

    /// The assignment test (Paetkau et al. 1995): each individual goes to the stratum where its genotype is most
    /// probable.
    public static let assignment = AnalysisType("assignment",
                                                displayName: "Assignment Test",
                                                operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                           AnalysisOperand(role: "strata", kind: .partition)],
                                                usesIterations: false)

    /// The exclusion test (Cornuet et al. 1999): whether each individual's genotype is too improbable for the stratum
    /// it was sampled in. Iterations are the genotypes simulated for each individual.
    public static let exclusion = AnalysisType("exclusion",
                                               displayName: "Exclusion Test",
                                               operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                          AnalysisOperand(role: "strata", kind: .partition)],
                                               usesIterations: true)

    /// The probability that a second individual has the same multilocus genotype.
    public static let matchProbability = AnalysisType("matchProbability",
                                                      displayName: "Match Probability",
                                                      operands: [AnalysisOperand(role: "genotypes",
                                                                                 kind: .genotypes)],
                                                      usesIterations: false)

    /// Admixture proportions (Pritchard et al. 2000): each individual's ancestry from K clusters.
    public static let admixture = AnalysisType("admixture",
                                               displayName: "Admixture",
                                               operands: [AnalysisOperand(role: "genotypes", kind: .genotypes)],
                                               usesIterations: false)

    /// Compression and extension of a population graph's edges in physical space, with bootstrap intervals.
    public static let edgeContortion = AnalysisType("edgeContortion",
                                                    displayName: "Edge Contortion",
                                                    operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                               AnalysisOperand(role: "separation",
                                                                               kind: .pairwise)],
                                                    usesIterations: true)

    /// The directional statistics of a population graph against graphs simulated under symmetric migration with the
    /// same sampling design. Iterations are the simulated data sets.
    public static let symmetricNull = AnalysisType("symmetricNull",
                                                   displayName: "Design-Matched Symmetric Null",
                                                   operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                              AnalysisOperand(role: "strata", kind: .partition),
                                                              AnalysisOperand(role: "separation",
                                                                              kind: .pairwise)],
                                                   usesIterations: true)

    /// Two-generation analysis of pollen pool structure (2Gener; Smouse et al.
    /// 2001): AMOVA of the paternal gametes recovered from mothers and their
    /// offspring, with mothers as strata, giving Φ_FT.
    public static let twoGener = AnalysisType("twoGener",
                                              displayName: "TwoGener",
                                              operands: [AnalysisOperand(role: "genotypes", kind: .genotypes),
                                                         AnalysisOperand(role: "families", kind: .families)],
                                              usesIterations: true)
}
