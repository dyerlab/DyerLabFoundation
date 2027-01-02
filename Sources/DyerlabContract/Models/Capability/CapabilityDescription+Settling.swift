//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CapabilityDescription+Settling.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension CapabilityDescription {

    /// Checks a caller's options against the description and the dataset, and fills in the defaults.
    ///
    /// An unknown option is refused rather than ignored, since ignoring it would answer a different question. Every
    /// message says what is allowed, so a model can correct itself. Names and choices are matched exactly, then
    /// ignoring case, then by a choice's title and synonyms.
    ///
    /// - Parameters:
    ///   - options: The options as given.
    ///   - profile: The dataset's profile.
    /// - Returns: The settled options.
    /// - Throws: A ``RequestProblem`` naming the first option that can't be used.
    func settle(_ options: [String: JSONValue], for profile: DatasetProfile) throws(RequestProblem)
        -> CapabilityArguments {
        let known = parameters.map(\.name)
        if let unknown = options.keys.sorted().first(where: { !known.contains($0) }) {
            throw RequestProblem(parameter: unknown, known.isEmpty ? "“\(id)” takes no options."
                                 : "“\(id)” has no option “\(unknown)”. Its options are "
                                 + "\(known.joined(separator: ", ")).")
        }
        var arguments = CapabilityArguments()
        for parameter in parameters {
            if let option = options[parameter.name], option != .null {
                arguments.values[parameter.name] = try parameter.settle(option, for: profile)
                arguments.given.insert(parameter.name)
                continue
            }
            switch parameter.whenOmitted {
            case .required:
                throw RequestProblem(parameter: parameter.name,
                                     "“\(parameter.name)” is needed: \(parameter.allowed(in: profile)).")
            case .uses(let value): arguments.values[parameter.name] = value
            case .means, .usesIfNeeded: break
            }
        }
        return arguments
    }
}
