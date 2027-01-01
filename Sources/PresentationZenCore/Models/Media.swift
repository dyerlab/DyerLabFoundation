//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Media.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2025.03.02.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// The media object for storing images
@Model
public class Media: Codable {

    /// The default id
    public var id: UUID = UUID()

    /// Image data from pngData
    @Attribute(.externalStorage) public var imageData: Data? = nil

    /// The date of the media
    public var date: Date = Date.now

    /// Default Initializer
    ///
    /// - Parameters:
    ///   - date: The date the media was captured.
    ///   - imageData: Raw data from image as pngData.
    public init(date: Date = .now, imageData: Data? = nil) {
        self.imageData = imageData
        self.date = date
    }

    /// Coding Keys
    enum CodingKeys: CodingKey {
        /// The identifier.
        case id
        /// The picture's data.
        case imageData
        /// When it was taken.
        case date
    }

    /// Required initializer for Codable
    ///
    /// - Parameter decoder: The passed decoder
    /// - Throws: `DecodingError` if `id` or `date` is missing or a value has the wrong type.
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        imageData = try container.decodeIfPresent(Data.self, forKey: .imageData)
        date = try container.decode(Date.self, forKey: .date)
    }

    /// Required encoder
    ///
    /// - Parameter encoder: The encoder
    /// - Throws: Any error the encoder's keyed container throws.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(imageData, forKey: .imageData)
        try container.encode(date, forKey: .date)
    }
}
