//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityCatalog+Cues.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import DyerlabService

extension CapabilityCatalog {

    /// The capabilities some words name, for one kind of dataset.
    ///
    /// - Parameters:
    ///   - words: The words.
    ///   - kind: The kind of dataset whose capabilities are looked for.
    ///   - isLastResort: Whether to try the words tried when nothing else is found, and only those (default `false`).
    /// - Returns: The capabilities, and how surely they are meant. More than one means the words ask for several
    ///   analyses.
    func named(in words: RequestWords, for kind: DatasetKind, asLastResort isLastResort: Bool = false)
        -> (ids: [String], strength: RequestCue.Strength?) {
        // A capability's surest cue speaks for it.
        let found = capabilities.filter { $0.description.accepts == kind }.compactMap { capability in
            capability.type.cues.filter { ($0.strength == .last) == isLastResort && $0.matches(words) }
                .max { $0.strength < $1.strength }.map { (id: capability.description.id, cue: $0) }
        }
        let competing = found.filter { !$0.cue.isAlongside }, strength = competing.map(\.cue.strength).max()
        let surest = competing.filter { $0.cue.strength == strength }
        let meant = found.filter(\.cue.isAlongside) + surest
        let ids = Set(meant.map(\.id))
        return (meant.filter { $0.cue.yieldsTo.isDisjoint(with: ids) }.map(\.id), strength)
    }
}
