//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AssignedIndividual.swift
//  PopulationGenetics
//
//  One individual's assignment: a row of gstudio's assignment_test().
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Where one individual was sampled and where its genotype is most probable.
public struct AssignedIndividual: Sendable, Hashable, Identifiable {

    /// The individual's row in the genotype matrix.
    public let ordinal: Int

    /// The stratum it was sampled from.
    public let stratum: String

    /// The stratum in which its genotype is most probable, or `nil` if it has no genotypes.
    public let assigned: String?

    /// The posterior probability of the assigned stratum, or `nil` if it has no genotypes.
    public let posterior: Double?

    /// The individual's row.
    public var id: Int { ordinal }

    /// Creates a row.
    ///
    /// - Parameters:
    ///   - ordinal: The individual's row.
    ///   - stratum: The stratum it was sampled from.
    ///   - assigned: The stratum it was assigned to, or `nil`.
    ///   - posterior: The assigned stratum's posterior probability, or `nil`.
    public init(ordinal: Int, stratum: String, assigned: String?, posterior: Double?) {
        self.ordinal = ordinal
        self.stratum = stratum
        self.assigned = assigned
        self.posterior = posterior
    }
}
