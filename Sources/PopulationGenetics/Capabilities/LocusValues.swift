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
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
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
    /// The most contigs that get a plot each.
    private static let mostContigs = 40

    /// The loci.
    var loci: [Locus]
    /// The statistics.
    var statistics: [Statistic]
    /// What kind of locus each is, which colors it along the contigs; empty for no kinds.
    var kinds: [String] = []

    /// The contigs some loci are on.
    ///
    /// - Parameter loci: The loci.
    /// - Returns: Their names, in natural order.
    static func contigs(of loci: [Locus]) -> [String] {
        Set(loci.map(\.contig)).subtracting([""]).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    // MARK: - Across loci

    /// The values without where the loci are.
    private var spread: ValueSpread {
        ValueSpread(names: loci.map(\.name), unit: "locus", units: "loci", statistics: statistics)
    }

    /// A density plot of each statistic.
    ///
    /// - Returns: The plots, and a note for each statistic that has none.
    func densities() -> (blocks: [ResultDocument.Block], notes: [ResultNote]) { spread.densities() }

    /// Each statistic's mean, spread and range over the loci.
    ///
    /// - Parameter caption: What the table shows.
    /// - Returns: A row for each statistic, with its multilocus value if it has one.
    func summary(caption: String) -> ResultTable { spread.summary(caption: caption) }

    /// A note on loci without a value, if there are any.
    var missing: ResultNote? {
        let most = statistics.map(\.sorted.count).max() ?? 0
        guard most < loci.count else { return nil }
        return .result("\((loci.count - most).reportText) loci have no value, because too few genotypes vary there or "
                       + "are present.")
    }

    // MARK: - By contig

    /// A plot of each statistic's spread over the loci of each contig.
    ///
    /// - Parameter isMean: Whether to draw the means as bars instead.
    /// - Returns: The plots, and notes on the loci that aren't on them.
    /// - Throws: A `RequestProblem` if no locus has a contig, or there are too many.
    func spreadByContig(isMean: Bool = false) throws -> (blocks: [ResultDocument.Block], notes: [ResultNote]) {
        let contigs = try members()
        var blocks: [ResultDocument.Block] = [], notes: [ResultNote] = []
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
    func contigTable(caption: String) throws -> (table: ResultTable, notes: [ResultNote]) {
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

    /// The contigs in natural order, each with the loci on it.
    private func members() throws -> [(name: String, indices: [Int])] {
        let byName = Dictionary(grouping: loci.indices) { loci[$0].contig }, names = Self.contigs(of: loci)
        guard !names.isEmpty else {
            throw RequestProblem("None of the loci has a contig. Decorate the genotypes with a table of loci, contigs "
                                 + "and positions first.")
        }
        return names.map { ($0, byName[$0] ?? []) }
    }

    /// A note on the loci whose contig is unknown, if there are any.
    private var withoutContig: [ResultNote] {
        let count = loci.count { $0.contig.isEmpty }
        return count == 0 ? [] : [.result("\(count.reportText) of the loci aren’t included because their "
                                         + "contig is unknown.")]
    }

    // MARK: - Along contigs

    /// A plot of each statistic along each contig.
    ///
    /// - Returns: The plots, and notes on the loci that aren't on them.
    /// - Throws: A `RequestProblem` if no locus has a position, or they are on too many contigs.
    func alongContigs() throws -> (blocks: [ResultDocument.Block], notes: [ResultNote]) {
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
                    FigureColumn(name: "locus", role: .label, values: .text(indices.map { loci[$0].name })),
                    FigureColumn(name: "position", role: .x,
                                 values: .numbers(indices.map { Double(loci[$0].location) })),
                    FigureColumn(name: statistic.symbol, role: .y,
                                 values: .numbers(indices.map { statistic.values[$0] })),
                ] + (kinds.isEmpty ? [] : [
                    FigureColumn(name: "kind", role: .series, values: .text(indices.map { kinds[$0] })),
                ]), caption: "\(statistic.symbol) at \(indices.count.reportText) loci by position"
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
    func positionTable(caption: String) throws -> (table: ResultTable, notes: [ResultNote]) {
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
    ///
    /// - Parameter contig: The contig's name.
    /// - Returns: The name, as “Contig 3” if it is only a number or two characters long.
    static func title(_ contig: String) -> String {
        contig.first?.isNumber == true || contig.count <= 2 ? "Contig \(contig)" : contig
    }

    /// The contigs in natural order, each with its loci that have a position, in order along it.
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

    /// Notes on the loci a plot along contigs leaves out.
    private func unplaced(_ groups: [(name: String, indices: [Int])]) -> [ResultNote] {
        let count = loci.count - groups.reduce(0) { $0 + $1.indices.count }
        let note = count == 1 ? "1 locus isn’t shown because it has no position."
            : "\(count.reportText) loci aren’t shown because they have no position."
        return [count > 0 ? .result(note) : nil, missing].compactMap(\.self)
    }
}

private extension String {
    /// The text with "Contig" in lower case, for the middle of a sentence.
    var lowercasedFirst: String {
        hasPrefix("Contig ") ? "contig " + dropFirst("Contig ".count) : self
    }
}
