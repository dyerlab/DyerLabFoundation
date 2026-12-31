//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MantelCapability.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Tests whether two distance matrices are correlated.
public enum MantelCapability: Capability {

    /// What it is, what it needs and its options.
    public static let description = CapabilityDescription(
        id: "mantel_test", title: "Mantel test",
        summary: "Whether two distance matrices among the same units are correlated, tested by permuting the units.",
        isNotFor: "Genetic against geographic distance from genotypes, which isolation_by_distance does in one step.",
        synonyms: ["matrix correlation"], example: "Mantel test of genetic distance against climate distance",
        accepts: .table, requirements: [DataRequirement(3, .rows)],
        parameters: [
            ParameterDescription("predictor", "The distance matrix to test against. The units are matched by name.",
                                 .dataset(.table)),
            ParameterDescription("method", "The coefficient.", .choice([
                ParameterChoice("pearson", "Pearson"), ParameterChoice("spearman", "Spearman", synonyms: ["rank"]),
            ]), whenOmitted: .uses(.text("pearson"))),
            .permutations(default: 999), .seed,
        ])

    /// Runs the test.
    ///
    /// - Parameters:
    ///   - input: The response matrix.
    ///   - arguments: The coefficient, permutations and seed.
    ///   - context: The predictor matrix.
    /// - Returns: The correlation and its test.
    /// - Throws: A ``RequestProblem`` if either isn't a square matrix or their units differ.
    public static func perform(_ input: TableDataset, _ arguments: CapabilityArguments,
                               context: CapabilityContext) throws -> CapabilityOutput {
        guard let response = input.squareMatrix(),
              let predictor = (context.others["predictor"] as? TableDataset)?.squareMatrix() else {
            throw RequestProblem("Both datasets must be distance matrices: as many numeric columns as rows, with the "
                                 + "same names in the same order. genetic_distances and row_distances make them.")
        }
        let position = Dictionary(uniqueKeysWithValues: predictor.names.enumerated().map { ($1, $0) })
        let order = response.names.compactMap { position[$0] }
        guard order.count == response.names.count, order.count == predictor.names.count else {
            throw RequestProblem(parameter: "predictor", "The two matrices don’t have the same units.")
        }
        guard let analysis = MantelAnalysis(
            response: response.values, predictor: order.map { i in order.map { predictor.values[i][$0] } },
            names: response.names, method: CorrelationMethod(rawValue: arguments.text("method") ?? "") ?? .pearson
        ) else { throw RequestProblem("The predictor has missing or infinite distances, or too few pairs are left.") }
        return try CapabilityOutput(ResultDocument(mantel: analysis, "Mantel test", arguments, context))
    }
}
