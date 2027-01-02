//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PlotSupport.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// The ways of plotting that many requests ask for and only some analyses can answer.
///
/// A request for one that an analysis doesn't support is refused with what is offered instead.
public struct PlotSupport: OptionSet, Hashable, Sendable {
    /// The bits.
    public let rawValue: Int

    /// Creates a set from its bits.
    ///
    /// - Parameter rawValue: The bits.
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// Against N, the number of individuals.
    public static let count = PlotSupport(rawValue: 1)
    /// By locus position, or by contig.
    public static let position = PlotSupport(rawValue: 2)
    /// As a density, or violins.
    public static let spread = PlotSupport(rawValue: 4)
}
