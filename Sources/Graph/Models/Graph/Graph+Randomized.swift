//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Graph+Randomized.swift
//  Graph
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

extension Graph {

    /// An edge-randomised copy, drawn from a generator the caller holds.
    ///
    /// Callers that randomise repeatedly keep a single generator state across iterations, exactly as R does.
    /// ``RandomizeGraph(graph:mode:seed:)`` is the seeded form.
    ///
    /// - Parameters:
    ///   - mode: The randomisation mode.
    ///   - rng: The generator, advanced in place.
    /// - Returns: The randomised graph. Neither mode currently returns `nil`.
    func randomized(_ mode: GraphRandomization, using rng: inout RMersenneTwister) -> Graph? {
        switch mode {
        case .full: randomizeFull(self, using: &rng)
        case .degree: randomizeDegree(self, using: &rng)
        }
    }
}
