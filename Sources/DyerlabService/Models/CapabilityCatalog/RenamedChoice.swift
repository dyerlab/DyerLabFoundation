//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RenamedChoice.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// A value of an option that has another name now, so that requests and filters saved with it still mean the same.
public struct RenamedChoice: Hashable, Sendable {
    /// The capability's current id.
    public var capability: String
    /// The option.
    public var option: String
    /// The earlier value.
    public var value: String
    /// The value that replaced it.
    public var current: String

    /// Creates a rename.
    ///
    /// - Parameters:
    ///   - capability: The capability's current id.
    ///   - option: The option.
    ///   - value: The earlier value.
    ///   - current: The value that replaced it.
    public init(_ capability: String, _ option: String, _ value: String, to current: String) {
        self.capability = capability
        self.option = option
        self.value = value
        self.current = current
    }

    /// `phi_st` was Φ_ST of gene copies until 2027-01-01, when Φ_ST of genotypes became the default.
    public static let standard = [
        RenamedChoice("genetic_structure", "statistics", "phi_st", to: "phi_st_gene_copies"),
        RenamedChoice("filter_loci", "quantity", "phi_st", to: "phi_st_gene_copies"),
    ]
}
