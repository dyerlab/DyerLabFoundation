//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TIFFFile.swift
//  Matrix
//
//  A minimal TIFF directory reader: the header and the first image file
//  directory (IFD), in classic TIFF or BigTIFF, either byte order. ImageIO
//  decodes TIFF pixels but drops the GeoTIFF tags and mishandles single-band
//  Float32 data, so the package reads the structure itself. Only the first
//  IFD is read: GDAL always writes the full-resolution image there, with any
//  overviews after it.
//
//  Created by Rodney Dyer on 2026.11.03.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The header and first image directory of a TIFF file.
struct TIFFFile {
    /// The whole file.
    let data: Data
    /// `true` for big-endian (`MM`) files, `false` for little-endian (`II`).
    let isBigEndian: Bool
    /// The first image directory's fields, by tag.
    let fields: [UInt16: TIFFField]

    /// Parses the header and first image directory.
    ///
    /// - Parameter data: The file's bytes.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the header or directory is damaged.
    init(data: Data) throws {
        self.data = data
        guard data.count >= 8 else { throw RasterImportError.malformedTIFF("file is too short") }
        let start = data.startIndex
        switch (data[start], data[start + 1]) {
        case (0x49, 0x49): isBigEndian = false
        case (0x4D, 0x4D): isBigEndian = true
        default: throw RasterImportError.malformedTIFF("missing byte-order mark")
        }
        let reader = TIFFByteReader(data: data, isBigEndian: isBigEndian)
        let isBigTIFF: Bool
        switch try reader.unsigned(at: 2, size: 2) {
        case 42: isBigTIFF = false
        case 43: isBigTIFF = true
        default: throw RasterImportError.malformedTIFF("not a TIFF file")
        }
        let directoryOffset = isBigTIFF ? try reader.offset(at: 8, size: 8) : try reader.offset(at: 4, size: 4)
        fields = try Self.readDirectory(at: directoryOffset, isBigTIFF: isBigTIFF, reader: reader)
    }

    /// A reader for this file's bytes in its byte order.
    var reader: TIFFByteReader { TIFFByteReader(data: data, isBigEndian: isBigEndian) }

    /// A field's values as integers.
    ///
    /// - Parameter tag: The field's tag.
    /// - Returns: The values, or `nil` if the field is absent or isn't an integer type.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends before the values do.
    func integers(_ tag: UInt16) throws -> [Int]? {
        guard let field = fields[tag] else { return nil }
        return try field.integers(reader: reader)
    }

    /// A field's single integer value.
    ///
    /// - Parameter tag: The field's tag.
    /// - Returns: The first value, or `nil` if the field is absent or isn't an integer type.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends before the value does.
    func integer(_ tag: UInt16) throws -> Int? {
        try integers(tag)?.first
    }

    /// A field's values as doubles.
    ///
    /// - Parameter tag: The field's tag.
    /// - Returns: The values, or `nil` if the field is absent or isn't numeric.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends before the values do.
    func doubles(_ tag: UInt16) throws -> [Double]? {
        guard let field = fields[tag] else { return nil }
        return try field.doubles(reader: reader)
    }

    /// A field's ASCII value, without its trailing NUL.
    ///
    /// - Parameter tag: The field's tag.
    /// - Returns: The string, or `nil` if the field is absent or isn't ASCII.
    /// - Throws: ``RasterImportError/malformedTIFF(_:)`` if the file ends before the text does.
    func string(_ tag: UInt16) throws -> String? {
        guard let field = fields[tag], field.type == 2 else { return nil }
        let bytes = try reader.bytes(at: field.valueOffset, count: field.count)
        return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
    }

    /// Reads the fields of the directory at an offset, by tag, skipping any of an unknown type.
    private static func readDirectory(at offset: Int, isBigTIFF: Bool,
                                      reader: TIFFByteReader) throws -> [UInt16: TIFFField] {
        let countSize = isBigTIFF ? 8 : 2
        let entrySize = isBigTIFF ? 20 : 12
        let valueFieldSize = isBigTIFF ? 8 : 4
        let entryCount = try reader.offset(at: offset, size: countSize)
        var fields: [UInt16: TIFFField] = [:]
        for index in 0 ..< entryCount {
            let entry = offset + countSize + index * entrySize
            let tag = UInt16(try reader.unsigned(at: entry, size: 2))
            let type = UInt16(try reader.unsigned(at: entry + 2, size: 2))
            let count = try reader.offset(at: entry + 4, size: valueFieldSize)
            // Unknown types can't be sized; skip them rather than reject the file.
            guard let typeSize = TIFFField.size(ofType: type) else { continue }
            let valueField = entry + 4 + valueFieldSize
            let (byteCount, overflow) = count.multipliedReportingOverflow(by: typeSize)
            guard !overflow else { throw RasterImportError.malformedTIFF("tag \(tag) is too large") }
            // Values that fit in the entry's value field are stored inline; others sit at an offset.
            let valueOffset = byteCount <= valueFieldSize
                ? valueField
                : try reader.offset(at: valueField, size: valueFieldSize)
            fields[tag] = TIFFField(type: type, count: count, valueOffset: valueOffset)
        }
        return fields
    }
}
