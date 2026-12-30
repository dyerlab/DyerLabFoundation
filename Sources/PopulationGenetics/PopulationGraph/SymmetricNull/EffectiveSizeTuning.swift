//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EffectiveSizeTuning.swift
//  PopulationGenetics
//
//  Effective sizes that let a symmetric null reproduce the observed differences in diversity through drift
//  alone, a port of gstudio's tune_Ne() that matches it draw for draw. Fixture:
//  Fixtures/generate_symmetric_null_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Finds one effective size per stratum so that ``SymmetricNullAnalysis`` reproduces the observed differences in
/// within-stratum diversity.
///
/// A null with equal sizes can't produce a gradient in diversity, so a directional result could reflect the gradient
/// rather than directional gene flow. Passing ``effectiveSizes`` to the null asks whether the observed statistics arise
/// under symmetric migration once the differences in diversity are reproduced.
///
/// Relative, not absolute, diversity is matched: the mean size and the generations set its level and should be those
/// of the null.
public struct EffectiveSizeTuning: Sendable {

    /// The strata, in name order.
    public let strata: [String]

    /// The candidate chosen.
    public let best: EffectiveSizeCandidate

    /// Every candidate, in the order tried.
    public let candidates: [EffectiveSizeCandidate]

    /// Each stratum's observed Hs.
    public let observedDiversity: [Double]

    /// The slope of observed Hs on the axis.
    public let observedSlope: Double

    /// The Gst that migration was tuned to.
    public let targetGst: Double

    /// The generations simulated.
    public let generations: Int

    /// The chosen sizes, for ``SymmetricNullAnalysis``.
    public var effectiveSizes: EffectiveSizes {
        .perStratum(Dictionary(uniqueKeysWithValues: zip(strata, best.sizes.map(Double.init))))
    }

    /// Fits the sizes.
    ///
    /// Every candidate retunes migration, so this takes a few minutes with many loci or generations. If the current
    /// task is cancelled, it stops.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes.
    ///   - labels: Each individual's stratum.
    ///   - axis: Each stratum's position along the axis on which diversity changes.
    ///   - profile: How sizes may vary (default log-linear along the axis).
    ///   - meanSize: The mean effective size (default 100).
    ///   - generations: The generations to simulate, or `nil` (the default) for four times the mean size.
    ///   - kernelDistances: Distances among strata for the migration kernel, or `nil` (the default) for their
    ///     separation along the axis.
    ///   - targetGst: The Gst to match, or `nil` (the default) for the sample's.
    ///   - replicates: Samples simulated to estimate each candidate's diversity (default 40).
    ///   - pilotReplicates: Samples simulated at each step of tuning migration (default 8).
    ///   - seed: The seed.
    /// - Returns: `nil` with fewer than four strata, or if a stratum has no position, the axis doesn't vary, a setting
    ///   is out of range or the task is cancelled.
    public init?(matrix: GenotypeMatrix, strata labels: [String], axis: [String: Double],
                 profile: EffectiveSizeProfile = .gradient(), meanSize: Double = 100, generations: Int? = nil,
                 kernelDistances: Matrix? = nil, targetGst: Double? = nil, replicates: Int = 40,
                 pilotReplicates: Int = 8, seed: UInt64 = 0) {
        guard let design = SymmetricNullDesign(matrix: matrix, strata: labels), profile.isValid,
              meanSize > 0, meanSize.isFinite, replicates > 0, pilotReplicates > 0 else { return nil }
        let names = design.strata
        let positions = names.compactMap { axis[$0] }
        let generations = generations ?? Int((4 * meanSize).rounded(.toNearestOrEven))
        let observed = design.observedDiversity
        guard positions.count == names.count, positions.allSatisfy(\.isFinite), generations >= 0,
              let kernel = SymmetricNullAnalysis.kernel(names: names, axis: axis, distances: kernelDistances),
              let slope = RegressionLine(leastSquaresOf: observed, on: positions)?.slope else { return nil }
        let target = targetGst ?? design.observedDifferentiation.gst
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: seed))
        let relative = Self.relative(observed)

        func evaluate(_ sizes: [Int], gradient: Double? = nil) -> EffectiveSizeCandidate {
            let copies = sizes.map { 2 * $0 }
            let rate = design.tunedRate(target: target, kernel: kernel.values, geneCopies: copies,
                                        generations: generations, replicates: pilotReplicates, using: &rng)
            let model = WrightFisherModel(strataCount: names.count,
                                          migration: design.migration(through: kernel.values, rate: rate),
                                          geneCopies: copies, generations: generations)
            var totals = [Double](repeating: 0, count: names.count)
            var gst: [Double] = []
            for _ in 0..<replicates {
                let sample = design.sampleFrequencies(model, using: &rng)
                gst.append(LocusStratumFrequencies.differentiation(sample).gst)
                for (k, value) in LocusStratumFrequencies.meanDiversity(sample).enumerated() { totals[k] += value }
            }
            let diversity = totals.map { $0 / Double(replicates) }
            let errors = zip(Self.relative(diversity), relative).map { ($0 - $1) * ($0 - $1) }
            return EffectiveSizeCandidate(
                gradient: gradient, sizes: sizes, migrationRate: rate, diversity: diversity, gst: gst.finiteMean,
                correlation: pearsonCorrelation(diversity, observed),
                relativeError: sqrt(errors.reduce(0, +) / Double(errors.count)),
                slope: RegressionLine(leastSquaresOf: diversity, on: positions)?.slope ?? .nan)
        }

        var candidates: [EffectiveSizeCandidate] = []
        switch profile {
        case .gradient(let grid):
            let spread = Vector(positions)
            let centre = positions.reduce(0, +) / Double(positions.count)
            let z = positions.map { ($0 - centre) / sqrt(spread.variance) }
            let sign = slope < 0 ? -1.0 : 1.0
            for magnitude in grid {
                if Task.isCancelled { return nil }
                let b = sign * magnitude
                let weights = z.map { exp(b * $0) }
                let mean = weights.reduce(0, +) / Double(weights.count)
                candidates.append(evaluate(weights.map {
                    max(1, Int((meanSize * $0 / mean).rounded(.toNearestOrEven)))
                }, gradient: b))
            }
            best = Self.closest(candidates, to: slope, sign: sign)
        case .perStratum(let iterations, let damping, let bounds):
            func clamp(_ size: Double) -> Double { min(max(size, bounds.lowerBound), bounds.upperBound) }
            var sizes = names.map { _ in meanSize }
            var chosen: EffectiveSizeCandidate?
            for _ in 0..<iterations {
                if Task.isCancelled { return nil }
                let candidate = evaluate(sizes.map { max(1, Int($0.rounded(.toNearestOrEven))) })
                candidates.append(candidate)
                if candidate.relativeError < chosen?.relativeError ?? .infinity { chosen = candidate }
                let simulated = Self.relative(candidate.diversity)
                sizes = sizes.indices.map { sizes[$0] * exp(damping * log(relative[$0] / simulated[$0])) }
                for _ in 0..<5 {
                    sizes = sizes.map(clamp)
                    let mean = sizes.reduce(0, +) / Double(sizes.count)
                    sizes = sizes.map { $0 * meanSize / mean }
                }
                sizes = sizes.map { clamp($0).rounded(.toNearestOrEven) }
            }
            best = chosen ?? candidates[0]
        }
        strata = names
        self.candidates = candidates
        observedDiversity = observed
        observedSlope = slope
        self.targetGst = target
        self.generations = generations
    }

    /// Values relative to their mean.
    private static func relative(_ values: [Double]) -> [Double] {
        let mean = values.reduce(0, +) / Double(values.count)
        return values.map { $0 / mean }
    }

    /// The first candidate whose slope reaches the observed one, or the one before it if that is closer.
    ///
    /// Steep gradients cost the smallest strata their polymorphism and flatten the slope again, so later crossings are
    /// spurious. If none reaches it, the closest is taken.
    private static func closest(_ candidates: [EffectiveSizeCandidate], to slope: Double, sign: Double)
        -> EffectiveSizeCandidate {
        func distance(_ index: Int) -> Double { abs(candidates[index].slope - slope) }
        guard let first = candidates.firstIndex(where: { sign * $0.slope >= sign * slope }) else {
            return candidates[candidates.indices.min { distance($0) < distance($1) } ?? 0]
        }
        return candidates[first > 0 && distance(first - 1) <= distance(first) ? first - 1 : first]
    }
}
