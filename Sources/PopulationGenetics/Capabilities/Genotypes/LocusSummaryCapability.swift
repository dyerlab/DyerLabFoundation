//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusSummaryCapability.swift
//  PopulationGenetics
//
//  Describes the kinds of loci genotyped.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import DyerlabCore
import PresentationZen

/// Describes the loci: how many there are of each kind, how complete they are, and where.
public enum LocusSummaryCapability: Capability {

    /// The frequency below which a biallelic locus's rarer allele is called rare.
    private static let rare = 0.05

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "locus_summary", title: "Locus summary",
        summary: "What the loci are like: whether they have map positions, how many are on each contig, how many are "
            + "monomorphic, biallelic or multiallelic, their diversity, and how complete their genotypes are.",
        isNotFor: "Who was sampled: use population_summary. A statistic at each locus or by locus "
            + "position: use genetic_diversity or differentiation_by_locus directly; they say if positions are missing.",
        synonyms: ["marker summary", "kinds of loci", "how many loci", "missing data by locus",
                                                           "loci per contig", "loci per chromosome", "map positions"],
        example: "Summarize the loci", accepts: .genotypes, requirements: [DataRequirement(1, .loci)])

    /// Describes the loci.
    ///
    /// - Parameters:
    ///   - input: The genotypes.
    ///   - arguments: None.
    ///   - context: The dataset's name.
    /// - Returns: Where the loci are, tables of their kinds and of all of them, and one of the contigs if there
    ///   are several.
    public static func perform(_ input: ImportedDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let adults = input.adultOrdinals, loci = input.matrix.loci
        let found = input.matrix.columns.map { column in
            (frequencies: column.frequencies(over: adults),
             genotyped: adults.isEmpty ? 0 : 100 * Double(adults.count { !column.isEmpty(at: $0) }) / Double(adults.count))
        }
        let kinds: [(name: String, includes: (Double) -> Bool)] = [
            ("biallelic", { $0 == 2 }), ("multiallelic", { $0 > 2 }), ("monomorphic", { $0 == 1 }),
            ("no genotypes", { $0 == 0 }),
        ]
        let groups = kinds.map { kind in (name: kind.name, loci: found.filter { kind.includes($0.frequencies.A) }) }
            .filter { !$0.loci.isEmpty }
        func mean(_ statistic: DiversityType) -> [Double?] {
            groups.map { group in
                let values = group.loci.compactMap { statistic.value(of: $0.frequencies) }.filter(\.isFinite)
                return values.isEmpty ? nil : values.mean()
            }
        }
        let table = ResultTable([
            FigureColumn(name: "kind", values: .text(groups.map(\.name))),
            FigureColumn(name: "loci", values: .numbers(groups.map { Double($0.loci.count) })),
            FigureColumn(name: "% of loci", values: .numbers(groups.map {
                100 * Double($0.loci.count) / Double(loci.count)
            })),
            FigureColumn(name: "mean A", values: .numbers(mean(.A))),
            FigureColumn(name: "mean Ae", values: .numbers(mean(.Ae))),
            FigureColumn(name: "mean Ho", values: .numbers(mean(.Ho))),
            FigureColumn(name: "mean He", values: .numbers(mean(.He))),
            FigureColumn(name: "genotyped (%)", values: .numbers(groups.map { $0.loci.map(\.genotyped).mean() })),
        ], caption: "Loci by the number of alleles seen among all \(adults.count.formatted()) adults together. A is the "
            + "number of alleles, Ae the effective number, and Ho and He the observed and expected heterozygosity.")

        let complete = found.map(\.genotyped)
        let rarer = found.filter { $0.frequencies.A == 2 }.map { min($0.frequencies.largest, 1 - $0.frequencies.largest) }
        var statistics: [(name: String, value: Double?)] = [
            ("loci", Double(loci.count)),
            ("most alleles at a locus", found.map(\.frequencies.A).max()),
            ("genotyped, mean over loci (%)", complete.mean()),
            ("genotyped, least complete locus (%)", complete.min()),
            ("loci missing over a tenth of their genotypes", Double(complete.count { $0 < 90 })),
        ]
        if !rarer.isEmpty {
            statistics.append(("biallelic loci whose rarer allele is below \(rare)", Double(rarer.count { $0 < rare })))
        }
        var blocks: [ResultDocument.Block] = [.text(places(of: loci))]
        if let contigs = contigTable(loci) { blocks.append(.table(contigs)) }
        blocks += [.table(table), .table(ResultTable(statistics: statistics))]
        return CapabilityOutput(ResultDocument("Loci", blocks, notes: loci.contains { $0.location > 0 }
            ? [] : ["Decorate the genotypes with a table of loci to add their contigs and positions."]))
    }

    /// Whether the loci have contigs and map positions, in words.
    private static func places(of loci: [Locus]) -> String {
        let contigs = LocusValues.contigs(of: loci), positions = loci.map(\.location).filter { $0 > 0 }
        let count = "\(loci.count.formatted()) \(loci.count == 1 ? "locus" : "loci")"
        let place = switch contigs.count {
        case 0: "\(count), with no contigs recorded."
        case 1: "\(count) on one contig, \(contigs[0])."
        default: "\(count) on \(contigs.count.formatted()) contigs."
        }
        guard let first = positions.min(), let last = positions.max() else {
            return place + " No map positions are recorded."
        }
        let share = positions.count == loci.count ? "All of them" : "\(positions.count.formatted()) of them"
        // Positions on different contigs have no common range.
        let range = contigs.count > 1 ? "" : ", from \(first.formatted()) to \(last.formatted())"
        return "\(place) \(share) have map positions in base pairs (bp)\(range)."
    }

    /// The loci on each contig, or `nil` if there is only one or none is known.
    private static func contigTable(_ loci: [Locus]) -> ResultTable? {
        let contigs = LocusValues.contigs(of: loci)
        guard contigs.count > 1 else { return nil }
        let members = Dictionary(grouping: loci, by: \.contig)
        let names = contigs + (members[""] == nil ? [] : [""])
        let positions = names.map { (members[$0] ?? []).map(\.location).filter { $0 > 0 }.map(Double.init).sorted() }
        var columns = [
            FigureColumn(name: "contig", values: .text(names.map { $0.isEmpty ? "unknown" : $0 })),
            FigureColumn(name: "loci", values: .numbers(names.map { Double(members[$0]?.count ?? 0) })),
        ]
        if positions.contains(where: { !$0.isEmpty }) {
            columns += [
                FigureColumn(name: "with a position", values: .numbers(positions.map { Double($0.count) })),
                FigureColumn(name: "first (bp)", values: .numbers(positions.map(\.first))),
                FigureColumn(name: "last (bp)", values: .numbers(positions.map(\.last))),
                FigureColumn(name: "mean spacing (bp)", values: .numbers(zip(names, positions).map { name, places in
                    guard !name.isEmpty, places.count > 1 else { return nil }
                    return ((places[places.count - 1] - places[0]) / Double(places.count - 1)).rounded()
                })),
            ]
        }
        return ResultTable(columns, caption: "Loci on each contig.")
    }
}

private extension AlleleFrequencies {
    /// The most common allele's frequency.
    var largest: Double { frequencies().max() ?? 0 }
}
