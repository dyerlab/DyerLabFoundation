//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  WorkingCopy.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A copy of a library file that iCloud doesn't sync, which is what a connection reads and writes.
///
/// It is a folder holding the copy and a note of the file it is of. If the app stops before publishing it, the folder
/// is still there for ``DataLibrary/recover()``; a lock tells that from one in use.
final class WorkingCopy: Sendable {

    /// What the copy is of.
    struct Origin: Codable, Equatable {
        /// The library file's name.
        var fileName: String
        /// The state of the library file when it was copied, or `nil` if there is none yet.
        var state: FileState?
    }

    /// The folder.
    let folder: URL
    /// The copy.
    var file: URL { folder.appendingPathComponent("data.\(DataLibrary.fileExtension)") }

    /// Where the note of what this is a copy of is.
    private var note: URL { folder.appendingPathComponent("origin.json") }
    /// The open lock file; closing it gives up the folder.
    private let lock: Int32

    /// Takes hold of a folder, making it if need be.
    ///
    /// - Parameter folder: The folder.
    /// - Returns: `nil` if something else is using it.
    /// - Throws: A file error if it can't be made.
    init?(folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.folder = folder
        lock = open(folder.appendingPathComponent("lock").path, O_CREAT | O_RDWR | O_EXLOCK | O_NONBLOCK | O_CLOEXEC,
                    0o600)
        if lock < 0 { return nil }
    }

    deinit { if lock >= 0 { close(lock) } }

    /// What the copy is of, or `nil` if it was never finished.
    var origin: Origin? {
        get { (try? Data(contentsOf: note)).flatMap { try? JSONDecoder().decode(Origin.self, from: $0) } }
    }

    /// Notes what the copy is of, which marks it as worth recovering.
    ///
    /// - Parameter origin: The library file.
    /// - Throws: A file error.
    func setOrigin(_ origin: Origin) throws { try JSONEncoder().encode(origin).write(to: note, options: .atomic) }

    /// Deletes the folder.
    func remove() { try? FileManager.default.removeItem(at: folder) }
}
