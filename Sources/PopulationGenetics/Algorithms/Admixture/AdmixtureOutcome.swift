//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AdmixtureOutcome.swift
//  PopulationGenetics
//
//  Admixture proportions, the clusters' allele frequencies and how the fit went.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Each individual's estimated ancestry.
public struct AdmixtureOutcome: AnalysisOutcome {

    /// How the estimates were reached, for judging them.
    public enum Fit: Sendable, Hashable {

        /// Maximum likelihood: the log-likelihood every start reached (starts that disagree stopped at different
        /// local maxima), and the best start's iterations and whether it converged.
        case maximumLikelihood(starts: [Double], iterations: Int, converged: Bool)

        /// Gibbs sampling: the posterior mean of α (`.nan` for K = 1), Pritchard et al.'s (2000) approximation to
        /// ln P(D|K), and the log-likelihood at every iteration, burn-in included.
        case posterior(alpha: Double, logEvidence: Double, trace: [Double])
    }

    /// The number of ancestral clusters, K.
    public let clusters: Int

    /// Each individual's ancestry from each cluster, summing to 1; `nil` for an individual with no genotypes.
    public let proportions: [[Double]?]

    /// The posterior standard deviations of ``proportions``, or `nil` for maximum likelihood.
    public let standardDeviations: [[Double]?]?

    /// The allele frequencies of every cluster.
    public let frequencies: [AdmixtureFrequency]

    /// The log-likelihood of the estimates (for Gibbs sampling, at the posterior means).
    public let logLikelihood: Double

    /// How the estimates were reached.
    public let fit: Fit

    /// `AnalysisType.admixture`.
    public var analysisType: AnalysisType { .admixture }

    /// `AnalysisType.admixture`'s tag.
    public var tag: AnalysisTag { AnalysisType.admixture.tag }

    /// ``logLikelihood``.
    public var statistic: Double { logLikelihood }

    /// Each cluster's mean ancestry over individuals, largest first.
    public var meanAncestry: [Double] {
        let rows = proportions.compactMap { $0 }
        return (0..<clusters).map { k in rows.reduce(0.0) { $0 + $1[k] } / Double(rows.count) }
    }

    /// Warnings about a fit that didn't converge, or whose best maximum was found only once.
    public var notes: [AnalysisNote] {
        guard case .maximumLikelihood(let starts, let iterations, let converged) = fit else { return [] }
        var notes: [AnalysisNote] = []
        if !converged {
            notes.append(AnalysisNote(.warning, "The best run hadn't converged after "
                                      + "\(AnalysisReport.count(iterations)) iterations; allow more."))
        }
        if starts.count > 1, clusters > 1, let best = starts.max(), starts.count(where: { best - $0 < 0.01 }) == 1 {
            notes.append(AnalysisNote(.warning, "Only one of \(starts.count) starting points reached the highest "
                                      + "log-likelihood, so a better maximum may exist; try more starts."))
        }
        return notes
    }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - clusters: The number of clusters.
    ///   - proportions: Each individual's ancestry.
    ///   - standardDeviations: Their posterior standard deviations, or `nil`.
    ///   - frequencies: The clusters' allele frequencies.
    ///   - logLikelihood: The log-likelihood of the estimates.
    ///   - fit: How the estimates were reached.
    public init(clusters: Int, proportions: [[Double]?], standardDeviations: [[Double]?]?,
                frequencies: [AdmixtureFrequency], logLikelihood: Double, fit: Fit) {
        self.clusters = clusters
        self.proportions = proportions
        self.standardDeviations = standardDeviations
        self.frequencies = frequencies
        self.logLikelihood = logLikelihood
        self.fit = fit
    }
}
