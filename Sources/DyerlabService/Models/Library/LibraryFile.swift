//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LibraryFile.swift
//  DyerlabService
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PopulationGenetics

/// A data file in the library, as listed without connecting to it.
public struct LibraryFile: Sendable, Identifiable, Equatable {
    /// Where it is.
    public var url: URL
    /// The datasets in it, in the order they were made. Empty if ``problem`` says why.
    public var datasets: [StoredDataset]
    /// Whether its contents are on this Mac. iCloud can keep only its name here, and connecting downloads it.
    public var isDownloaded: Bool
    /// Why its datasets can't be listed, if they can't.
    public var problem: String?

    /// The file's own identity, once another file has needed it.
    public var fileID: String?
    /// The ``fileID`` of the file this one was made from, if it was.
    public var parentID: String?
    /// What has been noted about the project, by key, such as `species`. See `ProjectStore.MetadataKey`.
    public var metadata: [String: String] = [:]

    /// Creates an entry.
    ///
    /// - Parameters:
    ///   - url: Where the file is.
    ///   - datasets: The datasets in it.
    ///   - isDownloaded: Whether its contents are on this Mac.
    ///   - problem: Why its datasets can't be listed (default `nil`, they can).
    public init(url: URL, datasets: [StoredDataset], isDownloaded: Bool, problem: String? = nil) {
        self.url = url
        self.datasets = datasets
        self.isDownloaded = isDownloaded
        self.problem = problem
    }

    /// The file's name in the library, which identifies it.
    public var id: String { url.lastPathComponent }
    /// The file's name without its extension.
    public var name: String { url.deletingPathExtension().lastPathComponent }
}
