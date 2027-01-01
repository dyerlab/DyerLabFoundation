//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AnalysisTag.swift
//  Matrix
//
//  An open, extensible label for what produced a `NullDistributionResult`
//  (distance-based variance decomposition, rarefaction, a future Mantel
//  test, ...) — or, more generally, any other app-defined context or
//  section a consuming app wants to filter records by (e.g. `LogEntry`
//  uses this same tag to associate a log entry with a UI section rather
//  than an analysis). Deliberately a struct wrapping a raw string, not an
//  enum: Swift enums are closed across modules, so a fixed set of cases here
//  would force every consuming package to route new tags through Matrix.
//  This ships the tagging *mechanism* only — no predefined values — the
//  same way `Notification.Name` lets any module mint its own constants via
//  `static let` extensions rather than requiring a shared closed set.
//
//  Deliberately not defaulted anywhere it's used as a parameter: the same
//  underlying computation is sometimes given different names by different
//  fields (e.g. AMOVA's Φ_ST and Weir & Cockerham's Θ are the same
//  among/total variance ratio under two subfields' labels), so even a
//  "neutral-sounding" default here would be taking sides in a naming
//  question the foundation has no business arbitrating.
//
//  Created by Rodney Dyer on 2026.07.14.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// An open, string-backed label identifying which analysis produced a
/// `NullDistributionResult` — or any other app-defined context/section a
/// consuming app wants to filter records by. Any module can mint its own
/// values via a `static let`/`static func` extension.
public struct AnalysisTag: Sendable, Equatable, Hashable, CustomStringConvertible {

    /// The tag's underlying label.
    public let rawValue: String

    /// Creates a tag with the given label.
    ///
    /// - Parameter rawValue: The tag's label.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// The tag's raw text.
    public var description: String { rawValue }
}
