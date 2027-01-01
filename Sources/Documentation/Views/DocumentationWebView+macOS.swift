//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  DocumentationWebView+macOS.swift
//  Documentation
//
//  The help page's web view on the Mac.
//
//  Created by Rodney Dyer on 2026.11.07.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

#if os(macOS)
import SwiftUI
import WebKit

extension DocumentationWebView: NSViewRepresentable {
    /// Makes the web view.
    ///
    /// - Parameter context: Holds the coordinator.
    /// - Returns: The web view.
    func makeNSView(context: Context) -> WKWebView {
        makeWebView(coordinator: context.coordinator)
    }

    /// Brings the web view to this page and anchor.
    ///
    /// - Parameters:
    ///   - webView: The web view.
    ///   - context: Holds the coordinator and the action that opens links.
    func updateNSView(_ webView: WKWebView, context: Context) {
        update(webView, coordinator: context.coordinator, openURL: context.environment.openURL)
    }
}
#endif
