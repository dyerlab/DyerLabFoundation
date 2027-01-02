//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+JSON.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

public extension ResultDocument {

    /// The result as JSON, with its values at full precision.
    ///
    /// - Parameter rowLimit: The most rows to include of each table and plot; `row_count` always gives the total
    ///   (default all). A grid with more values than this is described without them.
    /// - Returns: An object with the title, request, text, tables, plots, methods, results and notes.
    func json(rowLimit: Int = .max) -> JSONValue {
        func plot(_ xLabel: String, _ yLabel: String, _ data: JSONValue) -> JSONValue {
            .object(["x_label": .string(xLabel), "y_label": .string(yLabel), "data": data])
        }
        let plots: [JSONValue] = blocks.compactMap { block in
            switch block {
            case .plot(let values): return plot(values.xLabel, values.yLabel, values.table.json(limit: rowLimit))
            case .map(let map): return plot("longitude", "latitude", map.table.json(limit: rowLimit))
            case .network(let network): return plot("layout x", "layout y", network.table.json(limit: rowLimit))
            case .permutations(let null):
                let values = ResultTable([FigureColumn(name: "permuted", values: .numbers(null.values))],
                                         caption: null.summary)
                return plot("Permuted \(null.statisticLabel)", "Count", values.json(limit: rowLimit))
            case .grid(let grid):
                var data: [String: JSONValue] = [
                    "caption": .string(grid.caption), "summary": .string(grid.summary),
                    "row_count": .integer(grid.rowCount), "column_count": .integer(grid.columnCount),
                ]
                if grid.values.count <= rowLimit { data["values"] = .array(grid.values.map(JSONValue.measured)) }
                return plot("columns", "rows", .object(data))
            case .text, .table: return nil
            }
        }
        let texts: [JSONValue] = blocks.compactMap { if case .text(let text) = $0 { .string(text) } else { nil } }
        return .object(["title": .string(title), "request": .string(request), "text": .array(texts),
                        "tables": .array(tables.map { $0.json(limit: rowLimit) }), "plots": .array(plots),
                        "methods": .string(methods), "results": .string(results),
                        "notes": .array(notes.map { .string($0.text) })])
    }
}
