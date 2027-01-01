//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergAnalysis.swift
//  PopulationGenetics
//
//  gstudio's hwe.test() (1.17) for one locus in one set of individuals. The
//  default is the exact test conditional on the allele counts: the closed form
//  for two alleles (Wigginton et al. 2005), and Monte Carlo permutation of the
//  alleles for more (Guo & Thompson 1992), draw for draw with R's seed. The
//  alternative is a chi-square goodness-of-fit test with ℓ(ℓ − 1)/2 degrees of
//  freedom for ℓ alleles and, whenever any expected count is under 5, a
//  continuity correction that shrinks each |O − E| by ½ but never past zero.
//  Without that limit, genotypes with tiny expectations add about ¼/E each and
//  loci in equilibrium look far out of it. Every genotype the alleles can form
//  enters the sum, observed or not. A locus with no genotypes or a single
//  allele has no test (`nil`), where gstudio gives NA.
//  Fixture: `Fixtures/generate_hwe_fixtures.R`.
//
//  Created by Rodney Dyer on 2026.11.16.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// A test for Hardy–Weinberg equilibrium at one locus (`AnalysisType.hardyWeinberg`).
///
/// The exact test holds at any sample size and with rare alleles, so it is the default. The chi-square test needs
/// every expected count to be reasonably large.
///
/// ## Usage
///
/// ```swift
/// if let test = HardyWeinbergAnalysis(matrix: genotypes, locus: 0),
///    let run = test.perform() {
///     print(run.outcome.method, run.outcome.pValue ?? .nan)
/// }
/// ```
public struct HardyWeinbergAnalysis: Analysis {

    /// `AnalysisType.hardyWeinberg`.
    public static let analysisType: AnalysisType = .hardyWeinberg

    /// Fewer individuals than this draws a warning that the chi-square approximation may be poor.
    public static let smallSample = 50

    /// The permutations ``run(options:)`` uses by default for the exact test of three or more alleles, as gstudio does.
    public static let defaultPermutations = 10_000

    /// The locus's name.
    public let locus: String

    /// How the test is made.
    public let method: HardyWeinbergMethod

    /// The stratum tested, or `nil` for the individuals as a whole.
    public let stratum: String?

    /// Every genotype the observed alleles can form, in label order, with its counts.
    public let counts: [GenotypeCount]

    /// The alleles seen.
    public let alleleCount: Int

    /// The individuals genotyped at the locus.
    public var sampleSize: Int { counts.reduce(0) { $0 + $1.observed } }

    /// Whether some genotype is expected fewer than 5 times.
    public var hasSmallExpectations: Bool { counts.contains { $0.expected < 5 } }

    /// Whether the continuity correction is applied: a chi-square test with small expectations.
    public var isCorrected: Bool { method == .chiSquare && hasSmallExpectations }

    /// Whether the P is estimated from permutations: an exact test of three or more alleles.
    public var usesPermutations: Bool { method == .exact && alleleCount > 2 }

    /// Warnings on the sample and the approximation, as gstudio gives them.
    public var notes: [AnalysisNote] {
        let at = stratum.map { "\(locus) in \($0)" } ?? locus
        var notes: [AnalysisNote] = []
        if sampleSize < Self.smallSample {
            notes.append(AnalysisNote(.warning, "Under \(Self.smallSample) individuals at \(at) (\(sampleSize)), so "
                                      + (method == .exact ? "the test has little power."
                                         : "the chi-square approximation may be poor.")))
        }
        if isCorrected {
            notes.append(AnalysisNote(.warning, "Some genotypes are expected fewer than 5 times at \(at), so the "
                                      + "chi-square approximation is unreliable there; use the exact test."))
        }
        return notes
    }

    /// Counts the genotypes at a locus.
    ///
    /// - Parameters:
    ///   - matrix: The genotypes.
    ///   - locus: The locus ordinal.
    ///   - ordinals: The individuals' rows, or `nil` (the default) for every individual. Individuals not genotyped
    ///     at the locus are left out.
    ///   - stratum: The stratum's name, for the report, or `nil`.
    ///   - method: How to test (default ``HardyWeinbergMethod/exact``).
    /// - Returns: `nil` if no individual is genotyped at the locus or it has a single allele.
    public init?(matrix: GenotypeMatrix, locus: Int, over ordinals: [Int]? = nil, stratum: String? = nil,
                 method: HardyWeinbergMethod = .exact) {
        guard matrix.loci.indices.contains(locus) else { return nil }
        let column = matrix.columns[locus]
        let codebook = column.codebook
        var observed: [String: Int] = [:]
        var alleleCounts = [Int](repeating: 0, count: codebook.count)
        var n = 0
        for row in ordinals ?? Array(matrix.individuals.indices) {
            guard let (a, b) = column.alleles(at: row), a != 0, b != 0 else { continue }
            let (x, y) = codebook.label(for: a) <= codebook.label(for: b) ? (a, b) : (b, a)
            observed["\(codebook.label(for: x)):\(codebook.label(for: y))", default: 0] += 1
            alleleCounts[Int(a)] += 1
            alleleCounts[Int(b)] += 1
            n += 1
        }
        let alleles = alleleCounts.indices.filter { $0 > 0 && alleleCounts[$0] > 0 }.map { UInt8($0) }
            .sorted { codebook.label(for: $0) < codebook.label(for: $1) }
        guard n > 0, alleles.count > 1 else { return nil }

        var counts: [GenotypeCount] = []
        for (i, a) in alleles.enumerated() {
            let p = Double(alleleCounts[Int(a)]) / Double(2 * n)
            for b in alleles[i...] {
                let q = Double(alleleCounts[Int(b)]) / Double(2 * n)
                let genotype = "\(codebook.label(for: a)):\(codebook.label(for: b))"
                counts.append(GenotypeCount(genotype: genotype, observed: observed[genotype] ?? 0,
                                            expected: Double(n) * (a == b ? p * q : 2 * p * q)))
            }
        }
        self.locus = matrix.loci[locus].name
        self.stratum = stratum
        self.method = method
        self.counts = counts
        self.alleleCount = alleles.count
    }

    /// Tests the locus.
    ///
    /// - Parameter options: The permutations and seed for the exact test of three or more alleles; every other test
    ///   is analytic and ignores them.
    /// - Returns: The outcome; its P is `nil` when a permutation test is asked for no permutations.
    public func run(options: AnalysisOptions = AnalysisOptions(iterations: defaultPermutations))
        -> HardyWeinbergOutcome? {
        switch method {
        case .exact:
            let p = usesPermutations ? monteCarloP(options: options) : biallelicP()
            return HardyWeinbergOutcome(locus: locus, stratum: stratum, statistic: .nan, degreesOfFreedom: nil,
                                        pValue: p, isCorrected: false, sampleSize: sampleSize, counts: counts,
                                        testMethod: .exact, permutations: usesPermutations ? options.iterations : nil)
        case .chiSquare:
            let correction = isCorrected ? 0.5 : 0
            let chi = counts.reduce(0.0) { sum, count in
                let deviation = max(abs(Double(count.observed) - count.expected) - correction, 0)
                return sum + deviation * deviation / count.expected
            }
            let df = alleleCount * (alleleCount - 1) / 2
            return HardyWeinbergOutcome(locus: locus, stratum: stratum, statistic: chi, degreesOfFreedom: df,
                                        pValue: chiSquareUpperTail(chi, degreesOfFreedom: Double(df)),
                                        isCorrected: isCorrected, sampleSize: sampleSize, counts: counts,
                                        testMethod: .chiSquare)
        }
    }

    // MARK: - Exact tests

    /// The log of a factorial.
    ///
    /// - Parameter k: A non-negative count.
    /// - Returns: ln k!
    private func logFactorial(_ k: Int) -> Double { lgamma(Double(k) + 1) }

    /// Wigginton et al.'s (2005) P for two alleles: the summed probability of every heterozygote count no more likely
    /// than the one seen, given the allele counts.
    ///
    /// - Returns: The P.
    private func biallelicP() -> Double {
        let n = sampleSize
        let heterozygotes = counts.filter { !$0.isHomozygote }.reduce(0) { $0 + $1.observed }
        // Each homozygote's allele copies are twice its count, plus one for each heterozygote.
        let copies = counts.filter { $0.isHomozygote }.map { 2 * $0.observed + heterozygotes }
        let rare = copies.min() ?? 0
        let common = 2 * n - rare
        let constant = logFactorial(n) + logFactorial(rare) + logFactorial(common) - logFactorial(2 * n)
        let candidates = Array(stride(from: rare % 2, through: rare, by: 2))
        let probabilities = candidates.map { h in
            exp(constant + Double(h) * log(2) - logFactorial((rare - h) / 2) - logFactorial(h)
                - logFactorial((common - h) / 2))
        }
        guard let seen = candidates.firstIndex(of: heterozygotes) else { return .nan }
        let limit = probabilities[seen] * (1 + 1e-7)
        return min(1, probabilities.filter { $0 <= limit }.reduce(0, +))
    }

    /// Guo & Thompson's (1992) P for three or more alleles: the 2n allele copies are shuffled and paired into
    /// genotypes, and the P is the share of shuffles whose table is no more likely than the one seen, counting it.
    ///
    /// - Parameter options: The number of shuffles and the seed.
    /// - Returns: The P, or `nil` for no shuffles.
    private func monteCarloP(options: AnalysisOptions) -> Double? {
        guard options.iterations > 0 else { return nil }
        // The copies are laid out as R does: every individual's first allele, then every second one, with the
        // genotypes in label order.
        let observed = counts.filter { $0.observed > 0 }.sorted { $0.genotype < $1.genotype }
        var codes: [String: Int] = [:]
        for name in Set(observed.flatMap { [$0.alleles.0, $0.alleles.1] }).sorted() { codes[name] = codes.count }
        let first = observed.flatMap { Array(repeating: codes[$0.alleles.0] ?? 0, count: $0.observed) }
        let second = observed.flatMap { Array(repeating: codes[$0.alleles.1] ?? 0, count: $0.observed) }
        let n = first.count, K = codes.count
        let logFactorials = (0...n).map(logFactorial)

        // The log probability of a table, leaving out terms fixed by the allele counts.
        var table = [Int](repeating: 0, count: K * K)
        func logProbability(_ copies: [Int]) -> Double {
            for i in table.indices { table[i] = 0 }
            var heterozygotes = 0
            for i in 0..<n {
                let a = copies[i], b = copies[n + i]
                if a != b { heterozygotes += 1 }
                table[min(a, b) * K + max(a, b)] += 1
            }
            return Double(heterozygotes) * log(2) - table.reduce(0.0) { $0 + logFactorials[$1] }
        }

        let copies = first + second
        let limit = logProbability(copies) + 1e-7
        var rng = RMersenneTwister(seed: Int(truncatingIfNeeded: options.seed))
        var asExtreme = 0
        for _ in 0..<options.iterations where logProbability(rng.sample(copies)) <= limit { asExtreme += 1 }
        return Double(asExtreme + 1) / Double(options.iterations + 1)
    }
}
