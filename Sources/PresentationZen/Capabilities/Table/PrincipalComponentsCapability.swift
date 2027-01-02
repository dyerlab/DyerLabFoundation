//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PrincipalComponentsCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Finds the principal components of a table's columns.
public enum PrincipalComponentsCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "principal_components", title: "Principal components",
        summary: "Principal component analysis of numeric columns: variance explained, loadings and scores.",
        isNotFor: "Genotypes: use genotype_principal_components.",
        synonyms: ["PCA", "ordination"], example: "Run a PCA of the climate columns",
        accepts: .table, requirements: [DataRequirement(2, .numericColumns), DataRequirement(3, .rows)],
        parameters: [
            ParameterDescription("columns", "The columns to include, two or more.", .names(.numericColumns),
                                 allowsSeveral: true, whenOmitted: .means("all numeric columns")),
            ParameterDescription("standardize", "Whether to divide each column by its standard deviation, so columns "
                                 + "in different units count equally. Columns are always centred.", .flag,
                                 whenOmitted: .uses(.flag(true))),
            ParameterDescription("components", "How many components to report.", .integer(1...20),
                                 whenOmitted: .uses(.integer(2))),
        ])

    /// Finds the components.
    ///
    /// - Parameters:
    ///   - input: The table.
    ///   - arguments: The columns, scaling and number of components.
    ///   - context: The table's name.
    /// - Returns: Tables of variance, loadings and scores, and a plot of the first two components.
    /// - Throws: A ``RequestProblem`` if there are too few columns or rows, or a constant column to standardize.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        let names = arguments.list("columns") ?? input.profile.names[.numericColumns] ?? []
        let (rows, data) = input.completeRows(of: names)
        guard names.count >= 2, rows.count >= 3 else {
            throw RequestProblem("A PCA needs two columns and three complete rows; there are \(names.count) and "
                                 + "\(rows.count.reportText).")
        }
        if arguments.flag("standardize") {
            for j in names.indices {
                let sd = data.getCol(c: j).sd()
                guard sd > 0 else {
                    throw RequestProblem(parameter: "columns", "“\(names[j])” is constant, so it can’t be "
                                         + "standardized. Leave it out, or set standardize to false.")
                }
                for i in rows.indices { data[i, j] /= sd }
            }
        }
        guard let pca = PRComp(data) else { throw RequestProblem("The decomposition failed.") }
        let labels = input.rowNames
        return CapabilityOutput(ResultDocument(
            "Principal components",
            PrincipalComponentsReport(sdev: pca.sdev, rotation: pca.rotation, scores: pca.x, variables: names,
                                      units: rows.map { labels[$0] }).blocks(arguments.integer("components")),
            notes: rows.count == input.rowCount ? []
                : [.method("\((input.rowCount - rows.count).reportText) rows with a missing value were left out.")]))
    }
}
