//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Limiting.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

extension ResultDocument {

    /// The result with its largest parts shortened, for keeping in a file.
    ///
    /// A distance matrix among thousands of individuals has millions of values, and the request can compute them
    /// again. A long table keeps its first rows. A plot can't lose points without misleading, so a remark replaces it.
    ///
    /// - Parameter limit: The most values any one part may have.
    /// - Returns: The result, with a note for each part that was shortened.
    public func limited(toValues limit: Int) -> ResultDocument {
        var result = self
        result.blocks = blocks.map { block in
            switch block {
            case .text: return block
            case .table(let table):
                guard table.rowCount * table.columns.count > limit else { return block }
                let kept = limit / table.columns.count
                result.notes.append("Only the first \(kept) of the table’s \(table.rowCount) rows were saved. Run the "
                                    + "request again for all of them.")
                var short = table.rows(0..<kept)
                short.hasMixedUnits = table.hasMixedUnits
                return .table(short)
            case .plot(let plot):
                guard plot.table.rowCount * plot.table.columns.count > limit else { return block }
                if plot.form == .violins, let short = plot.shortenedViolins(toValues: limit) {
                    result.notes.append("The plot’s shapes were saved without the \(plot.table.rowCount.formatted()) "
                                        + "values behind them. Run the request again to copy those.")
                    return .plot(short)
                }
                return .text("This plot has too many values to save. Run the request again to see it.")
            case .map(let map):
                guard map.places.count * 4 + map.edges.count * 2 > limit else { return block }
                return .text("This map has too many places to save. Run the request again to see it.")
            case .network(let network):
                guard network.nodes.count * 4 + network.edges.count * 2 > limit else { return block }
                return .text("This graph is too large to save. Run the request again to see it.")
            case .permutations(let null):
                return null.values.count > limit ? .text(null.summary) : block
            case .pairwise(let scatter, _):
                guard scatter.series.reduce(0, { $0 + $1.points.count }) * 2 > limit else { return block }
                return .text("This plot has too many pairs to save. Run the request again to see it.")
            }
        }
        return result
    }
}
