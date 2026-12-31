//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RowDistanceCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Measures distances between a table's rows.
public enum RowDistanceCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "row_distances", title: "Row distances",
        summary: "Euclidean distances between the rows of a table, as a new distance-matrix dataset that mantel_test "
            + "can use.",
        isNotFor: "Genetic or geographic distances between populations: use genetic_distances.",
        synonyms: ["distance matrix", "environmental distance", "dissimilarity"],
        example: "Make a distance matrix from the climate columns",
        accepts: .table, requirements: [DataRequirement(1, .numericColumns), DataRequirement(2, .rows)],
        parameters: [
            ParameterDescription("columns", "The columns to measure over.", .names(.numericColumns),
                                 allowsSeveral: true),
            ParameterDescription("standardize", "Whether to divide each column by its standard deviation first.", .flag,
                                 whenOmitted: .uses(.flag(false))),
        ], makes: .table)

    /// Measures the distances.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The columns and scaling.
    ///   - context: The table's name.
    /// - Returns: A summary, and the matrix as a dataset.
    /// - Throws: A ``RequestProblem`` if a row is incomplete, there are too many rows or a column is constant.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let names = arguments.list("columns") ?? []
        let (rows, data) = input.completeRows(of: names)
        guard rows.count == input.rowCount else {
            throw RequestProblem(parameter: "columns", "\(input.rowCount - rows.count) rows lack a value in these "
                                 + "columns, so they have no distances.")
        }
        guard rows.count <= DistanceMatrixReport.maximumSize else { throw DistanceMatrixReport.tooLarge(rows.count) }
        if arguments.flag("standardize") {
            for j in names.indices {
                let sd = data.getCol(c: j).sd()
                guard sd > 0 else { throw RequestProblem(parameter: "columns", "“\(names[j])” is constant.") }
                for i in rows.indices { data[i, j] /= sd }
            }
        }
        let points = rows.indices.map { data.getRow(r: $0) }
        let values = points.map { a in points.map { b in euclideanDistance(a, b) } }
        return try DistanceMatrixReport.output(title: "Row distances", names: input.rowNames, values: values,
                                               description: "Euclidean distance over \(names.joined(separator: ", ")).",
                                               dataset: "\(context.datasetName) distances")
    }
}
