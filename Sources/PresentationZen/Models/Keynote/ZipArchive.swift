//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ZipArchive.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The files in a ZIP archive, in order.
///
/// What is read is kept as it was packed, so an archive can be added to without changing the rest. Encrypted archives
/// and those over 4 GB aren't read.
struct ZipArchive {
    /// The files.
    private(set) var entries: [ZipEntry] = []

    /// Creates an empty archive.
    init() {}

    /// Reads an archive.
    ///
    /// - Parameter data: The archive.
    /// - Returns: `nil` if it isn't a ZIP archive, is damaged, or is of a kind that isn't read.
    init?(_ data: Data) {
        let bytes = [UInt8](data)
        func number(_ offset: Int, _ count: Int) -> Int? {
            guard offset >= 0, offset + count <= bytes.count else { return nil }
            return (0..<count).reduce(0) { $0 | Int(bytes[offset + $1]) << (8 * $1) }
        }
        // The directory's position is in the last record, which a comment of up to 65,535 bytes can follow.
        let earliest = max(0, bytes.count - 22 - 0xFFFF)
        guard bytes.count >= 22,
              let end = stride(from: bytes.count - 22, through: earliest, by: -1)
                  .first(where: { number($0, 4) == Self.endSignature }),
              let count = number(end + 10, 2), count != 0xFFFF, var offset = number(end + 16, 4) else { return nil }
        for _ in 0..<count {
            guard number(offset, 4) == Self.directorySignature, let flags = number(offset + 8, 2), flags & 1 == 0,
                  let method = number(offset + 10, 2), let checksum = number(offset + 16, 4),
                  let packed = number(offset + 20, 4), let size = number(offset + 24, 4),
                  let nameLength = number(offset + 28, 2), let extra = number(offset + 30, 2),
                  let comment = number(offset + 32, 2), let local = number(offset + 42, 4),
                  offset + 46 + nameLength <= bytes.count, number(local, 4) == Self.entrySignature,
                  let localName = number(local + 26, 2), let localExtra = number(local + 28, 2) else { return nil }
            let start = local + 30 + localName + localExtra
            guard start + packed <= bytes.count else { return nil }
            entries.append(ZipEntry(
                name: String(decoding: bytes[offset + 46..<offset + 46 + nameLength], as: UTF8.self),
                packed: Data(bytes[start..<start + packed]), size: size, checksum: UInt32(checksum), method: method))
            offset += 46 + nameLength + extra + comment
        }
    }

    /// A file's contents.
    ///
    /// - Parameter name: The file's path in the archive.
    /// - Returns: `nil` if there is no such file, or it can't be unpacked.
    subscript(name: String) -> Data? { entries.first { $0.name == name }?.contents }

    /// Adds a file, in place of any with its name.
    ///
    /// - Parameters:
    ///   - contents: The file's contents.
    ///   - name: Its path in the archive.
    mutating func set(_ contents: Data, for name: String) {
        let entry = ZipEntry(name: name, contents: contents)
        if let index = entries.firstIndex(where: { $0.name == name }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
    }

    /// The archive, ready to save.
    var data: Data {
        var data = Data(), directory = Data()
        for entry in entries {
            let name = Data(entry.name.utf8), offset = data.count
            var shared = Data()
            // Version 2.0, and names in UTF-8.
            shared.append(20, bytes: 2)
            shared.append(0x0800, bytes: 2)
            shared.append(entry.method, bytes: 2)
            // Midnight on 1 January 1980, so the same contents give the same file.
            shared.append(0, bytes: 2)
            shared.append(0x21, bytes: 2)
            shared.append(Int(entry.checksum), bytes: 4)
            shared.append(entry.packed.count, bytes: 4)
            shared.append(entry.size, bytes: 4)
            shared.append(name.count, bytes: 2)
            shared.append(0, bytes: 2)
            data.append(Self.entrySignature, bytes: 4)
            data += shared + name + entry.packed
            directory.append(Self.directorySignature, bytes: 4)
            directory.append(20, bytes: 2)
            directory += shared
            // No comment, the first disk, and no attributes.
            directory += Data(count: 10)
            directory.append(offset, bytes: 4)
            directory += name
        }
        let start = data.count
        data += directory
        data.append(Self.endSignature, bytes: 4)
        data.append(0, bytes: 4)
        data.append(entries.count, bytes: 2)
        data.append(entries.count, bytes: 2)
        data.append(directory.count, bytes: 4)
        data.append(start, bytes: 4)
        data.append(0, bytes: 2)
        return data
    }

    /// What marks a file, its line in the directory, and the archive's last record.
    private static let entrySignature = 0x0403_4B50, directorySignature = 0x0201_4B50, endSignature = 0x0605_4B50
}
