//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DiagnosticCheck.swift
//  PopulationGenetics
//
//  One line of a population graph's sampling diagnostics.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A property of the sampling design or graph, judged against a guide value where there is one.
public struct DiagnosticCheck: Sendable, Hashable, Identifiable {

    /// What the check is about.
    public enum Section: String, Sendable, CaseIterable, Codable {
        /// The sampling design.
        case design = "Design"
        /// How the graph was estimated from the genotypes.
        case estimate = "Estimate"
        /// The graph's topology.
        case graph = "Graph"
        /// Another design, for comparison.
        case reference = "Reference"
    }

    /// Whether a check passed.
    public enum Status: String, Sendable, CaseIterable, Codable {
        /// It meets the guide value.
        case ok
        /// It doesn't.
        case warn
    }

    /// The section it belongs to.
    public let section: Section

    /// What was checked.
    public let name: String

    /// The value found.
    public let value: String

    /// The value wanted, or `nil` for a value reported without one.
    public let threshold: String?

    /// Whether it passed, or `nil` without a threshold.
    public let status: Status?

    /// What a warning means for the analysis, or more about the value.
    public let note: String?

    /// The check's name.
    public var id: String { name }

    /// Creates a check.
    ///
    /// - Parameters:
    ///   - section: The section it belongs to.
    ///   - name: What was checked.
    ///   - value: The value found.
    ///   - threshold: The value wanted, or `nil`.
    ///   - status: Whether it passed, or `nil`.
    ///   - note: What it means, or `nil`.
    public init(_ section: Section, _ name: String, value: String, threshold: String? = nil, status: Status? = nil,
                note: String? = nil) {
        self.section = section
        self.name = name
        self.value = value
        self.threshold = threshold
        self.status = status
        self.note = note
    }
}
