//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TextFormat.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// How a CSV file is read.
public enum TextFormat: String, CaseIterable, Sendable {
    /// As genotypes if its cells look like allele pairs, otherwise as a table.
    case automatic
    /// As genotypes.
    case genotypes
    /// As a table.
    case table
}
