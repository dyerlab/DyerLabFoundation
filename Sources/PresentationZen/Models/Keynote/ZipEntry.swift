//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ZipEntry.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A file in a ``ZipArchive``, as it is packed.
struct ZipEntry {
    /// Its path in the archive.
    let name: String
    /// Its contents, packed.
    let packed: Data
    /// How long its contents are, unpacked.
    let size: Int
    /// The CRC-32 of its contents.
    let checksum: UInt32
    /// How it is packed: 0 for not at all, 8 for DEFLATE.
    let method: Int
}

extension ZipEntry {

    /// Packs a file, unless that makes it longer, as it does a PNG.
    ///
    /// - Parameters:
    ///   - name: Its path in the archive.
    ///   - contents: Its contents.
    init(name: String, contents: Data) {
        // Apple's "zlib" is DEFLATE without a header, which is what ZIP uses.
        let deflated = try? (contents as NSData).compressed(using: .zlib) as Data
        let isShorter = deflated.map { $0.count < contents.count } ?? false
        self.init(name: name, packed: isShorter ? deflated ?? contents : contents, size: contents.count,
                  checksum: Self.checksum(of: contents), method: isShorter ? 8 : 0)
    }

    /// Its contents, or `nil` if they are packed in another way or damaged.
    var contents: Data? {
        let contents: Data? = switch method {
        case 0: packed
        case 8: size == 0 ? Data() : try? (packed as NSData).decompressed(using: .zlib) as Data
        default: nil
        }
        guard let contents, contents.count == size, Self.checksum(of: contents) == checksum else { return nil }
        return contents
    }

    /// The CRC-32 that ZIP uses: the remainder by the reversed polynomial 0xEDB88320.
    private static func checksum(of data: Data) -> UInt32 {
        ~data.reduce(~0) { table[Int(UInt8(truncatingIfNeeded: $0) ^ $1)] ^ ($0 >> 8) }
    }

    /// The remainder for each byte.
    private static let table: [UInt32] = (0..<256).map { byte in
        (0..<8).reduce(UInt32(byte)) { value, _ in value & 1 == 1 ? 0xEDB8_8320 ^ (value >> 1) : value >> 1 }
    }
}
