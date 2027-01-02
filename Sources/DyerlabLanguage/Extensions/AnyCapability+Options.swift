//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnyCapability+Options.swift
//  DyerlabLanguage
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import DyerlabService
import Foundation

extension AnyCapability {

    /// The capability draws circles sized by a number of the dataset's or by a statistic, as maps do.
    var hasSizes: Bool {
        description.parameters.contains { parameter in
            if case .choiceOrName = parameter.values { parameter.name == "size" } else { false }
        }
    }

    /// Reads the options the words give, taking the numbers it uses.
    ///
    /// The service fills in the rest and marks them as defaults in the result.
    ///
    /// - Parameters:
    ///   - words: The words, with the dataset's names found in them.
    ///   - profile: The dataset's own names, for "all loci".
    ///   - other: Another open dataset the words name, or the only one there is.
    /// - Returns: The options, by name.
    func options(from words: inout RequestWords, profile: DatasetProfile, other: OtherDataset?) -> [String: JSONValue] {
        var options = numbers(in: &words)
        // A number given outranks what the words imply, such as 999 permutations for "test".
        options.merge(type.options(from: words)) { given, _ in given }
        // A name that one option has isn't another's too: "regress He" names no predictor.
        let used = Set(options.values.flatMap { value -> [String] in
            switch value {
            case .string(let text): [text]
            case .array(let items): items.compactMap { if case .string(let text) = $0 { text } else { nil } }
            default: []
            }
        })
        for parameter in description.parameters {
            switch parameter.values {
            case .names(let fact):
                guard options[parameter.name] == nil else { continue }
                let found = words.names(fact).filter { !used.contains($0) }
                if !found.isEmpty {
                    options[parameter.name] = parameter.allowsSeveral ? .list(found) : .string(found[0])
                } else if parameter.whenOmitted == .required, parameter.allowsSeveral,
                          words.contains(#"\b(?:all|every|each)\b"#), let all = profile.names[fact] {
                    options[parameter.name] = .list(all)
                }
            case .dataset:
                if let other { options[parameter.name] = .string(other.id) }
            default: break
            }
        }
        return options
    }

    /// The options that are numbers, each with the words that go with it.
    private func numbers(in words: inout RequestWords) -> [String: JSONValue] {
        var options: [String: JSONValue] = [:]
        if description.parameters.contains(where: { $0.name == "permutations" }),
           words.take(#"\b(?:no|without(?: any)?|skip(?: the)?) "#
                      + #"(?:perm\w*|test\w*|significance)(?: tests?)?\b"#) != nil {
            options["permutations"] = .integer(0)
        }
        let patterns = RequestTerms.numbers.merging(type.numberPatterns) { $1 }
        for parameter in description.parameters {
            for pattern in patterns[parameter.name] ?? [] {
                guard let match = words.take(pattern),
                      let digits = match.last?.replacingOccurrences(of: ",", with: "") else { continue }
                if match[0].contains(/%|percent/.ignoresCase()), let percentage = Double(digits) {
                    options[parameter.name] = .number(percentage / 100)
                } else {
                    options[parameter.name] = Int(digits).map(JSONValue.integer) ?? Double(digits).map(JSONValue.number)
                }
                break
            }
        }
        return options
    }
}
