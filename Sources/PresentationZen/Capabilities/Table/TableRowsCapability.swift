//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TableRowsCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Shows some of a table's rows.
public enum TableRowsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "table_rows", title: "Table rows",
        summary: "Shows some rows and columns of a table dataset, such as part of a distance matrix.",
        synonyms: ["show data", "print table", "head"], example: "Show the first 10 rows",
        accepts: .table, requirements: [DataRequirement(1, .rows)],
        parameters: [
            ParameterDescription("columns", "The columns to show.", .names(.columns), allowsSeveral: true,
                                 whenOmitted: .means("the first 12 columns")),
            ParameterDescription("first", "The first row to show, counting from 1.", .integer(1...Int(Int32.max)),
                                 whenOmitted: .uses(.integer(1))),
            ParameterDescription("count", "How many rows to show.", .integer(1...200),
                                 whenOmitted: .uses(.integer(20))),
        ])

    /// Shows the rows.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The rows and columns.
    ///   - context: The table's name.
    /// - Returns: A table.
    /// - Throws: A ``RequestProblem`` if the table ends before the first row asked for.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let first = arguments.integer("first") - 1
        guard first < input.rowCount else {
            throw RequestProblem(parameter: "first", "The table has \(input.rowCount.reportText) rows.")
        }
        let columns = arguments.list("columns").map { names in names.compactMap { name in
            input.columns.first { $0.name == name }
        } } ?? Array(input.columns.prefix(12))
        let last = min(input.rowCount, first + arguments.integer("count"))
        let table = ResultTable(columns, caption: "Rows \(first + 1)–\(last) of \(input.rowCount.reportText); "
                                + "\(columns.count.reportText) of \(input.columns.count.reportText) columns.")
            .rows(first..<last)
        return CapabilityOutput(ResultDocument(context.datasetName, [.table(table)]))
    }
}
