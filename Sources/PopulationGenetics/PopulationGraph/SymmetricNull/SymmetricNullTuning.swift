//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SymmetricNullTuning.swift
//  PopulationGenetics
//
//  How a symmetric null was matched to the observed differentiation.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// The migration behind a symmetric null, and how well it matches the observed sample.
public struct SymmetricNullTuning: Sendable, Hashable {

    /// The migration rate m; `nil` when a migration matrix was supplied.
    public let migrationRate: Double?

    /// The distance scale of the migration kernel; `nil` when a migration matrix was supplied.
    public let kernelScale: Double?

    /// The Gst to match.
    public let targetGst: Double

    /// The mean Gst of the simulated samples.
    public let simulatedGst: Double

    /// The observed mean Hs.
    public let observedHs: Double

    /// The mean Hs of the simulated samples.
    public let simulatedHs: Double
}
