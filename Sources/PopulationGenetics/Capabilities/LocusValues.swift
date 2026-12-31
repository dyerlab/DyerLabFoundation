//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusValues.swift
//  PopulationGenetics
//
//  Statistics with a value at each locus, as densities, a summary or plots along contigs.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import DyerlabCore
import Foundation
import PresentationZen

/// Statistics with a value at each locus, and the ways to show them.
struct LocusValues {

    /// One statistic.
    struct Statistic {
        /// Its symbol, such as He, which heads its column.
        var symbol: String
        /// Its name, for an axis.
        var name: String
        /// Its value at each locus, in the order of the loci; `nil` where it can't be computed.
        var values: [Double?]
        /// Its value over all the loci, if that isn't their mean.
        var multilocus: Double?

        /// The probability of each value, if it was tested.
        var pValues: [Double?] = []
        /// The multilocus value's probability, if it was tested.
        var multilocusP: Double?

        /// The finite values, in ascending order.
        var sorted: [Double] { values.compactMap(\.self).filter(\.isFinite).sorted() }
    }

    /// The most loci shown as a table alone. With more, their density and a summary come before it.
    static let tableLimit = 20
    /// The fewest loci whose values are drawn as a density.
    private static let fewestForDensity = 5
    /// The most contigs that get a plot each.
    private static let mostContigs = 40

    /// The loci.
    var loci: [Locus]
    /// The statistics.
    var statistics: [Statistic]

    /// The contigs some loci are on.
    ///
    /// - Parameter loci: The loci.
    /// - Returns: Their names, in natural order.
    static func contigs(of loci: [Locus]) -> [String] {
        Set(loci.map(\.contig)).subtracting([""]).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    // MARK: - Across loci

    /// A density plot of each statistic.
    ///
    /// - Returns: The plots, and a note for each statistic that has none.
    func densities() -> (blocks: [ResultDocument.Block], notes: [String]) {
        var blocks: [ResultDocument.Block] = [], notes: [String] = []
        for statistic in statistics {
            let values = statistic.sorted
            guard values.count >= Self.fewestForDensity, values.first != values.last else {
                notes.append(values.count < Self.fewestForDensity
                             ? "\(statistic.symbol) has values at \(values.count) loci, too few for a density."
                             : "\(statistic.symbol) is the same at every locus, so there is no density to draw.")
                continue
            }
            // The names aren't drawn, but copying the values is of little use without them.
            let indices = statistic.values.indices.filter { statistic.values[$0]?.isFinite == true }
            let columns = [
                FigureColumn(name: "locus", values: .text(indices.map { loci[$0].name })),
                FigureColumn(name: statistic.symbol, role: .y, values: .numbers(indices.map { statistic.values[$0] })),
            ]
            let caption = "Density of \(statistic.symbol) across \(values.count.formatted()) loci. The curve is smoothed, "
                + "so it runs a little past the lowest and highest values."
            blocks.append(.plot(ResultPlot(ResultTable(columns, caption: caption), form: .density,
                                           xLabel: statistic.name, yLabel: "Density")))
        }
        return (blocks, notes)
    }

    /// Each statistic's mean, spread and range over the loci.
    ///
    /// - Parameter caption: What the table shows.
    /// - Returns: A row for each statistic, with its multilocus value if it has one.
    func summary(caption: String) -> ResultTable {
        let sorted = statistics.map(\.sorted)
        func column(_ name: String, _ value: ([Double]) -> Double) -> FigureColumn {
            FigureColumn(name: name, values: .numbers(sorted.map { $0.isEmpty ? nil : value($0) }))
        }
        var columns = [
            FigureColumn(name: "statistic", values: .text(statistics.map(\.symbol))),
            FigureColumn(name: "loci", values: .numbers(sorted.map { Double($0.count) })),
            column("mean") { $0.mean() },
            FigureColumn(name: "SD", values: .numbers(sorted.map { $0.count > 1 ? $0.sd() : nil })),
            column("lowest") { $0[0] }, column("25%") { $0.quantile(0.25) }, column("median") { $0.quantile(0.5) },
            column("75%") { $0.quantile(0.75) }, column("highest") { $0[$0.count - 1] },
        ]
        if statistics.contains(where: { $0.multilocus != nil }) {
            columns.insert(FigureColumn(name: "multilocus", values: .numbers(statistics.map(\.multilocus))), at: 1)
        }
        if statistics.contains(where: { !$0.pValues.isEmpty }) {
            columns.append(FigureColumn(name: "multilocus P", values: .numbers(statistics.map(\.multilocusP))))
            columns.append(FigureColumn(name: "loci with P < 0.05", values: .numbers(statistics.map { statistic in
                statistic.pValues.isEmpty ? nil : Double(statistic.pValues.count { ($0 ?? 1) < 0.05 })
            })))
        }
        return ResultTable(columns, caption: caption)
    }

    /// A note on loci without a value, if there are any.
    var missing: String? {
        let most = statistics.map(\.sorted.count).max() ?? 0
        return most < loci.count ? "\((loci.count - most).formatted()) loci have no value, because too few genotypes "
            + "vary there or are present." : nil
    }

    // MARK: - By contig

    /// A plot of each statistic's spread over the loci of each contig.
    ///
    /// - Parameter isMean: Whether to draw the means as bars instead.
    /// - Returns: The plots, and notes on the loci that aren't on them.
    /// - Throws: A `RequestProblem` if no locus has a contig, or there are too many.
    func spreadByContig(isMean: Bool = false) throws -> (blocks: [ResultDocument.Block], notes: [String]) {
        let contigs = try members()
        var blocks: [ResultDocument.Block] = [], notes: [String] = []
        for statistic in statistics {
            let plot = try LocusSpread(symbol: statistic.symbol, name: statistic.name, grouping: "contig",
                                       groups: contigs.map { contig in
                LocusSpread.Group(name: contig.name, values: contig.indices.compactMap { index in
                    guard let value = statistic.values[index], value.isFinite else { return nil }
                    return (loci[index].name, value)
                })
            }, caption: "\(statistic.symbol) at the loci on each contig.", isPaired: false).plot(isMean: isMean)
            blocks.append(plot.block)
            notes += plot.notes
        }
        return (blocks, notes + withoutContig)
    }

    /// Each contig's number of loci and the mean of each statistic over them.
    ///
    /// - Parameter caption: What the table shows.
    /// - Returns: The table, and a note on the loci that aren't in it.
    /// - Throws: A `RequestProblem` if no locus has a contig.
    func contigTable(caption: String) throws -> (table: ResultTable, notes: [String]) {
        let contigs = try members()
        return (ResultTable([
            FigureColumn(name: "contig", values: .text(contigs.map(\.name))),
            FigureColumn(name: "loci", values: .numbers(contigs.map { Double($0.indices.count) })),
        ] + statistics.map { statistic in
            FigureColumn(name: statistic.symbol, values: .numbers(contigs.map { contig in
                let values = contig.indices.compactMap { statistic.values[$0] }.filter(\.isFinite)
                return values.isEmpty ? nil : values.mean()
            }))
        }, caption: caption), withoutContig)
    }

    private func members() throws -> [(name: String, indices: [Int])] {
        let byName = Dictionary(grouping: loci.indices) { loci[$0].contig }, names = Self.contigs(of: loci)
        guard !names.isEmpty else {
            throw RequestProblem("None of the loci has a contig. Decorate the genotypes with a table of loci, contigs "
                                 + "and positions first.")
        }
        return names.map { ($0, byName[$0] ?? []) }
    }

    private var withoutContig: [String] {
        let count = loci.count { $0.contig.isEmpty }
        return count == 0 ? [] : ["\(count.formatted()) of the loci aren’t included because their contig is unknown."]
    }

    // MARK: - Along contigs

    /// A plot of each statistic along each contig.
    ///
    /// - Returns: The plots, and notes on the loci that aren't on them.
    /// - Throws: A `RequestProblem` if no locus has a position, or they are on too many contigs.
    func alongContigs() throws -> (blocks: [ResultDocument.Block], notes: [String]) {
        let groups = try located()
        guard groups.count <= Self.mostContigs else {
            throw RequestProblem("The loci are on \(groups.count) contigs, too many to plot one by one. "
                                 + "Ask for the density across loci instead.")
        }
        let blocks = statistics.flatMap { statistic in
            groups.compactMap { group -> ResultDocument.Block? in
                let indices = group.indices.filter { statistic.values[$0]?.isFinite == true }
                guard !indices.isEmpty else { return nil }
                let place = group.name.isEmpty ? "Position" : Self.title(group.name)
                return .plot(ResultPlot(ResultTable([
                    FigureColumn(name: "locus", values: .text(indices.map { loci[$0].name })),
                    FigureColumn(name: "position", role: .x, values: .numbers(indices.map { Double(loci[$0].location) })),
                    FigureColumn(name: statistic.symbol, role: .y, values: .numbers(indices.map { statistic.values[$0] })),
                ], caption: "\(statistic.symbol) at \(indices.count.formatted()) loci by position"
                    + (group.name.isEmpty ? "." : " on \(Self.title(group.name).lowercasedFirst)."))
                    , form: .positions, xLabel: place, yLabel: statistic.symbol))
            }
        }
        return (blocks, unplaced(groups))
    }

    /// The statistics by locus with each one's contig and position, in map order.
    ///
    /// - Parameter caption: What the table shows.
    /// - Returns: The table, and notes on the loci that aren't in it.
    /// - Throws: A `RequestProblem` if no locus has a position.
    func positionTable(caption: String) throws -> (table: ResultTable, notes: [String]) {
        let groups = try located(), indices = groups.flatMap(\.indices)
        return (ResultTable([
            FigureColumn(name: "locus", values: .text(indices.map { loci[$0].name })),
            FigureColumn(name: "contig", values: .text(indices.map { loci[$0].contig })),
            FigureColumn(name: "position", values: .numbers(indices.map { Double(loci[$0].location) })),
        ] + statistics.map { statistic in
            FigureColumn(name: statistic.symbol, values: .numbers(indices.map { statistic.values[$0] }))
        }, caption: caption), unplaced(groups))
    }

    /// A contig's name with the word before it, unless the name has one.
    static func title(_ contig: String) -> String {
        contig.first?.isNumber == true || contig.count <= 2 ? "Contig \(contig)" : contig
    }

    private func located() throws -> [(name: String, indices: [Int])] {
        let placed = loci.indices.filter { loci[$0].location > 0 }
        guard !placed.isEmpty else {
            throw RequestProblem("None of the loci has a position. Decorate the genotypes with a table of loci, "
                                 + "contigs and positions first.")
        }
        let byName = Dictionary(grouping: placed) { loci[$0].contig }
        return byName.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.map { name in
            (name, (byName[name] ?? []).sorted { loci[$0].location < loci[$1].location })
        }
    }

    private func unplaced(_ groups: [(name: String, indices: [Int])]) -> [String] {
        let count = loci.count - groups.reduce(0) { $0 + $1.indices.count }
        let note = count == 1 ? "1 locus isn’t shown because it has no position."
            : "\(count.formatted()) loci aren’t shown because they have no position."
        return [count > 0 ? note : nil, missing]
            .compactMap(\.self)
    }
}

private extension String {
    /// The text with "Contig" in lower case, for the middle of a sentence.
    var lowercasedFirst: String {
        hasPrefix("Contig ") ? "contig " + dropFirst("Contig ".count) : self
    }
}
