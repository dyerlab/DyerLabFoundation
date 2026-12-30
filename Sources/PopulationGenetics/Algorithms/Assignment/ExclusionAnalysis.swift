//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExclusionAnalysis.swift
//  PopulationGenetics
//
//  The exclusion test of Cornuet et al. (1999): is an individual's genotype too improbable for the stratum
//  it was sampled in? A port of gstudio's exclusion_test(), matching its simulated genotypes draw for draw.
//  Fixture: Fixtures/generate_assignment_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Tests whether individuals belong to the stratum they were sampled in, to find likely migrants.
///
/// Each individual's log-likelihood in its own stratum is compared with those of genotypes simulated from the same
/// frequencies, at the loci where it is genotyped. A small P says only that the genotype is unusual there: the
/// individual may be a migrant, a migrant's offspring or an unusual resident, and with many individuals some fall
/// below any threshold by chance. ``AssignmentAnalysis`` shows where the genotype is most probable.
public struct ExclusionAnalysis: Analysis {

    /// `AnalysisType.exclusion`.
    public static let analysisType: AnalysisType = .exclusion

    /// How genotype probabilities are computed, and genotypes simulated.
    public let model: GenotypeProbability

    /// Whether each individual is left out of its own stratum's frequencies.
    public let leavesOneOut: Bool

    /// The number of loci.
    public let locusCount: Int

    /// The genotypes and counts.
    let data: AssignmentCounts

    /// The strata, in name order.
    public var strata: [String] { data.strata }

    /// Creates the test.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes. A genotype missing either allele is skipped.
    ///   - strata: One stratum name per individual.
    ///   - model: How genotype probabilities are computed (default no inbreeding, and 0.01 for an allele the stratum
    ///     lacks).
    ///   - leavesOneOut: Leave each individual out of its own stratum's frequencies (default `true`).
    /// - Returns: `nil` if there are no genotypes or the strata don't match the individuals.
    public init?(matrix: GenotypeMatrix, strata: [String], model: GenotypeProbability? = nil,
                 leavesOneOut: Bool = true) {
        guard let data = AssignmentCounts(matrix: matrix, strata: strata),
              let model = model ?? GenotypeProbability() else { return nil }
        self.data = data
        self.model = model
        self.leavesOneOut = leavesOneOut
        locusCount = matrix.locusCount
    }

    /// Tests every individual.
    ///
    /// - Parameter options: The residents to simulate for each individual, and the seed.
    /// - Returns: The tests, or `nil` with no iterations or if no individual could be tested.
    public func run(options: AnalysisOptions) -> ExclusionOutcome? {
        guard options.iterations > 0 else { return nil }
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: options.seed))
        var individuals: [ExcludedIndividual] = []
        for (row, home) in data.membership.enumerated() {
            var observed = 0.0
            var null = [Double](repeating: 0, count: options.iterations)
            var typed = 0
            for (locus, genotypes) in data.genotypes.enumerated() {
                guard let genotype = genotypes[row] else { continue }
                let (p, any) = data.frequencies(stratum: home, locus: locus,
                                                leavingOut: leavesOneOut ? genotype : nil)
                guard any else { continue }
                typed += 1
                observed += model.logLikelihood(p[genotype.0], p[genotype.1], isHomozygote: genotype.0 == genotype.1)
                addResidents(to: &null, frequencies: p.filter { $0 > 0 }, using: &rng)
            }
            guard typed > 0 else {
                individuals.append(ExcludedIndividual(ordinal: row, stratum: strata[home], logLikelihood: nil,
                                                      pValue: nil))
                continue
            }
            let asExtreme = null.count { $0 <= observed }
            individuals.append(ExcludedIndividual(ordinal: row, stratum: strata[home], logLikelihood: observed,
                                                  pValue: Double(asExtreme + 1) / Double(options.iterations + 1)))
        }
        guard individuals.contains(where: { $0.pValue != nil }) else { return nil }
        return ExclusionOutcome(individuals: individuals, simulations: options.iterations)
    }

    /// Adds one locus's log-likelihood to each simulated resident.
    ///
    /// - Parameters:
    ///   - null: The residents' log-likelihoods so far.
    ///   - frequencies: The stratum's allele frequencies, none of them 0.
    ///   - rng: The generator.
    private func addResidents(to null: inout [Double], frequencies p: [Double], using rng: inout RMersenneTwister) {
        let first = rng.sampleIndices(size: null.count, probabilities: p)
        var second = rng.sampleIndices(size: null.count, probabilities: p)
        if model.inbreeding > 0 {
            for i in null.indices where rng.unifRand() < model.inbreeding { second[i] = first[i] }
        }
        let table = p.indices.map { a in p.indices.map { model.logLikelihood(p[a], p[$0], isHomozygote: a == $0) } }
        for i in null.indices { null[i] += table[first[i]][second[i]] }
    }
}
