//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KeynoteSlide.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation

/// A slide with a title and one figure or table, to add to a ``KeynotePresentation``.
public struct KeynoteSlide: Sendable {

    /// What is under the title.
    public enum Content: Sendable {
        /// A PNG.
        case picture(Data)
        /// A table that can be edited in Keynote.
        case table(ResultTable)
        /// A bar chart or scatter plot that can be edited in Keynote.
        case chart(ResultPlot)
    }

    /// The title.
    public var title: String
    /// What is under it.
    public var content: Content
    /// What VoiceOver reads for it.
    public var description: String
    /// The presenter notes, one paragraph each.
    public var notes: [String]

    /// Creates a slide.
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - content: What is under it.
    ///   - description: What VoiceOver reads for it (default nothing).
    ///   - notes: The presenter notes, one paragraph each (default none).
    public init(_ title: String, _ content: Content, description: String = "", notes: [String] = []) {
        self.title = title
        self.content = content
        self.description = description
        self.notes = notes
    }
}
