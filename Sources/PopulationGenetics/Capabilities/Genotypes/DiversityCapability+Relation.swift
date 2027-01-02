//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiversityCapability+Relation.swift
//  PopulationGenetics
//
//  One statistic against another, as in Fis ~ Ho, with a point for each locus
//  or each population.
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

extension DiversityCapability {

    /// Relates statistics to another one.
    ///
    /// - Parameters:
    ///   - statistics: Those on the y-axis, each with a plot of its own.
    ///   - against: The one on the x-axis.
    ///   - by: What each point is: `none` or `locus`, `population`, or a larger grouping.
    ///   - output: `table` for the values alone.
    ///   - dataset: The genotypes, with only the loci asked for.
    ///   - options: What the genotypes offer.
    /// - Returns: The plots, or a table.
    /// - Throws: A `RequestProblem` if the points can't be what was asked for.
    static func relation(of statistics: [DiversityType], to against: DiversityType, by: String, output: String?,
                         dataset: ImportedDataset, options: DiversityPlotOptions) throws -> CapabilityOutput {
        let statistics = statistics.filter { $0 != against }
        guard !statistics.isEmpty else {
            throw RequestProblem(parameter: "against", "Choose two different statistics to relate.")
        }
        guard !["position", "contig", "population_and_locus", "latitude", "longitude",
                "sample_size"].contains(by) else {
            throw RequestProblem(parameter: "by", "With one statistic against another, each point is a locus, a "
                                 + "population or a group of populations. Leave out by: \(by).")
        }
        guard output != "bars", output != "density" else {
            throw RequestProblem(parameter: "output", "One statistic against another is a scatter plot or a table.")
        }
        let all = calculators([against] + statistics, dataset, options)
        let names: [String], values: [[Double?]], unit: String, units: String, source: String
        var notes: [ResultNote] = []
        if by == "none" || by == "locus" {
            (names, unit, units) = (options.loci, "locus", "loci")
            values = all.map { $0.locusValues(sample: .pooled).map(\.value) }
            source = "Computed at each locus from all adults together."
        } else {
            let groups: [DiversityPlotOptions.Group]
            if by == "population" {
                (groups, unit, units) = (options.populations, "population", "populations")
                source = averaged(options)
            } else {
                (groups, notes) = self.groups(in: by, dataset: dataset)
                (unit, units) = (by, "\(by) groups")
                source = "Computed at each locus from a group’s adults together, then averaged over the "
                    + "\(options.loci.count.reportText) loci."
            }
            guard !groups.isEmpty else {
                throw RequestProblem(parameter: "by", "This dataset has no populations, so use by: locus.")
            }
            names = groups.map(\.name)
            values = all.map { calculator in groups.map { calculator.groupValue($0, locus: nil) } }
        }

        func column(_ index: Int, role: DataColumnRole? = nil, rows: [Int]) -> FigureColumn {
            FigureColumn(name: all[index].response.rawValue, role: role,
                         values: .numbers(rows.map { values[index][$0] }))
        }
        let title = "\(statistics.map(\.rawValue).joined(separator: ", ")) against \(against.rawValue)"
        if output == "table" {
            let rows = Array(names.indices)
            let columns = [FigureColumn(name: unit, values: .text(names))] + all.indices.map { column($0, rows: rows) }
            return CapabilityOutput(ResultDocument(title, [
                .table(ResultTable(columns, caption: "\(self.names([against] + statistics)). \(source)")),
            ], notes: notes))
        }
        var blocks: [ResultDocument.Block] = []
        for (index, statistic) in statistics.enumerated() {
            let rows = names.indices.filter { row in [0, index + 1].allSatisfy { values[$0][row]?.isFinite == true } }
            let left = names.count - rows.count
            if left > 0 {
                let absent = left == 1 ? "\(unit) isn’t" : "\(units) aren’t"
                notes.append(.result("\(left.reportText) \(absent) on the plot of \(statistic.rawValue), because it or "
                                     + "\(against.rawValue) can’t be computed there."))
            }
            guard !rows.isEmpty else { continue }
            let r = pearsonCorrelation(rows.compactMap { values[0][$0] }, rows.compactMap { values[index + 1][$0] })
            let correlation = rows.count > 2 && r.isFinite ? " Pearson’s r is \(AnalysisReport.number(r))." : ""
            let caption = "\(statistic.rawValue) against \(against.rawValue) for \(rows.count.reportText) "
                + "\(rows.count == 1 ? unit : units).\(correlation) \(source)"
            blocks.append(.plot(ResultPlot(ResultTable([
                FigureColumn(name: unit, role: .label, values: .text(rows.map { names[$0] })),
                column(0, role: .x, rows: rows), column(index + 1, role: .y, rows: rows),
            ], caption: caption), form: .scatter, xLabel: against.name, yLabel: statistic.name)))
        }
        guard !blocks.isEmpty else { throw RequestProblem("None of the \(units) has values for both statistics.") }
        return CapabilityOutput(ResultDocument(title, blocks, notes: notes))
    }
}
