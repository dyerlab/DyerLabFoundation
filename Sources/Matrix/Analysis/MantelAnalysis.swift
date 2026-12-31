//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MantelAnalysis.swift
//  Matrix
//
//  Mantel's (1967, Cancer Research 27: 209–220) test, written from its definition. The statistic is the correlation
//  between two distance matrices over the pairs of units. If neither matrix says anything about the other, the units'
//  labels in one can be exchanged, so its null distribution comes from relabelling one matrix's units: rows and
//  columns together, as the pairs that share a unit aren't independent. P is one-sided, the share of relabellings
//  (the observed one included) whose correlation is at least the observed.
//
//  Permutations are drawn with `RMersenneTwister`, one after another from one generator, so a seed gives those of R's
//  sample().
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A Mantel test of the association between two distance matrices.
///
/// Pairs whose response isn't finite are left out, and stay the same pairs in every permutation: the predictor's units
/// are the ones relabelled, so any of its distances can land on a pair that is used, and it must be complete.
///
/// The units must be exchangeable when there is no association. They aren't if both matrices come from variables that
/// are each spatially autocorrelated, such as two climate variables, and the P-value is then too small.
public struct MantelAnalysis: Analysis {
    /// Always ``AnalysisType/mantel``.
    public static let analysisType: AnalysisType = .mantel

    /// The response distances, by row.
    public let response: [[Double]]
    /// The predictor distances, by row.
    public let predictor: [[Double]]
    /// The units' names.
    public let names: [String]
    /// The correlation coefficient.
    public let method: CorrelationMethod
    /// The outcome's label.
    public let tag: AnalysisTag
    /// What the response is called in a report.
    public var responseLabel = "the response distances"
    /// What the predictor is called in a report.
    public var predictorLabel = "the predictor distances"
    /// What the units are called in a report.
    public var unitLabel = "units"
    /// What a report should say about the data, besides the test (default nothing).
    public var notes: [AnalysisNote] = []
    /// The number of pairs of units whose response is finite.
    public let pairCount: Int

    /// Creates the test.
    ///
    /// - Parameters:
    ///   - response: The response distances, a square symmetric matrix. Pairs that aren't finite are left out.
    ///   - predictor: The predictor distances among the same units, in the same order, all finite.
    ///   - names: The units' names (default `nil`, their numbers from 1).
    ///   - method: The correlation coefficient (default `.pearson`).
    ///   - tag: The outcome's label (default `AnalysisType.mantel.tag`).
    /// - Returns: `nil` if the matrices aren't square, symmetric and of one size, there isn't a name for each unit,
    ///   fewer than three pairs have a finite response, or a predictor distance isn't finite.
    public init?(response: [[Double]],
                 predictor: [[Double]],
                 names: [String]? = nil,
                 method: CorrelationMethod = .pearson,
                 tag: AnalysisTag = AnalysisType.mantel.tag) {
        let count = response.count
        guard predictor.count == count, (response + predictor).allSatisfy({ $0.count == count }),
              names == nil || names?.count == count else { return nil }
        var pairs = 0
        for row in 0..<count {
            for column in 0..<row {
                guard predictor[row][column].isFinite,
                      Self.agree(predictor[row][column], predictor[column][row]),
                      Self.agree(response[row][column], response[column][row]) else { return nil }
                if response[row][column].isFinite { pairs += 1 }
            }
        }
        guard pairs >= 3 else { return nil }
        self.response = response
        self.predictor = predictor
        self.names = names ?? (0..<count).map { String($0 + 1) }
        self.method = method
        self.tag = tag
        pairCount = pairs
    }

    /// Whether two distances that should be the same are, apart from rounding.
    private static func agree(_ a: Double, _ b: Double) -> Bool {
        a == b || (!a.isFinite && !b.isFinite) || abs(a - b) <= 1e-9 * max(abs(a), abs(b))
    }

    /// Runs the test.
    ///
    /// - Parameter options: The permutations (0 for none) and seed.
    /// - Returns: The outcome, or `nil` if either matrix is constant over the pairs used.
    public func run(options: AnalysisOptions) -> MantelOutcome? {
        run(options: options) { _, _ in true }
    }

    /// Runs the test, handing over each permutation as it is drawn.
    ///
    /// - Parameters:
    ///   - options: The permutations (0 for none) and seed.
    ///   - observing: Called after each permutation, in order, with the number done and its correlation; return `false`
    ///     to stop.
    /// - Returns: The outcome, from the permutations drawn if it was stopped, or `nil` if either matrix is constant
    ///   over the pairs used.
    public func run(options: AnalysisOptions, observing: (_ done: Int, _ value: Double) -> Bool) -> MantelOutcome? {
        let correlation = MantelCorrelation(response: response, predictor: predictor, method: method)
        let observed = correlation.value(relabelled: Array(names.indices))
        guard observed.isFinite else { return nil }

        var values: [Double] = []
        values.reserveCapacity(options.iterations)
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: options.seed))
        Resampling.concurrentStatistics(iterations: options.iterations) {
            rng.sampleIndicesNoReplacement(n: names.count)
        } observing: { done, value in
            values.append(value)
            return observing(done, value)
        } statistic: { order in
            let value = correlation.value(relabelled: order)
            // A relabelling that leaves the matrix as it was ties with the observed value, whatever the rounding. One
            // without a correlation is no evidence against the null hypothesis, so it counts as a tie too.
            return value.isNaN || abs(value - observed) < 1e-12 ? observed : value
        }

        let points = correlation.pairs.map { pair in
            PairwisePoint(from: names[pair.column], to: names[pair.row],
                          x: predictor[pair.row][pair.column], y: response[pair.row][pair.column])
        }
        return MantelOutcome(
            tag: tag, method: method, r: observed, points: points,
            line: RegressionLine(leastSquaresOf: points.map(\.y), on: points.map(\.x)),
            distribution: values.isEmpty ? nil
                : NullDistributionResult(analysisType: tag, observed: observed, values: values, seed: options.seed))
    }
}
