//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RequestCondition.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract

/// One condition on populations or loci, in the terms of the service's `filter_populations`, `select_groups` and
/// `filter_loci`.
struct RequestCondition: Hashable, Sendable {

    /// What has to be true.
    enum Test: Hashable, Sendable {
        /// A number compares this way with a value: `greater_than`, `at_least`, `less_than`, `at_most` or `equal_to`.
        case number(comparison: String, value: Double)
        /// The population is in one of these groups, or in none of them.
        case groups([String], isNegated: Bool)
        /// Each locus's value compares this way with a value, or is `between` it and an upper one.
        case locus(comparison: String, value: Double, upper: Double?)
    }

    /// `latitude`, `longitude`, `individuals`, or a fact or grouping of the dataset's; for loci a
    /// statistic such as `MAF`, `Ae` or `theta`.
    var quantity: String
    /// What has to be true of it.
    var test: Test

    /// The request that keeps or removes the populations or loci meeting the condition.
    ///
    /// - Parameter removes: Whether they are removed.
    /// - Returns: The request.
    func request(removes: Bool) -> AnalysisRequest {
        switch test {
        case .number(let comparison, let value):
            AnalysisRequest(capability: "filter_populations", options: [
                "action": .string(removes ? "remove" : "keep"), "quantity": .string(quantity),
                "comparison": .string(comparison), "value": .number(value),
            ])
        case .groups(let groups, let isNegated):
            AnalysisRequest(capability: "select_groups", options: [
                "action": .string(removes != isNegated ? "remove" : "keep"), "grouping": .string(quantity),
                "groups": .array(groups.map(JSONValue.string)),
            ])
        case .locus(let comparison, let value, let upper):
            AnalysisRequest(capability: "filter_loci", options: [
                "action": .string(removes ? "remove" : "keep"), "quantity": .string(quantity),
                "comparison": .string(comparison), "value": .number(value),
            ].merging(upper.map { ["upper": .number($0)] } ?? [:]) { $1 })
        }
    }
}
