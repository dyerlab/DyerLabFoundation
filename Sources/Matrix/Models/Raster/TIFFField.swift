//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TIFFField.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// One directory entry: its type, value count and where its values are.
struct TIFFField {
    /// The TIFF field type (1 = BYTE, 3 = SHORT, 4 = LONG, 12 = DOUBLE, 16 = LONG8, ...).
    let type: UInt16
    /// The number of values.
    let count: Int
    /// The byte offset of the first value in the file.
    let valueOffset: Int

    /// The size in bytes of one value of a field type, or `nil` for an unknown type.
    ///
    /// - Parameter type: The field type's number in the TIFF specification.
    /// - Returns: The size in bytes, or `nil`.
    static func size(ofType type: UInt16) -> Int? {
        switch type {
        case 1, 2, 6, 7: 1
        case 3, 8: 2
        case 4, 9, 11, 13: 4
        case 5, 10, 12, 16, 17, 18: 8
        default: nil
        }
    }

    /// The values as integers, or `nil` if this isn't an integer type.
    ///
    /// - Parameter reader: The file's bytes.
    /// - Returns: The values, or `nil`.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends first.
    func integers(reader: TIFFByteReader) throws -> [Int]? {
        guard let size = Self.size(ofType: type) else { return nil }
        let isSigned: Bool
        switch type {
        case 1, 3, 4, 13, 16, 18: isSigned = false
        case 6, 8, 9, 17: isSigned = true
        default: return nil
        }
        return try (0 ..< count).map { index in
            let raw = try reader.unsigned(at: valueOffset + index * size, size: size)
            guard isSigned else { return Int(truncatingIfNeeded: raw) }
            // Sign-extend from the field's width.
            let shift = UInt64(64 - size * 8)
            return Int(Int64(bitPattern: raw << shift) >> Int64(shift))
        }
    }

    /// The values as doubles, or `nil` if this isn't a numeric type.
    ///
    /// - Parameter reader: The file's bytes.
    /// - Returns: The values, or `nil`.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends first.
    func doubles(reader: TIFFByteReader) throws -> [Double]? {
        switch type {
        case 11:
            return try (0 ..< count).map {
                Double(Float(bitPattern: UInt32(try reader.unsigned(at: valueOffset + $0 * 4, size: 4))))
            }
        case 12:
            return try (0 ..< count).map {
                Double(bitPattern: try reader.unsigned(at: valueOffset + $0 * 8, size: 8))
            }
        case 5:
            return try (0 ..< count).map {
                let numerator = Double(try reader.unsigned(at: valueOffset + $0 * 8, size: 4))
                let denominator = Double(try reader.unsigned(at: valueOffset + $0 * 8 + 4, size: 4))
                return numerator / denominator
            }
        default:
            return try integers(reader: reader)?.map(Double.init)
        }
    }
}
