//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentAnalysis.swift
//  PopulationGenetics
//
//  The assignment test of Paetkau et al. (1995): each individual goes to the stratum where its genotype is
//  most probable. A port of gstudio's assignment_test(), which by default leaves each individual out of its
//  own stratum's frequencies. Fixture: Fixtures/generate_assignment_fixtures.R.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Assigns each individual to its most likely stratum, to measure how well the loci place individuals.
///
/// By default an individual's own alleles are removed from its stratum's frequencies first. Otherwise its genotype
/// pulls those frequencies towards itself and accuracy is overstated, badly so for small samples.
///
/// ```swift
/// if let test = AssignmentAnalysis(matrix: genotypes, strata: populations), let run = test.perform() {
///     print(run.outcome.accuracy)
/// }
/// ```
public struct AssignmentAnalysis: Analysis {

    /// `AnalysisType.assignment`.
    public static let analysisType: AnalysisType = .assignment

    /// How genotype probabilities are computed.
    public let model: GenotypeProbability

    /// Whether each individual is left out of its own stratum's frequencies.
    public let leavesOneOut: Bool

    /// The number of loci.
    public let locusCount: Int

    /// The genotypes and counts.
    let data: AssignmentCounts

    /// The strata, in name order.
    public var strata: [String] { data.strata }

    /// Warns about strata that can't attract their own member, and about testing individuals against themselves.
    public var notes: [AnalysisNote] {
        guard leavesOneOut else {
            return [AnalysisNote(.warning, "Individuals were tested against frequencies that include their own "
                                 + "genotypes, which overstates assignment accuracy.")]
        }
        let sizes = Dictionary(grouping: data.membership) { $0 }.mapValues(\.count)
        let single = sizes.filter { $0.value == 1 }.keys.sorted().map { strata[$0] }
        guard !single.isEmpty else { return [] }
        return [AnalysisNote(.warning, "With a single individual, \(single.joined(separator: ", ")) can't attract "
                             + "its own member once that individual is left out.")]
    }

    /// Creates the test.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes. A genotype missing either allele is skipped, for every stratum.
    ///   - strata: One stratum name per individual.
    ///   - model: How genotype probabilities are computed (default no inbreeding, and 0.01 for an allele a stratum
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

    /// Assigns every individual.
    ///
    /// - Parameter options: Unused; the test is analytic.
    /// - Returns: The assignments, or `nil` if no individual could be assigned.
    public func run(options: AnalysisOptions) -> AssignmentOutcome? {
        let individuals = data.membership.indices.map { row -> AssignedIndividual in
            let home = data.membership[row]
            var logLikelihoods = [Double](repeating: 0, count: strata.count)
            var typed = 0
            for (locus, genotypes) in data.genotypes.enumerated() {
                guard let genotype = genotypes[row] else { continue }
                typed += 1
                for k in strata.indices {
                    let p = data.frequencies(stratum: k, locus: locus,
                                             leavingOut: leavesOneOut && k == home ? genotype : nil).values
                    logLikelihoods[k] += model.logLikelihood(p[genotype.0], p[genotype.1],
                                                             isHomozygote: genotype.0 == genotype.1)
                }
            }
            guard typed > 0, let posterior = GenotypeProbability.posterior(logLikelihoods),
                  let largest = logLikelihoods.max(), let best = logLikelihoods.firstIndex(of: largest) else {
                return AssignedIndividual(ordinal: row, stratum: strata[home], assigned: nil, posterior: nil)
            }
            return AssignedIndividual(ordinal: row, stratum: strata[home], assigned: strata[best],
                                      posterior: posterior[best])
        }
        guard individuals.contains(where: { $0.assigned != nil }) else { return nil }
        return AssignmentOutcome(strata: strata, individuals: individuals)
    }
}
