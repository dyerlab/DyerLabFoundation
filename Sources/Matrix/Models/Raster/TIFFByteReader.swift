//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TIFFByteReader.swift
//  Matrix
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Bounds-checked reads of unsigned integers and byte ranges in a file's byte order.
struct TIFFByteReader {
    /// The bytes being read.
    let data: Data
    /// `true` if multi-byte values are big-endian.
    let isBigEndian: Bool

    /// An unsigned integer of `size` bytes (1, 2, 4 or 8) at a file offset.
    ///
    /// - Parameters:
    ///   - offset: The position of its first byte.
    ///   - size: The number of bytes.
    /// - Returns: The integer, in the file's byte order.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends first.
    func unsigned(at offset: Int, size: Int) throws -> UInt64 {
        guard offset >= 0, size <= data.count, offset <= data.count - size else {
            throw RasterImportError.malformedTIFF("read past the end of the file")
        }
        let start = data.startIndex + offset
        var value: UInt64 = 0
        for index in 0 ..< size {
            let byte = UInt64(data[start + (isBigEndian ? index : size - 1 - index)])
            value = value << 8 | byte
        }
        return value
    }

    /// An unsigned integer used as an offset or count, rejected if it doesn't fit in `Int`.
    ///
    /// - Parameters:
    ///   - offset: The position of its first byte.
    ///   - size: The number of bytes.
    /// - Returns: The integer.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends first or the value is too large.
    func offset(at offset: Int, size: Int) throws -> Int {
        let value = try unsigned(at: offset, size: size)
        guard value <= UInt64(Int.max) else { throw RasterImportError.malformedTIFF("offset out of range") }
        return Int(value)
    }

    /// `count` bytes starting at a file offset.
    ///
    /// - Parameters:
    ///   - offset: The position of the first byte.
    ///   - count: The number of bytes.
    /// - Returns: The bytes.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends first.
    func bytes(at offset: Int, count: Int) throws -> Data {
        guard offset >= 0, count >= 0, offset <= data.count - count else {
            throw RasterImportError.malformedTIFF("data block runs past the end of the file")
        }
        let start = data.startIndex + offset
        return data[start ..< start + count]
    }
}
