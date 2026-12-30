//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExclusionOutcome+Report.swift
//  PopulationGenetics
//
//  Results values for the exclusion test.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension ExclusionOutcome {

    /// How many individuals were improbable, and how many chance would give.
    public var resultsValues: [String: String] {
        [
            "testedCount": AnalysisReport.count(testedCount),
            "excludedCount": AnalysisReport.count(excluded().count),
            "threshold": AnalysisReport.number(Self.threshold),
            "expectedCount": AnalysisReport.number(Self.threshold * Double(testedCount)),
        ]
    }
}
