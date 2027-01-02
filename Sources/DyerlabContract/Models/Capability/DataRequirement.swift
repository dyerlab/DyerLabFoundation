//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DataRequirement.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Something a capability needs, such as at least two populations. It is data rather than code, so it can be checked,
/// shown in a menu or told to a model.
public struct DataRequirement: Codable, Hashable, Sendable {
    /// What is counted.
    public var fact: DatasetFact
    /// The fewest there can be.
    public var minimum: Int

    /// Creates a requirement.
    ///
    /// - Parameters:
    ///   - minimum: The fewest there can be.
    ///   - fact: What is counted.
    public init(_ minimum: Int, _ fact: DatasetFact) {
        self.minimum = minimum
        self.fact = fact
    }

    /// Why a dataset doesn't meet the requirement.
    ///
    /// - Parameter profile: The dataset's profile.
    /// - Returns: The reason, or `nil` if it does.
    public func obstacle(for profile: DatasetProfile) -> String? {
        let count = profile.counts[fact] ?? 0
        return count >= minimum ? nil
            : "needs at least \(minimum.reportText) \(fact.title), and this dataset has \(count.reportText)"
    }
}
