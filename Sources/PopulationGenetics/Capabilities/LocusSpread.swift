//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocusSpread.swift
//  PopulationGenetics
//
//  The values at many loci in each of several groups, as a plot.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZen

/// Values of a statistic at the loci of several groups, plotted by how many each group has.
struct LocusSpread {
    /// One group.
    struct Group {
        /// Its name.
        var name: String
        /// The loci with a value, and their values.
        var values: [(locus: String, value: Double)]
    }

    /// The most groups drawn side by side.
    private static let mostGroups = 200

    /// The statistic's symbol, such as Ae.
    var symbol: String
    /// Its name, for the axis.
    var name: String
    /// What the groups are, such as population.
    var grouping: String
    /// The groups.
    var groups: [Group]
    /// What the values are, to open the caption.
    var caption: String
    /// Whether each group has the same loci.
    var isPaired: Bool

    /// The plot: violins, or bars if no group has more than one value.
    ///
    /// - Parameter isMean: Whether to draw each group's mean as a bar instead.
    /// - Returns: The plot, and a note on groups that aren't in it.
    /// - Throws: A `RequestProblem` if there is nothing to draw or there are too many groups.
    func plot(isMean: Bool = false) throws -> (block: ResultDocument.Block, notes: [ResultNote]) {
        let shown = groups.filter { !$0.values.isEmpty }, absent = groups.filter(\.values.isEmpty).map(\.name)
        guard !shown.isEmpty else { throw RequestProblem("\(symbol) has no values to plot.") }
        guard shown.count <= Self.mostGroups else {
            throw RequestProblem("There are \(shown.count) groups, too many to draw side by side. Ask for a table "
                                 + "instead.")
        }
        let notes: [ResultNote] = absent.isEmpty ? []
            : [.result("\(symbol) has no values in \(absent.joined(separator: ", ")).")]
        let most = shown.map(\.values.count).max() ?? 0
        func result(_ columns: [FigureColumn], _ form: PlotForm, _ words: String) -> ResultDocument.Block {
            .plot(ResultPlot(ResultTable(columns, caption: "\(caption) \(words)"), form: form, xLabel: grouping,
                             yLabel: name))
        }
        if isMean || most == 1 {
            return (result([
                FigureColumn(name: grouping, role: .x, values: .text(shown.map(\.name))),
                FigureColumn(name: symbol, role: .y, values: .numbers(shown.map { group in
                    group.values.reduce(0) { $0 + $1.value } / Double(group.values.count)
                })),
            ], .bars, most == 1 ? "There is one locus in each \(grouping)." : "Bars are means over loci."), notes)
        }
        let shape = shown.count > ViolinPlot.violinLimit
            ? "Boxes span the middle half of the loci, with a line at the median and whiskers to the lowest and "
              + "highest."
            : "Widths show how the values are spread, each scaled to the same greatest width."
        let pairing = isPaired ? " The same loci are in every \(grouping), so overlap doesn’t show that they "
                                 + "are alike." : ""
        return (result([
            FigureColumn(name: "locus", values: .text(shown.flatMap { $0.values.map(\.locus) })),
            FigureColumn(name: grouping, role: .x, values: .text(shown.flatMap { group in
                group.values.map { _ in group.name }
            })),
            FigureColumn(name: symbol, role: .y, values: .numbers(shown.flatMap { $0.values.map(\.value) })),
        ], .violins, "\(shape) Dots are means over loci.\(pairing)"), notes)
    }
}
