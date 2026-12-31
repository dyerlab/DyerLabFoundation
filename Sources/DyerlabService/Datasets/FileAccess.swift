//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FileAccess.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PopulationGenetics
import PresentationZen

/// Which files a service may read. It never writes one.
public struct FileAccess: Sendable {
    /// The folders it may read from, or `nil` for anywhere.
    public var folders: [URL]?
    /// Whether it may open projects marked to stay on this Mac.
    public var opensLocalOnlyProjects: Bool

    /// Everything the app itself can read, for an app whose user chooses the files.
    public static let unrestricted = FileAccess(folders: nil, opensLocalOnlyProjects: true)

    /// Creates a rule.
    ///
    /// - Parameters:
    ///   - folders: The folders it may read from, or `nil` for anywhere.
    ///   - opensLocalOnlyProjects: Whether it may open projects marked to stay on this Mac.
    public init(folders: [URL]?, opensLocalOnlyProjects: Bool) {
        self.folders = folders
        self.opensLocalOnlyProjects = opensLocalOnlyProjects
    }

    /// Checks a path. Links are followed first, so one can't lead outside the folders.
    ///
    /// - Parameter path: The path, which may start with `~`.
    /// - Returns: The file.
    /// - Throws: A `RequestProblem` if it is outside the folders or isn't a file.
    func file(at path: String) throws -> URL {
        let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath).resolvingSymlinksInPath().standardized
        if let folders {
            let isInside = folders.contains { folder in
                let root = folder.resolvingSymlinksInPath().standardized.pathComponents
                return url.pathComponents.starts(with: root)
            }
            guard isInside else {
                let list = folders.map(\.path).joined(separator: ", ")
                throw RequestProblem(parameter: "path", folders.isEmpty
                                     ? "No folder has been allowed, so only the examples can be opened. The user can "
                                       + "allow one when starting the server."
                                     : "Only files in these folders can be opened: \(list).")
            }
        }
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder), !isFolder.boolValue else {
            throw RequestProblem(parameter: "path", "There is no file at \(path).")
        }
        return url
    }
}
