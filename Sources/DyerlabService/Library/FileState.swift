//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FileState.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A file's size and modification time, for noticing that something else changed it.
struct FileState: Codable, Equatable, Sendable {
    /// Its size in bytes.
    var size: Int64
    /// When it was last changed: seconds, then nanoseconds.
    var modified: [Int]
    /// Whether its contents are on this Mac.
    var isDownloaded: Bool

    /// Reads a file's state without opening it, which would download one that iCloud holds.
    ///
    /// - Parameter url: The file.
    /// - Returns: `nil` if there is no such file.
    init?(of url: URL) {
        var status = stat()
        guard stat(url.path, &status) == 0 else { return nil }
        size = status.st_size
        modified = [status.st_mtimespec.tv_sec, status.st_mtimespec.tv_nsec]
        isDownloaded = status.st_flags & UInt32(SF_DATALESS) == 0
    }

    /// Whether the contents are the same as they were, going by size and time.
    ///
    /// - Parameter other: The state then.
    /// - Returns: `true` if neither has changed.
    func matches(_ other: FileState?) -> Bool { size == other?.size && modified == other?.modified }
}
