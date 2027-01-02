//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Markdown.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix

public extension ResultDocument {

    /// The result as Markdown, in the order it is read: figures and tables as the analysis lists them,
    /// warnings, then the Methods and Results.
    ///
    /// - Parameter rowLimit: The most rows to write of each table (default all).
    /// - Returns: The title, the request that made it, and its parts. A part that is empty is left out.
    func markdown(rowLimit: Int = .max) -> String {
        var parts = ["## \(title)"]
        if !request.isEmpty { parts.append("**Request:** \(request)") }
        parts += exhibits.compactMap { exhibit in
            if case .table(let table) = exhibit { table.markdown(limit: rowLimit) } else { exhibit.caption }
        }
        if !warnings.isEmpty { parts.append("**Warnings**\n\n" + warnings.map { "- \($0)" }.joined(separator: "\n")) }
        for (name, paragraphs) in [("Methods", methodsParagraphs), ("Results", resultsParagraphs)]
        where !paragraphs.isEmpty {
            parts.append("**\(name).** " + paragraphs.joined(separator: "\n\n"))
        }
        return parts.joined(separator: "\n\n")
    }
}

extension ResultDocument.Block {

    /// A figure in words, or `nil` for text and tables.
    var caption: String? {
        switch self {
        case .text, .table: nil
        case .plot(let plot):
            ["*Plot:* \(plot.yLabel) by \(plot.xLabel).",
             plot.table.columns.contains { $0.role == .from } ? "\(plot.table.rowCount.reportText) pairs." : "",
             plot.table.caption].filter { !$0.isEmpty }.joined(separator: " ")
        case .map(let map): "*Map:* \(map.places.count.reportText) places. \(map.caption)"
        case .network(let network):
            "*Plot:* a graph of \(network.nodes.count.reportText) nodes and \(network.edges.count.reportText) edges. "
                + network.caption
        case .permutations(let null): "*Plot:* the null distribution. \(null.summary)"
        case .grid(let grid): ["*Grid:* \(grid.summary)", grid.caption].filter { !$0.isEmpty }.joined(separator: " ")
        }
    }
}
