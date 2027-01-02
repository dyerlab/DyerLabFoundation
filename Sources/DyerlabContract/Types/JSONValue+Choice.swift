//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  JSONValue+Choice.swift
//  DyerlabContract
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

extension JSONValue {

    /// One value, or several for the reader to refuse.
    ///
    /// - Parameter texts: The values.
    /// - Returns: A text, a list, or `nil` if there are none.
    package static func oneOrSeveral(_ texts: [String]) -> JSONValue? {
        texts.count > 1 ? .list(texts) : texts.first.map(JSONValue.string)
    }
}
