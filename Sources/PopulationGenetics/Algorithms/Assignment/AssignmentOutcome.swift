//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentOutcome.swift
//  PopulationGenetics
//
//  The assignments of every individual and how many went home.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// Every individual's most likely stratum.
public struct AssignmentOutcome: AnalysisOutcome {

    /// The strata, in name order.
    public let strata: [String]

    /// One row per individual, in the data's order.
    public let individuals: [AssignedIndividual]

    /// `AnalysisType.assignment`.
    public var analysisType: AnalysisType { .assignment }

    /// `AnalysisType.assignment`'s tag.
    public var tag: AnalysisTag { AnalysisType.assignment.tag }

    /// How many individuals could be assigned.
    public var assignedCount: Int { individuals.count { $0.assigned != nil } }

    /// How many were assigned to the stratum they were sampled in.
    public var correctCount: Int { individuals.count { $0.assigned == $0.stratum } }

    /// The share of assigned individuals that were assigned to the stratum they were sampled in.
    public var accuracy: Double { Double(correctCount) / Double(assignedCount) }

    /// ``accuracy``.
    public var statistic: Double { accuracy }

    /// How many individuals sampled in one stratum were assigned to another.
    ///
    /// - Parameters:
    ///   - origin: The stratum sampled.
    ///   - destination: The stratum assigned.
    /// - Returns: The count.
    public func count(sampledIn origin: String, assignedTo destination: String) -> Int {
        individuals.count { $0.stratum == origin && $0.assigned == destination }
    }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - strata: The strata, in name order.
    ///   - individuals: One row per individual.
    public init(strata: [String], individuals: [AssignedIndividual]) {
        self.strata = strata
        self.individuals = individuals
    }
}
