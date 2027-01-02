//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  KeynotePresentation+Slides.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation
import ImageIO

/// How slides are written in Apple's format. Every object names its type, as Apple advises.
extension KeynotePresentation {

    /// A slide with a title and one figure or table.
    ///
    /// - Parameters:
    ///   - slide: The slide.
    ///   - size: The size of the presentation's slides, in points.
    ///   - file: The name of its picture in the archive, if it has one.
    ///   - titleBox: The title box of the presentation's own Title Only layout, or `nil` if it has none.
    /// - Returns: The slide, as JSON.
    static func slide(_ slide: KeynoteSlide, size: CGSize, file: String?, titleBox: JSONValue?) -> JSONValue {
        // The shares of the slide that Keynote's Title Only layout leaves for the title and for what is under it.
        func frame(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect {
            CGRect(x: x * size.width, y: y * size.height, width: width * size.width, height: height * size.height)
        }
        let room = frame(0.05, 0.2, 0.9, 0.75)
        let object: (kind: String, value: [String: JSONValue]) = switch slide.content {
        case .picture(let data): ("image", Self.object("image", [
            "geometry": geometry(fitted(pictureSize(data), in: room)), "description": .string(slide.description),
            "resource": .object(Self.object("resource", [
                "indirect": .object(Self.object("resource.indirect-resource", ["filename": .string(file ?? "")])),
            ])),
        ]))
        case .table(let table): ("table", Self.table(table, in: room, description: slide.description))
        case .chart(let plot): ("chart", Self.chart(plot, in: room, description: slide.description))
        }
        return Self.slide(layout: "Title Only", contents: [
            titleBox.map { filled($0, with: slide.title) }
                ?? placeholder("title", slide.title, frame: frame(0.05, 0.08, 0.9, 0.105),
                               fontSize: size.height * 0.078),
            .object(Self.object("slide-object", [
                "source_kind": .string("user"),
                "object": .object(Self.object("canvas-object", [object.kind: .object(object.value)])),
            ])),
        ], notes: slide.notes)
    }

    /// A slide.
    ///
    /// - Parameters:
    ///   - layout: The name of the theme's layout it uses.
    ///   - contents: What is on it, from back to front.
    ///   - notes: The presenter notes, one paragraph each.
    /// - Returns: The slide, as JSON.
    static func slide(layout: String, contents: [JSONValue], notes: [String]) -> JSONValue {
        var slide = object("slide", ["identifier": .string(UUID().uuidString), "layout": .string(layout),
                                     "contents": .array(contents)])
        if !notes.isEmpty { slide["note"] = text(notes) }
        return .object(slide)
    }

    /// The text in one of a layout's own places.
    ///
    /// Keynote takes a theme's layouts from its name, but not their styles, so the text is styled here as in
    /// Basic White.
    ///
    /// - Parameters:
    ///   - kind: The place, `title` or `body`.
    ///   - string: The text.
    ///   - frame: Where it goes.
    ///   - fontSize: The size of the text, in points.
    ///   - isAtTop: Whether the text is at the top of its box, rather than the bottom (default `true`).
    /// - Returns: The text box, as JSON.
    static func placeholder(_ kind: String, _ string: String, frame: CGRect, fontSize: Double,
                            isAtTop: Bool = true) -> JSONValue {
        let style = object("paragraph-properties", ["character_properties": .object(object("character-properties", [
            "font_name": .string("Helvetica Neue"), "font_size": .number(fontSize), "bold": .bool(true),
        ]))])
        let box = object("textbox", [
            "geometry": geometry(frame), "text": text([string], style: style), "stroke": .string("empty"),
            "layout_properties": .object(object("layout-properties", [
                "vertical_alignment": .string(isAtTop ? "top" : "bottom"), "shrink_to_fit": .bool(true),
            ])),
        ])
        return .object(object("slide-object", [
            "source_kind": .string("placeholder"),
            "placeholder_info": .object(object("slide-object.placeholder-info", [
                "defined": .object(object("slide-object.placeholder-info.placeholder-definition",
                                          ["kind": .string(kind), "is_visible": .bool(true)])),
            ])),
            "object": .object(object("canvas-object", ["textbox": .object(box)])),
        ]))
    }

    /// A layout's title box with a title in it, so that it looks as the theme has it.
    ///
    /// - Parameters:
    ///   - box: The layout's title box.
    ///   - title: The title.
    /// - Returns: The title box for a slide.
    private static func filled(_ box: JSONValue, with title: String) -> JSONValue {
        guard case .object(var slideObject) = box, case .object(var canvasObject)? = slideObject["object"],
              case .object(var textbox)? = canvasObject["textbox"] else { return box }
        var style: [String: JSONValue]?
        if case .object(let old)? = textbox["text"], case .object(let first)? = old["paragraphs"]?.items.first,
           case .object(let found)? = first["style"] { style = found }
        textbox["text"] = text([title], style: style)
        // Identifiers must differ throughout a presentation.
        textbox["identifier"] = .string(UUID().uuidString)
        canvasObject["textbox"] = .object(textbox)
        slideObject["object"] = .object(canvasObject)
        slideObject["source_kind"] = .string("placeholder")
        return .object(slideObject)
    }

    /// Text, a paragraph at a time, in a style if one is given.
    private static func text(_ paragraphs: [String], style: [String: JSONValue]? = nil) -> JSONValue {
        .object(object("text", ["paragraphs": .array(paragraphs.map { paragraph in
            var value = object("paragraph", ["contents": .array([.object(object("paragraph.constituent", [
                "run": .object(object("text-run", ["string": .string(paragraph)])),
            ]))])])
            if let style { value["style"] = .object(style) }
            return .object(value)
        })]))
    }

    /// An object that names its type.
    ///
    /// - Parameters:
    ///   - type: The last part of the type's identifier.
    ///   - values: The object's values.
    /// - Returns: The object.
    static func object(_ type: String, _ values: [String: JSONValue]) -> [String: JSONValue] {
        values.merging(["type_identifier": .string("com.apple.apps.content-language." + type)]) { value, _ in value }
    }

    /// A width and height.
    ///
    /// - Parameter size: The size, in points.
    /// - Returns: The size, as JSON.
    static func size(_ size: CGSize) -> JSONValue {
        .object(object("size", ["width": .number(size.width), "height": .number(size.height)]))
    }

    /// Where something goes on a slide.
    ///
    /// - Parameter frame: Its place, in points from the slide's top left corner.
    /// - Returns: The place, as JSON.
    static func geometry(_ frame: CGRect) -> JSONValue {
        .object(object("geometry", [
            "position": .object(object("position", ["x": .number(frame.minX), "y": .number(frame.minY)])),
            "size": size(frame.size),
        ]))
    }

    /// The largest frame of a picture's shape in the middle of a space.
    private static func fitted(_ size: CGSize?, in room: CGRect) -> CGRect {
        guard let size, size.width > 0, size.height > 0 else { return room }
        let scale = min(room.width / size.width, room.height / size.height)
        let width = size.width * scale, height = size.height * scale
        return CGRect(x: room.midX - width / 2, y: room.midY - height / 2, width: width, height: height)
    }

    /// A picture's size in pixels.
    private static func pictureSize(_ data: Data) -> CGSize? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        return CGSize(width: image.width, height: image.height)
    }
}
