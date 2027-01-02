//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FigurePicture.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import UniformTypeIdentifiers

/// A picture of a figure, ready to copy or to drag into another app.
public struct FigurePicture: Equatable, Sendable {
    /// The most characters of a title used in a file's name.
    private static let longestName = 80

    /// The picture, as a PNG.
    public let data: Data
    /// A base name for its file, without an extension.
    public let name: String

    /// Creates a picture.
    ///
    /// - Parameters:
    ///   - data: The picture, as a PNG.
    ///   - title: The figure's title, which names its file.
    public init(data: Data, title: String) {
        self.data = data
        let allowed = title.map { "/:\\\n\r".contains($0) ? "-" : $0 }
        let name = String(allowed.prefix(Self.longestName)).trimmingCharacters(in: CharacterSet(charactersIn: " ."))
        self.name = name.isEmpty ? "Figure" : name
    }

    /// Writes the picture to a folder of its own among the temporary files, which the system clears.
    ///
    /// - Returns: Where the file is.
    /// - Throws: Any error from creating the folder or writing the file.
    public func temporaryFile() throws -> URL {
        let folder = URL.temporaryDirectory.appending(path: "Figures/\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: name).appendingPathExtension(for: .png)
        try data.write(to: file)
        return file
    }

    /// The picture as something to drag.
    ///
    /// It is a file, which the Finder needs, and every app that takes pictures accepts one.
    ///
    /// - Returns: The file's provider, or an empty one if the file can't be written.
    public func itemProvider() -> NSItemProvider {
        guard let file = try? temporaryFile(), let provider = NSItemProvider(contentsOf: file) else {
            return NSItemProvider()
        }
        provider.suggestedName = name
        return provider
    }
}
