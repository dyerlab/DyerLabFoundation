//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Mantel.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension ResultDocument {

    /// Runs a Mantel test and writes it up.
    ///
    /// - Parameters:
    ///   - analysis: The test.
    ///   - title: The result's title.
    ///   - arguments: The options `permutations` and `seed`.
    ///   - context: Told the progress.
    /// - Throws: A ``RequestProblem`` if there is no correlation, as with a constant matrix.
    package init(mantel analysis: MantelAnalysis, _ title: String, _ arguments: CapabilityArguments,
                 _ context: CapabilityContext) throws {
        let count = arguments.integer("permutations")
        let options = AnalysisOptions(iterations: count, seed: arguments.seed)
        var analysis = analysis
        analysis.responseLabel = "response distance"
        analysis.predictorLabel = "predictor distance"
        analysis.notes = count == 0 ? [] : [
            AnalysisNote(.assumption, "The test assumes the units are exchangeable. If both matrices come from "
                         + "variables that are each spatially autocorrelated, such as two climate variables, P is "
                         + "too small."),
        ]
        guard let outcome = analysis.run(options: options, observing: { done, _ in
            context.shouldContinue(done, of: count)
        }), !outcome.r.isNaN else { throw RequestProblem("The correlation is undefined: one matrix is constant.") }
        let rows: [(name: String, value: Double?)] = [("r", outcome.r), ("P", count > 0 ? outcome.pValue : nil),
                                         ("pairs", Double(outcome.pairCount)), ("slope", outcome.line?.slope),
                                         ("intercept", outcome.line?.intercept)]
        self.init(title, [
            .table(ResultTable(statistics: rows, caption: count > 0
                               ? "P is one-sided, for a positive correlation." : "Not tested.")),
            .pairwise(outcome.scatter(xLabel: "Predictor distance", yLabel: "Response distance"), caption: ""),
        ], report: analysis.report(for: outcome, options: options))
    }
}
