//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  OutlierMethod.swift
//  PopulationGenetics
//
//  Created by Rodney Dyer on 2026.12.31.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// How loci that stand out from the rest in differentiation are found.
public enum OutlierMethod: String, CaseIterable, Codable, Sendable {
    /// A chi-square distribution fitted to the middle of the loci's Fst, after Whitlock and Lotterhos (2015).
    case chiSquare = "chi_square"
    /// Neutral loci simulated under Wright's island model, after Beaumont and Nichols (1996).
    case islandModel = "island_model"

    /// Its name.
    public var displayName: String {
        switch self {
        case .chiSquare: "Chi-square"
        case .islandModel: "Island model"
        }
    }

    /// The fewest loci it can be used with: enough to fit the shape of a distribution, or only its mean.
    var fewestLoci: Int {
        switch self {
        case .chiSquare: 100
        case .islandModel: 10
        }
    }
}
