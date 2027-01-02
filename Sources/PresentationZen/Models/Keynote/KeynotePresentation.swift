//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KeynotePresentation.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation

/// A presentation in Apple's Keynote Interchange Format (`.keyx`), to make or add to.
///
/// The file says what is on each slide and names a theme; Keynote decides how that looks. Whatever is in a file that is
/// added to stays as it was.
public struct KeynotePresentation {
    /// The files in the presentation: its slides as JSON, and the pictures in `Data`.
    private var archive = ZipArchive()
    /// The slides and theme, as in the archive's `main.json`.
    private var main: [String: JSONValue]

    /// The number of slides.
    public var slideCount: Int { main["slides"]?.items.count ?? 0 }

    /// Creates a presentation with a title slide, in Keynote's Basic White theme.
    ///
    /// - Parameters:
    ///   - title: The title.
    ///   - subtitle: What is under it (default nothing).
    ///   - notes: The title slide's presenter notes, one paragraph each (default none).
    public init(title: String, subtitle: String = "", notes: [String] = []) {
        main = Self.object("presentation", [
            "theme": .object(Self.object("keynote-theme", ["name": .string("Basic White")])),
            "slide_size": Self.size(Self.slideSize),
            "slides": .array([Self.slide(layout: "Title", contents: [
                Self.placeholder("title", title, frame: CGRect(x: 95, y: 203, width: 1730, height: 366),
                                 fontSize: 116, isAtTop: false),
                Self.placeholder("body", subtitle, frame: CGRect(x: 95, y: 580, width: 1730, height: 150),
                                 fontSize: 55),
            ], notes: notes)]),
        ])
        archive.set(Data(#"{"package_version":"1.0"}"#.utf8), for: "manifest.json")
        archive.set(Data("[]".utf8), for: "presets.json")
    }

    /// Reads a presentation to add to.
    ///
    /// - Parameter data: The contents of a `.keyx` file.
    /// - Returns: `nil` if it isn't a presentation in version 1 of the format.
    public init?(_ data: Data) {
        guard let archive = ZipArchive(data), let json = archive["main.json"],
              let main = try? JSONDecoder().decode([String: JSONValue].self, from: json),
              main["slides"] != nil else { return nil }
        if let manifest = archive["manifest.json"],
           let version = try? JSONDecoder().decode([String: JSONValue].self, from: manifest)["package_version"]?.text,
           version.split(separator: ".").first != "1" { return nil }
        self.archive = archive
        self.main = main
    }

    /// Adds slides at the end.
    ///
    /// - Parameter slides: The slides.
    public mutating func append(_ slides: [KeynoteSlide]) {
        var all = main["slides"]?.items ?? []
        let size = slideSize, titleBox = titleBox
        for slide in slides {
            var file: String?
            if case .picture(let data) = slide.content {
                let name = "\(UUID().uuidString).png"
                archive.set(data, for: "Data/\(name)")
                file = name
            }
            all.append(Self.slide(slide, size: size, file: file, titleBox: titleBox))
        }
        main["slides"] = .array(all)
    }

    /// The presentation, ready to save as a `.keyx` file.
    ///
    /// - Returns: The file's contents.
    /// - Throws: An `EncodingError` if a number in it isn't finite.
    public func data() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var archive = archive
        archive.set(try encoder.encode(main), for: "main.json")
        return archive.data
    }

    /// The title box of its theme's Title Only layout, which a presentation that Keynote exported has.
    private var titleBox: JSONValue? {
        guard case .object(let theme)? = main["theme"] else { return nil }
        let layouts = theme["slide_layouts"]?.items.compactMap { layout in
            if case .object(let layout) = layout { layout } else { nil }
        }
        return layouts?.first { $0["name"]?.text == "Title Only" }?["contents"]?.items.first { item in
            guard case .object(let object) = item, case .object(let info)? = object["placeholder_info"],
                  case .object(let place)? = info["defined"] else { return false }
            return place["kind"]?.text == "title"
        }
    }

    /// The size of its slides, in points.
    private var slideSize: CGSize {
        guard case .object(let size)? = main["slide_size"], let width = size["width"]?.double,
              let height = size["height"]?.double, width > 0, height > 0 else { return Self.slideSize }
        return CGSize(width: width, height: height)
    }

    /// The size of a new presentation's slides, which is Keynote's widescreen.
    private static let slideSize = CGSize(width: 1920, height: 1080)
}
