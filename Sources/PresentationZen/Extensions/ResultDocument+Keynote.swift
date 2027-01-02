//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ResultDocument+Keynote.swift
//  PresentationZen
//
//  Created by Rodney Dyer on 2027.01.01.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

import DyerlabContract
import Foundation

public extension ResultDocument {

    /// The most rows of a table that fit on a slide.
    static let keynoteRowLimit = 20

    /// The result as Keynote slides: one for each figure and each table, in order.
    ///
    /// Every slide has the result's title, and the same presenter notes: the request, the legends, then any warnings,
    /// the Methods and the Results. Bars and plain scatter plots can be edited in Keynote; other figures are
    /// pictures. A map is drawn on Apple's, whose background is fetched, or on plain axes without a network.
    ///
    /// - Parameter prompt: What the person asked, in their words (default the request as it was carried out).
    /// - Returns: The slides. A figure that can't be drawn is left out.
    @MainActor
    func keynoteSlides(prompt: String = "") async -> [KeynoteSlide] {
        let notes = keynoteNotes(prompt: prompt)
        var slides: [KeynoteSlide] = []
        for exhibit in exhibits {
            guard let content = await exhibit.keynoteContent() else { continue }
            slides.append(KeynoteSlide(title, content, description: exhibit.keynoteLegend, notes: notes))
        }
        return slides
    }

    /// The presenter notes, one paragraph each. A part that is empty is left out.
    private func keynoteNotes(prompt: String) -> [String] {
        let legends = exhibits.map(\.keynoteLegend)
        return ([prompt.isEmpty ? request : prompt] + legends + titled("Warnings", warnings)
                + titled("Methods", methodsParagraphs) + titled("Results", resultsParagraphs)).filter { !$0.isEmpty }
    }

    /// Paragraphs under their name.
    private func titled(_ name: String, _ paragraphs: [String]) -> [String] {
        paragraphs.isEmpty ? [] : [name] + paragraphs
    }
}

private extension ResultDocument.Block {

    /// What the figure or table shows, in words.
    var keynoteLegend: String {
        switch self {
        case .text: ""
        case .table(let table):
            [table.caption, table.rowCount > ResultDocument.keynoteRowLimit
                ? "The first \(ResultDocument.keynoteRowLimit) of \(table.rowCount.reportText) rows are on the slide."
                : ""]
                .filter { !$0.isEmpty }.joined(separator: " ")
        case .plot(let plot): plot.table.caption
        case .map(let map): map.caption
        case .network(let network): network.caption
        case .grid(let grid): grid.caption
        case .permutations(let null): null.summary
        }
    }

    /// What goes on its slide, or `nil` if it can't be drawn.
    @MainActor
    func keynoteContent() async -> KeynoteSlide.Content? {
        switch self {
        case .text: return nil
        case .table(let table): return .table(table.rows(0..<ResultDocument.keynoteRowLimit))
        case .plot(let plot) where KeynotePresentation.canChart(plot): return .chart(plot)
        case .plot, .permutations:
            // Twice as wide as it is high, as the space under a slide's title is.
            return pngData(PlotImageFormat(size: CGSize(width: 860, height: 420), scale: 3)).map { .picture($0) }
        case .map(let map):
            let picture = await MapSnapshot.pngData(map, size: CGSize(width: 860, height: 420))
            return (picture ?? pngData()).map { .picture($0) }
        case .network, .grid: return pngData().map { .picture($0) }
        }
    }
}
