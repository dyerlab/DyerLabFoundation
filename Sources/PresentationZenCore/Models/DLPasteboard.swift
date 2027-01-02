//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DLPasteboard.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2026.11.06.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import UniformTypeIdentifiers

#if os(iOS) || os(visionOS)
import UIKit
/// The platform clipboard type: `UIPasteboard` on iOS and visionOS.
public typealias DLPasteboard = UIPasteboard

public extension DLPasteboard {

    /// The clipboard shared across apps.
    static var system: DLPasteboard { .general }

    /// The text on the clipboard, if any.
    var copiedText: String? { string }

    /// Replaces the clipboard's contents with text.
    ///
    /// - Parameter text: The text to copy.
    func copy(text: String) {
        string = text
    }

    /// Replaces the clipboard's contents with a picture.
    ///
    /// - Parameter png: The picture, as a PNG.
    func copy(png: Data) {
        setData(png, forPasteboardType: UTType.png.identifier)
    }
}

#elseif os(macOS)
import AppKit
/// The platform clipboard type: `NSPasteboard` on macOS.
public typealias DLPasteboard = NSPasteboard

public extension DLPasteboard {

    /// The clipboard shared across apps.
    static var system: DLPasteboard { .general }

    /// The text on the clipboard, if any.
    var copiedText: String? { string(forType: .string) }

    /// Replaces the clipboard's contents with text.
    ///
    /// - Parameter text: The text to copy.
    func copy(text: String) {
        clearContents()
        setString(text, forType: .string)
    }

    /// Replaces the clipboard's contents with a picture.
    ///
    /// - Parameter png: The picture, as a PNG.
    func copy(png: Data) {
        clearContents()
        setData(png, forType: .png)
    }
}

#endif
