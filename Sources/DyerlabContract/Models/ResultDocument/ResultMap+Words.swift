//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultMap+Words.swift
//  DyerlabContract
//
//  What a map says about itself and about what it leaves out.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

public extension ResultMap {

    /// A caption that says what the sizes mean.
    ///
    /// - Parameters:
    ///   - lead: Where the places are, without a full stop.
    ///   - size: What the sizes show, or `nil` if they are all alike.
    /// - Returns: The caption.
    static func caption(_ lead: String, size: String?) -> String {
        guard let size else { return lead + "." }
        return lead + ". Circles are sized by \(size): their areas run evenly from the smallest value to the largest, "
            + "so twice the area isn’t twice the value."
    }

    /// Notes on what couldn't be drawn, or drawn to size.
    ///
    /// - Parameter unlocated: The names of the places without coordinates.
    /// - Returns: The notes.
    func notes(unlocated: [String]) -> [ResultNote] {
        let unsized = sizeName == nil ? [] : places.filter { $0.size == nil }.map(\.name)
        return [
            unlocated.isEmpty ? nil : .result("Not on the map because they have no coordinates: "
                                                  + "\(unlocated.joined(separator: ", "))."),
            unsized.isEmpty ? nil : .result("Drawn pale because they have no \(sizeName ?? "value"): "
                                                + "\(unsized.joined(separator: ", "))."),
        ].compactMap(\.self)
    }
}
