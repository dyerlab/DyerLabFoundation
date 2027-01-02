//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FigureColumn+Reading.swift
//  DyerlabCore
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

public extension FigureColumn {

    /// The values, or none if they aren't numbers.
    var numbers: [Double?] { if case .numbers(let values) = values { values } else { [] } }

    /// The values, or none if they aren't text.
    var texts: [String?] { if case .text(let values) = values { values } else { [] } }
}
