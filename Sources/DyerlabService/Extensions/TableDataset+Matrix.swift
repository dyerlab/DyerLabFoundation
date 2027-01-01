//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TableDataset+Matrix.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Matrix
import PresentationZen

extension TableDataset {

    /// Creates a dataset from a matrix, with a first column of row names if it has them.
    ///
    /// - Parameter matrix: The matrix.
    /// - Returns: `nil` if the matrix is empty or its column names repeat.
    init?(_ matrix: Matrix) {
        guard matrix.rows > 0, matrix.cols > 0 else { return nil }
        let hasNames = matrix.rowNames.count == matrix.rows && Set(matrix.rowNames).count == matrix.rows
        let names = matrix.colNames.count == matrix.cols && Set(matrix.colNames).count == matrix.cols
            ? matrix.colNames : (1...matrix.cols).map { "V\($0)" }
        self.init((hasNames ? [FigureColumn(name: "unit", role: .label, values: .text(matrix.rowNames))] : [])
                  + names.indices.map { FigureColumn(name: names[$0], values: .numbers(matrix.getCol(c: $0))) })
    }
}
