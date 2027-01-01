//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  EdgeContortionAnalysis+Report.swift
//  PopulationGenetics
//
//  Methods and Results wording for edge contortion.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Graph
import Matrix

extension EdgeContortionAnalysis {

    /// Wording for edge contortion.
    public static var reportTemplate: AnalysisReportTemplate {
        AnalysisReportTemplate(
            methods: "The contortion of each of the population graph's {edgeCount} edges was measured as the log ratio "
                + "of its conditional genetic distance to {reference}. {bootstrap}",
            results: "{compressedCount} edges were compressed (genetically longer than their physical length implies) "
                + "and {extendedCount} extended (genetically shorter); {neitherCount} could not be told from the "
                + "reference.")
    }

    /// The edges, the reference and the bootstrap.
    ///
    /// - Parameter options: The replicates and seed.
    /// - Returns: The Methods values.
    public func methodsValues(options: AnalysisOptions) -> [String: String] {
        [
            "edgeCount": AnalysisReport.count(contortions.edges.count),
            "reference": contortions.reference == .typicalEdge
                ? "its physical length, each relative to the mean over the graph's edges"
                : "that expected at its physical length from the regression of conditional genetic distance on "
                    + "physical distance over all connected pairs of populations, centred on the mean over edges",
            "bootstrap": options.iterations == 0 ? "No intervals were estimated."
                : "Percentile intervals (\(AnalysisReport.number(100 * confidence))%) came from "
                    + "\(AnalysisReport.count(options.iterations)) bootstrap samples of individuals within "
                    + "populations, re-estimating the graph each time.",
        ]
    }
}

extension EdgeContortionOutcome {

    /// The number of edges with each label.
    public var resultsValues: [String: String] {
        [
            "compressedCount": AnalysisReport.count(count(.compressed)),
            "extendedCount": AnalysisReport.count(count(.extended)),
            "neitherCount": AnalysisReport.count(edges.count - count(.compressed) - count(.extended)),
        ]
    }
}
