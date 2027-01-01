//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullAnalysis.swift
//  PopulationGenetics
//
//  Calibrates the directional tests on a population graph for the sampling design at hand, a port of
//  gstudio's popgraph_null() that matches it draw for draw. Fixture:
//  Fixtures/generate_symmetric_null_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Graph
import Matrix

/// Tests a population graph's directional statistics against graphs simulated under symmetric migration with the same
/// sampling design.
///
/// The false-positive rate of the directional isolation comparison (ΔR² > 0) rises as strata become fewer and changes
/// with the individuals and loci, so a cutoff from one design doesn't transfer to another. Each simulated data set
/// keeps the observed strata, individuals, loci, alleles and missing genotypes. Every stratum starts at the pooled
/// allele frequencies and evolves by migration through a symmetric kernel and drift, with the migration rate tuned so
/// that differentiation matches the sample's. There is no net flow, so every rejection is a false positive.
///
/// The null is specific to its migration model, effective sizes and generations: compare
/// ``SymmetricNullOutcome/strata`` and ``SymmetricNullOutcome/tuning`` with the data, and check that the conclusion
/// holds for others.
///
/// A gradient in diversity, such as a decline away from a refugium, is itself a common signature of expansion.
/// ``EffectiveSizeTuning`` finds effective sizes that reproduce one by drift alone.
public struct SymmetricNullAnalysis: Analysis {

    /// `AnalysisType.symmetricNull`.
    public static let analysisType: AnalysisType = .symmetricNull

    /// The observed graph's statistics.
    public let observed: DirectionalGraphStatistics

    /// The bandwidth multiplier, γ.
    public let gamma: Double

    /// The generations simulated.
    public let generations: Int

    /// The effective size of each stratum, in name order.
    public let effectiveSizes: [Int]

    /// The size of the test that ``SymmetricNullOutcome/cutoff`` gives.
    public let level: Double

    /// The Gst that migration is tuned to.
    public let targetGst: Double

    /// The strata, in name order.
    public var strata: [String] { design.strata }

    /// The loci used: those with more than one allele.
    public var loci: [String] { design.loci.map(\.name) }

    /// The individuals sampled from each stratum.
    public var sampleSizes: [Int] { design.sizes }

    /// The sampling design.
    private let design: SymmetricNullDesign

    /// How genes move: through a kernel at a rate still to be tuned, or a matrix as given.
    private enum Migration: Sendable {
        /// A kernel of distance, row by row, with its scale. The migration rate is tuned.
        case kernel([Double], scale: Double)
        /// A migration matrix, row by row, and whether it is symmetric.
        case fixed([Double], isSymmetric: Bool)
    }

    /// How genes move in the simulations.
    private let migration: Migration

    /// Whether migration goes through a kernel tuned to ``targetGst``, rather than a supplied matrix.
    public var usesTunedKernel: Bool {
        if case .kernel = migration { true } else { false }
    }

    /// Each stratum's position on the axis, by name.
    private let axis: [String: Double]
    /// The distances among the strata, if they were supplied.
    private let distances: [[Double]]?
    /// Which strata are forward of which, if it was supplied.
    private let forward: [[Double]]?
    /// The significance level for the graphs' edges.
    private let edgeAlpha: Double
    /// The tolerance for the graphs' variables.
    private let edgeTolerance: Double
    /// The samples simulated at each step of tuning.
    private let pilotReplicates: Int

    /// Warns when a supplied migration matrix isn't symmetric.
    public var notes: [AnalysisNote] {
        guard case .fixed(_, isSymmetric: false) = migration else { return [] }
        return [AnalysisNote(.warning, "The migration matrix isn't symmetric, so the null contains net flow.")]
    }

    /// Creates the analysis.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes.
    ///   - strata: Each individual's stratum.
    ///   - axis: Each stratum's position along the hypothesized axis of flow; a pair is forward when it increases.
    ///   - distances: Separation of the strata for the isolation comparison, with `forward`, in place of the axis,
    ///     which still serves the source–sink correlation. Named by stratum, or in name order.
    ///   - forward: Which ordered pairs run forward (non-zero), needed with `distances`.
    ///   - graph: The observed graph, or `nil` (the default) to estimate it from the genotypes. Supply it when testing
    ///     a component of a larger graph; its nodes must be the strata.
    ///   - gamma: Bandwidth multiplier (default 0.5).
    ///   - effectiveSizes: The effective sizes to simulate (default 100 everywhere).
    ///   - generations: The generations to simulate, or `nil` (the default) for four times the mean effective size.
    ///   - migration: A row-stochastic migration matrix to use as is, or `nil` (the default) for the tuned kernel.
    ///   - kernelDistances: Distances among strata for the kernel, or `nil` (the default) for their separation along
    ///     the axis.
    ///   - targetGst: The Gst to match, or `nil` (the default) for the sample's.
    ///   - level: The size of the cutoff (default 0.05).
    ///   - edgeAlpha: Significance level for the graphs' edges (default 0.05); use the observed graph's.
    ///   - edgeTolerance: Tolerance for the graphs' variables (default 1e-4).
    ///   - pilotReplicates: Samples simulated at each step of tuning (default 8).
    /// - Returns: `nil` with fewer than four strata, or if a stratum has no position, the graph's nodes aren't the
    ///   strata, a matrix doesn't cover them, or a setting is out of range.
    public init?(matrix: GenotypeMatrix, strata: [String], axis: [String: Double], distances: Matrix? = nil,
                 forward: Matrix? = nil, graph: Graph? = nil, gamma: Double = 0.5,
                 effectiveSizes: EffectiveSizes = .uniform(100), generations: Int? = nil, migration: Matrix? = nil,
                 kernelDistances: Matrix? = nil, targetGst: Double? = nil, level: Double = 0.05,
                 edgeAlpha: Double = 0.05, edgeTolerance: Double = 1e-4, pilotReplicates: Int = 8) {
        guard let design = SymmetricNullDesign(matrix: matrix, strata: strata), gamma > 0, level > 0, level < 1,
              design.strata.allSatisfy({ axis[$0]?.isFinite == true }), pilotReplicates > 0,
              let sizes = effectiveSizes.values(for: design.strata),
              (distances == nil) == (forward == nil) else { return nil }
        let names = design.strata
        let mean = Double(sizes.reduce(0, +)) / Double(sizes.count)
        let generations = generations ?? Int((4 * mean).rounded(.toNearestOrEven))
        guard generations >= 0 else { return nil }

        if let migration {
            guard let rows = migration.values(inOrderOf: names),
                  rows.allSatisfy({ row in row.allSatisfy { $0 >= 0 } && abs(row.reduce(0, +) - 1) <= 1e-8 }) else {
                return nil
            }
            let isSymmetric = names.indices.allSatisfy { i in
                names.indices.allSatisfy { abs(rows[i][$0] - rows[$0][i]) <= 1e-10 }
            }
            self.migration = .fixed(rows.flatMap { $0 }, isSymmetric: isSymmetric)
        } else {
            guard let kernel = Self.kernel(names: names, axis: axis, distances: kernelDistances) else { return nil }
            self.migration = .kernel(kernel.values, scale: kernel.scale)
        }

        self.axis = axis
        self.distances = distances?.values(inOrderOf: names)
        self.forward = forward?.values(inOrderOf: names)
        guard distances == nil || (self.distances != nil && self.forward != nil),
              let graph = graph ?? PopulationGraph(x: matrix.multivariateMatrix(), groups: strata, alpha: edgeAlpha,
                                                   tol: edgeTolerance),
              Set(graph.nodes.map(\.name)) == Set(names) else { return nil }
        observed = DirectionalGraphStatistics(
            graph: graph, axis: axis,
            separation: Self.separation(axis: axis, distances: self.distances, forward: self.forward, names: names),
            gamma: gamma)
        self.design = design
        self.gamma = gamma
        self.effectiveSizes = sizes
        self.generations = generations
        self.level = level
        self.targetGst = targetGst ?? design.observedDifferentiation.gst
        self.edgeAlpha = edgeAlpha
        self.edgeTolerance = edgeTolerance
        self.pilotReplicates = pilotReplicates
    }

    /// The migration kernel on supplied distances, or on separation along the axis.
    ///
    /// - Parameters:
    ///   - names: The strata, in order.
    ///   - axis: Each stratum's position on the axis.
    ///   - distances: The supplied distances, or `nil` to use the axis.
    /// - Returns: The kernel, row by row, and its scale; `nil` if the distances don't name every stratum.
    static func kernel(names: [String], axis: [String: Double], distances: Matrix?)
        -> (values: [Double], scale: Double)? {
        let along = names.map { a in names.map { abs((axis[a] ?? .nan) - (axis[$0] ?? .nan)) } }
        guard let used = distances.map({ $0.values(inOrderOf: names) }) ?? along else { return nil }
        return SymmetricNullDesign.kernel(distances: used)
    }

    /// The separation for the isolation comparison.
    private static func separation(axis: [String: Double], distances: [[Double]]?, forward: [[Double]]?,
                                   names: [String]) -> GraphSeparation {
        guard let distances, let forward else { return .positions(axis) }
        func named(_ rows: [[Double]]) -> Matrix {
            let result = Matrix(names.count, names.count, rows.flatMap { $0 })
            result.rowNames = names
            result.colNames = names
            return result
        }
        return .distances(named(distances), forward: named(forward))
    }

    /// Simulates the null.
    ///
    /// The data sets are simulated in order from one seed and their graphs estimated on several cores. If the current
    /// task is cancelled, the run stops.
    ///
    /// - Parameter options: The data sets to simulate and the seed.
    /// - Returns: The null distributions, or `nil` with no iterations or if cancelled.
    public func run(options: AnalysisOptions) -> SymmetricNullOutcome? {
        guard options.iterations > 0 else { return nil }
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: options.seed))
        let geneCopies = effectiveSizes.map { 2 * $0 }
        let matrix: [Double]
        var rate: Double?, scale: Double?
        switch migration {
        case .fixed(let values, _):
            matrix = values
        case .kernel(let values, let kernelScale):
            let tuned = design.tunedRate(target: targetGst, kernel: values, geneCopies: geneCopies,
                                         generations: generations, replicates: pilotReplicates, using: &rng)
            matrix = design.migration(through: values, rate: tuned)
            rate = tuned
            scale = kernelScale
        }
        let model = WrightFisherModel(strataCount: strata.count, migration: matrix, geneCopies: geneCopies,
                                      generations: generations)
        let groups = design.groups
        var replicates: [SymmetricNullReplicate] = []
        while replicates.count < options.iterations {
            if Task.isCancelled { return nil }
            let samples = (0..<min(64, options.iterations - replicates.count)).map { _ in
                design.sample(model, using: &rng)
            }
            replicates += concurrentMap(count: samples.count) { replicate(samples[$0], groups: groups) }
        }
        return outcome(replicates, rate: rate, scale: scale)
    }

    /// Estimates a simulated data set's graph and statistics.
    private func replicate(_ sample: SymmetricNullDesign.Sample, groups: [String]) -> SymmetricNullReplicate {
        let (gst, hs) = LocusStratumFrequencies.differentiation(sample.frequencies)
        let graph = PopulationGraph(x: Matrix(groups.count, sample.variables, sample.values), groups: groups,
                                    alpha: edgeAlpha, tol: edgeTolerance)
        let statistics = graph.map { graph in
            DirectionalGraphStatistics(
                graph: graph, axis: axis,
                separation: Self.separation(axis: axis, distances: distances, forward: forward, names: strata),
                gamma: gamma)
        }
        return SymmetricNullReplicate(statistics: statistics, gst: gst, hs: hs,
                                      diversity: LocusStratumFrequencies.meanDiversity(sample.frequencies))
    }

    /// Summarizes the replicates.
    private func outcome(_ replicates: [SymmetricNullReplicate], rate: Double?, scale: Double?)
        -> SymmetricNullOutcome {
        let diversity = design.observedDiversity
        let rows = strata.indices.map { k in
            SymmetricNullStratum(stratum: strata[k], sampleSize: design.sizes[k], effectiveSize: effectiveSizes[k],
                                 observedDiversity: diversity[k],
                                 simulatedDiversity: replicates.map { $0.diversity[k] }.finiteMean)
        }
        let tuning = SymmetricNullTuning(migrationRate: rate, kernelScale: scale, targetGst: targetGst,
                                         simulatedGst: replicates.map(\.gst).finiteMean,
                                         observedHs: design.observedDifferentiation.hs,
                                         simulatedHs: replicates.map(\.hs).finiteMean)
        return SymmetricNullOutcome(observed: observed, replicates: replicates, strata: rows, tuning: tuning,
                                    level: level)
    }
}
