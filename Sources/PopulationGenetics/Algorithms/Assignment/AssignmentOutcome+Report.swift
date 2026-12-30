//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignmentOutcome+Report.swift
//  PopulationGenetics
//
//  Results values for the assignment test.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension AssignmentOutcome {

    /// The counts, the accuracy and what chance alone would give.
    public var resultsValues: [String: String] {
        [
            "assignedCount": AnalysisReport.count(assignedCount),
            "correctCount": AnalysisReport.count(correctCount),
            "accuracy": AnalysisReport.number(100 * accuracy),
            "expected": AnalysisReport.number(100 / Double(strata.count)),
        ]
    }
}
