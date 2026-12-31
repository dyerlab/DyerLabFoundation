//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Decoratable.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// A dataset that can be given facts about the things it names, such as its populations' coordinates.
public protocol Decoratable: CapabilityDataset {
    /// The dataset with a table's facts added. What was measured, such as genotypes or edges, never changes.
    ///
    /// - Parameter table: The facts, with a column that names what each row is about.
    /// - Returns: The dataset, and what was added to what.
    /// - Throws: A `RequestProblem` if the table names nothing in the dataset, or its values can't be used.
    func decorated(with table: DecorationTable) throws -> (dataset: Self, report: ResultDocument)
}
