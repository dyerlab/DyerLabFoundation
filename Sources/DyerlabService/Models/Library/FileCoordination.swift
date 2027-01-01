//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FileCoordination.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Reads and replaces files in step with iCloud and other apps.
enum FileCoordination {

    /// Copies a file, waiting for iCloud to download it or finish changing it first.
    ///
    /// - Parameters:
    ///   - source: The file.
    ///   - destination: Where the copy goes, which must not exist. On the same disk it takes no space.
    /// - Returns: The state of the file that was copied.
    /// - Throws: A file error.
    static func copy(_ source: URL, to destination: URL) throws -> FileState? {
        try coordinated { error, run in
            NSFileCoordinator().coordinate(readingItemAt: source, options: .withoutChanges, error: error) { url in
                run {
                    try FileManager.default.copyItem(at: url, to: destination)
                    return FileState(of: url)
                }
            }
        }
    }

    /// Puts a finished file in place in one step, so that nothing sees part of it.
    ///
    /// - Parameters:
    ///   - file: The finished file, which is moved.
    ///   - destination: Where it goes, replacing any file there.
    ///   - expected: The state the file there should still be in; the file isn't replaced if it has changed.
    /// - Returns: The new state, or `nil` if the file there had changed and was left alone.
    /// - Throws: A file error.
    static func replace(_ destination: URL, with file: URL, expecting expected: FileState?) throws -> FileState? {
        try coordinated { error, run in
            NSFileCoordinator().coordinate(writingItemAt: destination, options: .forReplacing, error: error) { url in
                run {
                    if let current = FileState(of: url) {
                        guard current.matches(expected) else { return nil }
                        _ = try FileManager.default.replaceItemAt(url, withItemAt: file)
                    } else {
                        try FileManager.default.moveItem(at: file, to: url)
                    }
                    return FileState(of: url)
                }
            }
        }
    }

    /// Moves a file to the Trash.
    ///
    /// - Parameter file: The file.
    /// - Returns: Where it is now, if the system says.
    /// - Throws: A file error.
    static func trash(_ file: URL) throws -> URL? {
        try coordinated { error, run in
            NSFileCoordinator().coordinate(writingItemAt: file, options: .forDeleting, error: error) { url in
                run {
                    var place: NSURL?
                    try FileManager.default.trashItem(at: url, resultingItemURL: &place)
                    return place as URL?
                }
            }
        }
    }

    /// Waits for other programs to finish with a file, then does something with it, passing on any error.
    private static func coordinated<Value>(
        _ coordinate: (NSErrorPointer, (() throws -> Value) -> Void) -> Void) throws -> Value {
        var problem: NSError?
        var result: Result<Value, any Error>?
        coordinate(&problem) { body in result = Result { try body() } }
        if let problem { throw problem }
        guard let result else { throw CocoaError(.fileReadUnknown) }
        return try result.get()
    }
}
