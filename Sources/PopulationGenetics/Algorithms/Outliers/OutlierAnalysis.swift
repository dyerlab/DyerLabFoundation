//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierAnalysis.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// Looks for loci whose differentiation among populations stands out from that of the others.
///
/// Selection for different alleles in different places raises Fst at a locus and its neighbors, while drift and
/// migration act on every locus alike. Neither method here is a test of selection: each asks whether a locus fits a
/// simple picture of neutral loci, and history the picture leaves out can make a neutral locus stand out too. What they
/// find is worth a closer look, and no more than that.
///
/// Only biallelic loci are tested, because the spread of Fst among neutral loci depends on the number of alleles.
///
/// ```swift
/// if let analysis = OutlierAnalysis(dataset: dataset), let run = analysis.perform(options: OutlierAnalysis.defaults) {
///     print(run.outcome.candidates.map(\.name))
/// }
/// ```
public struct OutlierAnalysis: Analysis {
    /// `AnalysisType.outlierLoci`.
    public static let analysisType: AnalysisType = .outlierLoci
    /// The usual number of simulated loci, for `AnalysisOptions.iterations`.
    public static let defaultSimulations = 200_000
    /// The usual options.
    public static let defaults = AnalysisOptions(iterations: defaultSimulations, seed: 0)

    /// The usual ``fewestAdults``.
    public static let defaultFewestAdults = 5
    /// The usual ``leastHeterozygosity``.
    public static let defaultLeastHeterozygosity = 0.1
    /// The usual ``shareOfPopulations``.
    public static let defaultShareOfPopulations = 0.9
    /// The share of the loci in each tail that the chi-square isn't fitted to.
    static let trim = 0.05
    /// Fitted degrees of freedom below this share of one less than the populations point to related populations.
    static let fewDegrees = 0.75

    /// One locus ready to test.
    struct Sample: Sendable {
        /// The locus's position in the dataset.
        let index: Int
        /// The locus's name.
        let name: String
        /// The adults genotyped at it in each population.
        let sizes: [Int]
        /// Its heterozygosity and Fst.
        let locus: LocusDifferentiation
    }

    /// The methods asked for.
    public let methods: [OutlierMethod]
    /// The false discovery rate.
    public let threshold: Double
    /// The fewest adults genotyped in a population for its allele frequency to be used.
    public let fewestAdults: Int
    /// The share of the populations that must have that many at a locus, as Fst's spread depends on how many do.
    public let shareOfPopulations: Double
    /// The least heterozygosity of a locus that is tested. With a rare allele, Fst can only be small.
    public let leastHeterozygosity: Double
    /// The outcome's label.
    public let tag: AnalysisTag
    /// The populations compared.
    public let populationCount: Int
    /// What was left out of the data, and why.
    public let notes: [AnalysisNote]
    /// The loci that can be tested.
    let samples: [Sample]

    /// Prepares the loci.
    ///
    /// - Parameters:
    ///   - dataset: The genotypes, of which the adults are used.
    ///   - level: The strata level to compare (default `nil`, the populations).
    ///   - methods: The methods (default both).
    ///   - threshold: The false discovery rate (default 0.05).
    ///   - fewestAdults: The fewest adults genotyped in a population at a locus for it to count there (default 5).
    ///   - shareOfPopulations: The share of the populations that must count at a locus, and at least three (default
    ///     0.9).
    ///   - leastHeterozygosity: The least expected heterozygosity of a locus (default 0.1).
    ///   - tag: The outcome's label (default `AnalysisType.outlierLoci.tag`).
    /// - Returns: `nil` if there are fewer than three populations with enough adults, or too few loci for any of the
    ///   methods.
    public init?(dataset: ImportedDataset, level: String? = nil, methods: [OutlierMethod] = OutlierMethod.allCases,
                 threshold: Double = 0.05, fewestAdults: Int = defaultFewestAdults,
                 shareOfPopulations: Double = defaultShareOfPopulations,
                 leastHeterozygosity: Double = defaultLeastHeterozygosity,
                 tag: AnalysisTag = AnalysisType.outlierLoci.tag) {
        let adults = dataset.adultsByStratum(atLeast: fewestAdults, level: level)
        let (partition, names) = StructureLoci.partition(adults.names)
        guard names.count >= 3 else { return nil }
        let needed = max(3, Int((shareOfPopulations * Double(names.count)).rounded(.up)))

        var samples: [Sample] = [], multiallelic = 0, uninformative = 0, incomplete = 0
        for (index, column) in dataset.matrix.columns.enumerated() {
            var copies = [Int](repeating: 0, count: names.count), genotyped = copies, alleles = Set<UInt8>()
            var reference: UInt8 = 0
            for (row, population) in zip(adults.rows, partition) {
                guard let (a, b) = column.alleles(at: row), a != 0, b != 0 else { continue }
                if reference == 0 { reference = a }
                alleles.insert(a)
                alleles.insert(b)
                genotyped[population] += 1
                copies[population] += (a == reference ? 1 : 0) + (b == reference ? 1 : 0)
            }
            let used = names.indices.filter { genotyped[$0] >= fewestAdults }
            if alleles.count > 2 { multiallelic += 1; continue }
            if used.count < needed { incomplete += 1; continue }
            let sizes = used.map { 2 * genotyped[$0] }
            guard let locus = LocusDifferentiation(copies: used.map { copies[$0] }, sizes: sizes),
                  locus.heterozygosity >= leastHeterozygosity else { uninformative += 1; continue }
            samples.append(Sample(index: index, name: dataset.matrix.loci[index].name, sizes: sizes, locus: locus))
        }
        guard methods.contains(where: { samples.count >= $0.fewestLoci }), threshold > 0,
              threshold < 1 else { return nil }

        func loci(_ count: Int) -> String {
            "\(count.reportText) \(count == 1 ? "locus was" : "loci were") not tested"
        }
        var notes: [AnalysisNote] = []
        if !adults.omitted.isEmpty {
            notes.append(AnalysisNote(.assumption, "Populations with fewer than \(fewestAdults) adults were left out: "
                                      + adults.omitted.joined(separator: ", ") + "."))
        }
        if multiallelic > 0 {
            notes.append(AnalysisNote(.assumption, loci(multiallelic) + " because they have more than two alleles."))
        }
        if incomplete > 0 {
            notes.append(AnalysisNote(.assumption, loci(incomplete) + " because fewer than \(needed) of the "
                                      + "\(names.count.reportText) populations have \(fewestAdults) or more adults "
                                      + "genotyped there."))
        }
        if uninformative > 0 {
            notes.append(AnalysisNote(.assumption,
                                      loci(uninformative) + " because their expected heterozygosity is below "
                                      + "\(leastHeterozygosity)."))
        }
        self.methods = OutlierMethod.allCases.filter(methods.contains)
        self.threshold = threshold
        self.fewestAdults = fewestAdults
        self.shareOfPopulations = shareOfPopulations
        self.leastHeterozygosity = leastHeterozygosity
        self.tag = tag
        self.samples = samples
        self.notes = notes
        populationCount = names.count
    }

    /// The number of loci that can be tested.
    public var testedCount: Int { samples.count }

    /// Tests the loci.
    ///
    /// - Parameter options: The loci to simulate under the island model, and the seed.
    /// - Returns: The outcome, or `nil` if no method could be used.
    public func run(options: AnalysisOptions) -> OutlierOutcome? {
        var notes: [AnalysisNote] = []
        // The fit is wanted even if the method isn't, for what it says about the populations.
        let fit = samples.count >= OutlierMethod.chiSquare.fewestLoci ? chiSquare() : nil
        var findings: [OutlierMethod: [OutlierLocus.Finding]] = [:]
        var neutral = LocusDifferentiation.fst(over: samples.map(\.locus)) ?? .nan
        var limits: [ClosedRange<Double>] = []
        if methods.contains(.chiSquare) {
            findings[.chiSquare] = fit?.findings
            if fit == nil {
                notes.append(AnalysisNote(.warning, "The chi-square method wasn’t used, because it needs at least "
                                          + "\(OutlierMethod.chiSquare.fewestLoci) loci to fit and has "
                                          + "\(samples.count.reportText)."))
            }
        }
        if methods.contains(.islandModel), samples.count >= OutlierMethod.islandModel.fewestLoci,
           options.iterations > 0 {
            if neutral > 0 {
                let model = islandModel(options)
                findings[.islandModel] = model.findings
                limits = model.limits
                neutral = model.fst
            } else {
                notes.append(AnalysisNote(.warning,
                                          "The island model wasn’t used, because the populations don’t differ "
                                          + "more than sampling alone would make them."))
            }
        }
        guard !findings.isEmpty else { return nil }

        let expected = Double(populationCount - 1)
        if let degrees = fit?.distribution.degreesOfFreedom, degrees < Self.fewDegrees * expected {
            notes.append(AnalysisNote(.warning, "Fst varies more among loci than it would among "
                + "\(populationCount.reportText) independent populations: it fits a chi-square with "
                + "\(AnalysisReport.number(degrees)) degrees of freedom, not \(populationCount - 1). Some populations "
                + "probably share more history or migrants than others, which makes neutral loci look like outliers, "
                + "above all under the island model."))
        }
        notes.append(AnalysisNote(.warning, "These loci are suggestions, not evidence of selection. Shared history, "
                                  + "bottlenecks, linkage and genotyping errors can also make a locus stand out."))
        let loci = samples.enumerated().map { place, sample in
            OutlierLocus(index: sample.index, name: sample.name, populations: sample.locus.populations,
                         heterozygosity: sample.locus.heterozygosity, fst: sample.locus.fst,
                         findings: findings.compactMapValues { $0[place] })
        }
        return OutlierOutcome(tag: tag, loci: loci, methods: methods.filter { findings[$0] != nil },
                              neutralFst: neutral,
                              degreesOfFreedom: fit?.distribution.degreesOfFreedom, populationCount: populationCount,
                              limits: limits, notes: notes)
    }

    // MARK: - Methods

    /// Fits the middle of the distribution and tests every locus's upper tail. If more loci are called than were
    /// trimmed, the fit is made again from below them.
    private func chiSquare() -> (distribution: TruncatedChiSquare, findings: [OutlierLocus.Finding])? {
        let values = samples.map(\.locus.fst)
        var rest = values.sorted(), best: (TruncatedChiSquare, [OutlierLocus.Finding])?
        for _ in 0..<10 {
            guard let fit = TruncatedChiSquare(fitting: rest, from: empiricalQuantile(rest, probability: Self.trim),
                                               to: empiricalQuantile(rest, probability: 1 - Self.trim)) else { break }
            let found = called(values.map(fit.upperTail), values.map { _ in .high })
            best = (fit, found)
            let left = zip(values, found).filter { !$1.isOutlier }.map(\.0).sorted()
            guard left.count < rest.count, left.count >= OutlierMethod.chiSquare.fewestLoci / 2 else { break }
            rest = left
        }
        return best
    }

    /// Simulates neutral loci at the Fst of the loci that aren't outliers, which are found by doing it again.
    private func islandModel(_ options: AnalysisOptions)
        -> (fst: Double, findings: [OutlierLocus.Finding], limits: [ClosedRange<Double>]) {
        let designs = samples.map(\.sizes)
        var isNeutral = samples.map { _ in true }, seen: Set<[Bool]> = []
        while true {
            seen.insert(isNeutral)
            let kept = zip(samples, isNeutral).filter(\.1).map(\.0.locus)
            let fst = min(0.99, max(1e-4, LocusDifferentiation.fst(over: kept) ?? 1e-4))
            let null = IslandModelNull(differentiation: fst, designs: designs, count: options.iterations,
                                       minimum: leastHeterozygosity, seed: options.seed)
            let tails = concurrentMap(count: samples.count) { null.tails(of: samples[$0].locus) }
            let findings = called(tails.map { min(1, 2 * min($0.upper, $0.lower)) },
                                  tails.map { $0.upper <= $0.lower ? .high : .low })
            let next = findings.map { !$0.isOutlier }
            if seen.count >= 5 || seen.contains(next) || next.count(where: { $0 }) < samples.count / 2 {
                return (fst, findings, samples.map { null.range(at: $0.locus.heterozygosity, holding: 0.99) })
            }
            isNeutral = next
        }
    }

    /// Turns P-values into findings, calling the loci whose q is at or below the threshold.
    private func called(_ pValues: [Double], _ directions: [OutlierLocus.Direction]) -> [OutlierLocus.Finding] {
        let q = benjaminiHochberg(pValues)
        return pValues.indices.map { index in
            OutlierLocus.Finding(pValue: pValues[index], qValue: q[index], direction: directions[index],
                                 isOutlier: q[index] <= threshold)
        }
    }
}
