//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BinaryInteger+ReportText.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

public extension BinaryInteger {

    /// The number for a sentence that is saved, such as `2,605`.
    ///
    /// It is written the same way whatever the Mac's region, since a result can be opened anywhere. Use `formatted()`
    /// only for what is shown and not kept. Tables have no separators, so that their numbers can be pasted elsewhere.
    var reportText: String { IntegerFormatStyle<Self>(locale: Locale(identifier: "en_US")).format(self) }
}
