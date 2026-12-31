//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterDescription+Common.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

public extension ParameterDescription {

    /// The number of permutations in a randomization test.
    ///
    /// - Parameter count: The number when none is given; 0 for no test.
    /// - Returns: The option.
    static func permutations(default count: Int) -> ParameterDescription {
        ParameterDescription("permutations", "Permutations in the significance test. 0 estimates without testing.",
                             .integer(0...99_999), whenOmitted: .uses(.integer(count)))
    }

    /// The seed of the random numbers, fixed so that a request repeats exactly.
    static let seed = ParameterDescription(
        "seed", "Seed for the random numbers. The same seed gives the same result.",
        .integer(0...Int(Int32.max)), whenOmitted: .uses(.integer(1)))

    /// Whether the result is a table or a plot.
    ///
    /// - Parameter form: The form when none is given.
    /// - Returns: The option.
    static func output(default form: String = "table") -> ParameterDescription {
        ParameterDescription("output", "Whether to make a table or a plot.", .choice([
            ParameterChoice("table", "Table"), ParameterChoice("plot", "Plot", synonyms: ["chart", "figure", "graph"]),
        ]), whenOmitted: .uses(.text(form)))
    }
}
