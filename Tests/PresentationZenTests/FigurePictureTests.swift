//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  FigurePictureTests.swift
//  PresentationZenTests
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
import UniformTypeIdentifiers
@testable import PresentationZen
@testable import PresentationZenCore

/// Copying and dragging the picture of a figure.
@MainActor
struct FigurePictureTests {

    /// The first bytes of every PNG.
    private static let signature: [UInt8] = [0x89, 0x50, 0x4E, 0x47]

    @Test func aFigureIsNamedByItsTitle() {
        #expect(FigurePicture(data: Data(), title: "Genetic Diversity").name == "Genetic Diversity")
        #expect(FigurePicture(data: Data(), title: "He / Ho: by locus").name == "He - Ho- by locus")
        #expect(FigurePicture(data: Data(), title: " .").name == "Figure")
        #expect(FigurePicture(data: Data(), title: String(repeating: "a", count: 400)).name.count == 80)
    }

    @Test func aDraggedPictureIsAFileAnyAppCanRead() async throws {
        let png = Data(Self.signature)
        let provider = FigurePicture(data: png, title: "Two bars").itemProvider()
        #expect(provider.suggestedName == "Two bars")
        #expect(provider.hasItemConformingToTypeIdentifier(UTType.png.identifier))
        let data = await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(for: .png) { data, _ in continuation.resume(returning: data) }
        }
        #expect(data == png)
    }

    @Test func aPictureReplacesWhatWasCopied() {
        #if os(macOS)
        let pasteboard = DLPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.copy(text: "before")
        pasteboard.copy(png: Data(Self.signature))
        #expect(pasteboard.copiedText == nil)
        #expect(pasteboard.data(forType: .png) == Data(Self.signature))
        #endif
    }

    @Test func onlyFiguresHaveAPicture() {
        let map = ResultMap([.init("La Paz", latitude: 24.1, longitude: -110.3)])
        let network = ResultNetwork([.init("A", x: 0, y: 0), .init("B", x: 1, y: 1)],
                                    edges: [.init(from: "A", to: "B")])
        let table = ResultTable([FigureColumn(name: "He", values: .numbers([0.1, 0.2, 0.4]))], caption: "")
        let figures: [ResultDocument.Block] = [.map(map), .network(network),
                                               .permutations(PermutationNull(observed: 1, statisticLabel: "r", total: 3,
                                                                             values: [0, 1, 2]))]
        for figure in figures {
            #expect(figure.pngData(.thumbnail)?.starts(with: Self.signature) == true)
        }
        #expect(ResultDocument.Block.text("Words.").pngData(.thumbnail) == nil)
        #expect(ResultDocument.Block.table(table).pngData(.thumbnail) == nil)
    }
}
