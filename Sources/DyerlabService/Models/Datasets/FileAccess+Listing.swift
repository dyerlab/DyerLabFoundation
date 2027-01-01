//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FileAccess+Listing.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension FileAccess {

    /// The files in the allowed folders that can be opened, looking inside subfolders but not hidden ones.
    ///
    /// - Parameter limit: The most to list.
    /// - Returns: Their paths, in order, and whether there are more; nothing if no folder is named.
    func files(limit: Int) -> (paths: [String], isComplete: Bool) {
        var paths: [String] = []
        for folder in folders ?? [] {
            let found = FileManager.default.enumerator(at: folder.resolvingSymlinksInPath(),
                                                       includingPropertiesForKeys: nil,
                                                       options: [.skipsHiddenFiles, .skipsPackageDescendants])
            while let url = found?.nextObject() as? URL {
                guard DatasetLoader.extensions.contains(url.pathExtension.lowercased()) else { continue }
                if paths.count == limit { return (paths.sorted(), false) }
                paths.append(url.path)
            }
        }
        return (paths.sorted(), true)
    }
}
