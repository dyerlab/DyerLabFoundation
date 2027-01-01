//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ParameterDescription+Settling.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension ParameterDescription {

    /// What the option can be, for a message or a model.
    ///
    /// - Parameter profile: The dataset, whose names are listed; or `nil` to describe them.
    /// - Returns: Such as "one of He, Ho".
    func allowed(in profile: DatasetProfile?) -> String {
        let one = allowsSeveral ? "one or more of" : "one of"
        switch values {
        case .choice(let choices): return "\(one) \(choices.map(\.value).joined(separator: ", "))"
        case .integer(let range): return "a whole number from \(range.lowerBound) to \(range.upperBound)"
        case .number(let range):
            if range.lowerBound == -.greatestFiniteMagnitude { return "a number" }
            return range.upperBound == .greatestFiniteMagnitude ? "a number no less than \(range.lowerBound)"
                : "a number from \(range.lowerBound) to \(range.upperBound)"
        case .flag: return "true or false"
        case .names(let fact):
            guard let names = profile?.names[fact], !names.isEmpty else { return "\(one) the dataset’s \(fact.title)" }
            let shown = names.prefix(60).joined(separator: ", ")
            return "\(one) \(shown)" + (names.count > 60 ? ", and \(names.count - 60) more" : "")
        case .choiceOrName(let choices, let fact):
            let names = profile.map { $0.names[fact] ?? [] } ?? ["the dataset’s \(fact.title)"]
            return "\(one) \((choices.map(\.value) + names).joined(separator: ", "))"
        case .dataset(let kind): return "the id of another open \(kind.rawValue) dataset"
        }
    }

    /// Checks a value.
    ///
    /// - Parameters:
    ///   - option: The value as given.
    ///   - profile: The dataset, for its names.
    /// - Returns: The settled value.
    /// - Throws: A ``RequestProblem`` saying what is allowed.
    func settle(_ option: JSONValue, for profile: DatasetProfile) throws(RequestProblem) -> ParameterValue {
        let problem = RequestProblem(parameter: name, "“\(name)” must be \(allowed(in: profile)).")
        switch values {
        case .choice(let choices):
            return try settleTexts(option, problem) { text in Self.match(text, among: choices) }
        case .names(let fact):
            let names = profile.names[fact] ?? []
            return try settleTexts(option, problem) { text in Self.match(text, amongNames: names) }
        case .choiceOrName(let choices, let fact):
            let names = profile.names[fact] ?? []
            return try settleTexts(option, problem) { text in
                // A choice's synonym, such as N, gives way to a name written the same.
                Self.match(text, amongNames: choices.map(\.value)) ?? Self.match(text, amongNames: names)
                    ?? Self.match(text, among: choices)
            }
        case .integer(let range):
            let number: Double? = switch option {
            case .integer(let value): Double(value)
            case .number(let value): value
            case .string(let text): Int(text).map(Double.init)
            default: nil
            }
            guard let number, let value = Int(exactly: number), range.contains(value) else { throw problem }
            return .integer(value)
        case .number(let range):
            let number: Double? = switch option {
            case .integer(let value): Double(value)
            case .number(let value): value
            case .string(let text): Double(text)
            default: nil
            }
            guard let number, range.contains(number) else { throw problem }
            return .number(number)
        case .flag:
            switch option {
            case .bool(let value): return .flag(value)
            case .string("true"): return .flag(true)
            case .string("false"): return .flag(false)
            default: throw problem
            }
        case .dataset:
            guard case .string(let id) = option else { throw problem }
            return .text(id)
        }
    }

    /// Settles one text, or several if the option takes them, keeping each once.
    private func settleTexts(_ option: JSONValue, _ problem: RequestProblem,
                             match: (String) -> String?) throws(RequestProblem) -> ParameterValue {
        var texts: [String] = []
        switch option {
        case .string(let text): texts = [text]
        case .integer(let value): texts = [String(value)]
        case .array(let items):
            for item in items {
                switch item {
                case .string(let text): texts.append(text)
                case .integer(let value): texts.append(String(value))
                default: throw problem
                }
            }
        default: throw problem
        }
        var settled: [String] = []
        for text in texts {
            guard let value = match(text) else {
                if case .names(let fact) = values {
                    throw RequestProblem(parameter: name, "“\(text)” isn’t one of the dataset’s \(fact.title). "
                                         + problem.message, missingName: text)
                }
                throw RequestProblem(parameter: name, "“\(text)” isn’t allowed. \(problem.message)")
            }
            if !settled.contains(value) { settled.append(value) }
        }
        guard !settled.isEmpty, allowsSeveral || settled.count == 1 else { throw problem }
        return allowsSeveral ? .list(settled) : .text(settled[0])
    }

    /// The name some text stands for: the same but for case, if only one is. `nil` if none or several are.
    private static func match(_ text: String, amongNames names: [String]) -> String? {
        if names.contains(text) { return text }
        let close = names.filter { $0.caseInsensitiveCompare(text) == .orderedSame }
        return close.count == 1 ? close[0] : nil
    }

    /// The choice some text stands for, by its value, title or another name for it. `nil` if none or several are.
    private static func match(_ text: String, among choices: [ParameterChoice]) -> String? {
        if let value = match(text, amongNames: choices.map(\.value)) { return value }
        let close = choices.filter { match(text, amongNames: [$0.title] + $0.synonyms) != nil }
        return close.count == 1 ? close[0].value : nil
    }
}
