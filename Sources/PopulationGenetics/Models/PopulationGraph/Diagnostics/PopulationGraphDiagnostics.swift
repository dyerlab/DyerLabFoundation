//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PopulationGraphDiagnostics.swift
//  PopulationGenetics
//
//  Whether a data set carries enough information for a population graph and its directional tests, a port
//  of gstudio's popgraph_diagnostics(). Fixture: Fixtures/generate_symmetric_null_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Matrix

/// Sampling diagnostics for a population graph.
///
/// The graph's edges come from among-stratum covariance scaled by within-stratum covariance, so each stratum needs
/// enough individuals to estimate its variance at each locus: about five expected heterozygotes. With fewer the graph
/// tends to fragment, and source–sink scores keep a signature of node degree. The thresholds come from simulations of
/// a one-dimensional stepping stone with 20 biallelic loci; they are guides, not tests. For a cutoff calibrated to a
/// design, use ``SymmetricNullAnalysis``.
public struct PopulationGraphDiagnostics: Sendable {

    /// One row per stratum, in name order.
    public let strata: [StratumSampling]

    /// The number of loci.
    public let locusCount: Int

    /// The loci with more than one allele in the data.
    public let polymorphicLoci: Int

    /// The median number of alleles per locus.
    public let medianAlleles: Double

    /// Multilocus Gst (Nei & Chesser 1983).
    public let gst: Double

    /// The mean Hs.
    public let hs: Double

    /// The dimensions behind the graph, or `nil` for a supplied graph.
    public let design: PopulationGraphDesign?

    /// The graph's edges.
    public let edgeCount: Int

    /// The number of nodes in each connected component, largest first.
    public let componentSizes: [Int]

    /// The mean node degree.
    public let meanDegree: Double

    /// The nodes with a single edge.
    public let leaves: Int

    /// The share of the edge asymmetries' variance that degree explains; `.nan` if undefined.
    public let degreeShare: Double

    /// The correlation of the source–sink scores with their degree-only values; `.nan` if undefined.
    public let degreeScoreCorrelation: Double

    /// The number of strata that would minimize the variance of Φ for this many individuals, with the individuals in
    /// each; `nil` if the total can't be divided evenly. It is generally too thin a sample for a population graph.
    public let optimalAllocation: (strata: Int, perStratum: Int)?

    /// Every check, section by section.
    public private(set) var checks: [DiagnosticCheck]

    /// The checks that need attention.
    public var warnings: [DiagnosticCheck] { checks.filter { $0.status == .warn } }

    /// Diagnoses a data set.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes.
    ///   - labels: Each individual's stratum.
    ///   - supplied: A population graph whose nodes are those strata, or `nil` (the default) to estimate it. To
    ///     diagnose one component, pass only its strata.
    ///   - gamma: Bandwidth multiplier for the degree share (default 0.5).
    ///   - minimumHeterozygotes: The median expected heterozygotes per locus below which a stratum counts as thinly
    ///     sampled (default 5).
    /// - Returns: `nil` with fewer than four strata, no variable locus, or a graph whose nodes aren't the strata.
    public init?(matrix: GenotypeMatrix, strata labels: [String], graph supplied: Graph? = nil, gamma: Double = 0.5,
                 minimumHeterozygotes: Double = 5) {
        guard let sampling = SymmetricNullDesign(matrix: matrix, strata: labels) else { return nil }
        let estimate = supplied == nil
            ? estimatePopulationGraph(x: matrix.multivariateMatrix(), groups: labels) : nil
        guard let graph = supplied ?? estimate?.graph,
              Set(graph.nodes.map(\.name)) == Set(sampling.strata) else { return nil }

        // Loci with one allele add to the counts but have no diversity.
        let observed = sampling.loci.map(\.observed)
        let alleleCounts = matrix.columns.map { Double($0.frequencies().observedAlleleIndices.count) }
        let single = matrix.columns.filter { $0.frequencies().observedAlleleIndices.count == 1 }
        let singleSizes = single.map { column in
            Dictionary(grouping: labels.indices.filter { !column.isEmpty(at: $0) }) { labels[$0] }.mapValues(\.count)
        }
        let he = observed.map(\.expectedHeterozygosity)
        strata = sampling.strata.enumerated().map { k, name in
            let expected = observed.indices.map { Double(observed[$0].sizes[k]) * he[$0][k] }.filter { !$0.isNaN }
            var alleles = observed.filter { $0.sizes[k] > 0 }.map { Double($0.frequencies[k].count { $0 > 0 }) }
            let polymorphic = alleles.count { $0 > 1 }
            alleles += singleSizes.filter { $0[name] != nil }.map { _ in 1 }
            return StratumSampling(stratum: name, sampleSize: sampling.sizes[k], diversity: he.map { $0[k] }.finiteMean,
                                   medianHeterozygotes: empiricalQuantile(expected, probability: 0.5),
                                   meanHeterozygotes: expected.finiteMean,
                                   minimumHeterozygotes: expected.min() ?? .nan, polymorphicLoci: polymorphic,
                                   alleles: alleles.finiteMean)
        }
        locusCount = matrix.locusCount
        polymorphicLoci = observed.count
        medianAlleles = empiricalQuantile(alleleCounts, probability: 0.5)
        (gst, hs) = sampling.observedDifferentiation
        design = estimate?.design

        let degrees = graph.neighbourLists().map(\.count)
        let scores = SourceSinkScores(graph: graph, gamma: gamma)
        edgeCount = degrees.reduce(0, +) / 2
        componentSizes = Dictionary(grouping: graph.componentMembership()) { $0 }.values.map(\.count).sorted(by: >)
        meanDegree = Double(degrees.reduce(0, +)) / Double(degrees.count)
        leaves = degrees.count { $0 == 1 }
        degreeShare = scores?.degreeShare ?? .nan
        degreeScoreCorrelation = scores?.corSS0 ?? .nan
        optimalAllocation = Self.optimalAllocation(individuals: labels.count, phi: max(gst, 1e-3))
        checks = []
        checks = makeChecks(gamma: gamma, minimumHeterozygotes: minimumHeterozygotes)
    }

    /// The even division of individuals among strata that minimizes the variance of Φ (gstudio's
    /// `optimal_sampling()`).
    private static func optimalAllocation(individuals N: Int, phi: Double) -> (strata: Int, perStratum: Int)? {
        guard N >= 4 else { return nil }
        func variance(_ strata: Int) -> Double {
            let k = Double(N / strata), j = Double(strata)
            return 2 * pow(1 + (k - 1) * phi, 2) * pow(1 - phi, 2) / (k * (k - 1) * (j - 1))
        }
        return (2...(N - 2)).filter { N % $0 == 0 }.min { variance($0) < variance($1) }.map { ($0, N / $0) }
    }
}
