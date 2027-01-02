//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultTable+DataTable.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore

public extension ResultTable {

    /// Creates a table from a data table.
    ///
    /// - Parameters:
    ///   - table: The table.
    ///   - headers: Names to show for columns that need a better one (default none).
    ///   - order: The columns to show, in order (default all, as they are).
    ///   - caption: What the table shows (default nothing).
    init(_ table: DataTable, headers: [String: String] = [:], order: [String]? = nil,
                caption: String = "") {
        let columns = table.figureColumns
        let wanted = order.map { names in names.compactMap { name in columns.first { $0.name == name } } } ?? columns
        self.init(wanted.map { column in
            FigureColumn(name: headers[column.name] ?? column.name, role: column.role, values: column.values)
        }, caption: caption)
    }
}
