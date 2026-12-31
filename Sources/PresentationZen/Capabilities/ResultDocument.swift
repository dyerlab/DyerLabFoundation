//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Matrix

/// A result with its full values. Markdown, JSON and pictures are ways of showing it.
public struct ResultDocument: Sendable {

    /// One part of a result.
    public enum Block: Sendable {
        /// A paragraph.
        case text(String)
        /// A table.
        case table(ResultTable)
        /// A plot.
        case plot(ResultPlot)
        /// Pairwise distances against each other, with fitted lines, and a caption.
        case pairwise(PairwiseScatter, caption: String)
        /// Places on a map.
        case map(ResultMap)
        /// A graph laid out by its connections.
        case network(ResultNetwork)
        /// A permutation test's null distribution, beside the observed statistic.
        case permutations(PermutationNull)
    }

    /// The result's title.
    public var title: String
    /// The request it answers, in one line. The service fills this in.
    public var request: String
    /// Its parts, in order.
    public var blocks: [Block]
    /// How it was done, ready for a manuscript.
    public var methods: String
    /// What was found, ready for a manuscript.
    public var findings: String
    /// Decisions made about the data, and warnings.
    public var notes: [String]
    /// Where it came from. The service fills this in.
    public var provenance: Provenance?

    /// Its tables, in order.
    public var tables: [ResultTable] {
        blocks.compactMap { if case .table(let table) = $0 { table } else { nil } }
    }

    /// Creates a result.
    ///
    /// - Parameters:
    ///   - title: The result's title.
    ///   - blocks: Its parts, in order.
    ///   - methods: How it was done (default nothing).
    ///   - findings: What was found (default nothing).
    ///   - notes: Decisions made about the data, and warnings (default none).
    public init(_ title: String, _ blocks: [Block], methods: String = "", findings: String = "",
                notes: [String] = []) {
        self.title = title
        self.request = ""
        self.blocks = blocks
        self.methods = methods
        self.findings = findings
        self.notes = notes
    }

    /// Creates a result from an analysis's report.
    ///
    /// - Parameters:
    ///   - title: The result's title.
    ///   - blocks: Its parts, in order.
    ///   - report: The report, whose methods, results and notes are used.
    ///   - notes: Further notes (default none).
    public init(_ title: String, _ blocks: [Block], report: AnalysisReport, notes: [String] = []) {
        self.init(title, blocks, methods: report.methods, findings: report.results,
                  notes: report.notes.map(\.message) + notes)
    }
}
