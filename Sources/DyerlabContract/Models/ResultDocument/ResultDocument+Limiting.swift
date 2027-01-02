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
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

extension ResultDocument {

    /// The result with its largest parts shortened, for keeping in a file.
    ///
    /// A distance matrix among thousands of individuals has millions of values, and the request can compute them
    /// again. A long table keeps its first rows. A plot can't lose points without misleading, so it is left out.
    ///
    /// - Parameter limit: The most values any one part may have.
    /// - Returns: The result, with a note for each part that was shortened.
    public func limited(toValues limit: Int) -> ResultDocument {
        var result = self
        func leaveOut(_ words: String) -> ResultDocument.Block? {
            result.notes.append(.warning(words + " Run the request again to see it."))
            return nil
        }
        result.blocks = blocks.compactMap { block in
            switch block {
            case .text: return block
            case .table(let table):
                guard table.rowCount * table.columns.count > limit else { return block }
                let kept = limit / table.columns.count
                result.notes.append(.warning("Only the first \(kept.reportText) of the table’s "
                                             + "\(table.rowCount.reportText) rows were saved. Run the request again "
                                             + "for all of them."))
                var short = table.rows(0..<kept)
                short.hasMixedUnits = table.hasMixedUnits
                return .table(short)
            case .plot(let plot):
                // The names of pairs repeat, so they aren't counted.
                let columns = plot.table.columns.count { $0.role != .from && $0.role != .to }
                guard plot.table.rowCount * columns > limit else { return block }
                if plot.form == .violins, let short = plot.shortenedViolins(toValues: limit) {
                    result.notes.append(.method("The plot’s shapes were saved without the "
                                                + "\(plot.table.rowCount.reportText) values behind them. Run the "
                                                + "request again to copy those."))
                    return .plot(short)
                }
                return leaveOut("This plot has too many values to save.")
            case .map(let map):
                guard map.places.count * 4 + map.edges.count * 2 > limit else { return block }
                return leaveOut("This map has too many places to save.")
            case .network(let network):
                guard network.nodes.count * 4 + network.edges.count * 2 > limit else { return block }
                return leaveOut("This graph is too large to save.")
            case .permutations(let null):
                return null.values.count > limit ? .text(null.summary) : block
            case .grid(let grid):
                guard grid.values.count > limit else { return block }
                return leaveOut("This grid is too large to save: \(grid.summary)")
            }
        }
        return result
    }
}
