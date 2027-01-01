//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DLImage.swift
//  PresentationZenCore
//
//  Created by Rodney Dyer on 2024.10.18.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation
import SwiftUI

#if os(iOS) || os(visionOS)
import UIKit
/// The platform image type: `UIImage` on iOS and visionOS.
public typealias DLImage = UIImage

public extension DLImage {

    /// The image as a Core Image image, or `nil` if it has no `CGImage` backing.
    var coreImage: CIImage? {
        guard let cgImage = self.cgImage else { return nil }
        return CIImage(cgImage: cgImage)
    }

    /// The image encoded as PNG, or `nil` if encoding fails.
    var data: Data? {
        guard let dat = self.pngData() else { return nil }
        return dat
    }

    /// Resizes this image to an exact size, without preserving aspect ratio.
    ///
    /// - Parameter size: The target size.
    /// - Returns: The resized image.
    func resize(to size: CGSize) -> DLImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let result = renderer.image { (context) in
            self.draw(in: CGRect(origin: CGPoint.zero, size: size))
        }
        return result
    }

    /// Scales this image proportionally so its width doesn't exceed `maxWidth`.
    ///
    /// - Parameter maxWidth: The maximum output width (default: 1280).
    /// - Returns: The scaled image, or `self` unchanged if it is already narrow enough or the scaled render fails.
    func resizeKeepingAspect(maxWidth: CGFloat = 1280) -> DLImage {
        guard self.size.width > maxWidth else { return self }
        let scale = maxWidth / self.size.width
        let newHeight = self.size.height * scale
        UIGraphicsBeginImageContext(CGSize(width: maxWidth, height: newHeight))
        self.draw(in: CGRect(x: 0, y: 0, width: maxWidth, height: newHeight))
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage ?? self
    }

    /// The image scaled to at most `maxWidth` and encoded as JPEG, or `nil` if encoding fails.
    ///
    /// Use this rather than ``data`` for photos that will be stored or synced:
    /// a full-resolution PNG photo is often tens of megabytes.
    /// - Parameters:
    ///   - maxWidth: The maximum width (default: 1280).
    ///   - quality: JPEG compression quality from 0 to 1 (default: 0.8).
    /// - Returns: The encoded image data.
    func compressedData(maxWidth: CGFloat = 1280, quality: CGFloat = 0.8) -> Data? {
        resizeKeepingAspect(maxWidth: maxWidth).jpegData(compressionQuality: quality)
    }

}

#elseif os(macOS)
import AppKit
/// The platform image type: `NSImage` on macOS.
public typealias DLImage = NSImage

public extension DLImage {

    /// The image as a Core Image image, or `nil` if it has no TIFF representation.
    var coreImage: CIImage? {
        guard let tiffData = tiffRepresentation,
              let ciImage = CIImage(data: tiffData)  else { return nil }
        return ciImage
    }

    /// The image's TIFF representation, or `nil` if it has none.
    var data: Data? {
        guard let data = self.tiffRepresentation else { return nil }
        return data
    }

    /// Resizes this image to an exact size, without preserving aspect ratio.
    ///
    /// - Parameter size: The target size.
    /// - Returns: The resized image, or `nil` if no representation could be drawn.
    func resize(to size: CGSize) -> DLImage? {
        let frame = NSRect(x: 0, y: 0, width: size.width, height: size.height)
        guard let representation = self.bestRepresentation(for: frame, context: nil, hints: nil) else {
            return nil
        }
        let image = NSImage(size: size, flipped: false, drawingHandler: { (_) -> Bool in
            return representation.draw(in: frame)
        })

        return image
    }

    /// Scales this image proportionally so its width doesn't exceed `maxWidth`.
    ///
    /// - Parameter maxWidth: The maximum output width (default: 1280).
    /// - Returns: The scaled image.
    func resizeKeepingAspect(maxWidth: CGFloat = 1280) -> DLImage {
        guard self.size.width > maxWidth else { return self }
        let scale = maxWidth / self.size.width
        let newHeight = self.size.height * scale

        let newSize = NSSize(width: maxWidth, height: newHeight)
        let image = DLImage(size: newSize)
        image.lockFocus()
        let context = NSGraphicsContext.current
        context!.imageInterpolation = .high
        draw(in: NSRect(origin: .zero, size: newSize), from: NSZeroRect, operation: .copy, fraction: 1)
        image.unlockFocus()
        return image
    }

    /// The image scaled to at most `maxWidth` and encoded as JPEG, or `nil` if encoding fails.
    ///
    /// - Parameters:
    ///   - maxWidth: The maximum width (default: 1280).
    ///   - quality: JPEG compression quality from 0 to 1 (default: 0.8).
    /// - Returns: The encoded image data.
    func compressedData(maxWidth: CGFloat = 1280, quality: CGFloat = 0.8) -> Data? {
        guard let tiff = resizeKeepingAspect(maxWidth: maxWidth).tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
    }

}

#endif

public extension DLImage {

    /// Extracts this image's dominant colors via k-means clustering on pixel RGB values.
    ///
    /// Downsamples to 100×100 before clustering, so this is a cheap approximation rather
    /// than an exact per-pixel analysis.
    ///
    /// - Parameter k: The most dominant colors (clusters) to extract.
    /// - Returns: One color per cluster center, fewer than `k` if the image has fewer distinct
    ///   colors; empty if the image couldn't be resized or decoded.
    func mainColors(groups k: Int) -> [Color] {
        var ret = [Color]()

        if let img = self.resize(to: CGSize(width: 100, height: 100)) {
            let pts = img.toPoint3D
            let clusters = kMeansClustering(points: pts, k: k)
            for cluster in clusters {
                let col = Color(red: cluster.center.x,
                                green: cluster.center.y,
                                blue: cluster.center.z)
                ret.append(col)
            }
        }
        return ret
    }

    /// This image's pixels, each expressed as an RGB point in `[0, 1]³` — the input
    /// space `mainColors(groups:)` clusters over.
    var toPoint3D: [Point3D] {
        #if os(iOS) || os(visionOS)
        guard let cgImage = self.cgImage else { return [] }
        assert(cgImage.bitsPerPixel == 32, "Only support 32bit images")
        assert(cgImage.bitsPerComponent == 8,  "only support 8 bit per channel")
        #elseif os(macOS)
        var imageRect = CGRect(x:0,y:0,width: self.size.width, height: self.size.height)
        guard let cgImage = self.cgImage(forProposedRect: &imageRect, context: nil, hints: nil) else { return [] }
        #endif
        guard let imageData = cgImage.dataProvider?.data as Data? else {
            return []
        }
        let size = cgImage.width * cgImage.height
        let buffer = UnsafeMutableBufferPointer<UInt32>.allocate(capacity: size)
        defer { buffer.deallocate() }
        _ = imageData.copyBytes(to: buffer)

        var ret = [Point3D]()
        ret.reserveCapacity(size)

        for pixel in buffer {
            var r : UInt32 = 0
            var g : UInt32 = 0
            var b : UInt32 = 0
            if cgImage.byteOrderInfo == .orderDefault || cgImage.byteOrderInfo == .order32Big {
                r = pixel & 255
                g = (pixel >> 8) & 255
                b = (pixel >> 16) & 255
            } else if cgImage.byteOrderInfo == .order32Little {
                r = (pixel >> 16) & 255
                g = (pixel >> 8) & 255
                b = pixel & 255
            }

            ret.append(Point3D(CGFloat(r)/255.0,
                                 CGFloat(g)/255.0,
                                 CGFloat(b)/255.0))
        }
        return ret
    }

}
