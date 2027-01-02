//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DistanceMatrixReport.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The result and dataset for a computed distance matrix, shared by the capabilities that make one.
package enum DistanceMatrixReport {
    /// The most units a matrix can have here: 2,000 give four million values.
    package static let maximumSize = 2000
    /// The most units whose matrix is written out in the result.
    package static let shownSize = 30

    /// The refusal of a matrix that is too large.
    ///
    /// - Parameter count: How many units it has.
    /// - Returns: The problem to throw.
    package static func tooLarge(_ count: Int) -> RequestProblem {
        RequestProblem("A matrix of \(count.reportText) units is too large to keep as a dataset; the most is "
                       + "\(maximumSize.reportText).")
    }

    /// Writes the output.
    ///
    /// - Parameters:
    ///   - title: The result's title.
    ///   - names: The units, in order.
    ///   - values: The square matrix.
    ///   - description: What the values are.
    ///   - dataset: The new dataset's name.
    ///   - notes: Remarks (default none).
    /// - Returns: A summary, the matrix itself if it is small, and the matrix as a dataset.
    /// - Throws: A ``RequestProblem`` if the units' names repeat.
    package static func output(title: String, names: [String], values: [[Double]], description: String,
                               dataset: String, notes: [ResultNote] = []) throws -> CapabilityOutput {
        guard let table = TableDataset(names: names, square: values) else {
            throw RequestProblem("The units’ names repeat, so they can’t label a matrix.")
        }
        let pairs = names.indices.flatMap { i in names.indices.filter { $0 != i }.map { values[i][$0] } }
        let finite = pairs.filter(\.isFinite).sorted()
        var text = "\(description) \(names.count.reportText) units"
        if let low = finite.first, let high = finite.last {
            let mean = finite.reduce(0, +) / Double(finite.count)
            text += "; from \(ResultTable.text(low)) to \(ResultTable.text(high)), mean \(ResultTable.text(mean))"
        }
        text += "."
        if finite.count < pairs.count {
            text += " \(((pairs.count - finite.count) / 2).reportText) pairs have no finite distance."
        }
        var blocks: [ResultDocument.Block] = [.text(text)]
        if names.count <= shownSize {
            blocks.append(.table(ResultTable(table.columns, caption: "Read from row to column.")))
        } else {
            blocks.append(.text("The matrix is in the new dataset; table_rows shows parts of it."))
        }
        return CapabilityOutput(ResultDocument(title, blocks, notes: notes),
                                dataset: DerivedDataset(name: dataset, content: table))
    }
}
