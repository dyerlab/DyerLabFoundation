//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ColumnSummaryCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import DyerlabCore

/// Describes each numeric column of a table.
public enum ColumnSummaryCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "summarize_columns", title: "Column summary",
        summary: "Count, mean, standard deviation, median, quartiles and range of each numeric column.",
        synonyms: ["descriptive statistics", "summary statistics", "average"],
        example: "Give me the mean and standard deviation of each column",
        accepts: .table, requirements: [DataRequirement(1, .numericColumns)],
        parameters: [ParameterDescription("columns", "The columns to describe.", .names(.numericColumns),
                                          allowsSeveral: true, whenOmitted: .means("all numeric columns"))])

    /// Describes the columns.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The columns.
    ///   - context: The table's name.
    /// - Returns: A table with a row per column.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) -> CapabilityOutput {
        let names = arguments.list("columns") ?? input.profile.names[.numericColumns] ?? []
        let values = names.map { input.numbers($0).compactMap(\.self).filter(\.isFinite) }
        func column(_ name: String, _ statistic: ([Double]) -> Double?) -> FigureColumn {
            FigureColumn(name: name, values: .numbers(values.map { $0.isEmpty ? nil : statistic($0) }))
        }
        let table = ResultTable([
            FigureColumn(name: "column", values: .text(names)),
            FigureColumn(name: "n", values: .numbers(values.map { Double($0.count) })),
            FigureColumn(name: "missing", values: .numbers(values.map { Double(input.rowCount - $0.count) })),
            column("mean") { $0.mean() }, column("sd") { $0.count > 1 ? $0.sd() : nil }, column("min") { $0.min() },
            column("q1") { $0.quantile(0.25) }, column("median") { $0.median() },
            column("q3") { $0.quantile(0.75) }, column("max") { $0.max() },
        ], caption: "sd is the sample standard deviation. Missing counts blank and non-finite "
            + "values, which are left out.")
        return CapabilityOutput(ResultDocument("Column summary", [.table(table)]))
    }
}
