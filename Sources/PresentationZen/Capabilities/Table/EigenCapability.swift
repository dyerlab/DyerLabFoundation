//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EigenCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Decomposes a symmetric matrix.
public enum EigenCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "eigendecomposition", title: "Eigendecomposition",
        summary: "Eigenvalues and eigenvectors of a symmetric matrix dataset.",
        isNotFor: "Finding components of ordinary columns: use principal_components.",
        synonyms: ["eigenvalues", "eigenvectors", "spectral decomposition"],
        example: "Find the eigenvalues of this matrix",
        accepts: .table, requirements: [DataRequirement(2, .numericColumns)],
        parameters: [ParameterDescription("vectors", "How many eigenvectors to report.", .integer(0...20),
                                          whenOmitted: .uses(.integer(2)))])

    /// Decomposes the matrix.
    ///
    /// - Parameters:
    ///   - input: The matrix.
    ///   - arguments: How many vectors to report.
    ///   - context: The matrix's name.
    /// - Returns: Tables of values and vectors.
    /// - Throws: A ``RequestProblem`` if the table isn't a finite symmetric matrix.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        guard let (names, values) = input.squareMatrix(), values.allSatisfy({ $0.allSatisfy(\.isFinite) }),
              names.indices.allSatisfy({ i in names.indices.allSatisfy { j in
                  abs(values[i][j] - values[j][i]) <= 1e-9 * max(1, abs(values[i][j]))
              } }), let eigen = SymmetricEigendecomposition(Matrix(names.count, names.count, values.flatMap(\.self)))
        else { throw RequestProblem("This needs a symmetric matrix with no missing or infinite values.") }
        let count = min(arguments.integer("vectors"), names.count)
        var blocks: [ResultDocument.Block] = [.table(ResultTable([
            FigureColumn(name: "order", values: .numbers((1...names.count).map(Double.init))),
            FigureColumn(name: "eigenvalue", values: .numbers(eigen.values)),
        ], caption: "Largest first."))]
        if count > 0 {
            blocks.append(.table(ResultTable([FigureColumn(name: "unit", values: .text(names))] + (0..<count).map {
                FigureColumn(name: "vector \($0 + 1)", values: .numbers(eigen.vectors.getCol(c: $0)))
            }, caption: "Unit-length eigenvectors. Their signs are arbitrary.")))
        }
        return CapabilityOutput(ResultDocument("Eigendecomposition", blocks))
    }
}
