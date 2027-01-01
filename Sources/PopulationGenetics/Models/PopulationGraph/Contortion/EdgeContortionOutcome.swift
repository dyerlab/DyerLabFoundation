//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionOutcome.swift
//  PopulationGenetics
//
//  Every edge's contortion with its interval, and how many edges depart from the reference.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import Matrix

/// The contortion of a population graph's edges.
public struct EdgeContortionOutcome: AnalysisOutcome {

    /// What the edges were compared with.
    public let reference: ContortionReference

    /// The isolation-by-graph-distance line, or `nil` for `ContortionReference.typicalEdge`.
    public let line: RegressionLine?

    /// One row per edge.
    public let edges: [EdgeContortionInterval]

    /// The bootstrap replicates that could be used.
    public let replicates: Int

    /// `AnalysisType.edgeContortion`.
    public var analysisType: AnalysisType { .edgeContortion }

    /// `AnalysisType.edgeContortion`'s tag.
    public var tag: AnalysisTag { AnalysisType.edgeContortion.tag }

    /// The number of edges whose interval excludes 0.
    public var statistic: Double { Double(count(.compressed) + count(.extended)) }

    /// `nil`: the intervals aren't tests.
    public var pValue: Double? { nil }

    /// How many edges have a label.
    ///
    /// - Parameter stretch: The label.
    /// - Returns: The count.
    public func count(_ stretch: EdgeStretch) -> Int { edges.count { $0.stretch == stretch } }

    /// Creates an outcome.
    ///
    /// - Parameters:
    ///   - reference: What the edges were compared with.
    ///   - line: The isolation-by-graph-distance line, or `nil`.
    ///   - edges: One row per edge.
    ///   - replicates: The replicates used.
    public init(reference: ContortionReference, line: RegressionLine?, edges: [EdgeContortionInterval],
                replicates: Int) {
        self.reference = reference
        self.line = line
        self.edges = edges
        self.replicates = replicates
    }
}
