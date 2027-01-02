//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Codable.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Matrix

/// A result as JSON, which is how a project file keeps it. `RequestStorage.md` in PopulationGenetics has the format.
extension ResultDocument: Codable {

    /// The names of the JSON fields, which are part of the file format.
    private enum Key: String, CodingKey {
        /// The fields stored under their own names.
        case title, request, blocks, methods, notes, provenance
        /// The Results, which files call `findings`.
        case results = "findings"
        /// What each of the notes is about, beside them so that a program that doesn't know of it can still read them.
        case noteKinds = "note_kinds"
    }

    /// Reads a result.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` if it isn't a result.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        let notes = try container.decodeIfPresent([String].self, forKey: .notes) ?? []
        let kinds = (try container.decodeIfPresent([String].self, forKey: .noteKinds) ?? [])
            .map(ResultNote.Kind.init(rawValue:))
        self.init(try container.decode(String.self, forKey: .title),
                  try container.decode([Block].self, forKey: .blocks),
                  methods: try container.decodeIfPresent(String.self, forKey: .methods) ?? "",
                  results: try container.decodeIfPresent(String.self, forKey: .results) ?? "",
                  // A note of an unknown kind, as in files from before there were kinds, stays in view.
                  notes: notes.enumerated().map { index, text in
                      ResultNote((index < kinds.count ? kinds[index] : nil) ?? .warning, text)
                  })
        request = try container.decodeIfPresent(String.self, forKey: .request) ?? ""
        provenance = try container.decodeIfPresent(Provenance.self, forKey: .provenance)
    }

    /// Writes the result.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An `EncodingError` if a part can't be written.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        try container.encode(title, forKey: .title)
        try container.encode(request, forKey: .request)
        try container.encode(blocks, forKey: .blocks)
        try container.encode(methods, forKey: .methods)
        try container.encode(results, forKey: .results)
        try container.encode(notes.map(\.text), forKey: .notes)
        try container.encode(notes.map(\.kind), forKey: .noteKinds)
        try container.encodeIfPresent(provenance, forKey: .provenance)
    }
}

extension ResultDocument.Block: Codable {

    /// The names of the JSON fields, which are part of the file format.
    private enum Key: String, CodingKey {
        /// The fields stored under their own names.
        case type, text, caption, columns, form, bins, series, size, from, to, observed, statistic, values
        case lines, shapes
        /// The fields whose names in the file are in snake_case.
        case hasMixedUnits = "mixed_units", xLabel = "x_label", yLabel = "y_label"
    }

    /// One series of pairs, column by column, as files held pairwise distances before they became scatter plots.
    private struct Series: Decodable {
        /// The series' name.
        var name: String
        /// The first unit of each pair.
        var from: [String]
        /// The second unit of each pair.
        var to: [String]
        /// The horizontal value of each pair.
        var x: FigureColumn
        /// The vertical value of each pair.
        var y: FigureColumn
        /// The fitted line's intercept, if there is a line.
        var intercept: Double?
        /// The fitted line's slope, if there is a line.
        var slope: Double?
    }

    /// Reads a part. One of a type this version doesn't know becomes a remark that says so.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: A `DecodingError` if a part of a known type can't be read.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        func text(_ key: Key) throws -> String { try container.decodeIfPresent(String.self, forKey: key) ?? "" }
        func table() throws -> ResultTable {
            var table = ResultTable(try container.decode([FigureColumn].self, forKey: .columns),
                                    caption: try text(.caption))
            table.hasMixedUnits = try container.decodeIfPresent(Bool.self, forKey: .hasMixedUnits) ?? false
            return table
        }
        switch try container.decode(String.self, forKey: .type) {
        case "text": self = .text(try text(.text))
        case "table": self = .table(try table())
        case "plot":
            let name = try text(.form)
            guard let form = PlotForm(storedName: name, bins: try container.decodeIfPresent(Int.self, forKey: .bins))
            else {
                // The values are still worth showing when the form is from a newer version.
                self = .table(try table())
                return
            }
            self = .plot(ResultPlot(try table(), form: form, xLabel: try text(.xLabel), yLabel: try text(.yLabel),
                                    lines: try container.decodeIfPresent([PlotLine].self, forKey: .lines) ?? [],
                                    shapes: try container.decodeIfPresent([PlotShape].self, forKey: .shapes)))
        case "grid": self = .grid(try ResultGrid(from: decoder))
        case "pairwise":
            let series = try container.decode([Series].self, forKey: .series).map { series in
                guard case .numbers(let x) = series.x.values, case .numbers(let y) = series.y.values,
                      Set([series.from.count, series.to.count, x.count, y.count]).count == 1 else {
                    throw DecodingError.dataCorruptedError(forKey: .series, in: container,
                                                           debugDescription: "The pairs’ columns differ in length.")
                }
                var line: RegressionLine?
                if let intercept = series.intercept, let slope = series.slope {
                    line = RegressionLine(intercept: intercept, slope: slope)
                }
                return PairwiseSeries(name: series.name, points: x.indices.map {
                    PairwisePoint(from: series.from[$0], to: series.to[$0], x: x[$0] ?? .nan, y: y[$0] ?? .nan)
                }, line: line)
            }
            self = .plot(ResultPlot(PairwiseScatter(xLabel: try text(.xLabel), yLabel: try text(.yLabel),
                                                    series: series), caption: try text(.caption)))
        case "map":
            let from = try container.decodeIfPresent([String].self, forKey: .from) ?? []
            let to = try container.decodeIfPresent([String].self, forKey: .to) ?? []
            self = ResultMap(try table(), edges: zip(from, to).map { ResultMap.Edge(from: $0, to: $1) },
                             sizeName: try container.decodeIfPresent(String.self, forKey: .size)).map(Self.map)
                ?? .text("This map has no coordinates.")
        case "network":
            let from = try container.decodeIfPresent([String].self, forKey: .from) ?? []
            let to = try container.decodeIfPresent([String].self, forKey: .to) ?? []
            self = ResultNetwork(try table(), edges: zip(from, to).map { ResultNetwork.Edge(from: $0, to: $1) },
                                 sizeName: try container.decodeIfPresent(String.self, forKey: .size)).map(Self.network)
                ?? .text("This graph’s nodes have no positions.")
        case "permutations":
            guard case .numbers(let values) = try container.decode(FigureColumn.self, forKey: .values).values else {
                throw DecodingError.dataCorruptedError(forKey: .values, in: container,
                                                       debugDescription: "The permuted values aren’t numbers.")
            }
            self = .permutations(PermutationNull(observed: try container.decode(Double.self, forKey: .observed),
                                                 statisticLabel: try text(.statistic), total: values.count,
                                                 values: values.map { $0 ?? .nan }))
        case let type: self = .text("This version can’t show a “\(type)”.")
        }
    }

    /// Writes the part, with its `type`.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An `EncodingError` if a value can't be written.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        switch self {
        case .text(let text):
            try container.encode("text", forKey: .type)
            try container.encode(text, forKey: .text)
        case .table(let table):
            try container.encode("table", forKey: .type)
            try container.encode(table.caption, forKey: .caption)
            try container.encode(table.hasMixedUnits, forKey: .hasMixedUnits)
            try container.encode(table.columns, forKey: .columns)
        case .plot(let plot):
            try container.encode("plot", forKey: .type)
            try container.encode(plot.form.storedName, forKey: .form)
            try container.encodeIfPresent(plot.form.storedBins, forKey: .bins)
            try container.encode(plot.xLabel, forKey: .xLabel)
            try container.encode(plot.yLabel, forKey: .yLabel)
            try container.encode(plot.table.caption, forKey: .caption)
            try container.encode(plot.table.columns, forKey: .columns)
            if !plot.lines.isEmpty { try container.encode(plot.lines, forKey: .lines) }
            if !plot.shapes.isEmpty { try container.encode(plot.shapes, forKey: .shapes) }
        case .grid(let grid): try grid.encode(to: encoder)
        case .map(let map):
            try container.encode("map", forKey: .type)
            try container.encode(map.caption, forKey: .caption)
            try container.encode(map.table.columns, forKey: .columns)
            try container.encodeIfPresent(map.sizeName, forKey: .size)
            try container.encode(map.edges.map(\.from), forKey: .from)
            try container.encode(map.edges.map(\.to), forKey: .to)
        case .network(let network):
            try container.encode("network", forKey: .type)
            try container.encode(network.caption, forKey: .caption)
            try container.encode(network.table.columns, forKey: .columns)
            try container.encodeIfPresent(network.sizeName, forKey: .size)
            try container.encode(network.edges.map(\.from), forKey: .from)
            try container.encode(network.edges.map(\.to), forKey: .to)
        case .permutations(let null):
            try container.encode("permutations", forKey: .type)
            try container.encode(null.statisticLabel, forKey: .statistic)
            try container.encode(null.observed, forKey: .observed)
            try container.encode(FigureColumn(name: null.statisticLabel, values: .numbers(null.values)),
                                 forKey: .values)
        }
    }
}
