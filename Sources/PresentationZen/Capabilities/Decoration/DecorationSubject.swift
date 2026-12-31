//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DecorationSubject.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

/// A kind of thing a dataset names, which a table can give facts about.
public struct DecorationSubject: Sendable {
    /// What they are called: plural and lower case, such as "populations".
    public var title: String
    /// Their names.
    public var names: [String]
    /// Column headings that say a column names them, in lower case without spaces or punctuation.
    public var headings: Set<String>

    /// Creates a subject.
    ///
    /// - Parameters:
    ///   - title: What they are called.
    ///   - names: Their names.
    ///   - headings: Column headings that say a column names them.
    public init(_ title: String, names: [String], headings: Set<String>) {
        self.title = title
        self.names = names
        self.headings = headings
    }
}
