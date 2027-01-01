//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  nullDistributionTable.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// The null MSA (among-group variance component) distribution from a
/// permutation test, as a raw single-column `DataTable` ready for binning
/// and charting.
///
/// - Parameter result: The permutation test whose null distribution to extract.
/// - Returns: A `DataTable` with one `msA` column (one row per permutation)
///   and its `.y` role already bound, e.g.
///   `Histogram(nullDistributionTable(result), bins: 20)`.
public func nullDistributionTable(_ result: PermutationTestResult) -> DataTable {
    DataTable(numbers: ["msA": result.nullDistribution], roles: [.y: "msA"])
}
