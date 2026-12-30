//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HardyWeinbergMethod.swift
//  PopulationGenetics
//
//  How a `HardyWeinbergAnalysis` is made: gstudio's hwe.test(method =).
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// How Hardy–Weinberg proportions are tested. Raw values are gstudio's `hwe.test()` methods.
public enum HardyWeinbergMethod: String, Sendable, Codable, CaseIterable {

    /// The exact test conditional on the allele counts, valid at any sample size.
    case exact

    /// The chi-square goodness-of-fit test, for large samples of common alleles.
    case chiSquare = "chisq"

    /// The name to show.
    public var displayName: String {
        switch self {
        case .exact: "Exact test"
        case .chiSquare: "Chi-square test"
        }
    }
}
