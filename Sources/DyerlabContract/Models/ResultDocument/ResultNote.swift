//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultNote.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Something to know about a result, and where it belongs when the result is read.
public struct ResultNote: Hashable, Sendable {

    /// What a note is about.
    public enum Kind: String, CaseIterable, Codable, Sendable {
        /// How it was done: what was left out, or assumed.
        case method
        /// What was found, or why a value is as it is.
        case result
        /// Something that changes how to read the figures and tables, so it always stays in view.
        case warning
    }

    /// What it is about.
    public var kind: Kind
    /// The note, in whole sentences.
    public var text: String

    /// Creates a note.
    ///
    /// - Parameters:
    ///   - kind: What it is about.
    ///   - text: The note, in whole sentences.
    public init(_ kind: Kind, _ text: String) {
        self.kind = kind
        self.text = text
    }

    /// A note on how it was done.
    ///
    /// - Parameter text: The note, in whole sentences.
    /// - Returns: The note.
    public static func method(_ text: String) -> ResultNote { ResultNote(.method, text) }

    /// A note on what was found.
    ///
    /// - Parameter text: The note, in whole sentences.
    /// - Returns: The note.
    public static func result(_ text: String) -> ResultNote { ResultNote(.result, text) }

    /// A note that changes how to read the figures and tables.
    ///
    /// - Parameter text: The note, in whole sentences.
    /// - Returns: The note.
    public static func warning(_ text: String) -> ResultNote { ResultNote(.warning, text) }
}
