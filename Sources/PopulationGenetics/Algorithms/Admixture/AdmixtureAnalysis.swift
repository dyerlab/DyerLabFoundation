//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureAnalysis.swift
//  PopulationGenetics
//
//  Individual admixture proportions under the model of Pritchard, Stephens and Donnelly (2000), a port of
//  gstudio's genetic_admixture(). The maximum-likelihood fit matches R's; the Gibbs sampler agrees with it
//  in distribution. Fixture: Fixtures/generate_admixture_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Estimates the share of each individual's ancestry that came from each of K ancestral clusters.
///
/// Loci are taken to be unlinked and in Hardy–Weinberg equilibrium within clusters. This is a quick, transparent
/// version of the model for teaching and a first look at a data set: it leaves out STRUCTURE's correlated frequencies,
/// sampling-location priors and linkage model, and doesn't choose K.
///
/// Cluster numbers are arbitrary, so clusters are numbered by decreasing mean ancestry.
public struct AdmixtureAnalysis: Analysis {

    /// `AnalysisType.admixture`.
    public static let analysisType: AnalysisType = .admixture

    /// The number of ancestral clusters, K.
    public let clusters: Int

    /// How the proportions are estimated.
    public let method: AdmixtureMethod

    /// The allele copies.
    let copies: AdmixtureCopies

    /// The number of loci with genotypes.
    public var locusCount: Int { copies.loci.count }

    /// The number of individuals with genotypes.
    public var individualCount: Int { copies.copiesPerIndividual.count { $0 > 0 } }

    /// Creates the analysis.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes. Missing ones are skipped.
    ///   - clusters: The number of ancestral clusters, K (default 2).
    ///   - method: How to estimate (default maximum likelihood from 10 random starts).
    /// - Returns: `nil` if there are no genotypes, K is less than 1 or the method's settings are unusable.
    public init?(matrix: GenotypeMatrix, clusters: Int = 2, method: AdmixtureMethod = .expectationMaximization()) {
        guard clusters > 0, method.isValid, let copies = AdmixtureCopies(matrix: matrix) else { return nil }
        self.clusters = clusters
        self.method = method
        self.copies = copies
    }

    /// Estimates the proportions.
    ///
    /// - Parameter options: The seed. The number of iterations belongs to ``method``.
    /// - Returns: The estimates, or `nil` if the task was cancelled.
    public func run(options: AnalysisOptions) -> AdmixtureOutcome? {
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: options.seed))
        switch method {
        case .expectationMaximization(let starts, let maximumIterations, let tolerance):
            let points = (0..<starts).map { _ in copies.randomStart(clusters: clusters, using: &rng) }
            let cancellation = TaskCancellation()
            let runs = concurrentMap(count: starts) {
                copies.maximize(from: points[$0], clusters: clusters, maximumIterations: maximumIterations,
                                tolerance: tolerance, cancellation: cancellation)
            }
            if Task.isCancelled { return nil }
            let values = runs.map(\.logLikelihood)
            guard let best = runs.first(where: { $0.logLikelihood == values.max() }) else { return nil }
            return outcome(best.parameters, fit: .maximumLikelihood(starts: values, iterations: best.iterations,
                                                                    converged: best.converged))
        case .gibbs(let burnIn, let iterations, let alpha, let lambda, let updatesAlpha):
            guard let posterior = copies.sample(clusters: clusters, burnIn: burnIn, iterations: iterations,
                                                alpha: alpha,
                                          lambda: lambda, updatesAlpha: updatesAlpha, using: &rng) else { return nil }
            return outcome(posterior.mean, deviation: posterior.deviation,
                           fit: .posterior(alpha: posterior.alpha, logEvidence: posterior.logEvidence,
                                           trace: posterior.trace))
        }
    }

    /// Numbers the clusters by decreasing mean ancestry and lays out the estimates.
    ///
    /// - Parameters:
    ///   - parameters: The estimates.
    ///   - deviation: The ancestry's posterior standard deviations, or `nil`.
    ///   - fit: How the estimates were reached.
    /// - Returns: The outcome.
    private func outcome(_ parameters: AdmixtureCopies.Parameters, deviation: [Double]? = nil,
                         fit: AdmixtureOutcome.Fit) -> AdmixtureOutcome {
        let K = clusters, width = copies.alleles.count
        let totals = (0..<K).map { k in
            (0..<copies.individualCount).reduce(0.0) { $0 + parameters.ancestry[$1 * K + k] }
        }
        let order = (0..<K).sorted { (totals[$1], $0) < (totals[$0], $1) }
        func rows(_ values: [Double]) -> [[Double]?] {
            (0..<copies.individualCount).map { i in
                copies.copiesPerIndividual[i] > 0 ? order.map { values[i * K + $0] } : nil
            }
        }
        let frequencies = order.enumerated().flatMap { cluster, k in
            copies.alleles.enumerated().map { a, allele in
                AdmixtureFrequency(cluster: cluster, locus: allele.locus, allele: allele.label,
                                   frequency: parameters.frequencies[k * width + a])
            }
        }
        return AdmixtureOutcome(clusters: K, proportions: rows(parameters.ancestry),
                                standardDeviations: deviation.map(rows), frequencies: frequencies,
                                logLikelihood: copies.logLikelihood(parameters, clusters: K), fit: fit)
    }
}
